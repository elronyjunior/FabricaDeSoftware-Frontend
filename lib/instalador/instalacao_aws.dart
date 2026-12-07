import 'dart:convert';
import 'dart:io';

import 'estado.dart';
import 'instalacao_local.dart' show conferirDocker;
import 'pacote.dart';
import 'passos.dart';
import 'processos.dart';

/// Escolhas da pessoa para a instalação na AWS (nada aqui é segredo, exceto
/// [credenciais], que nunca vão para o disco).
class OpcoesAws {
  String regiao = 'us-east-1';
  bool academy = true;
  String projeto = 'fabrica-software';
  String ambiente = 'producao';
  bool filaIa = false;
  bool cicd = false;
  String email = '';

  /// null = usar o AWS CLI já configurado no computador.
  CredenciaisAws? credenciais;

  static OpcoesAws doEstado(EstadoInstalacao e) {
    final a = e.aws;
    return OpcoesAws()
      ..regiao = (a['regiao'] as String?) ?? 'us-east-1'
      ..academy = (a['academy'] as bool?) ?? true
      ..projeto = (a['projeto'] as String?) ?? 'fabrica-software'
      ..ambiente = (a['ambiente'] as String?) ?? 'producao'
      ..filaIa = (a['filaIa'] as bool?) ?? false
      ..cicd = (a['cicd'] as bool?) ?? false;
  }
}

/// Fala com a AWS pelo AWS CLI, usando as mesmas stacks do back-end
/// (`infra/cloudformation`, ver README de lá).
class ClienteAws {
  ClienteAws(this.op, this.log);

  final OpcoesAws op;
  final Registro log;

  String get prefixo => '${op.projeto}-${op.ambiente}';
  String stack(String parte) => '$prefixo-$parte';

  Future<Resultado> aws(List<String> args,
      {bool silencioso = false, bool exigir = true, String? erro}) async {
    final r = await executar('aws', [...args, '--region', op.regiao],
        log: log,
        silencioso: silencioso,
        ambiente: {
          ...?op.credenciais?.ambiente(),
          'AWS_PAGER': '',
        });
    if (exigir && !r.ok) {
      final msg = r.erro.trim().split('\n').where((l) => l.isNotEmpty).toList();
      throw FalhaInstalacao(
          erro ?? (msg.isEmpty ? 'O AWS CLI falhou.' : msg.last.trim()));
    }
    return r;
  }

  /// Confere as credenciais e devolve o número da conta.
  Future<String> conta() async {
    if (Programas.localizar('aws') == null) {
      throw FalhaInstalacao(
          'O AWS CLI não está instalado. Instale-o e tente de novo.');
    }
    final r = await aws(
        ['sts', 'get-caller-identity', '--query', 'Account', '--output', 'text'],
        exigir: false);
    if (!r.ok) {
      throw FalhaInstalacao(
          'A AWS recusou as credenciais (expiradas ou erradas). No Learner '
          'Lab, inicie o lab e copie de novo o bloco em AWS Details.');
    }
    log('Conta AWS ${r.texto} na região ${op.regiao}.');
    return r.texto;
  }

  /// Situação da stack, ou null se ela não existe.
  Future<String?> situacao(String nome) async {
    final r = await aws([
      'cloudformation',
      'describe-stacks',
      '--stack-name',
      nome,
      '--query',
      'Stacks[0].StackStatus',
      '--output',
      'text'
    ], silencioso: true, exigir: false);
    return r.ok ? r.texto : null;
  }

  Future<String> saida(String nome, String chave) async {
    final r = await aws([
      'cloudformation',
      'describe-stacks',
      '--stack-name',
      nome,
      '--query',
      "Stacks[0].Outputs[?OutputKey=='$chave'].OutputValue",
      '--output',
      'text'
    ], silencioso: true, exigir: false);
    final v = r.texto;
    return (!r.ok || v == 'None') ? '' : v;
  }

  Future<String> exportado(String nome) async {
    final r = await aws([
      'cloudformation',
      'list-exports',
      '--query',
      "Exports[?Name=='$nome'].Value",
      '--output',
      'text'
    ], silencioso: true);
    return r.texto;
  }

