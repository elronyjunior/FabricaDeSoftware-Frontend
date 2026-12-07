import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import 'desinstalador.dart';
import 'estado.dart';
import 'ferramentas.dart';
import 'instalacao_aws.dart';
import 'instalacao_local.dart';
import 'pacote.dart';
import 'passos.dart';
import 'processos.dart';
import 'telas_comuns.dart';

enum _Etapa { modo, requisitos, configuracao, execucao, concluido }

/// Assistente que aparece na primeira vez que o app de desktop abre:
/// escolhe onde o servidor roda (AWS, este computador ou um que já existe),
/// confere os programas necessários, pede as chaves e instala passo a passo.
class AssistenteInstalacao extends StatefulWidget {
  const AssistenteInstalacao({super.key, required this.aoConcluir});

  /// Chamado com o endereço da API quando tudo estiver pronto.
  final void Function(String apiUrl) aoConcluir;

  @override
  State<AssistenteInstalacao> createState() => _AssistenteInstalacaoState();
}

class _AssistenteInstalacaoState extends State<AssistenteInstalacao> {
  final estado = EstadoInstalacao.carregar();
  _Etapa etapa = _Etapa.modo;
  String modo = 'aws';

  // Pré-requisitos
  bool dockerInstalado = false;
  bool dockerAberto = false;
  bool awsInstalado = false;
  bool conferindo = false;
  Directory? servidor;

  // Configuração
  final urlExterna = TextEditingController(text: 'http://localhost:3000/api');
  final firebase = TextEditingController();
  final claude = TextEditingController();
  final googleOAuth = TextEditingController();
  final googleToken = TextEditingController();
  final githubId = TextEditingController();
  final githubSegredo = TextEditingController();
  final credenciais = TextEditingController();
  final ambiente = TextEditingController(text: 'producao');
  final email = TextEditingController();
  final op = OpcoesAws();
  bool colarCredenciais = true;
  String? erroConfig;
  bool testandoUrl = false;

  ExecutorPassos? executor;

  @override
  void initState() {
    super.initState();
    // Instalação que parou no meio: continua de onde estava.
    if (estado.modo == 'aws' || estado.modo == 'local') modo = estado.modo!;
    if (estado.modo == 'aws') {
      final salvo = OpcoesAws.doEstado(estado);
      op
        ..regiao = salvo.regiao
        ..academy = salvo.academy
        ..filaIa = salvo.filaIa
        ..cicd = salvo.cicd;
      ambiente.text = salvo.ambiente;
    }
  }

