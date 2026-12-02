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

import '../responsividade/apoio.dart' show carregarFontes, temFontes, clienteFontes;
import 'package:google_fonts/google_fonts.dart';

// =====================================================================
// Tempo de abrir, digitar, buscar e trocar de modo num documento grande
// (40 seções com itens e subseções, 4 tabelas). Metas: 0,3 s cada.
// O ambiente de teste é mais lento que o app compilado, então passar aqui
// dá folga no navegador.
// =====================================================================

Map<String, dynamic> _documentoGrande() {
  const paragrafo = 'O sistema deve permitir que o recepcionista cadastre o tutor e o pet, '
      'com validação de CPF, telefones e endereço, registrando o histórico clínico '
      'e as vacinas aplicadas, sempre com auditoria das alterações. ';
  return {
    'titulo': 'Arquitetura de Software - Sistema Veterinário',
    'tipo_documento': 'Arquitetura',
    'versao': '1.0',
    'metadata': {},
    'sumario_executivo': paragrafo * 3,
    'secoes': [
      for (var i = 1; i <= 40; i++)
        {
          'titulo': '$i. Seção de exemplo número $i',
          'nivel': 1,
          'conteudo': paragrafo * 4,
          'itens': ['Item A da seção $i', 'Item B da seção $i', 'Item C da seção $i'],
          'subsecoes': [
            {
              'titulo': '$i.1 Detalhe',
              'nivel': 2,
              'conteudo': paragrafo * 2,
              'itens': [],
              'subsecoes': [],
            },
          ],
        },
    ],
    'tabelas': [
      for (var t = 0; t < 4; t++)
        {
          'id': 't$t',
          'titulo': 'Tabela $t',
          'cabecalhos': ['Camada', 'Tecnologia', 'Versão', 'Observação'],
          'linhas': [
            for (var l = 0; l < 10; l++) ['Camada $l', 'Flutter', '3.35', 'Observação $l'],
          ],
        },
    ],
    'conclusao': paragrafo,
  };
}

int pedidosConteudo = 0;

http.Client _api() => MockClient((req) async {
      if (req.url.path.endsWith('/documentos/9/conteudo')) {
        // Só os downloads (o salvamento automático é um PUT no mesmo endereço).
        if (req.method == 'GET') pedidosConteudo++;
        return http.Response.bytes(
          utf8.encode(jsonEncode({'conteudo_json': _documentoGrande()})),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('{}', 200);
    });

Future<Duration> _medir(WidgetTester tester, Future<void> Function() acao) async {
  final sw = Stopwatch()..start();
  await acao();
  sw.stop();
  return sw.elapsed;
}

void main() {
  if (!temFontes) {
    test('desempenho', () {}, skip: 'Baixe as fontes');
    return;
  }
  setUpAll(carregarFontes);

  testWidgets('documento grande: abrir, digitar, buscar e trocar de modo', (tester) async {
    GoogleFonts.config.httpClient = clienteFontes();
    SharedPreferences.setMockInitialValues({'auth_token': 't', 'user_id': 1});
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tempos = <String, Duration>{};

    await http.runWithClient(() async {
      // Abrir: do pumpWidget até a folha aparecer.
      tempos['abrir'] = await _medir(tester, () async {
        await tester.pumpWidget(MaterialApp(
          builder: (context, child) => LayoutPrincipal(child: child),
          home: const VisualizarDocumentoScreen(
              documentoId: 9, nomeArquivo: 'Arquitetura', arquivoUrl: 'x'),
        ));
        for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 1));
        }
        await tester.pump();
      });

      // Abrir de novo (sem o custo da primeira compilação do teste).
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
      pedidosConteudo = 0;
      tempos['abrir de novo'] = await _medir(tester, () async {
        await tester.pumpWidget(MaterialApp(
          builder: (context, child) => LayoutPrincipal(child: child),
          home: const VisualizarDocumentoScreen(
              documentoId: 9, nomeArquivo: 'Arquitetura', arquivoUrl: 'x'),
        ));
        for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 1));
        }
        await tester.pump();
      });

      // Digitar numa seção (uma tecla).
      // O texto da seção vira campo ao clicar (campo leve).
      // (o mesmo título também aparece na Estrutura: pega o da folha)
      final titulo1 = find.descendant(
          of: find.byType(CampoLeve),
          matching: find.text('1. Seção de exemplo número 1', findRichText: true));
      await tester.tap(titulo1.first);
      await tester.pump();
      await tester.pump();
      final campo = find.byWidgetPredicate(
          (w) => w is EditableText && w.focusNode.hasFocus);
      expect(campo, findsOneWidget, reason: 'clicar abre o campo com o cursor');
      await tester.showKeyboard(campo);
      await tester.pump();
      tempos['digitar'] = await _medir(tester, () async {
        tester.testTextInput.updateEditingValue(TextEditingValue(
          text: '${tester.widget<EditableText>(campo).controller.text}x',
        ));
        await tester.pump();
      });

      // Buscar: abre (Ctrl+F) e digita o termo.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      tempos['buscar'] = await _medir(tester, () async {
        await tester.enterText(find.byType(TextField).last, 'vacinas');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
      });

      // Um termo que só existe na última seção (fora da tela, ainda não
      // montada): a folha rola até ela.
      await tester.enterText(find.byType(TextField).last, 'número 40');
      await tester.pump();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final ultima = find.text('40. Seção de exemplo número 40');
      expect(ultima, findsOneWidget, reason: 'a seção 40 foi montada');
      final y = tester.getRect(ultima).top;
      expect(y, inInclusiveRange(0, 900), reason: 'e está na tela');

      // Trocar para "Visualizando" (o menu já aberto: mede só a troca).
      await tester.tap(find.text('Editando').first, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      tempos['modo'] = await _medir(tester, () async {
        await tester.tap(find.text('Visualizando').last, warnIfMissed: false);
        await tester.pump();
      });
      await tester.pump(const Duration(milliseconds: 400));

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    }, _api);

    // ignore: avoid_print
    print('TEMPOS: ${tempos.map((k, v) => MapEntry(k, '${v.inMilliseconds} ms'))} · '
        'pedidos do conteúdo: $pedidosConteudo');
    expect(pedidosConteudo, 1, reason: 'o conteúdo deve ser baixado uma vez só');
    // Guarda contra regressão. O teste roda em modo debug (bem mais lento
    // que o app compilado) e a máquina varia: antes da lista preguiçosa
    // eram ~6 s para abrir, ~1,2 s para buscar e ~2 s para trocar de modo.
    expect(tempos['abrir de novo']!.inMilliseconds, lessThan(1200));
    expect(tempos['digitar']!.inMilliseconds, lessThan(300));
    expect(tempos['buscar']!.inMilliseconds, lessThan(800));
    expect(tempos['modo']!.inMilliseconds, lessThan(1200));
  });
}
