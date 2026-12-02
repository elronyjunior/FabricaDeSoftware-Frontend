// Aba "Artefatos" do Visualizar projeto (a antiga tela separada de
// Documentação e Artefatos foi removida na v1.3.33): botão "Gerar Código com
// IA", abrir o código no visualizador do app, atalho do GitHub e a mensagem
// própria ao excluir código gerado.
import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/models/projeto.dart';
import 'package:fabrica_software_app/providers/auth_provider.dart';
import 'package:fabrica_software_app/providers/projetos_provider.dart';
import 'package:fabrica_software_app/screens/Documento/Gerar_Codigo_Modal.dart';
import 'package:fabrica_software_app/screens/Documento/components/Codigo_Fonte_Viewer.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/visualizador_Projetos_Screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../helpers/http_falso.dart';

const _canalUrlLauncher = MethodChannel('plugins.flutter.io/url_launcher');

final _documentos = <Map<String, dynamic>>[
  {
    // Código-Fonte ainda não publicado: arquivo_url é só um marcador, NÃO uma URL.
    'id': '1', // bigint do Postgres chega como String
    'projeto_id': 7,
    'tipo': 'Código-Fonte',
    'nome_do_arquivo': 'Código-Fonte - Loja',
    'descricao': 'Código gerado por IA',
    'arquivo_url': 'codigo-fonte://pendente',
    'data_criacao': '2026-11-02T14:30:00.000Z',
    'tem_conteudo_editavel': true,
  },
  {
    // Código-Fonte já publicado: arquivo_url é a URL do repositório.
    'id': 2,
    'projeto_id': 7,
    'tipo': 'Código-Fonte',
    'nome_do_arquivo': 'Código-Fonte - Publicado',
    'descricao': 'Código gerado por IA',
    'arquivo_url': 'https://github.com/maria/loja-virtual',
    'data_criacao': '2026-11-01T10:00:00.000Z',
    'tem_conteudo_editavel': true,
  },
  {
    // Documento legado (Google Docs): comportamento antigo preservado.
    'id': 3,
    'projeto_id': 7,
    'tipo': 'Arquitetura',
    'nome_do_arquivo': 'Arquitetura Legada',
    'descricao': 'Documento técnico',
    'arquivo_url': 'https://docs.google.com/document/d/abc123',
    'data_criacao': '2026-10-01T10:00:00.000Z',
    'tem_conteudo_editavel': false,
  },
];

final _conteudoCodigo = <String, dynamic>{
  'formato': 'codigo',
  'titulo': 'Código-Fonte — Loja',
  'stack': ['Node.js'],
  'resumo_arquitetura': 'API REST.',
  'convencoes': <String>[],
  'camadas': <Map<String, dynamic>>[],
  'arquivos': [
    {'caminho': 'README.md', 'linguagem': 'markdown', 'conteudo': '# Loja', 'status': 'ok'},
  ],
  'repositorio': null,
  'gerado_em': '2026-11-02T14:30:00.000Z',
};

class _Backend {
  final List<String> chamadas = [];

  int chamadasLista() => chamadas.where((c) => c == 'GET /api/documentos/projeto/7').length;

