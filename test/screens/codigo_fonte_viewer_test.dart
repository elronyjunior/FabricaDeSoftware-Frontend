import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/screens/Documento/components/Codigo_Fonte_Viewer.dart';
import 'package:fabrica_software_app/services/github_service.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';
import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/github_api_falsa.dart';

const _avisoConsistencia =
    'Arquivo criado automaticamente na verificação de consistência: outros arquivos o importavam, mas o plano não o incluía.';

CodigoFonte _codigo({
  RepositorioGithub? repositorio,
  List<ArquivoCodigo>? arquivos,
}) {
  return CodigoFonte(
    titulo: 'Código-Fonte — Loja Virtual',
    stack: const ['Node.js', 'Express'],
    resumoArquitetura: 'API REST em camadas: rotas, serviços e repositórios.',
    convencoes: const ['camelCase para variáveis', 'um arquivo por rota'],
    camadas: const [
      CamadaCodigo(nome: 'Configuração', arquivos: ['package.json']),
      CamadaCodigo(nome: 'Rotas', arquivos: ['src/routes/produtos.js']),
      CamadaCodigo(nome: 'Complementos (imports que faltavam)', arquivos: ['src/utils/format.js']),
    ],
    arquivos: arquivos ??
        const [
          ArquivoCodigo(
            caminho: 'README.md',
            linguagem: 'markdown',
            descricao: 'Instruções de uso',
            conteudo: '# Loja\nTexto do README',
          ),
          ArquivoCodigo(caminho: 'package.json', linguagem: 'json', conteudo: '{\n  "name": "loja"\n}'),
          ArquivoCodigo(
            caminho: 'src/routes/produtos.js',
            linguagem: 'javascript',
            descricao: 'Rotas de produtos',
            conteudo: "const express = require('express');\nmodule.exports = express.Router();",
          ),
          ArquivoCodigo(
            caminho: 'src/services/pagamento.js',
            linguagem: 'javascript',
            conteudo: 'function pagar() {',
            status: StatusArquivoCodigo.truncado,
            aviso: 'Cortado no limite de tokens',
          ),
          ArquivoCodigo(
            caminho: 'src/services/estoque.js',
            linguagem: 'javascript',
            conteudo: '',
            status: StatusArquivoCodigo.falhou,
            erro: 'Tempo esgotado na IA',
          ),
          ArquivoCodigo(
            caminho: 'src/utils/format.js',
            linguagem: 'javascript',
            conteudo: 'module.exports = {};',
            aviso: _avisoConsistencia,
          ),
        ],
    repositorio: repositorio,
    geradoEm: DateTime(2026, 11, 2, 14, 30),
  );
}

class _AbrirUrlFalso {
  final List<Uri> abertas = [];
  bool resultado = true;

  Future<bool> call(Uri url) async {
    abertas.add(url);
    return resultado;
  }
}

