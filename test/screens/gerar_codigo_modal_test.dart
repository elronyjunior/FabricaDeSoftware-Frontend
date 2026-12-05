import 'dart:async';

import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/github_publicacao.dart';
import 'package:fabrica_software_app/screens/Documento/Gerar_Codigo_Modal.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/codigo_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/github_api_falsa.dart';

/// Fake da API de geração. Herda o polling REAL de CodigoApi: só o acesso ao
/// backend (contexto, iniciar, status) é falso e roteirizado pelo teste.
class _ApiFalsa extends CodigoApi {
  _ApiFalsa({ContextoCodigo? contexto}) : contexto = contexto ?? _contextoCompleto();

  ContextoCodigo contexto;

  /// Se definido, o contexto só chega quando o teste completar este Completer.
  Completer<ContextoCodigo>? contextoPendente;

  /// Erros a lançar, em ordem, nas próximas chamadas de getContextoCodigo.
  final List<Object> errosDeContexto = [];
  int chamadasContexto = 0;

  /// Respostas de iniciarGeracaoCodigo, em ordem (a última se repete).
  final List<Object> inicios = [const IniciarGeracaoResultado(jobId: 'job-1')];

  /// Se definido, iniciarGeracaoCodigo só responde quando o teste completar.
  Completer<IniciarGeracaoResultado>? inicioPendente;
  final List<Map<String, dynamic>> iniciadas = [];

  /// Respostas de statusGeracaoCodigo (StatusGeracaoCodigo ou erro a lançar),
  /// em ordem; a última se repete.
  final List<Object> statuses = [];
  final List<String> jobsConsultados = [];

  @override
  Future<ContextoCodigo> getContextoCodigo(int projetoId) async {
    chamadasContexto++;
    if (errosDeContexto.isNotEmpty) throw errosDeContexto.removeAt(0);
    final pendente = contextoPendente;
    if (pendente != null) return pendente.future;
    return contexto;
  }

  @override
  Future<IniciarGeracaoResultado> iniciarGeracaoCodigo({
    required int projetoId,
    String? instrucoesExtras,
    List<int>? documentosIds,
    DestinoCodigo? repositorio,
  }) async {
    iniciadas.add({
      'projetoId': projetoId,
      'instrucoesExtras': instrucoesExtras,
      'documentosIds': documentosIds,
      'repositorio': repositorio?.toJson(),
    });
    final pendente = inicioPendente;
    if (pendente != null) return pendente.future;

    final item = inicios.length > 1 ? inicios.removeAt(0) : inicios.first;
    if (item is IniciarGeracaoResultado) return item;
    throw item;
  }

  @override
  Future<StatusGeracaoCodigo> statusGeracaoCodigo(String jobId) async {
    jobsConsultados.add(jobId);
    final item = statuses.length > 1 ? statuses.removeAt(0) : statuses.first;
    if (item is StatusGeracaoCodigo) return item;
    throw item;
  }
}

ContextoCodigo _contextoCompleto({bool comTecnologias = true, int requisitos = 14, String? tipoProjeto}) {
  return ContextoCodigo(
    projeto: ProjetoContexto(id: 7, nome: 'Loja Virtual', tipo: tipoProjeto),
    tecnologias: comTecnologias
        ? const [
            TecnologiaContexto(nome: 'Node.js', categoria: 'Backend'),
            TecnologiaContexto(nome: 'PostgreSQL', categoria: 'Banco de dados'),
          ]
        : const [],
    documentos: [
      DocumentoFonteContexto(
        id: 11,
        tipo: 'Arquitetura',
        titulo: 'Arquitetura v2',
        dataCriacao: DateTime(2026, 10, 1),
        selecionado: true,
      ),
      DocumentoFonteContexto(
        id: 12,
        tipo: 'API',
        titulo: 'Contrato da API v1',
        dataCriacao: DateTime(2026, 10, 2),
        selecionado: false,
      ),
    ],
    requisitosTotal: requisitos,
  );
}

StatusGeracaoCodigo _processing(String stage, {ProgressoGeracao? progress}) {
  return StatusGeracaoCodigo(id: 'job-1', status: 'processing', stage: stage, progress: progress);
}

StatusGeracaoCodigo _done({int total = 24, int problemas = 1, int? documentoId = 42}) {
  return StatusGeracaoCodigo(
    id: 'job-1',
    status: 'done',
    stage: 'salvando_documento',
    result: ResultadoGeracaoCodigo(
      message: 'Código gerado com sucesso',
      documento: DocumentoGerado(
        id: documentoId,
        projetoId: 7,
        tipo: 'Código-Fonte',
        nomeDoArquivo: 'Código-Fonte - Loja Virtual',
        arquivoUrl: 'codigo-fonte://pendente',
      ),
      resumo: ResumoGeracao(arquivosTotal: total, arquivosOk: total - problemas, arquivosComProblema: problemas, camadas: 4),
    ),
  );
}

/// Abre o modal por showDialog (como a tela faz) e devolve um "captador" do
/// resultado do pop.
class _Host {
  Object? resultado = 'ainda-aberto';
  int sucessos = 0;
}

Future<_Host> _abrirModal(
  WidgetTester tester,
  _ApiFalsa api, {
  Size tamanho = const Size(1000, 1100),
  GithubApiFalsa? github,
  List<Uri>? urlsAbertas,
}) async {
  // Padrão: servidor SEM GitHub configurado (o modal se comporta como antes).
  final githubFalso = github ?? GithubApiFalsa(status: const GithubStatus(configurado: false));
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final host = _Host();
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                host.resultado = await showDialog<DocumentoGerado>(
                  context: context,
                  builder: (_) => ModalGerarCodigoIA(
                    projetoId: 7,
                    service: api,
                    github: githubFalso,
                    abrirUrl: (url) async {
                      urlsAbertas?.add(url);
                      return true;
                    },
                    intervaloPollingGithub: const Duration(milliseconds: 100),
                    tempoLimiteConexaoGithub: const Duration(seconds: 5),
                    onSuccess: () => host.sucessos++,
                  ),
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('abrir'));
  await tester.pump(); // monta a rota
  await tester.pump(const Duration(milliseconds: 400)); // termina a animação
  return host;
}

