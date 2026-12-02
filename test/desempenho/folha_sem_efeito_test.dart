import 'dart:convert';

import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/screens/Documento/Visualizar_Documento_Screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _doc() => {
      'titulo': 'Doc',
      'secoes': [
        for (var i = 1; i <= 30; i++)
          {'titulo': '$i. Seção', 'nivel': 1, 'conteudo': 'Texto ' * 80, 'itens': [], 'subsecoes': []},
      ],
      'tabelas': [],
      'conclusao': 'Fim',
    };

void main() {
  testWidgets('rolar a folha não tem efeito de entrada', (tester) async {
    SharedPreferences.setMockInitialValues({'auth_token': 't'});
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
        builder: (c, child) => LayoutPrincipal(child: child),
        home: const VisualizarDocumentoScreen(documentoId: 9, nomeArquivo: 'D', arquivoUrl: 'x'),
      ));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.drag(find.byType(ListView).first, const Offset(0, -1500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      // Nenhum campo da folha anima a dica ao entrar na tela (fade).
      final comFade = find.byWidgetPredicate((w) =>
          w is AnimatedOpacity && w.duration > Duration.zero);
      expect(comFade, findsNothing,
          reason: 'as partes que entram na tela ao rolar devem aparecer sem efeito');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    }, () => MockClient((r) async => http.Response.bytes(
        utf8.encode(jsonEncode({'conteudo_json': _doc()})), 200,
        headers: {'content-type': 'application/json; charset=utf-8'})));
  });
}