Future<void> _montar(
  WidgetTester tester,
  CodigoFonte codigo, {
  Size tamanho = const Size(1200, 900),
  GithubApi? github,
  _AbrirUrlFalso? abrirUrl,
  String? nomeProjeto = 'Loja Virtual',
  bool aceitaPages = false,
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  // A CamadaModal é estática: não deixa um diálogo de um teste no próximo.
  addTearDown(() => CamadaModal.conteudo.value = null);

  await tester.pumpWidget(
    MaterialApp(
      // Mesmo builder do app: o diálogo de publicar abre na CamadaModal do
      // LayoutPrincipal (mostrarDialogo), como os outros diálogos.
      builder: (context, child) => LayoutPrincipal(child: child),
      home: CodigoFonteViewer(
        codigo: codigo,
        documentoId: 9,
        nomeArquivo: 'Código-Fonte - Loja Virtual',
        nomeProjeto: nomeProjeto,
        aceitaPages: aceitaPages,
        githubService: github,
        abrirUrl: abrirUrl?.call,
      ),
    ),
  );
  await tester.pump();
}

/// Texto do código exibido no painel (arquivo selecionado). Com destaque de
/// sintaxe o texto vem em trechos (SelectableText.rich).
String _codigoExibido(WidgetTester tester) {
  final texto = tester.widget<SelectableText>(find.byKey(const Key('conteudo-codigo')));
  return texto.data ?? texto.textSpan!.toPlainText();
}

String _caminhoExibido(WidgetTester tester) {
  return tester.widget<Text>(find.byKey(const Key('caminho-arquivo'))).data!;
}

/// Abre o diálogo de publicar. Ele abre na CamadaModal do LayoutPrincipal
/// (mostrarDialogo): a camada precisa de um quadro antes de empilhar a rota.
Future<void> _abrirPublicacao(WidgetTester tester, Key botao) async {
  await tester.tap(find.byKey(botao));
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

/// Os avisos da IDV (avisar) somem sozinhos depois de alguns segundos:
/// deixa o tempo passar para nenhum timer ficar pendente no fim do teste.
Future<void> _esperarAvisosSumirem(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 9));
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _selecionar(WidgetTester tester, String caminho) async {
  await tester.tap(find.byKey(Key('no-$caminho')));
  await tester.pump();
}

bool _botaoHabilitado(WidgetTester tester, String texto) {
  final botao = find.ancestor(of: find.text(texto), matching: find.bySubtype<ButtonStyleButton>());
  return tester.widget<ButtonStyleButton>(botao).enabled;
}

/// Intercepta Clipboard.setData; com [falhar], simula erro do sistema.
List<String> _capturarAreaDeTransferencia(WidgetTester tester, {bool falhar = false}) {
  final copiados = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      if (falhar) throw PlatformException(code: 'clipboard', message: 'sem acesso');
      copiados.add((call.arguments as Map)['text'] as String);
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return copiados;
}

void main() {
  group('cabeçalho', () {
    testWidgets('mostra a faixa "Gerado por IA" e, numa barra fina, os chips da stack e o resumo', (tester) async {
      await _montar(tester, _codigo());

      expect(find.byKey(const Key('faixa-ia')), findsOneWidget);
      expect(find.text('Gerado por IA — revise antes de usar'), findsOneWidget);
      // O título (diferente do nome do cabeçalho) fica nos detalhes.
      expect(find.text('Código-Fonte — Loja Virtual'), findsNothing);

      final chips = find.byKey(const Key('chips-stack'));
      expect(find.descendant(of: chips, matching: find.text('Node.js')), findsOneWidget);
      expect(find.descendant(of: chips, matching: find.text('Express')), findsOneWidget);

      // 6 arquivos, 2 com problema (truncado + falhou), 3 camadas, data de geração.
      expect(
        tester.widget<Text>(find.byKey(const Key('linha-resumo'))).data,
        '6 arquivos · 2 com problema · 3 camadas · gerado em 02/11/2026 14:30',
      );
    });

    testWidgets('a barra acima do código é baixa: o código fica com quase toda a altura', (tester) async {
      await _montar(tester, _codigo());

      expect(tester.getSize(find.byKey(const Key('barra-resumo'))).height, lessThan(72));
      // Tela de 900 px: o painel de código passa de 70% da altura.
      final painel = find.ancestor(of: find.byKey(const Key('conteudo-codigo')), matching: find.byType(Expanded)).last;
      expect(tester.getSize(painel).height, greaterThan(630));
    });

    testWidgets('"Detalhes" e "Código" no mesmo seletor: título, arquitetura, camadas e convenções', (tester) async {
      await _montar(tester, _codigo());

      // Começa recolhido.
      expect(find.text('Resumo da arquitetura'), findsNothing);
      expect(find.text('API REST em camadas: rotas, serviços e repositórios.'), findsNothing);

      await tester.tap(find.text('Detalhes'));
      await tester.pumpAndSettle();

      expect(find.text('Código-Fonte — Loja Virtual'), findsOneWidget);
      expect(find.text('Resumo da arquitetura'), findsOneWidget);
      expect(find.text('API REST em camadas: rotas, serviços e repositórios.'), findsOneWidget);
      expect(find.text('Convenções'), findsOneWidget);
      expect(find.text('camelCase para variáveis'), findsOneWidget);
      // Camadas sem assumir quantidade nem nomes (inclui "Complementos").
      expect(find.text('Configuração · 1'), findsOneWidget);
      expect(find.text('Rotas · 1'), findsOneWidget);
      expect(find.text('Complementos (imports que faltavam) · 1'), findsOneWidget);

      // Volta ao código pelo mesmo seletor.
      await tester.tap(find.text('Código'));
      await tester.pumpAndSettle();
      expect(find.text('API REST em camadas: rotas, serviços e repositórios.'), findsNothing);
      expect(find.byKey(const Key('conteudo-codigo')), findsOneWidget);
    });

    testWidgets('sem nada além dos arquivos (título igual ao nome), não há "Detalhes"', (tester) async {
      await _montar(
        tester,
        const CodigoFonte(titulo: 'Código-Fonte - Loja Virtual', arquivos: [ArquivoCodigo(caminho: 'a.txt', conteudo: 'x')]),
      );

      expect(find.text('Detalhes'), findsNothing);
      expect(find.text('Resumo da arquitetura'), findsNothing);
    });

    testWidgets('título diferente do nome, sem arquitetura: os detalhes mostram só o título', (tester) async {
      await _montar(tester, const CodigoFonte(titulo: 'Só arquivos', arquivos: [ArquivoCodigo(caminho: 'a.txt', conteudo: 'x')]));

      await tester.tap(find.text('Detalhes'));
      await tester.pumpAndSettle();
      expect(find.text('Só arquivos'), findsOneWidget);
      expect(find.text('Resumo da arquitetura'), findsNothing);
    });
  });

  group('árvore de arquivos (layout largo)', () {
    testWidgets('agrupa por pasta, mostra contagem e abre as pastas rasas por padrão', (tester) async {
      await _montar(tester, _codigo());

      expect(find.byKey(const Key('arvore-arquivos')), findsOneWidget);
      expect(find.byKey(const Key('seletor-arquivos')), findsNothing);
      expect(find.text('Arquivos (6)'), findsOneWidget);
      expect(find.text('2 com problema'), findsOneWidget);

      for (final caminho in [
        'src',
        'src/routes',
        'src/routes/produtos.js',
        'src/services',
        'src/services/estoque.js',
        'src/services/pagamento.js',
        'src/utils',
        'src/utils/format.js',
        'package.json',
        'README.md',
      ]) {
        expect(find.byKey(Key('no-$caminho')), findsOneWidget, reason: caminho);
      }

      // Contagem de arquivos por pasta.
      expect(find.descendant(of: find.byKey(const Key('no-src')), matching: find.text('4')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('no-src/services')), matching: find.text('2')), findsOneWidget);
    });

    testWidgets('tocar numa pasta recolhe e expande', (tester) async {
      await _montar(tester, _codigo());

      await tester.tap(find.byKey(const Key('no-src')));
      await tester.pump();
      expect(find.byKey(const Key('no-src/routes')), findsNothing);
      expect(find.byKey(const Key('no-src/routes/produtos.js')), findsNothing);
      expect(find.byKey(const Key('no-package.json')), findsOneWidget); // fora da pasta

      await tester.tap(find.byKey(const Key('no-src')));
      await tester.pump();
      expect(find.byKey(const Key('no-src/routes/produtos.js')), findsOneWidget);
    });

    testWidgets('pasta recolhida com arquivo problemático mostra um ponto de alerta', (tester) async {
      await _montar(tester, _codigo());

      await tester.tap(find.byKey(const Key('no-src')));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byKey(const Key('no-src')),
          matching: find.byWidgetPredicate((w) => w is Icon && w.icon == Icons.circle),
        ),
        findsOneWidget,
      );
    });

    testWidgets('abre o README por padrão e mostra caminho, linguagem e descrição', (tester) async {
      await _montar(tester, _codigo());

      expect(_caminhoExibido(tester), 'README.md');
      expect(_codigoExibido(tester), '# Loja\nTexto do README');
      expect(find.byKey(const Key('linguagem-arquivo')), findsOneWidget);
      expect(find.text('markdown'), findsOneWidget);
      expect(find.text('Instruções de uso'), findsOneWidget);
    });

    testWidgets('um arquivo e uma pasta com o mesmo nome convivem na árvore sem erro', (tester) async {
      await _montar(
        tester,
        _codigo(arquivos: const [
          ArquivoCodigo(caminho: 'lib', conteudo: 'arquivo chamado lib'),
          ArquivoCodigo(caminho: 'lib/main.dart', conteudo: 'void main() {}'),
        ]),
      );

      expect(tester.takeException(), isNull);
      // Duas linhas de primeiro nível se chamam "lib": a pasta (aberta) e o arquivo.
      final arvore = find.byKey(const Key('arvore-arquivos'));
      expect(find.descendant(of: arvore, matching: find.text('lib')), findsNWidgets(2));
      expect(find.descendant(of: arvore, matching: find.text('main.dart')), findsOneWidget);

      await tester.tap(find.descendant(of: arvore, matching: find.text('main.dart')));
      await tester.pump();
      expect(_caminhoExibido(tester), 'lib/main.dart');
      expect(tester.takeException(), isNull);
    });

    testWidgets('sem README abre o primeiro arquivo que não falhou', (tester) async {
      await _montar(
        tester,
        _codigo(arquivos: const [
          ArquivoCodigo(caminho: 'a/falhou.js', status: StatusArquivoCodigo.falhou, erro: 'x'),
          ArquivoCodigo(caminho: 'b/ok.js', conteudo: 'const ok = true;'),
        ]),
      );

      expect(_caminhoExibido(tester), 'b/ok.js');
      expect(_codigoExibido(tester), 'const ok = true;');
    });

    testWidgets('selecionar um arquivo troca o código e o cabeçalho', (tester) async {
      await _montar(tester, _codigo());

      await _selecionar(tester, 'package.json');
      expect(_caminhoExibido(tester), 'package.json');
      expect(_codigoExibido(tester), '{\n  "name": "loja"\n}');
      expect(find.text('json'), findsOneWidget);

      await _selecionar(tester, 'src/routes/produtos.js');
      expect(_caminhoExibido(tester), 'src/routes/produtos.js');
      expect(_codigoExibido(tester), startsWith("const express = require('express');"));
      expect(find.text('Rotas de produtos'), findsOneWidget);
    });

    testWidgets('o código é selecionável, numa fonte monoespaçada de verdade (RobotoMono)', (tester) async {
      await _montar(tester, _codigo());

      final texto = tester.widget<SelectableText>(find.byKey(const Key('conteudo-codigo')));
      // "monospace" sozinho não existe no Flutter web/desktop (caía numa
      // fonte proporcional); a RobotoMono vem do google_fonts.
      expect(texto.style!.fontFamily, contains('RobotoMono'));
      expect(texto.style!.fontFamilyFallback, contains('monospace'));
      // Altura de linha travada: números de linha e código alinhados.
      expect(texto.strutStyle?.forceStrutHeight, isTrue);
    });

    testWidgets('mostra os números de linha e destaca a sintaxe de linguagens conhecidas', (tester) async {
      await _montar(tester, _codigo());
      await _selecionar(tester, 'src/routes/produtos.js');

      final linhas = '\n'.allMatches(_codigoExibido(tester)).length + 1;
      final numeros = tester.widget<Text>(find.byKey(const Key('numeros-linha'))).data!;
      expect(numeros.split('\n'), hasLength(linhas));
      expect(numeros, startsWith('1\n2'));

      // JavaScript: o texto vem em trechos coloridos (o conteúdo é o mesmo).
      final texto = tester.widget<SelectableText>(find.byKey(const Key('conteudo-codigo')));
      expect(texto.textSpan, isNotNull);
      expect(texto.textSpan!.children, isNotEmpty);
    });
  });

  group('indicadores e avisos por arquivo', () {
    testWidgets('na árvore: falha, truncado e aviso têm ícones distintos; arquivo normal não tem nenhum', (tester) async {
      await _montar(tester, _codigo());

      IconData iconeDe(String chave) {
        final icone = find.descendant(of: find.byKey(Key(chave)), matching: find.byType(Icon));
        return tester.widget<Icon>(icone).icon!;
      }

      expect(iconeDe('falhou-src/services/estoque.js'), Icons.error_outline);
      expect(iconeDe('truncado-src/services/pagamento.js'), Icons.warning_amber_rounded);
      expect(iconeDe('aviso-src/utils/format.js'), Icons.info_outline);

      // Arquivos sem problema nem aviso: nenhum indicador.
      expect(find.byKey(const Key('falhou-README.md')), findsNothing);
      expect(find.byKey(const Key('truncado-README.md')), findsNothing);
      expect(find.byKey(const Key('aviso-README.md')), findsNothing);
      // Falha e truncamento não ganham o indicador de aviso "discreto".
      expect(find.byKey(const Key('aviso-src/services/estoque.js')), findsNothing);
      expect(find.byKey(const Key('aviso-src/services/pagamento.js')), findsNothing);
    });

    testWidgets('arquivo com falha: faixa vermelha, sem conteúdo e "Copiar" desabilitado', (tester) async {
      await _montar(tester, _codigo());
      await _selecionar(tester, 'src/services/estoque.js');

      expect(find.byKey(const Key('aviso-falhou')), findsOneWidget);
      expect(find.text('A geração deste arquivo falhou: Tempo esgotado na IA'), findsOneWidget);
      expect(find.text('Sem conteúdo: a geração deste arquivo falhou.'), findsOneWidget);
      expect(find.byKey(const Key('conteudo-codigo')), findsNothing);
      expect(_botaoHabilitado(tester, 'Copiar'), isFalse);
    });

    testWidgets('arquivo truncado: faixa amarela com o aviso (sem repetir em "Aviso:")', (tester) async {
      await _montar(tester, _codigo());
      await _selecionar(tester, 'src/services/pagamento.js');

      expect(find.byKey(const Key('aviso-truncado')), findsOneWidget);
      expect(find.text('Arquivo truncado: Cortado no limite de tokens'), findsOneWidget);
      expect(find.byKey(const Key('aviso-arquivo')), findsNothing);
      expect(_codigoExibido(tester), 'function pagar() {');
    });

    testWidgets('arquivo OK com aviso: mostra o aviso no cabeçalho do arquivo', (tester) async {
      await _montar(tester, _codigo());
      await _selecionar(tester, 'src/utils/format.js');

      expect(find.byKey(const Key('aviso-arquivo')), findsOneWidget);
      expect(find.text('Aviso: $_avisoConsistencia'), findsOneWidget);
      expect(find.byKey(const Key('aviso-truncado')), findsNothing);
      expect(find.byKey(const Key('aviso-falhou')), findsNothing);
      expect(_codigoExibido(tester), 'module.exports = {};');
    });

    testWidgets('arquivo OK sem aviso não mostra nenhuma faixa', (tester) async {
      await _montar(tester, _codigo());

      expect(find.byKey(const Key('aviso-arquivo')), findsNothing);
      expect(find.byKey(const Key('aviso-truncado')), findsNothing);
      expect(find.byKey(const Key('aviso-falhou')), findsNothing);
    });

    testWidgets('falha com erro E aviso diferentes mostra os dois', (tester) async {
      await _montar(
        tester,
        _codigo(arquivos: const [
          ArquivoCodigo(
            caminho: 'x.js',
            conteudo: 'parcial',
            status: StatusArquivoCodigo.falhou,
            erro: 'Erro do modelo',
            aviso: 'Importa "./y" inexistente',
          ),
        ]),
      );

      expect(find.text('A geração deste arquivo falhou: Erro do modelo'), findsOneWidget);
      expect(find.text('Aviso: Importa "./y" inexistente'), findsOneWidget);
    });
  });

  group('copiar', () {
    testWidgets('copia o conteúdo ORIGINAL do arquivo selecionado e mostra o SnackBar', (tester) async {
      final copiados = _capturarAreaDeTransferencia(tester);
      await _montar(tester, _codigo());
      await _selecionar(tester, 'package.json');

      await tester.tap(find.text('Copiar'));
      await tester.pump();

      expect(copiados, ['{\n  "name": "loja"\n}']);
      expect(find.text('Código copiado: package.json'), findsOneWidget);
      await _esperarAvisosSumirem(tester);
    });

    testWidgets('falha da área de transferência mostra SnackBar de erro, sem lançar', (tester) async {
      _capturarAreaDeTransferencia(tester, falhar: true);
      await _montar(tester, _codigo());

      await tester.tap(find.text('Copiar'));
      await tester.pump();

      expect(find.text('Não foi possível copiar o código.'), findsOneWidget);
      await _esperarAvisosSumirem(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tabs e quebras CRLF só são normalizados na exibição (a cópia usa o original)', (tester) async {
      final copiados = _capturarAreaDeTransferencia(tester);
      await _montar(
        tester,
        _codigo(arquivos: const [ArquivoCodigo(caminho: 'a.txt', conteudo: 'a\tb\r\nc\rd')]),
      );

      expect(_codigoExibido(tester), 'a    b\nc\nd');

      await tester.tap(find.text('Copiar'));
      await tester.pump();
      expect(copiados, ['a\tb\r\nc\rd']);
      await _esperarAvisosSumirem(tester);
    });
  });

  group('conteúdo grande', () {
    testWidgets('arquivo muito grande é cortado só na exibição, com aviso; copiar leva tudo', (tester) async {
      final copiados = _capturarAreaDeTransferencia(tester);
      final conteudo = List.filled(2600, '${'x' * 99}\n').join(); // ~260 mil caracteres
      await _montar(tester, _codigo(arquivos: [ArquivoCodigo(caminho: 'grande.js', conteudo: conteudo)]));

      expect(conteudo.length, greaterThan(limiteCaracteresExibicao));
      expect(find.byKey(const Key('aviso-cortado')), findsOneWidget);
      expect(_codigoExibido(tester).length, limiteCaracteresExibicao);

      await tester.tap(find.text('Copiar'));
      await tester.pump();
      expect(copiados.single.length, conteudo.length);
      await _esperarAvisosSumirem(tester);
    });

    testWidgets('linha muito longa rola na horizontal sem estourar o layout', (tester) async {
      await _montar(
        tester,
        _codigo(arquivos: [ArquivoCodigo(caminho: 'min.js', conteudo: 'var a=${'1+' * 400}1;\nvar b=2;')]),
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('conteudo-codigo')), findsOneWidget);

      // Rolagem horizontal do código.
      await tester.dragFrom(const Offset(700, 500), const Offset(-400, 0));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('trocar de arquivo recria o painel (rolagem volta ao início)', (tester) async {
      final longo = List.generate(200, (i) => 'linha $i').join('\n');
      await _montar(
        tester,
        _codigo(arquivos: [
          ArquivoCodigo(caminho: 'a.txt', conteudo: longo),
          const ArquivoCodigo(caminho: 'b.txt', conteudo: 'curto'),
        ]),
      );

      ScrollableState rolagemVertical() => tester.state<ScrollableState>(
            find.ancestor(
              of: find.byKey(const Key('conteudo-codigo')),
              matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down),
            ),
          );

      rolagemVertical().position.jumpTo(400);
      await tester.pump();
      expect(rolagemVertical().position.pixels, 400);

      await _selecionar(tester, 'b.txt');
      expect(_codigoExibido(tester), 'curto');

      await _selecionar(tester, 'a.txt');
      expect(_caminhoExibido(tester), 'a.txt');
      expect(rolagemVertical().position.pixels, 0); // painel recriado: voltou ao topo
    });
  });

  group('publicar no GitHub / ver repositório', () {
    testWidgets('sem repositório: "Publicar no GitHub" (e não "Ver repositório")', (tester) async {
      await _montar(tester, _codigo());

      expect(find.byKey(const Key('btn-publicar')), findsOneWidget);
      expect(find.text('Publicar no GitHub'), findsOneWidget);
      expect(find.text('Ver repositório'), findsNothing);
      expect(find.text('Publicar novamente'), findsNothing);
      expect(find.byKey(const Key('info-repositorio')), findsNothing);
      expect(find.byKey(const Key('aviso-publicacao-incompleta')), findsNothing);
    });

    testWidgets('publicado: "Ver repositório" abre a URL e há "Publicar novamente"', (tester) async {
      final abrir = _AbrirUrlFalso();
      await _montar(tester, _codigo(repositorio: repositorioPublicadoDeTeste()), abrirUrl: abrir);

      expect(find.byKey(const Key('btn-publicar')), findsNothing);
      expect(find.text('Publicar no GitHub'), findsNothing);
      expect(find.text('Ver repositório'), findsOneWidget);
      expect(find.text('Publicar novamente'), findsOneWidget);
      expect(find.byKey(const Key('aviso-publicacao-incompleta')), findsNothing);
      // Na barra, só o nome; o resto nos detalhes.
      expect(find.text('maria/loja-virtual'), findsOneWidget);
      expect(find.byKey(const Key('info-repositorio')), findsNothing);
      await tester.tap(find.text('Detalhes'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('info-repositorio'))).data,
        'maria/loja-virtual · privado · branch main · commit a1b2c3d · publicado em ${formatarDataHora(DateTime.utc(2026, 11, 2, 15))}',
      );

      await tester.tap(find.text('Ver repositório'));
      await tester.pump();
      expect(abrir.abertas, [Uri.parse('https://github.com/maria/loja-virtual')]);
    });

    testWidgets('repositório criado SEM commit: aviso + "Publicar novamente" + abrir o repo, sem "Ver repositório"', (tester) async {
      final abrir = _AbrirUrlFalso();
      await _montar(tester, _codigo(repositorio: repositorioIncompletoDeTeste()), abrirUrl: abrir);

      expect(find.byKey(const Key('aviso-publicacao-incompleta')), findsOneWidget);
      expect(find.textContaining('Repositório criado, mas o envio dos arquivos não foi concluído'), findsOneWidget);
      expect(find.text('Publicar novamente'), findsOneWidget);
      expect(find.text('Abrir repositório'), findsOneWidget);
      expect(find.text('Ver repositório'), findsNothing); // não finge que está tudo certo
      expect(find.byKey(const Key('btn-publicar')), findsNothing);
      await tester.tap(find.text('Detalhes'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('info-repositorio'))).data,
        'maria/loja-virtual · privado · envio não concluído · branch main',
      );

      await tester.tap(find.text('Abrir repositório'));
      await tester.pump();
      expect(abrir.abertas, [Uri.parse('https://github.com/maria/loja-virtual')]);
    });

    testWidgets('URL do repositório que não é http(s): "Ver repositório" fica desabilitado e nada é aberto', (tester) async {
      final abrir = _AbrirUrlFalso();
      await _montar(
        tester,
        _codigo(
          repositorio: RepositorioGithub(
            url: 'codigo-fonte://pendente',
            nome: 'x',
            commitSha: 'abc',
          ),
        ),
        abrirUrl: abrir,
      );

      expect(_botaoHabilitado(tester, 'Ver repositório'), isFalse);
      await tester.tap(find.text('Ver repositório'), warnIfMissed: false);
      await tester.pump();
      expect(abrir.abertas, isEmpty);
    });

    testWidgets('com o GitHub Pages ligado: "Ver site" abre o endereço do site', (tester) async {
      final abrir = _AbrirUrlFalso();
      final base = repositorioPublicadoDeTeste(privado: false);
      final comSite = RepositorioGithub(
        url: base.url,
        owner: base.owner,
        nome: base.nome,
        branch: base.branch,
        commitSha: base.commitSha,
        publicadoEm: base.publicadoEm,
        pagesUrl: 'https://maria.github.io/loja-virtual/',
      );
      await _montar(tester, _codigo(repositorio: comSite), abrirUrl: abrir);

      await tester.tap(find.byKey(const Key('btn-ver-site')));
      await tester.pump();
      expect(abrir.abertas, [Uri.parse('https://maria.github.io/loja-virtual/')]);
    });

    testWidgets('sem o Pages: não há "Ver site"', (tester) async {
      await _montar(tester, _codigo(repositorio: repositorioPublicadoDeTeste()));
      expect(find.byKey(const Key('btn-ver-site')), findsNothing);
    });

    testWidgets('projeto com tela: o diálogo de publicar oferece o GitHub Pages', (tester) async {
      await _montar(tester, _codigo(), github: GithubApiFalsa(), aceitaPages: true);
      await _abrirPublicacao(tester, const Key('btn-publicar'));
      expect(find.byKey(const Key('switch-pages')), findsOneWidget);
    });

    testWidgets('projeto do tipo API: o diálogo não oferece o Pages', (tester) async {
      await _montar(tester, _codigo(), github: GithubApiFalsa());
      await _abrirPublicacao(tester, const Key('btn-publicar'));
      expect(find.byKey(const Key('nome-repositorio')), findsOneWidget);
      expect(find.byKey(const Key('switch-pages')), findsNothing);
    });

    testWidgets('falha ao abrir o navegador mostra um SnackBar', (tester) async {
      final abrir = _AbrirUrlFalso()..resultado = false;
      await _montar(tester, _codigo(repositorio: repositorioPublicadoDeTeste()), abrirUrl: abrir);

      await tester.tap(find.text('Ver repositório'));
      await tester.pump();

      expect(find.text('Não foi possível abrir o repositório.'), findsOneWidget);
      await _esperarAvisosSumirem(tester);
    });

    testWidgets('publicar pelo diálogo atualiza o botão para "Ver repositório" sem recarregar', (tester) async {
      final github = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      await _montar(tester, _codigo(), github: github);

      await _abrirPublicacao(tester, const Key('btn-publicar'));

      // Conectado: o formulário já traz o nome sugerido a partir do NOME DO PROJETO.
      expect(find.text('@maria'), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(const Key('nome-repositorio'))).controller!.text, 'loja-virtual');

      await tester.tap(find.text('Publicar'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Publicado!'), findsOneWidget);
      expect(github.publicacoes.single['nomeRepo'], 'loja-virtual');
      expect(github.publicacoes.single['privado'], isTrue);

      await tester.tap(find.text('Fechar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Voltou ao viewer, já com o botão atualizado.
      expect(find.byKey(const Key('btn-publicar')), findsNothing);
      expect(find.text('Ver repositório'), findsOneWidget);
      expect(find.text('Publicar novamente'), findsOneWidget);
      expect(find.textContaining('maria/loja-virtual'), findsWidgets);
    });

    testWidgets('sem nome de projeto, o nome sugerido vem do título do documento', (tester) async {
      final github = GithubApiFalsa();
      await _montar(tester, _codigo(), github: github, nomeProjeto: null);

      await _abrirPublicacao(tester, const Key('btn-publicar'));

      expect(
        tester.widget<TextField>(find.byKey(const Key('nome-repositorio'))).controller!.text,
        'codigo-fonte-loja-virtual',
      );
    });

    testWidgets('fechar o diálogo depois de um erro 502 com repositório criado mostra "envio não concluído"', (tester) async {
      final github = GithubApiFalsa()
        ..publicacoesResposta.add(
          GithubApiException(
            'O GitHub recusou o envio dos arquivos',
            statusCode: 502,
            codigo: 'github_erro',
            repositorioUrl: 'https://github.com/maria/loja-virtual',
          ),
        );
      await _montar(tester, _codigo(), github: github);

      await _abrirPublicacao(tester, const Key('btn-publicar'));
      await tester.tap(find.text('Publicar'));
      await tester.pump();
      await tester.pump();
      expect(find.text('O GitHub recusou o envio dos arquivos'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // O repositório existe no GitHub, mas sem o nosso commit.
      expect(find.byKey(const Key('aviso-publicacao-incompleta')), findsOneWidget);
      expect(find.text('Publicar novamente'), findsOneWidget);
      expect(find.text('Abrir repositório'), findsOneWidget);
      expect(find.text('Ver repositório'), findsNothing);
    });

    testWidgets('"Publicar novamente" abre o diálogo com o repositório existente e envia o nome salvo', (tester) async {
      final github = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      await _montar(tester, _codigo(repositorio: repositorioIncompletoDeTeste()), github: github);

      await _abrirPublicacao(tester, const Key('btn-publicar-novamente'));

      // Nome do repositório existente, somente leitura (o backend o ignora, mas exige o campo).
      final campo = tester.widget<TextField>(find.byKey(const Key('nome-repositorio')));
      expect(campo.controller!.text, 'loja-virtual');
      expect(campo.enabled, isFalse);
      expect(find.byKey(const Key('switch-privado')), findsNothing);

      await tester.tap(find.text('Publicar'));
      await tester.pump();
      await tester.pump();

      expect(github.publicacoes.single['nomeRepo'], 'loja-virtual');
      expect(find.text('Publicado!'), findsOneWidget);

      await tester.tap(find.text('Fechar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Agora o repositório está publicado de verdade: some o aviso de envio incompleto.
      expect(find.byKey(const Key('aviso-publicacao-incompleta')), findsNothing);
      expect(find.text('Ver repositório'), findsOneWidget);
    });
  });

  group('layout estreito', () {
    testWidgets('a árvore vira lista colapsável: abre pelo seletor e fecha ao escolher um arquivo', (tester) async {
      await _montar(tester, _codigo(), tamanho: const Size(390, 800));

      expect(find.byKey(const Key('seletor-arquivos')), findsOneWidget);
      expect(find.byKey(const Key('arvore-arquivos')), findsNothing);
      expect(_caminhoExibido(tester), 'README.md');

      await tester.tap(find.byKey(const Key('seletor-arquivos')));
      await tester.pump();
      expect(find.byKey(const Key('arvore-arquivos')), findsOneWidget);

      // A lista é pequena: recolhe a pasta "src" para o arquivo aparecer.
      await tester.tap(find.byKey(const Key('no-src')));
      await tester.pump();

      await _selecionar(tester, 'package.json');
      expect(find.byKey(const Key('arvore-arquivos')), findsNothing); // fechou sozinho
      expect(_caminhoExibido(tester), 'package.json');
      expect(_codigoExibido(tester), '{\n  "name": "loja"\n}');
    });

    testWidgets('não estoura em 360 px, nem com o resumo da arquitetura aberto e a árvore expandida', (tester) async {
      await _montar(tester, _codigo(repositorio: repositorioIncompletoDeTeste()), tamanho: const Size(360, 640));
      expect(tester.takeException(), isNull);

      // Os detalhes rolam por conta própria quando ficam altos.
      await tester.tap(find.text('Detalhes'));
      await tester.pumpAndSettle();
      expect(find.text('Resumo da arquitetura'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Código'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('seletor-arquivos')));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('em 800 px de largura já usa o layout largo (árvore à esquerda)', (tester) async {
      await _montar(tester, _codigo(), tamanho: const Size(800, 700));

      expect(find.byKey(const Key('arvore-arquivos')), findsOneWidget);
      expect(find.byKey(const Key('seletor-arquivos')), findsNothing);
    });

    testWidgets('em 799 px usa o layout estreito', (tester) async {
      await _montar(tester, _codigo(), tamanho: const Size(799, 700));

      expect(find.byKey(const Key('arvore-arquivos')), findsNothing);
      expect(find.byKey(const Key('seletor-arquivos')), findsOneWidget);
    });
  });

  group('documento sem arquivos', () {
    testWidgets('mostra mensagens vazias em vez de quebrar', (tester) async {
      await _montar(tester, const CodigoFonte(titulo: 'Vazio'));

      expect(find.text('Nenhum arquivo para exibir.'), findsOneWidget);
      expect(find.text('Nenhum arquivo.'), findsOneWidget);
      expect(find.byKey(const Key('btn-publicar')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
