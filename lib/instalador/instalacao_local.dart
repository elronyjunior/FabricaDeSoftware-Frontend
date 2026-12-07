import 'dart:convert';
import 'dart:io';

import 'estado.dart';
import 'passos.dart';
import 'processos.dart';

/// Modo "neste computador": API + PostgreSQL em contêineres Docker.
class InstalacaoLocal {
  InstalacaoLocal(this.estado, this.servidor, this.chaves, this.log);

  static const projeto = 'fabrica-software';
  static const apiUrl = 'http://localhost:3000/api';

  final EstadoInstalacao estado;
  final Directory servidor;
  final ChavesServidor chaves;
  final Registro log;

  static String get arquivoCompose =>
      EstadoInstalacao.caminho('docker-compose.json');

  Future<Resultado> _compose(List<String> args, {bool exigir = true}) async {
    final r = await executar(
        'docker', ['compose', '-f', arquivoCompose, '-p', projeto, ...args],
        log: log);
    if (exigir && !r.ok) {
      throw FalhaInstalacao('O comando "docker compose ${args.first}" falhou. '
          'Veja os detalhes no registro abaixo.');
    }
    return r;
  }

  List<Passo> passos() => [
        Passo('Conferindo o Docker', () => conferirDocker(log)),
        Passo('Preparando a configuração', _configurar),
        Passo('Baixando o PostgreSQL e construindo a API', () async {
          await _compose(['pull', 'banco']);
          await _compose(['build', 'api']);
        }, demora: 'alguns minutos'),
        Passo('Subindo o banco PostgreSQL',
            () => _compose(['up', '-d', '--wait', 'banco'])),
        Passo('Criando as tabelas', () async {
          await _compose(
              ['run', '--rm', '--no-deps', 'api', 'node', 'db/apply-schema.js']);
        }),
        Passo('Subindo a API', () => _compose(['up', '-d', 'api'])),
        Passo('Conferindo se a API responde', () async {
          if (!await apiRespondendo(apiUrl, log: log)) {
            await _compose(['logs', '--tail', '40', 'api'], exigir: false);
            throw FalhaInstalacao(
                'A API não respondeu em http://localhost:3000. Confira se a '
                'porta 3000 está livre e veja o registro.');
          }
          estado.apiUrl = apiUrl;
          await estado.salvar();
        }),
      ];

  /// Escreve o docker-compose (em JSON, que o Compose aceita) na pasta de
  /// dados. Numa nova tentativa reaproveita a senha do banco e o JWT, porque
  /// o volume do banco já foi criado com eles.
  Future<void> _configurar() async {
    final variaveis = chaves.variaveis(); // valida o JSON do Firebase
    var senha = senhaAleatoria();
    var jwt = senhaAleatoria(48);
    var chaveGithub = variaveis['GITHUB_TOKEN_ENC_KEY']!;
    final existente = File(arquivoCompose);
    if (existente.existsSync()) {
      try {
        final m = jsonDecode(existente.readAsStringSync());
        final env = m['services']['api']['environment'] as Map;
        senha = (env['DB_PASSWORD'] as String).replaceAll(r'$$', r'$');
        jwt = (env['JWT_SECRET'] as String).replaceAll(r'$$', r'$');
        chaveGithub =
            ((env['GITHUB_TOKEN_ENC_KEY'] ?? chaveGithub) as String)
                .replaceAll(r'$$', r'$');
      } catch (_) {}
    }

    // O Compose troca ${...} por variáveis: "$" vira "$$" para ficar literal.
    String lit(String v) => v.replaceAll(r'$', r'$$');
    final ambiente = <String, String>{
      'NODE_ENV': 'production',
      'PORT': '3000',
      'DB_HOST': 'banco',
      'DB_PORT': '5432',
      'DB_USER': 'fabrica',
      'DB_PASSWORD': lit(senha),
      'DB_NAME': 'fabrica_software',
      'JWT_SECRET': lit(jwt),
      'CLAUDE_MODEL': 'claude-sonnet-5-5',
      for (final e in variaveis.entries)
        if (e.value.isNotEmpty) e.key: lit(e.value),
      'GITHUB_TOKEN_ENC_KEY': lit(chaveGithub),
    };

    final compose = {
      'name': projeto,
      'services': {
        'banco': {
          'image': 'postgres:16-alpine',
          'restart': 'unless-stopped',
          'environment': {
            'POSTGRES_DB': 'fabrica_software',
            'POSTGRES_USER': 'fabrica',
            'POSTGRES_PASSWORD': lit(senha),
          },
          'volumes': ['banco:/var/lib/postgresql/data'],
          'healthcheck': {
            'test': ['CMD-SHELL', 'pg_isready -U fabrica -d fabrica_software'],
            'interval': '5s',
            'timeout': '5s',
            'retries': 30,
          },
        },
        'api': {
          'build': {'context': servidor.absolute.path},
          'image': 'fabrica-software-api:local',
          'restart': 'unless-stopped',
          'ports': ['3000:3000'],
          'environment': ambiente,
          'depends_on': {
            'banco': {'condition': 'service_healthy'},
          },
        },
      },
      'volumes': {'banco': <String, dynamic>{}},
    };

    final pasta = EstadoInstalacao.pasta();
    if (!pasta.existsSync()) pasta.createSync(recursive: true);
    await existente
        .writeAsString(const JsonEncoder.withIndent('  ').convert(compose));
    if (!Platform.isWindows) {
      await Process.run('chmod', ['600', arquivoCompose]);
    }
    estado.local['compose'] = arquivoCompose;
    estado.local['projeto'] = projeto;
    await estado.salvar();
    log('Configuração gravada em $arquivoCompose');
  }

  /// Passos para apagar contêineres, volume do banco e imagens.
  static List<Passo> passosRemocao(EstadoInstalacao estado, Registro log) => [
        Passo('Conferindo o Docker', () => conferirDocker(log)),
        Passo('Removendo contêineres, banco e imagens locais', () async {
          final temArquivo = File(arquivoCompose).existsSync();
          final r = await executar(
              'docker',
              [
                'compose',
                if (temArquivo) ...['-f', arquivoCompose],
                '-p',
                projeto,
                'down',
                '-v',
                '--rmi',
                'all',
                '--remove-orphans',
              ],
              log: log);
          if (!r.ok) {
            throw FalhaInstalacao(
                'Não foi possível remover os contêineres. Veja o registro.');
          }
          estado.dados.remove('local');
          await estado.salvar();
        }),
      ];
}

/// Confere se o Docker está instalado e aberto.
Future<void> conferirDocker(Registro log) async {
  if (Programas.localizar('docker') == null) {
    throw FalhaInstalacao(
        'O Docker não está instalado. Instale o Docker Desktop e tente de novo.');
  }
  final r = await executar('docker', ['info', '--format', '{{.ServerVersion}}'],
      log: log, silencioso: true);
  if (!r.ok) {
    throw FalhaInstalacao(Platform.isLinux
        ? 'O Docker não está rodando ou seu usuário não tem permissão '
            '(rode "sudo usermod -aG docker \$USER" e entre de novo na sessão).'
        : 'O Docker está instalado, mas não está aberto. Abra o Docker '
            'Desktop, espere ele iniciar e tente de novo.');
  }
  log('Docker ${r.texto} pronto.');
  final c = await executar('docker', ['compose', 'version', '--short'],
      log: log, silencioso: true);
  if (!c.ok) {
    throw FalhaInstalacao(
        'O Docker Compose não foi encontrado. Atualize o Docker Desktop.');
  }
}
