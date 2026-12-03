import 'dart:convert';
import 'dart:io';

import 'package:fabrica_software_app/screens/Documento/components/diagrama_mermaid_view.dart';
import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _montar(WidgetTester tester, {Size tamanho = const Size(1400, 900)}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final png = File('test/responsividade/diagrama_teste.png').readAsBytesSync();
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => LayoutPrincipal(child: child),
    home: DiagramaMermaidView(
      nomeArquivo: 'Diagrama de Casos de Uso',
      conteudo: {
        'titulo': 'Diagrama de Casos de Uso - Sistema veterinário',
        'atores': ['Recepcionista', 'Veterinário'],
        'mermaid': 'flowchart LR\n  A --- B',
        'imagem_base64': base64Encode(png),
      },
    ),
  ));
  await tester.pump();
}

String _zoom(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('zoom-porcentagem'))).data!;

void main() {
  testWidgets('o código Mermaid não aparece na tela; o botão copia', (tester) async {
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copiado = (call.arguments as Map)['text'] as String;
      return null;
    });
    await _montar(tester);
    expect(find.textContaining('flowchart'), findsNothing);
    expect(find.text('Recepcionista'), findsOneWidget);

    await tester.tap(find.byKey(const Key('copiar-mermaid')));
    await tester.pump();
    expect(copiado, 'flowchart LR\n  A --- B');
    await tester.pump(const Duration(seconds: 6)); // o aviso some
  });

  testWidgets('começa inteiro (100%); +, − e ajustar à tela', (tester) async {
    await _montar(tester);
    expect(_zoom(tester), '100%');
    await tester.tap(find.byKey(const Key('zoom-mais')));
    await tester.pump();
    expect(_zoom(tester), '125%');
    await tester.tap(find.byKey(const Key('zoom-mais')));
    await tester.pump();
    expect(_zoom(tester), '156%');
    await tester.tap(find.byKey(const Key('zoom-ajustar')));
    await tester.pump();
    expect(_zoom(tester), '100%');
    await tester.tap(find.byKey(const Key('zoom-menos')));
    await tester.pump();
    expect(_zoom(tester), '80%');
  });

  testWidgets('a lupa segue o mouse e some ao desligar', (tester) async {
    await _montar(tester);
    await tester.tap(find.byKey(const Key('zoom-lupa')));
    await tester.pump();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byKey(const Key('imagem-diagrama'))));
    await tester.pump();
    expect(find.byKey(const Key('lupa-diagrama')), findsOneWidget);

    await tester.tap(find.byKey(const Key('zoom-lupa')));
    await tester.pump();
    expect(find.byKey(const Key('lupa-diagrama')), findsNothing);
  });

  testWidgets('no celular cabe sem estourar', (tester) async {
    await _montar(tester, tamanho: const Size(360, 640));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('imagem-diagrama')), findsOneWidget);
  });
}
