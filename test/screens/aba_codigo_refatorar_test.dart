import 'package:fabrica_software_app/models/documento.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/aba_codigo_projeto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Documento _versao() => Documento(
      id: 42,
      projetoId: 7,
      tipo: 'Código-Fonte',
      nomeDoArquivo: 'Código-Fonte - Loja',
      arquivoUrl: 'codigo-fonte://pendente',
    );

Future<void> _montar(WidgetTester tester, {ValueChanged<Documento>? aoRefatorar}) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final versao = _versao();
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: AbaCodigoProjeto(
        versoes: [versao],
        selecionado: versao,
        nomeProjeto: 'Loja',
        aoSelecionar: (_) {},
        aoGerar: () {},
        aoTelaCheia: (_) {},
        aoExcluir: (_) {},
        aoRefatorar: aoRefatorar,
        // Sem conteúdo: a aba mostra o aviso com as mesmas ações.
        carregarConteudo: (_) async => null,
      ),
    ),
  ));
  await tester.pump();
}

void main() {
  testWidgets('"Refatorar com IA" chama a refatoração da versão aberta', (tester) async {
    Documento? refatorada;
    await _montar(tester, aoRefatorar: (d) => refatorada = d);

    await tester.tap(find.byKey(const Key('refatorar-codigo')));
    await tester.pump();

    expect(refatorada?.id, 42);
  });

  testWidgets('sem a ação, o botão não aparece', (tester) async {
    await _montar(tester);
    expect(find.byKey(const Key('refatorar-codigo')), findsNothing);
    expect(find.text('Gerar nova versão'), findsOneWidget);
  });
}