  @override
  void dispose() {
    for (final c in [
      urlExterna, firebase, claude, googleOAuth, googleToken, githubId,
      githubSegredo, credenciais, ambiente, email
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _etapaTexto {
    final total = modo == 'externo' ? 2 : 4;
    final n = switch (etapa) {
      _Etapa.modo => 1,
      _Etapa.requisitos => 2,
      _Etapa.configuracao => modo == 'externo' ? 2 : 3,
      _ => total,
    };
    return 'Etapa $n de $total';
  }

  // ---------------------------------------------------------------- etapas

  Future<void> _conferir() async {
    setState(() => conferindo = true);
    dockerInstalado = Ferramenta.docker.instalada;
    dockerAberto = dockerInstalado &&
        (await executar('docker', ['info', '--format', '{{.ServerVersion}}'],
                silencioso: true))
            .ok;
    awsInstalado = Ferramenta.awsCli.instalada;
    servidor = Pacote.servidor(estado);
    if (mounted) setState(() => conferindo = false);
  }

  bool get _requisitosOk =>
      dockerAberto && servidor != null && (modo != 'aws' || awsInstalado);

  void _avancarModo() {
    if (modo == 'externo') {
      setState(() => etapa = _Etapa.configuracao);
    } else {
      setState(() => etapa = _Etapa.requisitos);
      _conferir();
    }
  }

  ChavesServidor _chaves() => ChavesServidor()
    ..firebaseJson = firebase.text
    ..claudeApi = claude.text
    ..googleOAuthJson = googleOAuth.text
    ..googleApiTokenJson = googleToken.text
    ..githubClientId = githubId.text
    ..githubClientSecret = githubSegredo.text;

  Future<void> _concluirExterno() async {
    setState(() {
      testandoUrl = true;
      erroConfig = null;
    });
    var url = urlExterna.text.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    final ok = await apiRespondendo(url, limite: const Duration(seconds: 12));
    if (!mounted) return;
    setState(() => testandoUrl = false);
    if (!ok) {
      setState(() => erroConfig =
          'Não encontrei a API em $url (esperava resposta 401 em /projetos).');
      return;
    }
    estado
      ..modo = 'externo'
      ..apiUrl = url
      ..concluida = true;
    await estado.salvar();
    widget.aoConcluir(url);
  }

  void _instalar() {
    final chaves = _chaves();
    try {
      chaves.firebase();
    } on FormatException catch (e) {
      setState(() => erroConfig = e.message);
      return;
    }
    if (modo == 'aws') {
      if (colarCredenciais) {
        final c = CredenciaisAws.doTexto(credenciais.text);
        if (c == null) {
          setState(() => erroConfig =
              'Cole o bloco com aws_access_key_id e aws_secret_access_key.');
          return;
        }
        op.credenciais = c;
      } else {
        op.credenciais = null;
      }
      final amb = ambiente.text.trim().toLowerCase();
      if (!RegExp(r'^[a-z][a-z0-9-]{1,20}$').hasMatch(amb)) {
        setState(() => erroConfig =
            'O nome do ambiente deve ter só letras minúsculas, números e "-".');
        return;
      }
      op
        ..ambiente = amb
        ..email = email.text.trim();
    }
    estado.modo = modo;
    final passos = modo == 'aws'
        ? InstalacaoAws(estado, servidor!, chaves, op, (l) => executor?.log(l))
            .passos()
        : InstalacaoLocal(estado, servidor!, chaves, (l) => executor?.log(l))
            .passos();
    setState(() {
      erroConfig = null;
      executor = ExecutorPassos(passos);
      etapa = _Etapa.execucao;
    });
    _rodar();
  }

  Future<void> _rodar() async {
    final ok = await executor!.rodar();
    if (ok && mounted) {
      estado.concluida = true;
      await estado.salvar();
      setState(() => etapa = _Etapa.concluido);
    }
  }

  void _desfazer() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Desinstalador(
        credenciaisAws: op.credenciais,
        aoTerminar: (removeu) {
          Navigator.of(context).pop();
          if (removeu) {
            setState(() {
              estado.dados.clear();
              executor = null;
              etapa = _Etapa.modo;
            });
          }
        },
      ),
    ));
  }

  // ------------------------------------------------------------------ telas

  @override
  Widget build(BuildContext context) {
    return switch (etapa) {
      _Etapa.modo => _telaModo(),
      _Etapa.requisitos => _telaRequisitos(),
      _Etapa.configuracao => _telaConfiguracao(),
      _Etapa.execucao => _telaExecucao(),
      _Etapa.concluido => _telaConcluido(),
    };
  }

