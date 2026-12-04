// Aba "Artefatos" e o estúdio de código do Visualizar projeto. O botão ao
// lado de "Editar projeto" gera o código (sem código) ou entra no estúdio,
// que abre o código na tela toda (versão mais recente, troca de versão, gerar
// nova versão, excluir, publicar). "Artefatos" fica só com os outros
// documentos.
import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/models/projeto.dart';
import 'package:fabrica_software_app/providers/auth_provider.dart';
import 'package:fabrica_software_app/providers/projetos_provider.dart';
import 'package:fabrica_software_app/screens/Documento/Gerar_Codigo_Modal.dart';
import 'package:fabrica_software_app/screens/Documento/Visualizar_Documento_Screen.dart';
import 'package:fabrica_software_app/screens/Documento/components/Codigo_Fonte_Viewer.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/estudio_codigo_screen.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/visualizador_Projetos_Screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../helpers/http_falso.dart';

const _canalUrlLauncher = MethodChannel('plugins.flutter.io/url_launcher');

final _codigoRecente = <String, dynamic>{
  // Código-Fonte ainda não publicado: arquivo_url é só um marcador, NÃO uma URL.
  'id': '1', // bigint do Postgres chega como String
  'projeto_id': 7,
  'tipo': 'Código-Fonte',
  'nome_do_arquivo': 'Código-Fonte - Loja',
  'descricao': 'Código gerado por IA',
  'arquivo_url': 'codigo-fonte://pendente',
  'data_criacao': '2026-11-02T14:30:00.000Z',
  'tem_conteudo_editavel': true,
};

final _codigoAntigo = <String, dynamic>{
  // Versão anterior, já publicada: arquivo_url é a URL do repositório.
  'id': 2,
  'projeto_id': 7,
  'tipo': 'Código-Fonte',
  'nome_do_arquivo': 'Código-Fonte - Publicado',
  'descricao': 'Código gerado por IA',
  'arquivo_url': 'https://github.com/maria/loja-virtual',
  'data_criacao': '2026-11-01T10:00:00.000Z',
  'tem_conteudo_editavel': true,
};

final _legado = <String, dynamic>{
  // Documento legado (Google Docs): comportamento antigo preservado.
  'id': 3,
  'projeto_id': 7,
  'tipo': 'Arquitetura',
  'nome_do_arquivo': 'Arquitetura Legada',
  'descricao': 'Documento técnico',
  'arquivo_url': 'https://docs.google.com/document/d/abc123',
  'data_criacao': '2026-10-01T10:00:00.000Z',
  'tem_conteudo_editavel': false,
};

Map<String, dynamic> _conteudo(String titulo, String readme, {Map<String, dynamic>? repositorio}) => {
      'formato': 'codigo',
      'titulo': titulo,
      'stack': ['Node.js'],
      'resumo_arquitetura': 'API REST.',
      'convencoes': <String>[],
      'camadas': <Map<String, dynamic>>[],
      'arquivos': [
        {'caminho': 'README.md', 'linguagem': 'markdown', 'conteudo': readme, 'status': 'ok'},
      ],
      'repositorio': repositorio,
      'gerado_em': '2026-11-02T14:30:00.000Z',
    };

class _Backend {
  _Backend({List<Map<String, dynamic>>? documentos})
      : documentos = documentos ?? [_codigoAntigo, _legado, _codigoRecente];

  /// Fora de ordem de propósito: a aba ordena pela data.
  final List<Map<String, dynamic>> documentos;
  final List<String> chamadas = [];

  int chamadasLista() => chamadas.where((c) => c == 'GET /api/documentos/projeto/7').length;