  /// Motivos das falhas mais recentes da stack (para mostrar na tela).
  Future<String> motivosDeFalha(String nome) async {
    final r = await aws([
      'cloudformation',
      'describe-stack-events',
      '--stack-name',
      nome,
      '--max-items',
      '40',
      '--query',
      "StackEvents[?contains(ResourceStatus,'FAILED')].[LogicalResourceId,ResourceStatusReason]",
      '--output',
      'text'
    ], silencioso: true, exigir: false);
    return r.texto
        .split('\n')
        .where((l) => l.trim().isNotEmpty && !l.contains('cancelled'))
        .take(3)
        .join('\n');
  }

  Future<void> apagarStack(String nome) async {
    if (await situacao(nome) == null) {
      log('Stack $nome já não existe.');
      return;
    }
    log('Apagando a stack $nome...');
    await aws(['cloudformation', 'delete-stack', '--stack-name', nome]);
    final r = await aws(
        ['cloudformation', 'wait', 'stack-delete-complete', '--stack-name', nome],
        exigir: false);
    if (!r.ok) {
      final motivo = await motivosDeFalha(nome);
      throw FalhaInstalacao('Não foi possível apagar a stack $nome.'
          '${motivo.isEmpty ? '' : '\n$motivo'}');
    }
  }

  /// Cria ou atualiza uma stack. Se uma tentativa anterior deixou a stack em
  /// ROLLBACK_COMPLETE (não dá para atualizar), ela é apagada antes.
  Future<void> implantar(String nome, String modelo, Map<String, String> params,
      {List<String> capacidades = const []}) async {
    final s = await situacao(nome);
    if (s == 'ROLLBACK_COMPLETE' ||
        s == 'ROLLBACK_FAILED' ||
        s == 'DELETE_FAILED') {
      log('A stack $nome ficou em $s numa tentativa anterior; apagando...');
      await apagarStack(nome);
    }
    final r = await aws([
      'cloudformation',
      'deploy',
      '--stack-name',
      nome,
      '--template-file',
      modelo,
      '--no-fail-on-empty-changeset',
      '--parameter-overrides',
      for (final e in params.entries) '${e.key}=${e.value}',
      if (capacidades.isNotEmpty) ...['--capabilities', ...capacidades],
    ], exigir: false);
    if (!r.ok) {
      final motivo = await motivosDeFalha(nome);
      throw FalhaInstalacao('Falha ao criar a stack $nome.'
          '${motivo.isEmpty ? '' : '\n$motivo'}');
    }
  }
}

/// Modo "na AWS": rede, banco RDS, segredos, ECR, API no ECS Fargate com
/// load balancer, bucket do site e (opcional) CI/CD e fila de IA.
class InstalacaoAws {
  InstalacaoAws(this.estado, this.servidor, this.chaves, this.op, this.log)
      : c = ClienteAws(op, log);

  final EstadoInstalacao estado;
  final Directory servidor;
  final ChavesServidor chaves;
  final OpcoesAws op;
  final Registro log;
  final ClienteAws c;

  String _conta = '';
  String _tag = '';
  String _urlFila = '';

  Map<String, String> get _base =>
      {'Projeto': op.projeto, 'Ambiente': op.ambiente};
  String get _labRole => 'arn:aws:iam::$_conta:role/LabRole';
  String get _repositorio => '${op.projeto}-api-${op.ambiente}';
  String get _registro => '$_conta.dkr.ecr.${op.regiao}.amazonaws.com';

  /// Anota a stack antes de criar: se a instalação parar no meio, o
  /// desinstalador sabe o que apagar.
  Future<void> _anotar(String parte) async {
    final l = EstadoInstalacao.lista(estado.aws, 'stacks');
    if (!l.contains(parte)) l.add(parte);
    await estado.salvar();
  }

  Future<void> _stack(String parte, String arquivo, Map<String, String> extra,
      {List<String> capacidades = const []}) async {
    await _anotar(parte);
    await c.implantar(c.stack(parte), Pacote.modelo(servidor, arquivo),
        {..._base, ...extra},
        capacidades: capacidades);
  }

