import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/Modal_novo_projeto.dart';
import 'package:fabrica_software_app/config/projeto_dto.dart';
import 'package:fabrica_software_app/models/projeto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../responsividade/apoio.dart';

// "Editar projeto": a conclusão é um botão que liga/desliga e usa a data do
// computador (no lugar do calendário de "Término real").
void main() {
  if (!temFontes) {
    test('concluir projeto', () {}, skip: 'Baixe as fontes');
    return;
  }
  setUpAll(carregarFontes);

  testWidgets('ligar marca concluído com a data de hoje; desligar tira', (tester) async {
    await http.runWithClient(() async {
      await prepararAmbiente(logado: true);
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(appCompleto());
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      final projeto = Projeto.fromJson((rotasApi['/projetos'] as List).first);
      expect(projeto.dataFinal, isNull);
      abrirModalNovoProjeto(navigatorKey.currentContext!, projeto: projeto);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }

      final botao = find.byKey(const Key('botao-conclusao'));
      for (var i = 0; i < 6 && botao.evaluate().isEmpty; i++) {
        // O botão fica na parte de planejamento: rola até ela.
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -400));
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(find.text('Marcar como concluído'), findsOneWidget);
      expect(find.text('Término real'), findsNothing);

      await tester.ensureVisible(botao);
      await tester.tap(botao);
      await tester.pump();
      final hoje = DateTime.now();
      expect(projetoDraft.dataFinal, DateTime(hoje.year, hoje.month, hoje.day));
      expect(find.text('Projeto concluído'), findsOneWidget);

      await tester.tap(botao);
      await tester.pump();
      expect(projetoDraft.dataFinal, isNull);

      CamadaModal.fechar();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    }, clienteApi);
  });
}
