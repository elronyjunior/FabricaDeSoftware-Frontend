import 'dart:io';

import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/Modal_novo_projeto.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/filtro.dart';
import 'package:fabrica_software_app/models/projeto.dart';
import 'package:fabrica_software_app/screens/Documento/Visualizar_Documento_Screen.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/visualizador_Projetos_Screen.dart';
import 'package:fabrica_software_app/screens/Treinamentos/ControlePresencaScreen.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/painel_requisito.dart';
import 'package:fabrica_software_app/services/requisitos_projeto_service.dart';
import 'package:fabrica_software_app/screens/Documento/Gerar_Codigo_Modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'apoio.dart';

// =====================================================================
// Abre cada tela em tamanhos de celular, tablet e computador (inclusive
// janelas baixas) e falha se algum layout estourar. Os erros vão para
// build/responsividade.txt com o tamanho e a tela.
//
// Rodar: flutter test test/responsividade
// =====================================================================

const tamanhos = <String, Size>{
  'celular pequeno 360x640': Size(360, 640),
  'celular 390x844': Size(390, 844),
  'tablet retrato 768x1024': Size(768, 1024),
  'tablet paisagem 1024x768': Size(1024, 768),
  'notebook 1280x720': Size(1280, 720),
  'notebook 1366x768': Size(1366, 768),
  'notebook com zoom 1536x730': Size(1536, 730),
  'janela baixa 1920x700': Size(1920, 700),
  'monitor 1920x1080': Size(1920, 1080),
  'monitor largo 2560x1080': Size(2560, 1080),
};

final telasLogado = <String, Widget Function()?>{
  RotasApp.projetos: null,
  RotasApp.equipes: null,
  RotasApp.relatorios: null,
  RotasApp.usuarios: null,
  RotasApp.clientes: null,
  RotasApp.tecnologias: null,
  RotasApp.recursos: null,
  RotasApp.perfil: null,
  '/visualizar-projeto': () => VisualizarProjetoScreen(
      projeto: Projeto.fromJson((rotasApi['/projetos'] as List).first)),
  '/documento': () => const VisualizarDocumentoScreen(
      documentoId: 9, nomeArquivo: 'Arquitetura de Software', arquivoUrl: 'x'),
  '/presenca': () => const ControlePresencaScreen(
      treinamentoId: 1,
      tituloTreinamento: 'Onboarding do portal para atendentes'),
  '/pagina-inexistente': null,
};

const telasDeslogado = [
  RotasApp.login,
  RotasApp.cadastro,
  RotasApp.recuperarSenha
];

final relatorio = <String>[];

