import 'dart:convert';

import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/screens/Documento/Visualizar_Documento_Screen.dart';
import 'package:fabrica_software_app/screens/Documento/components/campo_leve.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _doc() => {
      'titulo': 'Documento',
      'secoes': [
        {
          'titulo': 'Stack',
          'nivel': 1,
          'conteudo': 'Texto da seção',
          'itens': ['TypeScript + Vite, React Router, TanStack Query, React Hook Form + Zod, Tailwind CSS'],
          'subsecoes': [],
        },
      ],
      'tabelas': [],
      'conclusao': 'Fim',
    };

Finder _naFolha(String texto) => find.descendant(
    of: find.byType(CampoLeve), matching: find.text(texto, findRichText: true));

EditableText? _focado(WidgetTester tester) {
  final f = find.byWidgetPredicate((w) => w is EditableText && w.focusNode.hasFocus);
  return f.evaluate().isEmpty ? null : tester.widget<EditableText>(f);
}

Future<void> _montar(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'auth_token': 't'});
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    builder: (c, child) => LayoutPrincipal(child: child),
    home: const VisualizarDocumentoScreen(documentoId: 9, nomeArquivo: 'D', arquivoUrl: 'x'),
  ));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _fim(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 3));
}

http.Client _api() => MockClient((r) async => http.Response.bytes(
    utf8.encode(jsonEncode({'conteudo_json': _doc()})), 200,
    headers: {'content-type': 'application/json; charset=utf-8'}));

void main() {
  testWidgets('antes do clique é texto; o clique abre o campo com o cursor no ponto', (tester) async {
    await http.runWithClient(() async {
      await _montar(tester);
      expect(find.descendant(of: find.byType(CampoLeve), matching: find.byType(EditableText)),
          findsNothing, reason: 'nenhum campo montado antes do clique');

      final texto = _naFolha('Texto da seção');
      await tester.tapAt(tester.getTopLeft(texto) + const Offset(2, 8));
      await tester.pump();
      await tester.pump();
      final campo = _focado(tester);
      expect(campo, isNotNull);
      expect(campo!.controller.text, 'Texto da seção');
      expect(campo.controller.selection.baseOffset, 0, reason: 'clicou no começo');
      await _fim(tester);
    }, _api);
  });

  testWidgets('Enter no título vai para o texto; Enter no tópico cria outro; Backspace vazio apaga', (tester) async {
    await http.runWithClient(() async {
      await _montar(tester);
      await tester.tap(_naFolha('Stack'));
      await tester.pump();
      await tester.pump();
      expect(_focado(tester)!.controller.text, 'Stack');

      // Enter no título: o cursor vai para o texto da seção.
      tester.testTextInput.enterText('Stack\n');
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(_focado(tester)!.controller.text, 'Texto da seção');

      // Tópico longo agora quebra linha (antes cortava o começo).
      final topico = _naFolha('TypeScript + Vite, React Router, TanStack Query, React Hook Form + Zod, Tailwind CSS');
      expect(topico, findsOneWidget);
      await tester.tap(topico);
      await tester.pump();
      await tester.pump();
      final antes = find.byType(CampoLeve).evaluate().length;
      tester.testTextInput.enterText('${_focado(tester)!.controller.text}\n');
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.byType(CampoLeve).evaluate().length, antes + 1, reason: 'novo tópico');
      expect(_focado(tester)!.controller.text, '', reason: 'cursor no tópico novo');

      // Backspace no tópico vazio: apaga e volta ao anterior.
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.byType(CampoLeve).evaluate().length, antes);
      expect(_focado(tester)!.controller.text, startsWith('TypeScript'));
      await _fim(tester);
    }, _api);
  });
}