Finder _botao(String texto) => find.ancestor(of: find.text(texto), matching: find.bySubtype<ButtonStyleButton>());

bool _habilitado(WidgetTester tester, String texto) => tester.widget<ButtonStyleButton>(_botao(texto)).enabled;

/// Avança o tempo em passos curtos: assenta microtasks e animações sem
/// depender de pumpAndSettle (o indicador de progresso nunca "assenta").
Future<void> _avancar(WidgetTester tester, [Duration duracao = const Duration(seconds: 2)]) async {
  await tester.pump(duracao);
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _tocarGerar(WidgetTester tester) async {
  await tester.tap(find.text('Gerar código'));
  await tester.pump(); // setState -> fase "gerando" + chamada do serviço
  await tester.pump(); // microtasks: iniciar + 1ª consulta de status
}

LinearProgressIndicator _barra(WidgetTester tester) {
  return tester.widget<LinearProgressIndicator>(find.byKey(const Key('barra-progresso')));
}

StatusGeracaoCodigo _doneComGithub(Map<String, dynamic> github) {
  final base = _done(problemas: 0);
  return StatusGeracaoCodigo(
    id: base.id,
    status: base.status,
    stage: base.stage,
    result: ResultadoGeracaoCodigo(
      message: base.result!.message,
      documento: base.result!.documento,
      resumo: base.result!.resumo,
      github: ResultadoGithubGeracao.tryFromJson(github),
    ),
  );
}

/// Fake que registra o `desde` de cada consulta (o polling incremental).
class _ApiFalsaIncremental extends _ApiFalsa {
  final List<int> desdes = [];

  @override
  Future<StatusGeracaoCodigo> statusGeracaoCodigoDesde(String jobId, int desde) {
    desdes.add(desde);
    return statusGeracaoCodigo(jobId);
  }
}

Map<String, dynamic> _arquivoJson(String caminho, String conteudo, {String status = 'ok', String? erro}) => {
      'caminho': caminho,
      'linguagem': caminho.endsWith('.md') ? 'markdown' : 'javascript',
      'descricao': 'Arquivo $caminho',
      'conteudo': conteudo,
      'status': status,
      if (erro != null) 'erro': erro,
    };

Map<String, dynamic> _parcialJson(int desde, List<Map<String, dynamic>> arquivos) => {
      'formato': 'codigo',
      'titulo': 'Código-Fonte - Loja Virtual',
      'stack': ['Node.js'],
      'camadas': [
        {
          'nome': 'Base',
          'arquivos': ['src/db.js', 'src/app.js'],
        },
        {
          'nome': 'Docs',
          'arquivos': ['README.md'],
        },
      ],
      'arquivos': arquivos,
      'desde': desde,
      'total_arquivos': desde + arquivos.length,
    };

StatusGeracaoCodigo _processingComParcial(int desde, List<Map<String, dynamic>> arquivos) {
  return StatusGeracaoCodigo(
    id: 'job-1',
    status: 'processing',
    stage: 'gerando_codigo',
    progress: ProgressoGeracao(camada: 1, camadasTotal: 2, camadaNome: 'Base', arquivosConcluidos: desde + arquivos.length, arquivosTotal: 3),
    parcial: ParcialGeracao.fromJson(_parcialJson(desde, arquivos)),
  );
}

StatusGeracaoCodigo _doneComParcial(int desde, List<Map<String, dynamic>> arquivos) {
  final base = _done(total: 3, problemas: 0);
  return StatusGeracaoCodigo(
    id: base.id,
    status: base.status,
    stage: base.stage,
    result: base.result,
    parcial: ParcialGeracao.fromJson(_parcialJson(desde, arquivos)),
  );
}

String _caminhoAoVivo(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('caminho-arquivo'))).data!;