  List<Passo> passos() => [
        Passo('Conferindo a conta AWS e o Docker', () async {
          chaves.variaveis(); // valida o JSON do Firebase antes de tudo
          _conta = await c.conta();
          await conferirDocker(log);
          estado.modo = 'aws';
          estado.aws
            ..['regiao'] = op.regiao
            ..['academy'] = op.academy
            ..['projeto'] = op.projeto
            ..['ambiente'] = op.ambiente
            ..['conta'] = _conta
            ..['filaIa'] = op.filaIa
            ..['cicd'] = op.cicd && !op.academy;
          await estado.salvar();
        }),
        Passo('Rede (VPC, subredes, NAT)', () => _stack('rede', '01-rede.yml', {
              if (op.academy) 'NatGatewayPorZona': 'false',
            }), demora: '3 a 5 min'),
        Passo('Banco PostgreSQL (RDS)', () => _stack('banco', '02-banco.yml', {
              if (op.academy) ...{
                'MultiAz': 'false',
                'ClasseInstancia': 'db.t4g.micro',
                'RetencaoBackupDias': '1',
              },
            }), demora: '10 a 20 min'),
        Passo('Segredos (Secrets Manager)',
            () => _stack('segredos', '03-segredos.yml', {})),
        Passo('Gravando as chaves do sistema', _gravarChaves),
        Passo('Repositório de imagens (ECR)',
            () => _stack('ecr', '04-ecr.yml', {})),
        Passo('Construindo e enviando a imagem da API', _imagem,
            demora: 'alguns minutos'),
        if (op.filaIa)
          Passo('Fila de IA (SQS)', () async {
            await _stack('workers-ia', '08-workers-ia.yml', {
              if (op.academy) 'PapelExistenteArn': _labRole,
            }, capacidades: ['CAPABILITY_IAM']);
            _urlFila = await c.saida(c.stack('workers-ia'), 'UrlFilaIa');
          }),
        Passo('API no ECS Fargate + load balancer', _backend,
            demora: '5 a 10 min'),
        Passo('Criando as tabelas no banco', _schema, demora: '2 a 4 min'),
        Passo('Bucket do site e endereço da API', _frontend,
            demora: op.academy ? '1 a 2 min' : '5 a 15 min'),
        if (op.cicd && !op.academy)
          Passo('Papéis do GitHub Actions (CI/CD)', () => _stack(
              'cicd', '07-cicd-github.yml', {},
              capacidades: ['CAPABILITY_NAMED_IAM'])),
        Passo('Conferindo se a API responde', () async {
          final url = estado.apiUrl ?? '';
          if (!await apiRespondendo(url,
              limite: const Duration(minutes: 6), log: log)) {
            throw FalhaInstalacao(
                'A API não respondeu em $url. O serviço pode ainda estar '
                'subindo: tente de novo em alguns minutos.');
          }
        }),
      ];

  Future<void> _garantirConta() async {
    if (_conta.isEmpty) {
      _conta = (estado.aws['conta'] as String?) ?? await c.conta();
    }
  }

  /// Grava as chaves no segredo `<projeto>/<ambiente>/app` por um arquivo
  /// temporário (não ficam na lista de processos) apagado logo depois.
  Future<void> _gravarChaves() async {
    final tmp = File(EstadoInstalacao.caminho('segredos-tmp.json'));
    try {
      tmp.parent.createSync(recursive: true);
      await tmp.writeAsString(jsonEncode(chaves.variaveis()));
      if (!Platform.isWindows) await Process.run('chmod', ['600', tmp.path]);
      await c.aws([
        'secretsmanager',
        'put-secret-value',
        '--secret-id',
        '${op.projeto}/${op.ambiente}/app',
        '--secret-string',
        'file://${tmp.path}',
      ], silencioso: true);
      log('Chaves gravadas no Secrets Manager.');
    } finally {
      if (tmp.existsSync()) await tmp.delete();
    }
  }