Future<void> abrir(
    WidgetTester tester, String rota, Widget Function()? tela) async {
  final nav = navigatorKey.currentState!;
  if (tela == null) {
    nav.pushNamedAndRemoveUntil(rota, (_) => false);
  } else {
    nav.pushNamedAndRemoveUntil(RotasApp.projetos, (_) => false);
    await tester.pump();
    nav.push(MaterialPageRoute(builder: (_) => tela()));
  }
  // Dados chegam, fontes carregam, animações terminam.
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _esperar(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Painéis por cima das telas: Novo projeto (todas as abas), filtro de
/// projetos e os painéis de cadastro das gestões.
Future<void> _paineis(
    WidgetTester tester, ColetorErros coletor, String tam) async {
  void anotar(int antes, String onde) {
    for (final erro in coletor.erros.skip(antes).toSet()) {
      relatorio.add('$tam | $onde | $erro');
    }
  }

  navigatorKey.currentState!
      .pushNamedAndRemoveUntil(RotasApp.projetos, (_) => false);
  await _esperar(tester);
  var antes = coletor.erros.length;
  abrirModalNovoProjeto(navigatorKey.currentContext!);
  await _esperar(tester);
  anotar(antes, 'Novo projeto: Informações');
  for (final aba in [
    'Requisitos',
    'Casos de uso',
    'Equipe & recursos',
    'Planejamento'
  ]) {
    final alvo = find.text(aba);
    if (alvo.evaluate().isEmpty) continue;
    antes = coletor.erros.length;
    await tester.tap(alvo.last, warnIfMissed: false);
    await _esperar(tester);
    anotar(antes, 'Novo projeto: $aba');
  }
  CamadaModal.fechar();
  await _esperar(tester);

  antes = coletor.erros.length;
  final filtro = find.byType(BotaoFiltro);
  if (filtro.evaluate().isNotEmpty) {
    await tester.tap(filtro.first, warnIfMissed: false);
    await _esperar(tester);
    anotar(antes, 'Filtro de projetos');
    CamadaModal.fechar();
    await _esperar(tester);
  }

  // Gerar código, com os requisitos abertos ao lado.
  antes = coletor.erros.length;
  mostrarDialogo(
    context: navigatorKey.currentContext!,
    builder: (_) => ModalGerarCodigoIA(
      projetoId: 1,
      requisitos: [
        for (final r in rotasApi['/requisitos-projeto/projeto/1'] as List)
          RequisitoDoProjeto.daLinha(r as Map<String, dynamic>)
      ],
    ),
  );
  await _esperar(tester);
  final ver = find.byKey(const Key('ver-requisitos'));
  if (ver.evaluate().isNotEmpty) {
    await tester.ensureVisible(ver);
    await tester.tap(ver, warnIfMissed: false);
    await _esperar(tester);
  }
  anotar(antes, 'Gerar código');
  CamadaModal.fechar();
  await _esperar(tester);

  // Painel do requisito (editar).
  antes = coletor.erros.length;
  abrirPainelRequisito(navigatorKey.currentContext!,
      projetoId: 1,
      modo: ModoRequisito.editar,
      requisito: RequisitoDoProjeto.daLinha(
          (rotasApi['/requisitos-projeto/projeto/1'] as List).first
              as Map<String, dynamic>));
  await _esperar(tester);
  anotar(antes, 'Editar requisito');
  CamadaModal.fechar();
  await _esperar(tester);

  // Confirmação de exclusão (os botões estouravam no celular).
  antes = coletor.erros.length;
  mostrarDialogo(
    context: navigatorKey.currentContext!,
    builder: (_) => ConfirmacaoIdv(
      titulo: 'Remover seção',
      mensagem: 'Esta seção e tudo o que estiver dentro dela serão removidos.',
      rotuloAcao: 'Remover seção',
      aoConfirmar: () {},
    ),
  );
  await _esperar(tester);
  anotar(antes, 'Confirmação de exclusão');
  navigatorKey.currentState!.pop();
  await _esperar(tester);

  for (final (rota, botao) in [
    (RotasApp.clientes, 'Novo Cliente'),
    (RotasApp.recursos, 'Novo Recurso'),
    (RotasApp.usuarios, 'Novo Usuário'),
    (RotasApp.tecnologias, 'Nova Tecnologia'),
  ]) {
    navigatorKey.currentState!.pushNamedAndRemoveUntil(rota, (_) => false);
    await _esperar(tester);
    final alvo = find.text(botao);
    if (alvo.evaluate().isEmpty) continue;
    antes = coletor.erros.length;
    await tester.tap(alvo.first, warnIfMissed: false);
    await _esperar(tester);
    anotar(antes, botao);
    CamadaModal.fechar();
    await _esperar(tester);
  }
}

/// Abas do projeto (cada uma tem tabela, indicadores e ações).
Future<void> _abasProjeto(
    WidgetTester tester, ColetorErros coletor, String tam) async {
  for (final aba in [
    'Requisitos',
    'Tecnologias',
    'Recursos',
    'Testes',
    'Artefatos',
    'Código',
    'Treinamentos'
  ]) {
    final alvo = find.text(aba);
    if (alvo.evaluate().isEmpty) continue;
    final antes = coletor.erros.length;
    await tester.ensureVisible(alvo.first);
    await tester.pump();
    await tester.tap(alvo.first, warnIfMissed: false);
    await _esperar(tester);
    for (final erro in coletor.erros.skip(antes).toSet()) {
      relatorio.add('$tam | Projeto: $aba | $erro');
    }
  }
}

void testar(String grupo, {required bool logado, required bool escuro}) {
  for (final t in tamanhos.entries) {
    testWidgets('$grupo · ${t.key}', (tester) async {
      final inicio = relatorio.length;
      await http.runWithClient(() async {
        await prepararAmbiente(logado: logado, escuro: escuro);
        tester.view.physicalSize = t.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final coletor = ColetorErros()..iniciar();
        try {
          await tester.pumpWidget(appCompleto());
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          final telas =
              logado ? telasLogado : {for (final r in telasDeslogado) r: null};
          for (final e in telas.entries) {
            final antes = coletor.erros.length;
            await abrir(tester, e.key, e.value);
            for (final erro in coletor.erros.skip(antes).toSet()) {
              relatorio.add('${t.key} | ${e.key} | $erro');
            }
            if (e.key == '/visualizar-projeto') {
              await _abasProjeto(tester, coletor, t.key);
            }
          }
          if (logado) await _paineis(tester, coletor, t.key);
          // Fecha tudo: timers e animações pendentes.
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 2));
        } finally {
          coletor.parar();
        }
      }, clienteApi);
      expect(relatorio.skip(inicio).toList(), isEmpty,
          reason: 'Layout estourou (detalhes em build/responsividade.txt)');
    });
  }
}

void main() {
  if (!temFontes) {
    test('responsividade', () {},
        skip: 'Rode: dart run tool/baixar_fontes_teste.dart');
    return;
  }
  setUpAll(carregarFontes);
  tearDownAll(() {
    Directory('build').createSync(recursive: true);
    File('build/responsividade.txt').writeAsStringSync(relatorio.join('\n'));
    // ignore: avoid_print
    print('\n${relatorio.length} erros de layout (build/responsividade.txt)');
  });
  testar('deslogado', logado: false, escuro: false);
  testar('logado claro', logado: true, escuro: false);
  testar('logado escuro', logado: true, escuro: true);
}