Future<void> _carregarFormulario(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// "No GitHub" e, se a conta já estiver conectada, o tipo de repositório.
Future<void> _escolherDestino(WidgetTester tester, String rotulo) async {
  final github = find.byKey(const Key('destino-github'));
  await tester.ensureVisible(github);
  await tester.tap(github);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  final opcao = find.text(rotulo);
  if (opcao.evaluate().isEmpty) return; // sem conta: aparece "Conectar GitHub"
  await tester.ensureVisible(opcao.first);
  await tester.tap(opcao.first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// Abre o select de documentos (lista todos, sem precisar pesquisar).
Future<void> _abrirDocumentos(WidgetTester tester) async {
  final campo = find.descendant(
      of: find.byKey(const Key('selecao-documentos')), matching: find.byType(TextField));
  await tester.ensureVisible(campo);
  await tester.tap(campo);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('destino no GitHub', () {
    testWidgets('sem GitHub configurado: só no sistema, e a geração vai sem repositório', (tester) async {
      final api = _ApiFalsa()..statuses.add(_done());
      await _abrirModal(tester, api);
      await _carregarFormulario(tester);

      expect(find.byKey(const Key('destino-sem-github')), findsOneWidget);
      expect(find.byKey(const Key('opcoes-destino')), findsNothing);

      await _tocarGerar(tester);
      expect(api.iniciadas.single['repositorio'], isNull);
    });

    testWidgets('repositório NOVO: sugere o nome pelo projeto e envia nome + visibilidade', (tester) async {
      final api = _ApiFalsa()..statuses.add(_done());
      await _abrirModal(tester, api, github: GithubApiFalsa());
      await _carregarFormulario(tester);

      expect(find.byKey(const Key('opcoes-destino')), findsOneWidget);
      await _escolherDestino(tester, 'Repositório novo');

      final campo = tester.widget<TextField>(find.byKey(const Key('nome-repositorio')));
      expect(campo.controller!.text, 'loja-virtual'); // de "Loja Virtual"
      expect(find.text('maria /'), findsOneWidget);

      await tester.tap(find.byKey(const Key('repositorio-privado'))); // vira público
      await tester.pump();

      await _tocarGerar(tester);
      expect(api.iniciadas.single['repositorio'], {'tipo': 'novo', 'nome': 'loja-virtual', 'privado': false});
    });

    testWidgets('nome de repositório inválido desabilita o "Gerar código"', (tester) async {
      final api = _ApiFalsa();
      await _abrirModal(tester, api, github: GithubApiFalsa());
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório novo');

      await tester.enterText(find.byKey(const Key('nome-repositorio')), 'nome com espaço');
      await tester.pump();

      expect(find.textContaining('Use apenas letras'), findsOneWidget);
      expect(_habilitado(tester, 'Gerar código'), isFalse);
    });

    testWidgets('repositório EXISTENTE: lista os repositórios e envia o escolhido', (tester) async {
      final api = _ApiFalsa()..statuses.add(_done());
      final github = GithubApiFalsa();
      await _abrirModal(tester, api, github: github);
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório existente');

      expect(github.chamadasListarRepositorios, 1);
      expect(find.textContaining('branch novo'), findsOneWidget);
      expect(_habilitado(tester, 'Gerar código'), isFalse); // nada escolhido ainda

      await tester.tap(find.byKey(const Key('selecao-repositorio')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('maria/site-pessoal').last);
      await tester.pump(const Duration(milliseconds: 400));

      expect(_habilitado(tester, 'Gerar código'), isTrue);
      await _tocarGerar(tester);
      expect(api.iniciadas.single['repositorio'], {'tipo': 'existente', 'nome_completo': 'maria/site-pessoal'});
    });

    testWidgets('sem conta conectada: "Conectar GitHub" abre a autorização e libera o formulário ao conectar',
        (tester) async {
      final api = _ApiFalsa();
      final github = GithubApiFalsa(status: const GithubStatus(configurado: true, conectado: false))
        ..statuses.add(const GithubStatus(configurado: true, conectado: true, login: 'maria'));
      final urls = <Uri>[];
      await _abrirModal(tester, api, github: github, urlsAbertas: urls);
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório novo');

      expect(find.byKey(const Key('aviso-conectar-github')), findsOneWidget);
      expect(_habilitado(tester, 'Gerar código'), isFalse);

      await tester.ensureVisible(find.text('Conectar GitHub'));
      await tester.tap(find.text('Conectar GitHub'));
      await tester.pump();
      await tester.pump();
      expect(urls.single.host, 'github.com');
      expect(find.text('Aguardando a autorização…'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 150)); // 1º ciclo do polling
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('nome-repositorio')), findsOneWidget);
      expect(_habilitado(tester, 'Gerar código'), isTrue);
    });

    testWidgets('ao final mostra onde o código foi publicado e abre o GitHub', (tester) async {
      final api = _ApiFalsa()
        ..statuses.add(_doneComGithub({
          'ok': true,
          'publicados': 24,
          'repositorio': {
            'url': 'https://github.com/maria/loja-virtual',
            'owner': 'maria',
            'nome': 'loja-virtual',
            'branch': 'main',
            'commit_sha': 'abc1234567',
          },
        }));
      final urls = <Uri>[];
      await _abrirModal(tester, api, github: GithubApiFalsa(), urlsAbertas: urls);
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório novo');
      await _tocarGerar(tester);
      await _avancar(tester);

      expect(find.textContaining('Publicado no GitHub em maria/loja-virtual'), findsOneWidget);
      await tester.tap(find.text('Abrir no GitHub'));
      await tester.pump();
      expect(urls.single.toString(), 'https://github.com/maria/loja-virtual');
    });

    testWidgets('falha ao publicar: avisa que o código ficou salvo e oferece o repositório parcial', (tester) async {
      final api = _ApiFalsa()
        ..statuses.add(_doneComGithub({
          'ok': false,
          'message': 'O código foi salvo no sistema, mas não foi enviado ao GitHub. Use "Publicar no GitHub" para tentar de novo.',
          'repositorio_url': 'https://github.com/maria/loja-virtual',
        }));
      await _abrirModal(tester, api, github: GithubApiFalsa());
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório novo');
      await _tocarGerar(tester);
      await _avancar(tester);

      expect(find.textContaining('mas não foi enviado ao GitHub'), findsOneWidget);
      expect(find.text('Abrir repositório'), findsOneWidget);
    });
  });

  group('carregamento do contexto', () {
    testWidgets('mostra o carregamento e depois o formulário', (tester) async {
      final api = _ApiFalsa()..contextoPendente = Completer<ContextoCodigo>();
      await _abrirModal(tester, api);

      expect(find.text('Carregando dados do projeto…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(_habilitado(tester, 'Gerar código'), isFalse); // ainda não dá para gerar

      api.contextoPendente!.complete(_contextoCompleto());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Carregando dados do projeto…'), findsNothing);
      expect(find.text('Stack do projeto'), findsOneWidget);
      expect(_habilitado(tester, 'Gerar código'), isTrue);
    });

    testWidgets('mostra stack, requisitos, documentos fonte e o aviso fixo da IA', (tester) async {
      final api = _ApiFalsa();
      await _abrirModal(tester, api);

      expect(find.text('Gerar Código com IA'), findsOneWidget); // título
      expect(find.text('Node.js'), findsOneWidget);
      expect(find.text('PostgreSQL'), findsOneWidget);
      expect(find.byKey(const Key('aviso-sem-stack')), findsNothing);
      expect(find.text('14 requisitos cadastrados serão enviados à IA.'), findsOneWidget);

      // Documentos fonte: select com pesquisa; o padrão já vem marcado.
      expect(find.text('1 de 2 selecionados'), findsOneWidget);
      await _abrirDocumentos(tester);
      expect(find.text('Arquitetura v2'), findsOneWidget);
      expect(find.text('Contrato da API v1'), findsOneWidget);
      expect(find.text('ARQUITETURA  ·  1'), findsOneWidget); // grupo do tipo
      expect(find.text('API  ·  1'), findsOneWidget);

      // Os escolhidos aparecem no painel ao lado.
      await tester.tap(find.byKey(const Key('ver-documentos')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('painel-documentos')), findsOneWidget);
      expect(find.text('1 documento vai para a IA'), findsOneWidget);

      expect(find.text('Instruções extras (opcional)'), findsOneWidget);
      expect(
        find.text('Código gerado por IA: revise antes de usar. Pode levar de 5 a 15 minutos.'),
        findsOneWidget,
      );
      expect(find.text('Gerar código'), findsOneWidget);
    });

    testWidgets('sem tecnologias: aviso amarelo, mas permite seguir', (tester) async {
      final api = _ApiFalsa(contexto: _contextoCompleto(comTecnologias: false));
      await _abrirModal(tester, api);

      expect(find.byKey(const Key('aviso-sem-stack')), findsOneWidget);
      expect(
        find.textContaining('Nenhuma tecnologia cadastrada: a IA vai escolher a stack, mas o resultado costuma ser melhor com a stack definida'),
        findsOneWidget,
      );
      expect(_habilitado(tester, 'Gerar código'), isTrue);
    });

    testWidgets('contagem de requisitos: singular e nenhum', (tester) async {
      var api = _ApiFalsa(contexto: _contextoCompleto(requisitos: 1));
      await _abrirModal(tester, api);
      expect(find.text('1 requisito cadastrado será enviado à IA.'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      api = _ApiFalsa(contexto: _contextoCompleto(requisitos: 0));
      await _abrirModal(tester, api);
      expect(find.textContaining('Nenhum requisito cadastrado'), findsOneWidget);
    });

    testWidgets('sem documentos candidatos mostra a explicação', (tester) async {
      final api = _ApiFalsa(contexto: const ContextoCodigo(requisitosTotal: 3));
      await _abrirModal(tester, api);

      expect(find.textContaining('Nenhum documento do projeto disponível como fonte'), findsOneWidget);
      expect(_habilitado(tester, 'Gerar código'), isTrue);
    });

    testWidgets('erro: mostra a mensagem e "Tentar de novo" recarrega', (tester) async {
      final api = _ApiFalsa()..errosDeContexto.add(ApiException('Projeto não encontrado.', 404));
      await _abrirModal(tester, api);

      expect(find.text('Projeto não encontrado.'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
      expect(find.text('Stack do projeto'), findsNothing);
      expect(_habilitado(tester, 'Gerar código'), isFalse);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(api.chamadasContexto, 2);
      expect(find.text('Projeto não encontrado.'), findsNothing);
      expect(find.text('Stack do projeto'), findsOneWidget);
      expect(_habilitado(tester, 'Gerar código'), isTrue);
    });

    testWidgets('erro genérico de rede não vaza "Exception: ..." para o usuário', (tester) async {
      final api = _ApiFalsa()..errosDeContexto.add(StateError('detalhe técnico interno'));
      await _abrirModal(tester, api);

      expect(find.textContaining('detalhe técnico interno'), findsNothing);
      expect(find.text('Não foi possível carregar os dados do projeto.'), findsOneWidget);
    });
  });

  group('seleção e envio dos dados', () {
    testWidgets('documentos marcados e instruções extras chegam ao serviço', (tester) async {
      final api = _ApiFalsa()..statuses.add(_processing('montando_contexto'));
      await _abrirModal(tester, api);

      await _abrirDocumentos(tester);
      await tester.tap(find.byKey(const Key('fonte-12'))); // marca a API
      await tester.pump();
      await tester.tap(find.byKey(const Key('fonte-11'))); // desmarca a Arquitetura
      await tester.pump();
      expect(find.text('1 de 2 selecionados'), findsOneWidget);

      // Pesquisa pelo tipo.
      await tester.enterText(
          find.descendant(of: find.byKey(const Key('selecao-documentos')), matching: find.byType(TextField)),
          'api');
      await tester.pump();
      expect(find.text('Contrato da API v1'), findsOneWidget);
      expect(find.text('Arquitetura v2'), findsNothing);

      await tester.enterText(find.byKey(const Key('instrucoes-extras')), 'Use TypeScript e testes com Jest');
      await _tocarGerar(tester);

      expect(api.iniciadas, hasLength(1));
      expect(api.iniciadas.single['projetoId'], 7);
      expect(api.iniciadas.single['documentosIds'], [12]);
      expect(api.iniciadas.single['instrucoesExtras'], 'Use TypeScript e testes com Jest');
    });

    testWidgets('o padrão (selecionado) vai como documentosIds', (tester) async {
      final api = _ApiFalsa()..statuses.add(_processing('montando_contexto'));
      await _abrirModal(tester, api);

      await _tocarGerar(tester);

      expect(api.iniciadas.single['documentosIds'], [11]);
    });

    testWidgets('instruções extras são limitadas a 2000 caracteres', (tester) async {
      final api = _ApiFalsa();
      await _abrirModal(tester, api);

      await tester.enterText(find.byKey(const Key('instrucoes-extras')), 'a' * 2500);
      await tester.pump();

      final campo = tester.widget<TextField>(find.byKey(const Key('instrucoes-extras')));
      expect(campo.controller!.text.length, 2000);
      expect(find.text('2000/2000'), findsOneWidget);
    });
  });

  group('progresso da geração', () {
    testWidgets('barra indeterminada antes do plano e DETERMINADA depois, com rótulos em pt-BR', (tester) async {
      final api = _ApiFalsa()
        ..statuses.addAll([
          _processing('montando_contexto'),
          _processing('planejando_arquitetura'),
          _processing(
            'gerando_codigo',
            progress: const ProgressoGeracao(camada: 2, camadasTotal: 4, camadaNome: 'Serviços', arquivosConcluidos: 12, arquivosTotal: 24),
          ),
          _processing(
            'verificando_consistencia',
            progress: const ProgressoGeracao(camada: 4, camadasTotal: 4, camadaNome: 'Rotas', arquivosConcluidos: 24, arquivosTotal: 24),
          ),
          _processing(
            'salvando_documento',
            progress: const ProgressoGeracao(camada: 4, camadasTotal: 4, camadaNome: 'Rotas', arquivosConcluidos: 24, arquivosTotal: 24),
          ),
          _done(),
        ]);
      await _abrirModal(tester, api);
      await _tocarGerar(tester);

      // Botão em andamento e aviso de que dá para fechar.
      expect(find.text('Gerando...'), findsOneWidget);
      expect(_habilitado(tester, 'Gerando...'), isFalse);
      expect(find.textContaining('Você pode fechar esta janela'), findsOneWidget);

      // 1) montando_contexto: indeterminada
      expect(find.text('Lendo requisitos e documentos do projeto…'), findsOneWidget);
      expect(_barra(tester).value, isNull);
      expect(find.textContaining('%'), findsNothing);

      // 2) planejando_arquitetura: ainda indeterminada
      await _avancar(tester);
      expect(find.text('Planejando a arquitetura e os arquivos…'), findsOneWidget);
      expect(_barra(tester).value, isNull);

      // 3) gerando_codigo: determinada = arquivosConcluidos / arquivosTotal
      await _avancar(tester);
      expect(find.text('Gerando código — camada 2/4 (Serviços) · 12/24 arquivos'), findsOneWidget);
      expect(_barra(tester).value, closeTo(0.5, 0.001));
      expect(find.text('50%'), findsOneWidget);

      // 4) verificando_consistencia (só aparece quando há imports a consertar):
      //    o progresso continua com os valores finais, então a barra segue cheia.
      await _avancar(tester);
      expect(find.text('Verificando a consistência entre os arquivos…'), findsOneWidget);
      expect(_barra(tester).value, closeTo(1.0, 0.001));
      expect(find.text('100%'), findsOneWidget);

      // 5) salvando_documento
      await _avancar(tester);
      expect(find.text('Salvando o código gerado…'), findsOneWidget);
      expect(_barra(tester).value, closeTo(1.0, 0.001));
      expect(find.text('100%'), findsOneWidget);

      expect(api.jobsConsultados.toSet(), {'job-1'}); // sempre o mesmo job
    });

    testWidgets('sucesso: resumo "24 arquivos gerados, 1 com problema" e botões Abrir código / Fechar', (tester) async {
      final api = _ApiFalsa()..statuses.addAll([_processing('montando_contexto'), _done()]);
      final host = await _abrirModal(tester, api);
      await _tocarGerar(tester);
      await _avancar(tester);

      expect(find.text('Código gerado!'), findsOneWidget);
      expect(find.byKey(const Key('resumo-geracao')), findsOneWidget);
      expect(find.text('24 arquivos gerados, 1 com problema'), findsOneWidget);
      expect(find.textContaining('Alguns arquivos foram gerados com problema'), findsOneWidget);
      expect(find.text('Abrir código'), findsOneWidget);
      expect(find.text('Fechar'), findsOneWidget);
      expect(host.sucessos, 1); // a lista de trás foi avisada para recarregar
      expect(find.byKey(const Key('barra-progresso')), findsNothing);
    });

    testWidgets('sucesso sem problemas não mostra o aviso de arquivos com problema', (tester) async {
      final api = _ApiFalsa()..statuses.add(_done(total: 10, problemas: 0));
      await _abrirModal(tester, api);
      await _tocarGerar(tester);
      await _avancar(tester);

      expect(find.text('10 arquivos gerados'), findsOneWidget);
      expect(find.textContaining('Alguns arquivos foram gerados com problema'), findsNothing);
    });

    testWidgets('"Abrir código" fecha o modal devolvendo o documento criado', (tester) async {
      final api = _ApiFalsa()..statuses.add(_done());
      final host = await _abrirModal(tester, api);
      await _tocarGerar(tester);
      await _avancar(tester);

      await tester.tap(find.text('Abrir código'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ModalGerarCodigoIA), findsNothing);
      final documento = host.resultado as DocumentoGerado;
      expect(documento.id, 42);
      expect(documento.nomeDoArquivo, 'Código-Fonte - Loja Virtual');
    });

    testWidgets('"Fechar" fecha o modal sem pedir para abrir o código', (tester) async {
      final api = _ApiFalsa()..statuses.add(_done());
      final host = await _abrirModal(tester, api);
      await _tocarGerar(tester);
      await _avancar(tester);

      await tester.tap(find.text('Fechar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ModalGerarCodigoIA), findsNothing);
      expect(host.resultado, isNull);
      expect(host.sucessos, 1);
    });

    testWidgets('se o resultado não trouxe o id do documento, "Abrir código" fica desabilitado', (tester) async {
      final api = _ApiFalsa()..statuses.add(_done(documentoId: null));
      await _abrirModal(tester, api);
      await _tocarGerar(tester);
      await _avancar(tester);

      expect(_habilitado(tester, 'Abrir código'), isFalse);
      expect(_habilitado(tester, 'Fechar'), isTrue);
    });
  });

  group('reanexo ao job ativo (409)', () {
    testWidgets('reanexa, avisa e acompanha o job existente sem mostrar erro', (tester) async {
      final api = _ApiFalsa()
        ..inicios.setAll(0, [const IniciarGeracaoResultado(jobId: 'job-ativo', reanexado: true)])
        ..statuses.addAll([
          _processing('gerando_codigo', progress: const ProgressoGeracao(camada: 1, camadasTotal: 3, camadaNome: 'Modelos', arquivosConcluidos: 5, arquivosTotal: 10)),
          _done(),
        ]);
      final host = await _abrirModal(tester, api);
      await _tocarGerar(tester);

      expect(find.byKey(const Key('aviso-reanexado')), findsOneWidget);
      expect(find.textContaining('Já havia uma geração em andamento'), findsOneWidget);
      expect(find.byKey(const Key('erro-geracao')), findsNothing);
      expect(find.text('Gerando código — camada 1/3 (Modelos) · 5/10 arquivos'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400)); // termina a animação da barra (0 -> 50%)
      expect(_barra(tester).value, closeTo(0.5, 0.001));

      await _avancar(tester);

      // O polling usou o jobId do 409 e terminou em sucesso.
      expect(api.jobsConsultados.toSet(), {'job-ativo'});
      expect(find.text('Código gerado!'), findsOneWidget);
      expect(find.byKey(const Key('erro-geracao')), findsNothing);
      expect(host.sucessos, 1);
    });

    testWidgets('sem reanexo o aviso não aparece', (tester) async {
      final api = _ApiFalsa()..statuses.add(_processing('montando_contexto'));
      await _abrirModal(tester, api);
      await _tocarGerar(tester);

      expect(find.byKey(const Key('aviso-reanexado')), findsNothing);
    });
  });

  group('erros durante a geração', () {
    testWidgets('job com erro: mostra a mensagem e "Tentar de novo" inicia outra geração', (tester) async {
      final api = _ApiFalsa()
        ..statuses.addAll([
          const StatusGeracaoCodigo(id: 'job-1', status: 'error', stage: 'gerando_codigo', error: 'A IA devolveu um plano inválido'),
          _done(),
        ]);
      final host = await _abrirModal(tester, api);
      await _tocarGerar(tester);

      expect(find.byKey(const Key('erro-geracao')), findsOneWidget);
      expect(find.text('A IA devolveu um plano inválido'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
      expect(find.text('Gerando...'), findsNothing); // saiu do estado "gerando"
      expect(host.sucessos, 0);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pump();
      await tester.pump();

      expect(api.iniciadas, hasLength(2));
      expect(find.text('Código gerado!'), findsOneWidget);
      expect(find.byKey(const Key('erro-geracao')), findsNothing);
      expect(host.sucessos, 1);
    });

    testWidgets('job que termina em erro com texto do backend (limite da API da Claude): mostra o texto COMO ESTÁ, no topo', (tester) async {
      const mensagem =
          'O limite de uso da API da Claude foi atingido (limite de tokens por minuto). Aguarde alguns minutos e tente novamente.';
      final api = _ApiFalsa()
        ..statuses.addAll([
          _processing('gerando_codigo', progress: const ProgressoGeracao(camada: 1, camadasTotal: 3, camadaNome: 'Modelos', arquivosConcluidos: 2, arquivosTotal: 10)),
          const StatusGeracaoCodigo(id: 'job-1', status: 'error', stage: 'gerando_codigo', error: mensagem),
        ]);
      final host = await _abrirModal(tester, api);
      await _tocarGerar(tester);
      await _avancar(tester);

      // Texto exatamente como veio do backend (sem prefixo "Exception:" nem "Erro:").
      expect(find.text(mensagem), findsOneWidget);
      expect(find.byKey(const Key('erro-geracao')), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
      expect(find.byKey(const Key('barra-progresso')), findsNothing); // saiu do estado "gerando"
      expect(find.text('Tentar de novo'), findsOneWidget);
      expect(host.sucessos, 0);

      // O erro aparece ANTES do formulário (o corpo rola; no fim ele ficaria escondido).
      final topoDoErro = tester.getTopLeft(find.byKey(const Key('erro-geracao'))).dy;
      final topoDoFormulario = tester.getTopLeft(find.text('Stack do projeto')).dy;
      expect(topoDoErro, lessThan(topoDoFormulario));
    });

    testWidgets('job que sumiu (404 no meio) mostra "geração expirada/perdida"', (tester) async {
      final api = _ApiFalsa()
        ..statuses.addAll([
          _processing('gerando_codigo'),
          GeracaoExpiradaException(),
        ]);
      await _abrirModal(tester, api);
      await _tocarGerar(tester);
      await _avancar(tester);

      expect(find.byKey(const Key('erro-geracao')), findsOneWidget);
      expect(find.textContaining('A geração expirou ou foi perdida'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('erro ao iniciar (ex.: 400 de validação) mostra a mensagem do backend', (tester) async {
      final api = _ApiFalsa()..inicios.insert(0, ApiException('instrucoesExtras deve ter no máximo 2000 caracteres', 400));
      await _abrirModal(tester, api);
      await _tocarGerar(tester);

      expect(find.text('instrucoesExtras deve ter no máximo 2000 caracteres'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('falha de rede no polling não vaza texto técnico', (tester) async {
      final api = _ApiFalsa()..statuses.add(StateError('detalhe técnico'));
      // Erro não-ApiException vale como transitório; com limite baixo desiste rápido.
      await _abrirModal(tester, api);
      await _tocarGerar(tester);
      for (var i = 0; i < 6; i++) {
        await _avancar(tester);
      }

      expect(find.textContaining('detalhe técnico'), findsNothing);
      expect(find.byKey(const Key('erro-geracao')), findsOneWidget);
    });
  });

  group('fechar o modal durante a geração', () {
    testWidgets('cancela o polling (sem timers pendentes) e o job segue no servidor', (tester) async {
      final api = _ApiFalsa()..statuses.add(_processing('gerando_codigo'));
      final host = await _abrirModal(tester, api);
      await _tocarGerar(tester);

      final consultasAntes = api.jobsConsultados.length;
      expect(consultasAntes, greaterThanOrEqualTo(1));

      // O botão "Fechar janela" continua habilitado durante a geração.
      expect(_habilitado(tester, 'Fechar janela'), isTrue);
      await tester.tap(find.text('Fechar janela'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ModalGerarCodigoIA), findsNothing);
      expect(host.resultado, isNull);

      // Passado bastante tempo, nenhuma nova consulta e nenhuma exceção.
      await tester.pump(const Duration(seconds: 30));
      expect(api.jobsConsultados.length, consultasAntes);
      expect(tester.takeException(), isNull);
      expect(host.sucessos, 0);
    });

    testWidgets('resposta que chega depois do dispose não causa setState nem erro', (tester) async {
      final pendente = Completer<IniciarGeracaoResultado>();
      final api = _ApiFalsa()
        ..inicioPendente = pendente
        ..statuses.add(_processing('gerando_codigo'));
      final host = await _abrirModal(tester, api);
      await _tocarGerar(tester); // POST ainda em voo

      await tester.tap(find.text('Fechar janela'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ModalGerarCodigoIA), findsNothing);

      // O POST responde depois que o modal já foi destruído.
      pendente.complete(const IniciarGeracaoResultado(jobId: 'job-1'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));

      expect(api.jobsConsultados, isEmpty); // nem chegou a consultar o status
      expect(tester.takeException(), isNull);
      expect(host.sucessos, 0);
    });

    testWidgets('fechar pelo X do cabeçalho também cancela', (tester) async {
      final api = _ApiFalsa()..statuses.add(_processing('planejando_arquitetura'));
      await _abrirModal(tester, api);
      await _tocarGerar(tester);
      final consultasAntes = api.jobsConsultados.length;

      await tester.tap(find.byTooltip('Fechar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 20));

      expect(find.byType(ModalGerarCodigoIA), findsNothing);
      expect(api.jobsConsultados.length, consultasAntes);
      expect(tester.takeException(), isNull);
    });

    testWidgets('contexto que responde depois do dispose é ignorado', (tester) async {
      final api = _ApiFalsa()..contextoPendente = Completer<ContextoCodigo>();
      await _abrirModal(tester, api);

      await tester.tap(find.byTooltip('Fechar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      api.contextoPendente!.complete(_contextoCompleto());
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('responsividade', () {
    testWidgets('em tela estreita (390 px) não estoura o layout em nenhuma fase', (tester) async {
      final api = _ApiFalsa()
        ..contexto = ContextoCodigo(
          tecnologias: const [
            TecnologiaContexto(nome: 'Node.js'),
            TecnologiaContexto(nome: 'PostgreSQL'),
            TecnologiaContexto(nome: 'React'),
            TecnologiaContexto(nome: 'Docker'),
          ],
          documentos: [
            DocumentoFonteContexto(
              id: 1,
              tipo: 'Casos de Uso',
              titulo: 'Documento de casos de uso com um título bem comprido para forçar quebra de linha no modal',
              selecionado: true,
            ),
          ],
          requisitosTotal: 120,
        )
        ..statuses.addAll([
          _processing('gerando_codigo', progress: const ProgressoGeracao(camada: 3, camadasTotal: 7, camadaNome: 'Controladores e middlewares', arquivosConcluidos: 30, arquivosTotal: 80)),
          _done(total: 80, problemas: 5),
        ]);
      await _abrirModal(tester, api, tamanho: const Size(390, 800));
      expect(tester.takeException(), isNull);

      await _tocarGerar(tester);
      expect(find.textContaining('Gerando código — camada 3/7'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _avancar(tester);
      expect(find.text('80 arquivos gerados, 5 com problema'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('código em tempo real', () {
    testWidgets('mostra o plano e cada arquivo assim que fica pronto, pedindo só os novos', (tester) async {
      final api = _ApiFalsaIncremental()
        ..statuses.addAll([
          _processingComParcial(0, [_arquivoJson('src/db.js', 'const db = 1;')]),
          _processingComParcial(1, [_arquivoJson('src/app.js', 'const app = 2;')]),
          _doneComParcial(2, [_arquivoJson('README.md', '# Loja')]),
        ]);
      await _abrirModal(tester, api);
      await _carregarFormulario(tester);
      await _tocarGerar(tester);
      await tester.pump();

      // O formulário dá lugar ao código: lista do plano + o arquivo pronto.
      expect(find.byKey(const Key('ao-vivo')), findsOneWidget);
      expect(find.text('Stack do projeto'), findsNothing);
      expect(find.text('Ao vivo · 1 de 3 arquivos prontos'), findsOneWidget);
      expect(find.byKey(const Key('ao-vivo-README.md')), findsOneWidget); // ainda falta
      expect(_caminhoAoVivo(tester), 'src/db.js');
      expect(find.textContaining('const db = 1;'), findsOneWidget);

      // Chega o próximo: a tela acompanha o mais recente.
      await _avancar(tester);
      expect(find.text('Ao vivo · 2 de 3 arquivos prontos'), findsOneWidget);
      expect(_caminhoAoVivo(tester), 'src/app.js');

      // Escolher um arquivo para de seguir; "Seguir o mais recente" volta.
      await tester.tap(find.byKey(const Key('ao-vivo-src/db.js')));
      await tester.pump();
      expect(_caminhoAoVivo(tester), 'src/db.js');
      await tester.tap(find.byKey(const Key('ao-vivo-seguir')));
      await tester.pump();
      expect(_caminhoAoVivo(tester), 'src/app.js');
      expect(find.byKey(const Key('ao-vivo-seguir')), findsNothing);

      // Arquivo que ainda não saiu não abre.
      await tester.tap(find.byKey(const Key('ao-vivo-README.md')));
      await tester.pump();
      expect(_caminhoAoVivo(tester), 'src/app.js');

      await _avancar(tester);
      expect(find.text('Código gerado!'), findsOneWidget);
      expect(find.byKey(const Key('ao-vivo')), findsNothing);
      // Cada consulta pediu só o que faltava.
      expect(api.desdes, [0, 1, 2]);
    });

    testWidgets('arquivo com falha aparece marcado na lista e com a faixa de erro', (tester) async {
      final api = _ApiFalsaIncremental()
        ..statuses.addAll([
          _processingComParcial(0, [_arquivoJson('src/db.js', '', status: 'falhou', erro: 'A IA não respondeu')]),
          _done(),
        ]);
      await _abrirModal(tester, api);
      await _carregarFormulario(tester);
      await _tocarGerar(tester);
      await tester.pump();

      expect(find.byKey(const Key('aviso-falhou')), findsOneWidget);
      expect(find.textContaining('A IA não respondeu'), findsOneWidget);
    });

    testWidgets('antes do plano (ou com backend antigo) continua o formulário travado', (tester) async {
      final api = _ApiFalsa()..statuses.addAll([_processing('planejando_arquitetura'), _done()]);
      await _abrirModal(tester, api);
      await _carregarFormulario(tester);
      await _tocarGerar(tester);
      await tester.pump();

      expect(find.byKey(const Key('ao-vivo')), findsNothing);
      expect(find.text('Stack do projeto'), findsOneWidget);
    });

    testWidgets('em tela estreita a lista fica acima do código, sem estourar', (tester) async {
      final api = _ApiFalsa()
        ..statuses.addAll([
          _processingComParcial(0, [_arquivoJson('src/db.js', 'const umaLinhaBemComprida = "${'x' * 300}";')]),
          _done(),
        ]);
      await _abrirModal(tester, api, tamanho: const Size(390, 800));
      await _carregarFormulario(tester);
      await _tocarGerar(tester);
      await tester.pump();

      expect(find.byKey(const Key('ao-vivo')), findsOneWidget);
      final lista = tester.getRect(find.byKey(const Key('ao-vivo-lista')));
      final codigo = tester.getRect(find.byKey(const Key('caminho-arquivo')));
      expect(lista.bottom, lessThanOrEqualTo(codigo.top));
      expect(tester.takeException(), isNull);
    });
  });

  group('workflow do GitHub Actions no resultado', () {
    Future<void> gerarComGithub(WidgetTester tester, Map<String, dynamic> ci) async {
      final api = _ApiFalsa()
        ..statuses.add(_doneComGithub({
          'ok': true,
          'publicados': 24,
          'repositorio': {
            'url': 'https://github.com/maria/loja-virtual',
            'owner': 'maria',
            'nome': 'loja-virtual',
            'branch': 'main',
            'commit_sha': 'abc1234567',
          },
          'ci': ci,
        }));
      await _abrirModal(tester, api, github: GithubApiFalsa());
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório novo');
      await _tocarGerar(tester);
      await _avancar(tester);
    }

    testWidgets('CI incluído: avisa que o workflow foi junto', (tester) async {
      await gerarComGithub(tester, {'incluido': true, 'caminho': '.github/workflows/fabrica-ci.yml'});

      expect(find.byKey(const Key('resultado-ci')), findsOneWidget);
      expect(find.textContaining('Workflow do GitHub Actions incluído (.github/workflows/fabrica-ci.yml)'), findsOneWidget);
    });

    testWidgets('CI de fora: mostra o motivo (ex.: reconectar o GitHub)', (tester) async {
      await gerarComGithub(tester, {
        'incluido': false,
        'motivo': 'A conexão com o GitHub não tem permissão para workflows do Actions. Desconecte e conecte o GitHub de novo.',
      });

      expect(find.textContaining('Sem workflow do GitHub Actions'), findsOneWidget);
      expect(find.textContaining('conecte o GitHub de novo'), findsOneWidget);
    });
  });

  group('GitHub Pages (projetos com tela)', () {
    // O Pages já vem ligado: só toca se alguém tiver desligado.
    Future<void> ligarPages(WidgetTester tester) async {
      await tester.ensureVisible(find.byKey(const Key('publicar-pages')));
      if (tester.widget<Switch>(find.byKey(const Key('publicar-pages'))).value) return;
      await tester.tap(find.byKey(const Key('publicar-pages')));
      await tester.pump();
    }

    testWidgets('projeto do tipo API: repositório novo sem a opção do Pages', (tester) async {
      final api = _ApiFalsa(contexto: _contextoCompleto(tipoProjeto: 'API'))..statuses.add(_done());
      await _abrirModal(tester, api, github: GithubApiFalsa());
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório novo');

      expect(find.byKey(const Key('publicar-pages')), findsNothing);
      await _tocarGerar(tester);
      expect(api.iniciadas.single['repositorio'], {'tipo': 'novo', 'nome': 'loja-virtual', 'privado': true});
    });

    testWidgets('projeto Mobile (ex.: Flutter): oferece a prévia compilada pelo Actions', (tester) async {
      final api = _ApiFalsa(contexto: _contextoCompleto(tipoProjeto: 'Mobile'))..statuses.add(_done());
      await _abrirModal(tester, api, github: GithubApiFalsa());
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório novo');

      expect(find.byKey(const Key('publicar-pages')), findsOneWidget);
      expect(find.textContaining('Flutter são compilados pelo GitHub Actions'), findsOneWidget);
      await ligarPages(tester);
      await _tocarGerar(tester);
      expect(api.iniciadas.single['repositorio'], containsPair('pages', true));
    });

    testWidgets('projeto Web: avisa com repositório privado e envia pages', (tester) async {
      final api = _ApiFalsa(contexto: _contextoCompleto(tipoProjeto: 'Web'))..statuses.add(_done());
      await _abrirModal(tester, api, github: GithubApiFalsa());
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório novo');

      expect(find.byKey(const Key('publicar-pages')), findsOneWidget);
      // Ligado por padrão: com o repositório privado (padrão), já avisa.
      expect(tester.widget<Switch>(find.byKey(const Key('publicar-pages'))).value, isTrue);
      expect(find.byKey(const Key('aviso-pages-privado')), findsOneWidget);
      expect(find.textContaining('o Pages só funciona em repositório'), findsOneWidget);

      await tester.tap(find.byKey(const Key('repositorio-privado'))); // vira público
      await tester.pump();
      expect(find.byKey(const Key('aviso-pages-privado')), findsNothing);

      await _tocarGerar(tester);
      expect(
        api.iniciadas.single['repositorio'],
        {'tipo': 'novo', 'nome': 'loja-virtual', 'privado': false, 'pages': true},
      );
    });

    testWidgets('projeto Web: repositório existente não oferece o Pages', (tester) async {
      final api = _ApiFalsa(contexto: _contextoCompleto(tipoProjeto: 'web'));
      await _abrirModal(tester, api, github: GithubApiFalsa());
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório existente');

      expect(find.byKey(const Key('publicar-pages')), findsNothing);
    });

    Future<void> gerarComPages(WidgetTester tester, Map<String, dynamic> pages, {List<Uri>? urls}) async {
      final api = _ApiFalsa(contexto: _contextoCompleto(tipoProjeto: 'Web'))
        ..statuses.add(_doneComGithub({
          'ok': true,
          'publicados': 3,
          'repositorio': {
            'url': 'https://github.com/maria/loja-virtual',
            'owner': 'maria',
            'nome': 'loja-virtual',
            'branch': 'main',
            'commit_sha': 'abc1234567',
          },
          'pages': pages,
        }));
      await _abrirModal(tester, api, github: GithubApiFalsa(), urlsAbertas: urls);
      await _carregarFormulario(tester);
      await _escolherDestino(tester, 'Repositório novo');
      await ligarPages(tester);
      await _tocarGerar(tester);
      await _avancar(tester);
    }

    testWidgets('site ligado: mostra e "Abrir site" abre o endereço do Pages', (tester) async {
      final urls = <Uri>[];
      await gerarComPages(tester, {'ativado': true, 'url': 'https://maria.github.io/loja-virtual/'}, urls: urls);

      expect(find.byKey(const Key('resultado-pages')), findsOneWidget);
      expect(find.textContaining('Site publicado no GitHub Pages'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('abrir-site')));
      await tester.tap(find.byKey(const Key('abrir-site')));
      await tester.pump();
      expect(urls, [Uri.parse('https://maria.github.io/loja-virtual/')]);
    });

    testWidgets('site não ligado: mostra o motivo, sem "Abrir site"', (tester) async {
      await gerarComPages(tester, {'ativado': false, 'motivo': 'Repositório privado no plano gratuito.'});

      expect(find.text('O GitHub Pages não foi ligado: Repositório privado no plano gratuito.'), findsOneWidget);
      expect(find.byKey(const Key('abrir-site')), findsNothing);
    });
  });
}
