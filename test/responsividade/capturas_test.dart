import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'apoio.dart';
import 'telas_test.dart' show telasLogado, abrir;

// =====================================================================
// Tira um PNG de cada tela em celular e tablet (build/capturas/), para
// conferir a UX à mão. Não roda por padrão:
//   $env:CAPTURAS=1; flutter test test/responsividade/capturas_test.dart
// =====================================================================

const _tamanhos = {'celular': Size(390, 844), 'tablet': Size(768, 1024)};

Future<void> _carregarIcones() async {
  // Pastas tiradas do package_config e do FLUTTER_ROOT (sem caminho fixo).
  final config = File('.dart_tool/package_config.json').readAsStringSync();
  final raizFa = RegExp(r'"rootUri": "file:///([^"]*font_awesome_flutter[^"]*)"')
          .firstMatch(config)
          ?.group(1) ??
      '';
  final fa = '$raizFa/lib/fonts';
  final flutter = Platform.environment['FLUTTER_ROOT'] ?? '';
  final fontes = {
    'packages/font_awesome_flutter/FontAwesomeSolid':
        '$fa/Font-Awesome-7-Free-Solid-900.otf',
    'packages/font_awesome_flutter/FontAwesomeRegular':
        '$fa/Font-Awesome-7-Free-Regular-400.otf',
    'packages/font_awesome_flutter/FontAwesomeBrands':
        '$fa/Font-Awesome-7-Brands-Regular-400.otf',
    'MaterialIcons':
        '$flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  };
  for (final e in fontes.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    await (FontLoader(e.key)
          ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
        .load();
  }
}

Future<void> _salvar(WidgetTester tester, String nome) async {
  final raiz = tester.binding.rootElement!.renderObject!;
  RenderObject? alvo = raiz;
  while (alvo != null && alvo is! RenderRepaintBoundary) {
    RenderObject? filho;
    alvo.visitChildren((c) => filho ??= c);
    alvo = filho;
  }
  final limite = alvo as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final img = await limite.toImage(pixelRatio: 1);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory('build/capturas').createSync(recursive: true);
    File('build/capturas/$nome.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  if (!temFontes || Platform.environment['CAPTURAS'] != '1') {
    test('capturas', () {}, skip: 'Use CAPTURAS=1');
    return;
  }
  setUpAll(() async {
    await carregarFontes();
    await _carregarIcones();
  });
  final escuro = Platform.environment['ESCURO'] == '1';
  final filtro = Platform.environment['TELAS'];
  for (final t in _tamanhos.entries) {
    testWidgets('capturas ${t.key}', (tester) async {
      await http.runWithClient(() async {
        await prepararAmbiente(logado: true, escuro: escuro);
        tester.view.physicalSize = t.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(RepaintBoundary(child: appCompleto()));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        for (final e in telasLogado.entries) {
          final nome = e.key.replaceAll('/', '');
          if (filtro != null && !filtro.split(',').contains(nome)) continue;
          await abrir(tester, e.key, e.value);
          await _salvar(tester, '${t.key}-$nome');
          if (e.key == '/visualizar-projeto') {
            for (final aba in ['Testes', 'Artefatos', 'Treinamentos']) {
              final alvo = find.text(aba);
              if (alvo.evaluate().isEmpty) continue;
              await tester.ensureVisible(alvo.first);
              await tester.pump();
              await tester.tap(alvo.first, warnIfMissed: false);
              for (var i = 0; i < 6; i++) {
                await tester.pump(const Duration(milliseconds: 120));
              }
              await _salvar(tester, '${t.key}-$nome-${aba.toLowerCase()}');
            }
          }
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      }, clienteApi);
    });
  }
}
