import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/Card_Projeto.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'apoio.dart';

// Hover no card (o tipo vira editar/excluir), hover na ação (abre a dica)
// e troca de tela: antes quebrava com `_dependents.isEmpty`.
void main() {
  if (!temFontes) {
    test('hover dos cards', () {}, skip: 'Rode: dart run tool/baixar_fontes_teste.dart');
    return;
  }
  setUpAll(carregarFontes);

  testWidgets('hover nos cards e troca de tela sem erro', (tester) async {
    await http.runWithClient(() async {
      await prepararAmbiente(logado: true);
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final coletor = ColetorErros()..iniciar();
      try {
        await tester.pumpWidget(appCompleto());
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        final mouse =
            await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);

        for (var volta = 0; volta < 3; volta++) {
          navigatorKey.currentState!
              .pushNamedAndRemoveUntil(RotasApp.projetos, (_) => false);
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 120));
          }
          final card = find.byType(ProjectCard).first;
          await mouse.moveTo(tester.getCenter(card));
          await tester.pump(const Duration(milliseconds: 300));
          // Entra e sai rápido (troca interrompida no meio do fade).
          for (var k = 0; k < 3; k++) {
            await mouse.moveTo(const Offset(5, 700));
            await tester.pump(const Duration(milliseconds: 50));
            await mouse.moveTo(tester.getCenter(card));
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pump(const Duration(milliseconds: 300));
          final editar = find.byTooltip('Editar').first;
          await mouse.moveTo(tester.getCenter(editar));
          await tester.pump(const Duration(milliseconds: 600));
          // Sai do card no meio do fade e troca de tela.
          await mouse.moveTo(const Offset(5, 700));
          await tester.pump(const Duration(milliseconds: 60));
          navigatorKey.currentState!.pushNamedAndRemoveUntil(
              volta.isEven ? RotasApp.clientes : RotasApp.tecnologias,
              (_) => false);
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 120));
          }
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      } finally {
        coletor.parar();
      }
      expect(coletor.erros, isEmpty);
    }, clienteApi);
  });
}