  Future<void> _imagem() async {
    await _garantirConta();
    final agora = DateTime.now().toUtc();
    String d(int v) => v.toString().padLeft(2, '0');
    _tag = 'inst-${agora.year}${d(agora.month)}${d(agora.day)}'
        '${d(agora.hour)}${d(agora.minute)}${d(agora.second)}';
    final imagem = '$_registro/$_repositorio:$_tag';

    final senha = await c.aws(['ecr', 'get-login-password'], silencioso: true);
    final login = await executar(
        'docker', ['login', '--username', 'AWS', '--password-stdin', _registro],
        entrada: senha.texto, log: log);
    if (!login.ok) throw FalhaInstalacao('O login do Docker no ECR falhou.');

    EstadoInstalacao.lista(estado.aws, 'imagens').add(imagem);
    await estado.salvar();
    // O Fargate roda em x86_64: força a plataforma (Macs com chip M).
    final build = await executar('docker',
        ['build', '--platform', 'linux/amd64', '-t', imagem, servidor.path],
        log: log);
    if (!build.ok) throw FalhaInstalacao('A construção da imagem falhou.');
    final push = await executar('docker', ['push', imagem], log: log);
    if (!push.ok) throw FalhaInstalacao('O envio da imagem para o ECR falhou.');
    estado.aws['tag'] = _tag;
    await estado.salvar();
  }

  Future<void> _backend() async {
    await _garantirConta();
    if (_tag.isEmpty) _tag = (estado.aws['tag'] as String?) ?? '';
    if (op.filaIa && _urlFila.isEmpty) {
      _urlFila = await c.saida(c.stack('workers-ia'), 'UrlFilaIa');
    }
    final params = {
      'TagImagem': _tag,
      if (op.email.isNotEmpty) 'EmailAlertas': op.email,
      if (_urlFila.isNotEmpty) 'UrlFilaIa': _urlFila,
      if (op.academy) ...{
        'PapelExistenteArn': _labRole,
        'QuantidadeMinima': '1',
        'QuantidadeMaxima': '2',
      },
    };
    try {
      await _stack('backend', '05-backend.yml', params,
          capacidades: ['CAPABILITY_IAM']);
    } on FalhaInstalacao catch (e) {
      // Primeira vez do ECS na conta: o papel vinculado ainda não existe.
      // O README do back manda apagar e rodar de novo; fazemos isso uma vez.
      if (!e.mensagem.toLowerCase().contains('service linked role')) rethrow;
      log('Primeiro uso do ECS nesta conta; tentando de novo...');
      await _stack('backend', '05-backend.yml', params,
          capacidades: ['CAPABILITY_IAM']);
    }
  }

  /// Roda o db/apply-schema.js como tarefa avulsa dentro da VPC.
  Future<void> _schema() async {
    final p = c.prefixo;
    final subredes = await c.exportado('$p-SubredesApp');
    final sg = await c.exportado('$p-SgApi');
    final rede =
        'awsvpcConfiguration={subnets=[$subredes],securityGroups=[$sg],assignPublicIp=DISABLED}';
    final r = await c.aws([
      'ecs',
      'run-task',
      '--cluster',
      p,
      '--launch-type',
      'FARGATE',
      '--task-definition',
      '$p-api',
      '--network-configuration',
      rede,
      '--overrides',
      jsonEncode({
        'containerOverrides': [
          {
            'name': 'api',
            'command': ['node', 'db/apply-schema.js'],
          }
        ]
      }),
      '--query',
      'tasks[0].taskArn',
      '--output',
      'text',
    ]);
    final tarefa = r.texto;
    if (tarefa.isEmpty || tarefa == 'None') {
      throw FalhaInstalacao('A AWS não iniciou a tarefa que cria as tabelas.');
    }
    log('Aguardando a tarefa que cria as tabelas...');
    await c.aws(
        ['ecs', 'wait', 'tasks-stopped', '--cluster', p, '--tasks', tarefa]);
    final fim = await c.aws([
      'ecs',
      'describe-tasks',
      '--cluster',
      p,
      '--tasks',
      tarefa,
      '--query',
      'tasks[0].containers[0].exitCode',
      '--output',
      'text'
    ], silencioso: true);
    if (fim.texto != '0') {
      throw FalhaInstalacao('A criação das tabelas falhou (código ${fim.texto}). '
          'Veja os logs do ECS no CloudWatch.');
    }
    log('Tabelas criadas.');
  }