  Future<http.Response> responder(http.Request requisicao) async {
    final chamada = '${requisicao.method} ${requisicao.url.path}';
    chamadas.add(chamada);

    switch (chamada) {
      case 'GET /api/documentos/projeto/7':
        return respostaJson(200, documentos);
      case 'GET /api/documentos/1/conteudo':
        return respostaJson(200, {'conteudo_json': _conteudo('Código-Fonte — Loja', '# Loja nova')});
      case 'GET /api/documentos/2/conteudo':
        return respostaJson(200, {
          'conteudo_json': _conteudo('Código-Fonte — Publicado', '# Loja antiga', repositorio: {
            'owner': 'maria',
            'nome': 'loja-virtual',
            'url': 'https://github.com/maria/loja-virtual',
            'branch': 'main',
            'publicado': true,
          }),
        });
      case 'GET /api/ai/gerar-codigo/contexto/7':
        return respostaJson(200, {
          'projeto': {'id': 7, 'nome': 'Loja Virtual'},
          'tecnologias': [
            {'nome': 'Node.js', 'categoria': 'Backend'},
          ],
          'documentos': <Map<String, dynamic>>[],
          'requisitos_total': 5,
        });
      case 'POST /api/ai/gerar-codigo':
        return respostaJson(202, {'jobId': 'job-1', 'status': 'processing'});
      case 'GET /api/ai/gerar-codigo/status/job-1':
        return respostaJson(200, {
          'id': 'job-1',
          'status': 'done',
          'stage': 'salvando_documento',
          'result': {
            'message': 'Código gerado com sucesso',
            'documento': _codigoRecente,
            'resumo': {'arquivos_total': 3, 'arquivos_ok': 3, 'arquivos_com_problema': 0, 'camadas': 2},
          },
        });
    }
    // As outras abas (recursos, testes, treinamentos...) vêm vazias.
    if (requisicao.method == 'GET') return respostaJson(200, <Object>[]);
    return respostaJson(404, {'message': 'rota não simulada: $chamada'});
  }
}

final _projeto = Projeto(id: 7, nomeProjeto: 'Loja Virtual', clienteId: 1, criadoPorId: 1);

/// Intercepta o canal do url_launcher e devolve as URLs que o app tentou abrir.
List<String> _capturarUrlsAbertas(WidgetTester tester) {
  final urls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_canalUrlLauncher, (call) async {
    if (call.method == 'launch') {
      urls.add((call.arguments as Map)['url'] as String);
      return true;
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_canalUrlLauncher, null));
  return urls;
}

Future<void> _assentar(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Roda [corpo] com o backend falso ativo e a [aba] aberta.
Future<void> _comTela(
  WidgetTester tester,
  _Backend backend,
  Future<void> Function() corpo, {
  String aba = 'Artefatos',
}) async {
  simularUsuarioLogado();
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  // A CamadaModal é estática: não deixa um diálogo de um teste no próximo.
  addTearDown(() => CamadaModal.conteudo.value = null);

  await comHttpFalso(backend.responder, () async {
    // Mesmo builder do app (main.dart): os diálogos abrem na CamadaModal
    // do LayoutPrincipal (mostrarDialogo), não no Navigator principal.
    // O menu lateral do layout (MenuLateral) lê o AuthProvider.
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProjetosProvider()),
      ],
      child: MaterialApp(
        navigatorObservers: [observadorRotas],
        builder: (context, child) => LayoutPrincipal(child: child),
        home: VisualizarProjetoScreen(projeto: _projeto),
      ),
    ));
    await _assentar(tester);
    if (aba == 'Estúdio') {
      // Botão ao lado de "Editar projeto".
      await tester.tap(find.byKey(const Key('btn-codigo-projeto')));
    } else {
      await tester.tap(find.text(aba).first);
    }
    await _assentar(tester);
    await corpo();
  });
}

Finder _acao(String dica) => find.byTooltip(dica);

/// Botão ao lado de "Editar projeto" (com rótulo no desktop, ícone com dica
/// no estreito).
Finder _botaoCodigo(String rotulo) => find.byWidgetPredicate(
    (w) => (w is BotaoPrincipalIdv && w.rotulo == rotulo) || (w is IconButton && w.tooltip == rotulo));

CodigoFonteViewer _viewer(WidgetTester tester) => tester.widget<CodigoFonteViewer>(find.byType(CodigoFonteViewer));