  Widget _opcaoModo(String valor, IconData icone, String titulo, String texto) {
    final selecionado = modo == valor;
    final cores = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => modo = valor),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: selecionado ? cores.primary : cores.outlineVariant,
                width: selecionado ? 2 : 1),
          ),
          child: Row(children: [
            Icon(icone, color: selecionado ? cores.primary : null),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(texto),
                ],
              ),
            ),
            Icon(selecionado
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked),
          ]),
        ),
      ),
    );
  }

  Widget _telaModo() => MolduraInstalador(
        etapa: _etapaTexto,
        titulo: 'Bem-vindo! Onde o sistema vai rodar?',
        subtitulo:
            'O app precisa de um servidor (API e banco). O assistente cria '
            'tudo para você, passo a passo. Para remover depois, use o '
            'desinstalador: ele apaga tudo o que for criado aqui.',
        conteudo: Column(children: [
          _opcaoModo(
              'aws',
              Icons.cloud_outlined,
              'Na nuvem AWS (recomendado)',
              'Cria rede, banco PostgreSQL (RDS), API em contêineres (ECS) '
                  'com load balancer, bucket do site e segredos na sua conta '
                  'AWS. Funciona de qualquer lugar, para toda a equipe.'),
          _opcaoModo(
              'local',
              Icons.computer_outlined,
              'Neste computador (Docker)',
              'API e banco em contêineres Docker nesta máquina. Bom para '
                  'testar ou usar sozinho.'),
          _opcaoModo(
              'externo',
              Icons.link,
              'Conectar a um servidor que já existe',
              'Alguém da equipe já instalou: só informe o endereço da API.'),
        ]),
        botoes: [
          FilledButton(onPressed: _avancarModo, child: const Text('Continuar')),
        ],
      );

  Widget _linhaRequisito({
    required bool ok,
    required String titulo,
    required String texto,
    List<Widget> acoes = const [],
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(ok ? Icons.check_circle : Icons.cancel,
            color: ok ? Colors.green : Theme.of(context).colorScheme.error),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: Theme.of(context).textTheme.titleSmall),
            Text(texto),
            if (acoes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(spacing: 8, children: acoes),
              ),
          ]),
        ),
      ]),
    );
  }

  Widget _telaRequisitos() {
    final dockerTexto = !dockerInstalado
        ? 'Não encontrado. Instale o Docker Desktop (é gratuito para uso '
            'pessoal e educacional) e depois clique em "Verificar de novo".'
        : (dockerAberto
            ? 'Instalado e aberto.'
            : 'Instalado, mas não está aberto. Abra o Docker Desktop e espere '
                'ele iniciar.');
    return MolduraInstalador(
      etapa: _etapaTexto,
      titulo: 'Programas necessários',
      subtitulo: 'Estes programas são instalados por você, pelo site oficial. '
          'Na desinstalação, o app pergunta se você quer removê-los também.',
      conteudo: Column(children: [
        _linhaRequisito(
          ok: dockerAberto,
          titulo: 'Docker',
          texto: modo == 'aws'
              ? '$dockerTexto Ele constrói a imagem da API que vai para a AWS.'
              : dockerTexto,
          acoes: [
            if (!dockerInstalado)
              OutlinedButton.icon(
                onPressed: () => abrirLink(Ferramenta.docker.urlInstalacao),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Como instalar'),
              ),
          ],
        ),
        if (modo == 'aws')
          _linhaRequisito(
            ok: awsInstalado,
            titulo: 'AWS CLI',
            texto: awsInstalado
                ? 'Instalado.'
                : 'Não encontrado. Instale o AWS CLI v2 e clique em '
                    '"Verificar de novo".',
            acoes: [
              if (!awsInstalado)
                OutlinedButton.icon(
                  onPressed: () => abrirLink(Ferramenta.awsCli.urlInstalacao),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Como instalar'),
                ),
            ],
          ),
        _linhaRequisito(
          ok: servidor != null,
          titulo: 'Código do servidor',
          texto: servidor != null
              ? 'Encontrado em ${servidor!.path}'
              : 'Não veio junto deste app. Baixe o pacote completo da '
                  'release ou escolha a pasta do repositório do back-end.',
          acoes: [
            OutlinedButton.icon(
              onPressed: () async {
                final pasta = await getDirectoryPath(
                    confirmButtonText: 'Usar esta pasta');
                if (pasta == null) return;
                if (!Pacote.servidorValido(Directory(pasta))) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text(
                          'Essa pasta não tem o Dockerfile e o package.json do back-end.')));
                  return;
                }
                estado.pastaServidor = pasta;
                await estado.salvar();
                _conferir();
              },
              icon: const Icon(Icons.folder_open, size: 16),
              label: const Text('Escolher pasta'),
            ),
          ],
        ),
      ]),
      botoes: [
        TextButton(
            onPressed: () => setState(() => etapa = _Etapa.modo),
            child: const Text('Voltar')),
        OutlinedButton.icon(
          onPressed: conferindo ? null : _conferir,
          icon: conferindo
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.refresh),
          label: const Text('Verificar de novo'),
        ),
        FilledButton(
          onPressed: _requisitosOk
              ? () => setState(() => etapa = _Etapa.configuracao)
              : null,
          child: const Text('Continuar'),
        ),
      ],
    );
  }

  Future<void> _abrirJson(TextEditingController alvo) async {
    final arquivo = await openFile(acceptedTypeGroups: [
      const XTypeGroup(label: 'JSON', extensions: ['json']),
    ]);
    if (arquivo != null) alvo.text = await arquivo.readAsString();
  }

  Widget _botaoArquivo(TextEditingController alvo) => IconButton(
        tooltip: 'Abrir arquivo .json',
        icon: const Icon(Icons.file_open_outlined),
        onPressed: () => _abrirJson(alvo),
      );

  Widget _telaConfiguracao() {
    final tema = Theme.of(context);
    final List<Widget> campos;
    if (modo == 'externo') {
      campos = [
        CampoInstalador(
          rotulo: 'Endereço da API',
          controle: urlExterna,
          ajuda: 'Ex.: http://meu-servidor.com/api ou a saída UrlApi da AWS.',
        ),
      ];
    } else {
      campos = [
        if (modo == 'aws') ...[
          Text('Conta AWS', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: op.academy,
            onChanged: (v) => setState(() {
              op.academy = v;
              if (v) op.regiao = 'us-east-1';
            }),
            title: const Text('Conta do AWS Academy (Learner Lab)'),
            subtitle: const Text(
                'Usa o LabRole, banco menor, 1 NAT e site sem CloudFront '
                '(limites da conta de estudante).'),
          ),
          DropdownButtonFormField<String>(
            initialValue: op.regiao,
            decoration: const InputDecoration(
                labelText: 'Região', border: OutlineInputBorder()),
            items: [
              for (final r in op.academy
                  ? ['us-east-1', 'us-west-2']
                  : ['us-east-1', 'us-west-2', 'sa-east-1', 'eu-west-1'])
                DropdownMenuItem(value: r, child: Text(r)),
            ],
            onChanged: (v) => setState(() => op.regiao = v ?? op.regiao),
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Colar credenciais')),
              ButtonSegment(
                  value: false, label: Text('Usar AWS CLI já configurado')),
            ],
            selected: {colarCredenciais},
            onSelectionChanged: (s) =>
                setState(() => colarCredenciais = s.first),
          ),
          const SizedBox(height: 12),
          if (colarCredenciais)
            CampoInstalador(
              rotulo: 'Credenciais da AWS',
              controle: credenciais,
              linhas: 4,
              ajuda: 'No Learner Lab: AWS Details → AWS CLI → Show, copie o '
                  'bloco [default]. Elas ficam só na memória e não são salvas.',
            ),
          CampoInstalador(
            rotulo: 'Nome do ambiente',
            controle: ambiente,
            ajuda: 'Entra no nome de tudo o que for criado (ex.: producao, '
                'homologacao).',
          ),
          CampoInstalador(
            rotulo: 'E-mail para alertas (opcional)',
            controle: email,
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: op.filaIa,
            onChanged: (v) => setState(() => op.filaIa = v ?? false),
            title: const Text('Criar a fila de IA (SQS)'),
            subtitle: const Text('Preparação para os workers de IA.'),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: op.cicd && !op.academy,
            onChanged: op.academy
                ? null
                : (v) => setState(() => op.cicd = v ?? false),
            title: const Text('Criar os papéis de deploy do GitHub Actions'),
            subtitle: Text(op.academy
                ? 'Indisponível no Learner Lab (não permite criar IAM).'
                : 'Deixa o CI/CD publicar novas versões sozinho.'),
          ),
          const Divider(height: 28),
        ],
        Text('Chaves do sistema', style: tema.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          modo == 'aws'
              ? 'Vão direto para o Secrets Manager da sua conta.'
              : 'Ficam só na configuração do Docker, na sua pasta de usuário.',
          style: tema.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        CampoInstalador(
          rotulo: 'Conta de serviço do Firebase (JSON) *',
          controle: firebase,
          linhas: 4,
          sufixo: _botaoArquivo(firebase),
          ajuda: 'Console do Firebase → Configurações do projeto → Contas de '
              'serviço → Gerar nova chave privada.',
        ),
        CampoInstalador(
            rotulo: 'Chave da API do Claude',
            controle: claude,
            oculto: true,
            ajuda: 'Usada pelas funções de IA.'),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Opcionais (Google e GitHub)'),
          children: [
            CampoInstalador(
                rotulo: 'Google OAuth client (JSON)',
                controle: googleOAuth,
                linhas: 3,
                sufixo: _botaoArquivo(googleOAuth)),
            CampoInstalador(
                rotulo: 'Google API token (JSON)',
                controle: googleToken,
                linhas: 3,
                sufixo: _botaoArquivo(googleToken)),
            CampoInstalador(rotulo: 'GitHub client ID', controle: githubId),
            CampoInstalador(
                rotulo: 'GitHub client secret',
                controle: githubSegredo,
                oculto: true),
          ],
        ),
      ];
    }
    return MolduraInstalador(
      etapa: _etapaTexto,
      titulo: modo == 'externo' ? 'Endereço do servidor' : 'Configuração',
      conteudo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...campos,
          if (erroConfig != null)
            Text(erroConfig!, style: TextStyle(color: tema.colorScheme.error)),
        ],
      ),
      botoes: [
        TextButton(
          onPressed: () => setState(() => etapa =
              modo == 'externo' ? _Etapa.modo : _Etapa.requisitos),
          child: const Text('Voltar'),
        ),
        if (modo == 'externo')
          FilledButton(
            onPressed: testandoUrl ? null : _concluirExterno,
            child: Text(testandoUrl ? 'Testando...' : 'Conectar'),
          )
        else
          FilledButton.icon(
            onPressed: _instalar,
            icon: const Icon(Icons.play_arrow),
            label: Text(modo == 'aws' ? 'Criar tudo na AWS' : 'Instalar'),
          ),
      ],
    );
  }

  Widget _telaExecucao() {
    final ex = executor!;
    return ListenableBuilder(
      listenable: ex,
      builder: (context, _) => MolduraInstalador(
        etapa: _etapaTexto,
        titulo: modo == 'aws' ? 'Criando tudo na AWS' : 'Instalando',
        subtitulo: ex.erro == null
            ? 'Cada etapa aparece aqui conforme termina.'
            : 'Uma etapa falhou. Corrija o problema e tente de novo (continua '
                'de onde parou) ou desfaça o que já foi criado.',
        conteudo: PainelPassos(executor: ex),
        botoes: [
          if (!ex.rodando && ex.erro != null) ...[
            TextButton(
                onPressed: () => setState(() => etapa = _Etapa.configuracao),
                child: const Text('Mudar configuração')),
            OutlinedButton(
                onPressed: _desfazer,
                child: const Text('Desfazer o que foi criado')),
            FilledButton(
                onPressed: _rodar, child: const Text('Tentar de novo')),
          ],
        ],
      ),
    );
  }

  Widget _telaConcluido() {
    final urlSite = estado.aws['urlSite'] as String?;
    return MolduraInstalador(
      etapa: _etapaTexto,
      titulo: 'Tudo pronto!',
      subtitulo: 'O servidor está no ar e o app já está apontando para ele.',
      conteudo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText('API: ${estado.apiUrl}'),
          if (urlSite != null) ...[
            const SizedBox(height: 6),
            SelectableText('Versão web: $urlSite'),
          ],
          const SizedBox(height: 16),
          Text(
            modo == 'aws'
                ? 'Importante: a AWS cobra enquanto os recursos existirem. '
                    'Para apagar tudo, use "Desinstalar Fábrica de Software".'
                : 'Os contêineres sobem sozinhos quando o Docker abre. Para '
                    'apagar tudo, use "Desinstalar Fábrica de Software".',
          ),
        ],
      ),
      botoes: [
        FilledButton(
          onPressed: () => widget.aoConcluir(estado.apiUrl!),
          child: const Text('Abrir o sistema'),
        ),
      ],
    );
  }
}