  Future<void> _frontend() async {
    await _stack('frontend', '06-frontend.yml', {
      if (op.academy) 'ContaRestrita': 'true',
    });
    final nome = c.stack('frontend');
    final bucket = await c.saida(nome, 'BucketSite');
    final urlApi = await c.saida(nome, 'UrlApi');
    estado.aws['bucket'] = bucket;
    estado.apiUrl = urlApi;
    await estado.salvar();
    log('Endereço da API: $urlApi');

    final site = Pacote.site();
    if (site == null || bucket.isEmpty) {
      log('Versão web não veio no pacote; o bucket fica vazio.');
      return;
    }
    log('Publicando a versão web no bucket $bucket...');
    await c.aws(['s3', 'sync', site.path, 's3://$bucket', '--delete',
        '--exclude', 'configuracao.json', '--only-show-errors']);
    // O site lê o endereço da API deste arquivo ao abrir.
    final cfg = File(EstadoInstalacao.caminho('configuracao.json'));
    await cfg.writeAsString(jsonEncode({'apiUrl': urlApi}));
    try {
      await c.aws(['s3', 'cp', cfg.path, 's3://$bucket/configuracao.json',
          '--cache-control', 'no-cache', '--content-type', 'application/json']);
    } finally {
      await cfg.delete();
    }
    final distribuicao = await c.saida(nome, 'DistribuicaoId');
    if (distribuicao.isNotEmpty) {
      await c.aws(['cloudfront', 'create-invalidation', '--distribution-id',
          distribuicao, '--paths', '/*'], exigir: false);
    }
    final urlSite = await c.saida(nome, 'UrlSite');
    if (urlSite.isNotEmpty) {
      estado.aws['urlSite'] = urlSite;
      await estado.salvar();
      log('Site: $urlSite');
    }
  }

  /// Passos para apagar tudo na AWS, na ordem inversa da criação. Também
  /// apaga o que as stacks mantêm de propósito (Retain/Snapshot): bucket,
  /// imagens do ECR, segredos e o snapshot final do banco.
  static List<Passo> passosRemocao(
      EstadoInstalacao estado, OpcoesAws op, Registro log) {
    final c = ClienteAws(op, log);
    var conta = (estado.aws['conta'] as String?) ?? '';
    final prefixo = c.prefixo;

    Future<void> tirar(String parte) async {
      EstadoInstalacao.lista(estado.aws, 'stacks').remove(parte);
      await estado.salvar();
    }

    return [
      Passo('Conferindo a conta AWS', () async {
        final atual = await c.conta();
        if (conta.isNotEmpty && conta != atual) {
          throw FalhaInstalacao('Estas credenciais são da conta $atual, mas a '
              'instalação foi feita na conta $conta.');
        }
        conta = atual;
      }),
      Passo('Fila de IA e CI/CD', () async {
        await c.apagarStack(c.stack('workers-ia'));
        await tirar('workers-ia');
        await c.apagarStack(c.stack('cicd'));
        await tirar('cicd');
      }),
      Passo('Bucket do site (com todas as versões dos arquivos)', () async {
        var bucket = (estado.aws['bucket'] as String?) ?? '';
        if (bucket.isEmpty) bucket = await c.saida(c.stack('frontend'), 'BucketSite');
        if (bucket.isEmpty) bucket = '${op.projeto}-web-${op.ambiente}-$conta';
        await c.apagarStack(c.stack('frontend'));
        await tirar('frontend');
        await _esvaziarEApagarBucket(c, bucket, log);
        estado.aws.remove('bucket');
        await estado.salvar();
      }, demora: 'até 15 min'),
      Passo('API, load balancer e logs', () async {
        await c.apagarStack(c.stack('backend'));
        await tirar('backend');
      }, demora: '5 a 10 min'),
      Passo('Repositório e imagens do ECR', () async {
        await c.apagarStack(c.stack('ecr'));
        await tirar('ecr');
        final r = await c.aws([
          'ecr', 'delete-repository', '--repository-name',
          '${op.projeto}-api-${op.ambiente}', '--force'
        ], exigir: false, silencioso: true);
        log(r.ok ? 'Repositório do ECR apagado.' : 'Repositório do ECR já não existia.');
      }),
      Passo('Segredos', () async {
        await c.apagarStack(c.stack('segredos'));
        await tirar('segredos');
        for (final s in ['jwt', 'app']) {
          await _apagarSegredo(c, '${op.projeto}/${op.ambiente}/$s', log);
        }
      }),
      Passo('Banco PostgreSQL e snapshot final', () async {
        var instancia = await c.saida(c.stack('banco'), 'InstanciaBanco');
        if (instancia.isEmpty) instancia = (estado.aws['instanciaBanco'] as String?) ?? '';
        if (instancia.isNotEmpty) {
          estado.aws['instanciaBanco'] = instancia;
          await estado.salvar();
        }
        await c.apagarStack(c.stack('banco'));
        await tirar('banco');
        await _apagarSegredo(c, '${op.projeto}/${op.ambiente}/banco', log);
        if (instancia.isNotEmpty) {
          final r = await c.aws([
            'rds', 'describe-db-snapshots', '--db-instance-identifier', instancia,
            '--snapshot-type', 'manual', '--query',
            'DBSnapshots[].DBSnapshotIdentifier', '--output', 'text'
          ], silencioso: true, exigir: false);
          for (final snap in r.texto.split(RegExp(r'\s+')).where((s) => s.isNotEmpty && s != 'None')) {
            log('Apagando o snapshot $snap...');
            await c.aws(['rds', 'delete-db-snapshot', '--db-snapshot-identifier', snap],
                silencioso: true, exigir: false);
          }
        }
      }, demora: '10 a 15 min'),
      Passo('Rede (VPC, NAT)', () async {
        await c.apagarStack(c.stack('rede'));
        await tirar('rede');
      }, demora: '3 a 5 min'),
      Passo('Imagens da API neste computador', () async {
        final imagens = EstadoInstalacao.lista(estado.aws, 'imagens');
        if (imagens.isNotEmpty && Programas.localizar('docker') != null) {
          await executar('docker', ['rmi', '-f', ...imagens], log: log);
        }
        estado.dados.remove('aws');
        await estado.salvar();
        log('Tudo apagado na AWS ($prefixo).');
      }),
    ];
  }

