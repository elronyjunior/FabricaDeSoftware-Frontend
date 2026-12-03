import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/screens/Documento/components/Codigo_Fonte_Viewer.dart';
import 'package:fabrica_software_app/screens/Documento/estudio/analise_codigo.dart';
import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _api = [
  ArquivoCodigo(caminho: 'README.md', conteudo: '# API'),
  ArquivoCodigo(
    caminho: 'src/routes/pets.js',
    conteudo: "const router = express.Router();\n"
        "router.get('/pets', listar);\n"
        "router.post('/pets', criar);\n"
        "router.delete('/pets/:id', excluir);",
  ),
  ArquivoCodigo(
    caminho: 'bin/server.dart',
    conteudo: "final app = Router();\napp.get('/tutores', (r) => ok);",
  ),
  ArquivoCodigo(
    caminho: 'app/main.py',
    conteudo: "@app.get('/consultas')\n@app.route('/vacinas', methods=['GET', 'POST'])",
  ),
  ArquivoCodigo(
    caminho: 'test/pets_test.js',
    conteudo: "router.get('/so-no-teste', x);",
  ),
];

const _site = [
  ArquivoCodigo(
    caminho: 'public/index.html',
    conteudo: '<html><head><link rel="stylesheet" href="css/app.css"></head>'
        '<body><h1>Clínica</h1><script src="js/app.js"></script></body></html>',
  ),
  ArquivoCodigo(caminho: 'public/css/app.css', conteudo: 'h1 { color: red; }'),
  ArquivoCodigo(caminho: 'public/js/app.js', conteudo: 'console.log(1);'),
];

CodigoFonte _codigo(List<ArquivoCodigo> arquivos) => CodigoFonte(
      titulo: 'Código-Fonte — Clínica',
      stack: const ['Node.js'],
      resumoArquitetura: 'Camadas.',
      convencoes: const [],
      camadas: const [],
      arquivos: arquivos,
    );

Future<void> _montar(WidgetTester tester, List<ArquivoCodigo> arquivos, String? tipo,
    {Size tamanho = const Size(1400, 900)}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => LayoutPrincipal(child: child),
    home: CodigoFonteViewer(
      codigo: _codigo(arquivos),
      documentoId: 5,
      nomeArquivo: 'Código-Fonte - Clínica',
      tipoProjeto: tipo,
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('tipo do projeto', () {
    test('decide a visualização', () {
      expect(visualizacaoDoTipo('Web'), VisualizacaoProjeto.web);
      expect(visualizacaoDoTipo('Híbrido'), VisualizacaoProjeto.web);
      expect(visualizacaoDoTipo('MOBILE'), VisualizacaoProjeto.mobile);
      expect(visualizacaoDoTipo('Desktop'), VisualizacaoProjeto.desktop);
      expect(visualizacaoDoTipo('API'), VisualizacaoProjeto.api);
      expect(visualizacaoDoTipo('AI'), VisualizacaoProjeto.geral);
      expect(visualizacaoDoTipo('Data'), VisualizacaoProjeto.geral);
      expect(visualizacaoDoTipo(null), VisualizacaoProjeto.geral);
    });
  });

  group('rotas da API', () {
    test('acha Express, shelf_router, FastAPI e Flask, sem os testes', () {
      final rotas = extrairEndpoints(_api).map((r) => '${r.metodo} ${r.caminho}').toList();
      expect(rotas, containsAll([
        'GET /pets',
        'POST /pets',
        'DELETE /pets/:id',
        'GET /tutores',
        'GET /consultas',
        'GET /vacinas',
        'POST /vacinas',
      ]));
      expect(rotas, isNot(contains('GET /so-no-teste')));
    });
  });

  group('prévia', () {
    test('embute o CSS e o JS do index.html', () {
      final p = montarPrevia(_site);
      expect(p.arquivo, 'public/index.html');
      expect(p.html, contains('h1 { color: red; }'));
      expect(p.html, contains('console.log(1);'));
      expect(p.html, isNot(contains('href="css/app.css"')));
    });

    test('Flutter precisa compilar: sem prévia, com o motivo', () {
      final p = montarPrevia(const [
        ArquivoCodigo(
            caminho: 'web/index.html',
            conteudo: '<script src="flutter_bootstrap.js" async></script>'),
      ]);
      expect(p.html, isNull);
      expect(p.motivo, contains('compilado'));
    });

    test('sem index.html', () {
      expect(montarPrevia(_api).html, isNull);
    });
  });

  group('estúdio', () {
    testWidgets('API: abas Rotas, Código e Detalhes; tocar numa rota abre o arquivo', (tester) async {
      await _montar(tester, _api, 'API');
      expect(find.text('Rotas da API'), findsOneWidget);
      expect(find.text('Prévia web'), findsNothing);
      expect(find.byKey(const Key('lista-rotas')), findsOneWidget);
      expect(find.text('/pets/:id'), findsOneWidget);
      // Sem o chat que gerava tudo de novo (volta quando o back alterar o
      // código de verdade).
      expect(find.text('Assistente'), findsNothing);

      await tester.tap(find.text('/pets/:id'));
      await tester.pump();
      expect(find.byKey(const Key('conteudo-codigo')), findsOneWidget);
    });

    testWidgets('Web: prévia com tamanhos de tela; fora da web explica', (tester) async {
      await _montar(tester, _site, 'Web');
      expect(find.text('Prévia web'), findsOneWidget);
      expect(find.byKey(const Key('url-previa')), findsOneWidget);
      expect(find.text('A prévia abre na versão web do sistema.'), findsOneWidget);

      // Um botão só troca: computador -> tablet -> celular -> computador.
      await tester.tap(find.byKey(const Key('dispositivo-alternar')));
      await tester.pump();
      expect(find.byKey(const Key('moldura-tablet')), findsOneWidget);
      await tester.tap(find.byKey(const Key('dispositivo-alternar')));
      await tester.pump();
      expect(find.byKey(const Key('moldura-celular')), findsOneWidget);
      await tester.tap(find.byKey(const Key('dispositivo-alternar')));
      await tester.pump();
      expect(find.byKey(const Key('moldura-celular')), findsNothing);
    });

    testWidgets('Mobile começa no celular', (tester) async {
      await _montar(tester, _site, 'Mobile');
      expect(find.byKey(const Key('moldura-celular')), findsOneWidget);
    });

    testWidgets('IA/Dados: só Detalhes e Código', (tester) async {
      await _montar(tester, _api, 'AI');
      expect(find.text('Detalhes'), findsOneWidget);
      expect(find.text('Prévia web'), findsNothing);
      expect(find.text('Rotas da API'), findsNothing);
    });

    testWidgets('Web sem página estática (ex.: Flutter): sem a aba Prévia web', (tester) async {
      await _montar(tester, const [
        ArquivoCodigo(caminho: 'web/index.html', conteudo: '<script src="flutter_bootstrap.js"></script>'),
        ArquivoCodigo(caminho: 'lib/main.dart', conteudo: 'void main() {}'),
      ], 'Web');
      expect(find.text('Prévia web'), findsNothing);
      expect(find.text('Código'), findsOneWidget);
      expect(find.text('Detalhes'), findsOneWidget);
    });

    testWidgets('celular: sem estourar', (tester) async {
      await _montar(tester, _api, 'API', tamanho: const Size(390, 844));
      expect(find.text('Rotas da API'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