void main() {
  group('estúdio de código', () {
    testWidgets('abre direto o código mais recente, embutido e sem url_launcher', (tester) async {
      final backend = _Backend();
      final urlsAbertas = _capturarUrlsAbertas(tester);

      await _comTela(tester, backend, () async {
        expect(backend.chamadas, contains('GET /api/documentos/1/conteudo'));
        expect(backend.chamadas, isNot(contains('GET /api/documentos/2/conteudo')));

        expect(find.byKey(const Key('codigo-embutido')), findsOneWidget);
        final viewer = _viewer(tester);
        expect(viewer.embutido, isTrue);
        expect(viewer.documentoId, 1);
        expect(viewer.codigo.titulo, 'Código-Fonte — Loja');
        // Sugere o nome do repositório pelo projeto.
        expect(viewer.nomeProjeto, 'Loja Virtual');

        // Nome, aviso de IA e resumo ficam em "Detalhes".
        await tester.tap(find.text('Detalhes'));
        await _assentar(tester);
        expect(find.text('Código-Fonte - Loja'), findsOneWidget);
        expect(find.text('Gerado por IA — revise antes de usar'), findsOneWidget);
        expect(find.byKey(const Key('btn-publicar')), findsOneWidget);
        // Gerar nova versão, tela cheia e excluir ficam no "⋯".
        expect(find.byKey(const Key('menu-mais-estudio')), findsOneWidget);
        expect(find.byType(EstudioCodigoScreen), findsOneWidget);
        expect(urlsAbertas, isEmpty);
      }, aba: 'Estúdio');
    });

    testWidgets('o código ocupa a altura da tela', (tester) async {
      await _comTela(tester, _Backend(), () async {
        final area = find.byKey(const Key('codigo-embutido'));
        expect(tester.getBottomLeft(area).dy - tester.getTopLeft(area).dy, greaterThan(600));
        expect(tester.takeException(), isNull);
      }, aba: 'Estúdio');
    });

    testWidgets('troca de versão pelo seletor', (tester) async {
      final backend = _Backend();

      await _comTela(tester, backend, () async {
        expect(find.byKey(const Key('seletor-versao-codigo')), findsOneWidget);

        await tester.tap(find.byKey(const Key('seletor-versao-codigo')));
        await _assentar(tester);
        expect(find.textContaining('· atual'), findsOneWidget);

        await tester.tap(find.textContaining('Versão de 01/11/2026').last);
        await _assentar(tester);

        expect(backend.chamadas, contains('GET /api/documentos/2/conteudo'));
        expect(_viewer(tester).documentoId, 2);
        expect(_viewer(tester).codigo.titulo, 'Código-Fonte — Publicado');
        // A versão publicada mostra o repositório (em "Detalhes").
        await tester.tap(find.text('Detalhes'));
        await _assentar(tester);
        expect(find.text('maria/loja-virtual'), findsOneWidget);
      }, aba: 'Estúdio');
    });

    testWidgets('uma versão só: sem seletor', (tester) async {
      await _comTela(tester, _Backend(documentos: [_codigoRecente, _legado]), () async {
        expect(find.byKey(const Key('seletor-versao-codigo')), findsNothing);
        expect(find.byType(CodigoFonteViewer), findsOneWidget);
      }, aba: 'Estúdio');
    });

    testWidgets('sem código gerado: o botão é "Gerar código" e abre o modal', (tester) async {
      await _comTela(tester, _Backend(documentos: [_legado]), () async {
        expect(_botaoCodigo('Gerar código'), findsOneWidget);
        expect(_botaoCodigo('Entrar no estúdio'), findsNothing);

        await tester.tap(find.byKey(const Key('btn-codigo-projeto')));
        await _assentar(tester);
        expect(find.byType(ModalGerarCodigoIA), findsOneWidget);
        expect(find.byType(EstudioCodigoScreen), findsNothing);
      }, aba: 'Resumo');
    });

    testWidgets('com código: o botão é "Entrar no estúdio" e não há mais a aba Código', (tester) async {
      await _comTela(tester, _Backend(), () async {
        expect(_botaoCodigo('Entrar no estúdio'), findsOneWidget);
        expect(find.text('Código'), findsNothing);
      }, aba: 'Resumo');
    });

    testWidgets('voltar do estúdio volta ao projeto', (tester) async {
      final urlsAbertas = _capturarUrlsAbertas(tester);
      await _comTela(tester, _Backend(), () async {
        expect(urlsAbertas, isEmpty); // nunca tenta abrir "codigo-fonte://pendente"
        await tester.tap(find.byTooltip('Voltar').last);
        await _assentar(tester);
        expect(find.byType(EstudioCodigoScreen), findsNothing);
        expect(_botaoCodigo('Entrar no estúdio'), findsOneWidget);
      }, aba: 'Estúdio');
    });

    testWidgets('excluir avisa que o repositório no GitHub não é apagado', (tester) async {
      await _comTela(tester, _Backend(), () async {
        await tester.tap(find.byKey(const Key('menu-mais-estudio')));
        await _assentar(tester);
        await tester.tap(find.byKey(const Key('menu-btn-excluir-versao')));
        await _assentar(tester);

        expect(find.textContaining('não será apagado'), findsOneWidget);
        await tester.tap(find.text('Cancelar'));
        await _assentar(tester);
      }, aba: 'Estúdio');
    });
  });

  group('gerar código', () {
    testWidgets('"Gerar nova versão" abre o modal e ele carrega o contexto do projeto', (tester) async {
      final backend = _Backend();

      await _comTela(tester, backend, () async {
        await tester.tap(find.byKey(const Key('menu-mais-estudio')));
        await _assentar(tester);
        await tester.tap(find.byKey(const Key('menu-btn-gerar-versao')));
        await _assentar(tester);

        expect(find.byType(ModalGerarCodigoIA), findsOneWidget);
        expect(backend.chamadas, contains('GET /api/ai/gerar-codigo/contexto/7'));
        expect(find.text('5 requisitos cadastrados serão enviados à IA.'), findsOneWidget);

        await tester.tap(find.byTooltip('Fechar').last);
        await _assentar(tester);
        expect(find.byType(ModalGerarCodigoIA), findsNothing);
      }, aba: 'Estúdio');
    });

    testWidgets('gerar -> "Abrir código" entra no estúdio com a versão nova', (tester) async {
      // Começa sem código: a versão nova é a única.
      final backend = _Backend(documentos: [_legado]);
      final urlsAbertas = _capturarUrlsAbertas(tester);

      await _comTela(tester, backend, () async {
        await tester.tap(find.byKey(const Key('btn-codigo-projeto')));
        await _assentar(tester);

        backend.documentos.add(_codigoRecente);
        await tester.tap(find.text('Gerar código'));
        await tester.pump();
        await tester.pump(); // POST + 1ª consulta de status (o job já terminou)
        await tester.pump(const Duration(milliseconds: 400));

        expect(backend.chamadas, containsAllInOrder(['POST /api/ai/gerar-codigo', 'GET /api/ai/gerar-codigo/status/job-1']));
        expect(find.text('Código gerado!'), findsOneWidget);

        await tester.tap(find.text('Abrir código'));
        await _assentar(tester);

        expect(find.byType(ModalGerarCodigoIA), findsNothing);
        expect(find.byType(EstudioCodigoScreen), findsOneWidget);
        expect(find.byType(VisualizarDocumentoScreen), findsNothing);
        expect(backend.chamadas, contains('GET /api/documentos/1/conteudo'));
        expect(_viewer(tester).documentoId, 1);
        expect(_viewer(tester).embutido, isTrue);
        expect(urlsAbertas, isEmpty);
      }, aba: 'Resumo');
    });
  });

  group('aba Artefatos', () {
    testWidgets('lista só os outros documentos, sem o botão de gerar código', (tester) async {
      await _comTela(tester, _Backend(), () async {
        expect(find.text('Novo documento'), findsOneWidget);
        expect(find.text('Gerar Código com IA'), findsNothing);
        expect(find.text('1 documento'), findsOneWidget);
        expect(find.text('Arquitetura Legada'), findsOneWidget);
        expect(find.text('Código-Fonte - Loja'), findsNothing);
      });
    });

    testWidgets('documento legado continua abrindo o link externo', (tester) async {
      final urlsAbertas = _capturarUrlsAbertas(tester);

      await _comTela(tester, _Backend(), () async {
        await tester.tap(_acao('Abrir documento'));
        await tester.pump();

        expect(urlsAbertas, ['https://docs.google.com/document/d/abc123']);
        expect(find.byType(CodigoFonteViewer), findsNothing);
      });
    });

    testWidgets('excluir documento comum usa a mensagem padrão', (tester) async {
      await _comTela(tester, _Backend(), () async {
        await tester.tap(_acao('Excluir documento'));
        await _assentar(tester);
        expect(find.textContaining('Arquitetura Legada será excluído'), findsOneWidget);
        expect(find.textContaining('não será apagado'), findsNothing);
      });
    });
  });
}