  static Future<void> _apagarSegredo(ClienteAws c, String id, Registro log) async {
    final r = await c.aws([
      'secretsmanager', 'delete-secret', '--secret-id', id,
      '--force-delete-without-recovery'
    ], silencioso: true, exigir: false);
    log(r.ok ? 'Segredo $id apagado.' : 'Segredo $id já não existia.');
  }

  /// Bucket com versionamento: apaga todas as versões e marcadores antes.
  static Future<void> _esvaziarEApagarBucket(
      ClienteAws c, String bucket, Registro log) async {
    final existe = await c.aws(['s3api', 'head-bucket', '--bucket', bucket],
        silencioso: true, exigir: false);
    if (!existe.ok) {
      log('Bucket $bucket já não existe.');
      return;
    }
    log('Esvaziando o bucket $bucket...');
    final tmp = File(EstadoInstalacao.caminho('apagar-tmp.json'));
    tmp.parent.createSync(recursive: true);
    try {
      for (var volta = 0; volta < 200; volta++) {
        final r = await c.aws([
          's3api', 'list-object-versions', '--bucket', bucket,
          '--max-items', '1000', '--output', 'json'
        ], silencioso: true);
        final m = r.texto.isEmpty ? {} : jsonDecode(r.texto) as Map;
        final objetos = [
          for (final lista in [m['Versions'], m['DeleteMarkers']])
            if (lista is List)
              for (final o in lista)
                {'Key': o['Key'], 'VersionId': o['VersionId']}
        ];
        if (objetos.isEmpty) break;
        await tmp.writeAsString(jsonEncode({'Objects': objetos, 'Quiet': true}));
        await c.aws(['s3api', 'delete-objects', '--bucket', bucket,
            '--delete', 'file://${tmp.path}'], silencioso: true);
      }
    } finally {
      if (tmp.existsSync()) await tmp.delete();
    }
    await c.aws(['s3api', 'delete-bucket', '--bucket', bucket]);
    log('Bucket $bucket apagado.');
  }
}