  Future<http.Response> responder(http.Request requisicao) async {
    final chamada = '${requisicao.method} ${requisicao.url.path}';
    chamadas.add(chamada);

    switch (chamada) {
      case 'GET /api/documentos/projeto/7':
        return respostaJson(200, _documentos);
      case 'GET /api/documentos/1/conteudo':
        return respostaJson(200, {'conteudo_json': _conteudoCodigo});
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
            'documento': {
              'id': '1',
              'projeto_id': 7,
              'tipo': 'Código-Fonte',
              'nome_do_arquivo': 'Código-Fonte - Loja',
              'descricao': 'Código gerado por IA',
              'arquivo_url': 'codigo-fonte://pendente',
              'data_criacao': '2026-11-02T14:30:00.000Z',
            },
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

/// Roda [corpo] com o backend falso ativo e a [aba] aberta (o código gerado
/// fica na aba Código; os outros documentos, em Artefatos).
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
    await tester.tap(find.text(aba).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await corpo();
  });
}

Finder _acao(String dica) => find.byTooltip(dica);

void main() {
  group('lista de artefatos', () {
    testWidgets('Artefatos não tem o código gerado nem o botão de gerar código', (tester) async {
      await _comTela(tester, _Backend(), () async {
        expect(find.text('Novo documento'), findsOneWidget);
        expect(find.text('Gerar Código com IA'), findsNothing);
        expect(find.text('1 documento'), findsOneWidget);
        expect(find.text('Arquitetura Legada'), findsOneWidget);
        expect(find.text('Código-Fonte - Loja'), findsNothing);
      });
    });

    testWidgets('aba Código: versões geradas, se foram publicadas e o atalho do repositório', (tester) async {
      await _comTela(tester, _Backend(), () async {
        expect(find.text('2 versões geradas'), findsOneWidget);
        expect(find.text('Gerar nova versão'), findsOneWidget);
        expect(find.text('Código-Fonte - Loja'), findsOneWidget);
        expect(find.text('Mais recente'), findsOneWidget);

        // O marcador codigo-fonte://pendente nunca conta como publicado.
        expect(find.text('Só no projeto'), findsOneWidget);
        expect(find.text('Publicado'), findsOneWidget);

        // Só o documento publicado ganha o atalho para o repositório.
        expect(_acao('Abrir repositório no GitHub'), findsOneWidget);
      }, aba: 'Código');
    });
  });

  group('abrir documentos', () {
    testWidgets('Código-Fonte abre o visualizador do app, NUNCA o url_launcher, e recarrega a lista ao voltar',
        (tester) async {
      final backend = _Backend();
      final urlsAbertas = _capturarUrlsAbertas(tester);

      await _comTela(tester, backend, () async {
        // O primeiro documento tem arquivo_url = codigo-fonte://pendente.
        await tester.tap(_acao('Abrir no estúdio').first);
        await _assentar(tester);

        expect(backend.chamadas, contains('GET /api/documentos/1/conteudo'));
        expect(find.byType(CodigoFonteViewer), findsOneWidget);
        expect(find.text('Gerado por IA — revise antes de usar'), findsOneWidget);
        expect(find.text('Código-Fonte — Loja'), findsOneWidget);
        expect(urlsAbertas, isEmpty);

        // O visualizador recebeu o nome do projeto para sugerir o nome do repositório.
        expect(tester.widget<CodigoFonteViewer>(find.byType(CodigoFonteViewer)).nomeProjeto, 'Loja Virtual');

        // Ao voltar, a lista é recarregada (publicar muda o arquivo_url).
        final antes = backend.chamadasLista();
        await tester.tap(find.byTooltip('Voltar').last);
        await _assentar(tester);

        expect(find.byType(CodigoFonteViewer), findsNothing);
        expect(backend.chamadasLista(), antes + 1);
        expect(urlsAbertas, isEmpty);
      }, aba: 'Código');
    });

    testWidgets('Código-Fonte abre o visualizador mesmo sem o flag tem_conteudo_editavel', (tester) async {
      final backend = _Backend();
      final urlsAbertas = _capturarUrlsAbertas(tester);
      _documentos[0]['tem_conteudo_editavel'] = false;
      addTearDown(() => _documentos[0]['tem_conteudo_editavel'] = true);

      await _comTela(tester, backend, () async {
        await tester.tap(_acao('Abrir no estúdio').first);
        await _assentar(tester);

        expect(find.byType(CodigoFonteViewer), findsOneWidget);
        expect(urlsAbertas, isEmpty); // não tentou abrir "codigo-fonte://pendente"
      }, aba: 'Código');
    });

    testWidgets('o atalho do repositório abre a URL do GitHub', (tester) async {
      final urlsAbertas = _capturarUrlsAbertas(tester);

      await _comTela(tester, _Backend(), () async {
        await tester.tap(_acao('Abrir repositório no GitHub'));
        await tester.pump();

        expect(urlsAbertas, ['https://github.com/maria/loja-virtual']);
      }, aba: 'Código');
    });

    testWidgets('documento legado continua abrindo o link externo', (tester) async {
      final urlsAbertas = _capturarUrlsAbertas(tester);

      await _comTela(tester, _Backend(), () async {
        await tester.tap(_acao('Abrir documento').last); // "Arquitetura Legada"
        await tester.pump();

        expect(urlsAbertas, ['https://docs.google.com/document/d/abc123']);
        expect(find.byType(CodigoFonteViewer), findsNothing);
      });
    });
  });

  group('gerar código', () {
    testWidgets('o botão abre o modal e ele carrega o contexto do projeto', (tester) async {
      final backend = _Backend();

      await _comTela(tester, backend, () async {
        await tester.tap(find.text('Gerar nova versão'));
        await _assentar(tester);

        expect(find.byType(ModalGerarCodigoIA), findsOneWidget);
        expect(backend.chamadas, contains('GET /api/ai/gerar-codigo/contexto/7'));
        expect(find.text('Stack do projeto'), findsOneWidget);
        expect(find.text('Node.js'), findsOneWidget);
        expect(find.text('5 requisitos cadastrados serão enviados à IA.'), findsOneWidget);

        await tester.tap(find.byTooltip('Fechar').last);
        await _assentar(tester);
        expect(find.byType(ModalGerarCodigoIA), findsNothing);
      }, aba: 'Código');
    });

    testWidgets('gerar -> recarrega a lista -> "Abrir código" abre o visualizador do documento novo', (tester) async {
      final backend = _Backend();
      final urlsAbertas = _capturarUrlsAbertas(tester);

      await _comTela(tester, backend, () async {
        final antes = backend.chamadasLista();

        await tester.tap(find.text('Gerar nova versão'));
        await _assentar(tester);

        await tester.tap(find.text('Gerar código'));
        await tester.pump();
        await tester.pump(); // POST + 1ª consulta de status (o job já terminou)
        await tester.pump(const Duration(milliseconds: 400));

        expect(backend.chamadas, containsAllInOrder(['POST /api/ai/gerar-codigo', 'GET /api/ai/gerar-codigo/status/job-1']));
        expect(find.text('Código gerado!'), findsOneWidget);
        expect(find.text('3 arquivos gerados'), findsOneWidget);
        // Assim que a geração termina a lista de trás é recarregada.
        expect(backend.chamadasLista(), greaterThan(antes));

        await tester.tap(find.text('Abrir código'));
        await _assentar(tester);

        expect(find.byType(ModalGerarCodigoIA), findsNothing);
        expect(backend.chamadas, contains('GET /api/documentos/1/conteudo'));
        expect(find.byType(CodigoFonteViewer), findsOneWidget);
        expect(urlsAbertas, isEmpty); // arquivo_url ainda é o marcador: nada vai ao url_launcher
      }, aba: 'Código');
    });
  });

  group('excluir', () {
    testWidgets('a mensagem de exclusão de código avisa que o GitHub não é apagado', (tester) async {
      await _comTela(tester, _Backend(), () async {
        await tester.tap(_acao('Excluir versão').first);
        await _assentar(tester);

        expect(find.textContaining('não será apagado'), findsOneWidget);
        expect(find.textContaining('Google Drive'), findsNothing);

        await tester.tap(find.text('Cancelar'));
        await _assentar(tester);
      }, aba: 'Código');
    });

    testWidgets('os outros documentos mantêm a mensagem padrão', (tester) async {
      await _comTela(tester, _Backend(), () async {
        await tester.tap(_acao('Excluir documento').last);
        await _assentar(tester);
        expect(find.textContaining('Arquitetura Legada será excluído'), findsOneWidget);
      });
    });
  });
}
