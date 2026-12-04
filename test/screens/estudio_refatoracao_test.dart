// Assistente IA do estúdio = refatoração com IA: pedido na conversa, revisão
// (aviso de regra ou diff) no lugar do código, aceite total/parcial, recusa,
// cópia de trabalho na tela e "Salvar versão".
import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/refatoracao.dart';
import 'package:fabrica_software_app/screens/Documento/components/Codigo_Fonte_Viewer.dart';
import 'package:fabrica_software_app/screens/Documento/estudio/refatoracao_estudio.dart';
import 'package:fabrica_software_app/services/refatoracao_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// API falsa: herda o polling REAL de RefatoracaoApi; o "servidor" responde
/// o que o teste roteirizar.
class _ApiFalsa extends RefatoracaoApi {
  final List<MudancaAceita> mudancas = [];

  /// Status devolvidos pelas consultas do pedido, em ordem (o último se repete).
  final List<PedidoRefatoracao> respostas = [];
  int consultas = 0;

  /// Conteúdo de cada arquivo na cópia de trabalho do servidor.
  final Map<String, String> arquivos = {'lib/main.dart': 'void main() { print("nova"); }\n'};

  final List<String> pedidos = [];
  final List<Object> selecoes = [];
  final List<String> chamadas = [];
  bool? publicou;
  int sessoesAbertas = 0;

  @override
  Duration get intervaloPolling => const Duration(milliseconds: 10);

  EstadoRefatoracao _estado() => EstadoRefatoracao(
        sessaoId: 's1',
        arquivos: const [ArquivoSessao(caminho: 'lib/main.dart', linguagem: 'dart')],
        mudancas: List.of(mudancas),
      );

  @override
  Future<SessaoRefatoracao> abrir(int documentoId) async {
    sessoesAbertas++;
    return SessaoRefatoracao(
      estado: _estado(),
      repositorioUrl: 'https://github.com/octocat/loja',
      branch: 'main',
      podePublicar: true,
    );
  }

  @override
  Future<ConteudoArquivoSessao> lerArquivo(String sessaoId, String caminho) async =>
      ConteudoArquivoSessao(caminho: caminho, linguagem: 'dart', conteudo: arquivos[caminho] ?? '');

  @override
  Future<PedidoRefatoracao> pedir(String sessaoId, String texto) async {
    pedidos.add(texto);
    return PedidoRefatoracao(id: 'p1', texto: texto, status: StatusPedido.analisando);
  }

  @override
  Future<PedidoRefatoracao> statusPedido(String sessaoId, String pedidoId) async {
    final i = consultas < respostas.length ? consultas : respostas.length - 1;
    consultas++;
    return respostas[i];
  }

  @override
  Future<PedidoRefatoracao> confirmarRegras(String sessaoId, String pedidoId) async {
    chamadas.add('confirmar-regras');
    return PedidoRefatoracao(id: pedidoId, texto: 'Limite 20', status: StatusPedido.reescrevendo);
  }

  @override
  Future<PedidoRefatoracao> cancelarPedido(String sessaoId, String pedidoId) async {
    chamadas.add('cancelar');
    return PedidoRefatoracao(id: pedidoId, texto: 'Limite 20', status: StatusPedido.cancelado);
  }

  @override
  Future<EstadoRefatoracao> aplicarProposta(String sessaoId, String propostaId, SelecaoProposta selecao) async {
    selecoes.add(selecao.toJson());
    mudancas.add(const MudancaAceita(
      id: 'm1',
      origem: 'ia',
      titulo: 'Valida e-mail',
      arquivos: [ArquivoMudanca(caminho: 'lib/main.dart', acao: 'alterar')],
    ));
    return _estado();
  }

  @override
  Future<void> recusarProposta(String sessaoId, String propostaId) async => chamadas.add('recusar');

  @override
  Future<EstadoRefatoracao> edicaoManual(
    String sessaoId, {
    required String caminho,
    String? conteudo,
    bool remover = false,
    String? titulo,
  }) async =>
      _estado();

  @override
  Future<ResultadoRefatoracao> concluir(String sessaoId, {required bool publicar}) async {
    publicou = publicar;
    return ResultadoRefatoracao(
      documentoId: 99,
      publicado: publicar,
      commits: publicar ? const [CommitEnviado(versao: 'v0.1.5', sha: 'abc', titulo: 'Valida e-mail')] : const [],
      repositorioUrl: 'https://github.com/octocat/loja',
    );
  }

  @override
  Future<void> descartar(String sessaoId) async => chamadas.add('descartar');
}

const _proposta = PropostaRefatoracao(
  id: 'pr1',
  titulo: 'Valida e-mail',
  descricao: 'Usa regex',
  arquivos: [
    ArquivoProposta(
      caminho: 'lib/main.dart',
      acao: 'alterar',
      adicionadas: 2,
      removidas: 2,
      trechos: [
        TrechoDiff(indice: 0, linhaAntiga: 2, linhaNova: 2, removidas: ['a'], adicionadas: ['A']),
        TrechoDiff(indice: 1, linhaAntiga: 9, linhaNova: 9, removidas: ['b'], adicionadas: ['B']),
      ],
    ),
    ArquivoProposta(caminho: 'lib/novo.dart', acao: 'criar', adicionadas: 1, conteudoNovo: 'void novo() {}'),
  ],
);

PedidoRefatoracao _pronto() => const PedidoRefatoracao(
      id: 'p1',
      texto: 'Valide o e-mail',
      status: StatusPedido.pronto,
      entendimento: 'Vou validar o e-mail no cadastro.',
      proposta: _proposta,
    );

const _codigo = CodigoFonte(
  titulo: 'Loja',
  arquivos: [
    ArquivoCodigo(caminho: 'README.md', conteudo: '# Loja'),
    ArquivoCodigo(caminho: 'lib/main.dart', linguagem: 'dart', conteudo: 'void main() { print("velha"); }\n'),
  ],
);

Future<void> _montar(WidgetTester tester, _ApiFalsa api, {List<int>? novasVersoes, bool embutido = true}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(1500, 950);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => LayoutPrincipal(child: child),
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: CodigoFonteViewer(
          codigo: _codigo,
          documentoId: 42,
          nomeArquivo: 'Código-Fonte - Loja',
          embutido: embutido,
          tipoProjeto: 'API',
          refatoracaoApi: api,
          aoNovaVersao: novasVersoes?.add,
        ),
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
}

/// Deixa o polling (10 ms) andar até a IA "responder".
Future<void> _esperar(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

/// Os botões e registros ficam na conversa (que rola): traz o item à tela.
Future<void> _verNoChat(WidgetTester tester, Finder alvo) async {
  await tester.scrollUntilVisible(
    alvo,
    120,
    scrollable: find.descendant(of: find.byKey(const Key('assistente-ia')), matching: find.byType(Scrollable)).first,
  );
  await tester.pump();
}

/// Toca num botão da proposta (no fim da conversa).
Future<void> _tocarNoChat(WidgetTester tester, String chave) async {
  await _verNoChat(tester, find.byKey(Key(chave)));
  await tester.tap(find.byKey(Key(chave)));
}

Future<void> _pedir(WidgetTester tester, String texto) async {
  final campo = find.descendant(of: find.byKey(const Key('assistente-ia')), matching: find.byType(TextField));
  await tester.enterText(campo, texto);
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await _esperar(tester);
}

void main() {
  testWidgets('o assistente do estúdio está ligado (sem "Indisponível")', (tester) async {
    await _montar(tester, _ApiFalsa());
    expect(find.byKey(const Key('assistente-ia')), findsOneWidget);
    expect(find.text('Indisponível por enquanto'), findsNothing);
    expect(find.text('Peça mudanças no código e revise antes de aceitar.'), findsOneWidget);
  });

  testWidgets('pedido vira proposta: a revisão fica no lugar do código e a conversa registra os arquivos',
      (tester) async {
    final api = _ApiFalsa()..respostas.add(_pronto());
    await _montar(tester, api);

    await _pedir(tester, 'Valide o e-mail');

    expect(api.sessoesAbertas, 1);
    expect(api.pedidos, ['Valide o e-mail']);
    expect(find.byKey(const Key('revisao-refatoracao')), findsOneWidget);
    expect(find.text('Valida e-mail'), findsOneWidget);
    expect(find.byKey(const Key('chat-registro-alteracao-lib/main.dart')), findsOneWidget);
    expect(find.byKey(const Key('chat-registro-alteracao-lib/novo.dart')), findsOneWidget);
    expect(find.textContaining('Vou validar o e-mail no cadastro.'), findsOneWidget);
  });

  testWidgets('aceitar tudo: o código na tela já vem da cópia de trabalho e aparece "Salvar versão"',
      (tester) async {
    final api = _ApiFalsa()..respostas.add(_pronto());
    await _montar(tester, api);
    await _pedir(tester, 'Valide o e-mail');

    await _tocarNoChat(tester, 'aceitar-tudo');
    await _esperar(tester);

    expect(api.selecoes, ['tudo']);
    expect(find.byKey(const Key('revisao-refatoracao')), findsNothing);
    // Botão com seta: enviar ao GitHub (um commit por mudança) vem primeiro;
    // "Salvar versão" fica na lista da seta.
    expect(find.byKey(const Key('btn-publicar-mudancas')), findsOneWidget);
    expect(find.text('Enviar ao GitHub (1)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('seta-btn-publicar-mudancas')));
    await tester.pumpAndSettle();
    expect(find.text('Salvar versão (1)'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    // Tocar no registro abre o arquivo, já com o conteúdo novo.
    await _verNoChat(tester, find.byKey(const Key('chat-registro-alteracao-lib/main.dart')));
    await tester.tap(find.byKey(const Key('chat-registro-alteracao-lib/main.dart')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('print("nova")', findRichText: true), findsWidgets);
    expect(find.textContaining('print("velha")', findRichText: true), findsNothing);
  });

  testWidgets('aceite parcial manda só os trechos marcados', (tester) async {
    final api = _ApiFalsa()..respostas.add(_pronto());
    await _montar(tester, api);
    await _pedir(tester, 'Valide o e-mail');

    await tester.tap(find.byKey(const Key('marcar-trecho-lib/main.dart-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('marcar-arquivo-lib/novo.dart')));
    await tester.pump();
    await _tocarNoChat(tester, 'aceitar-selecionados');
    await _esperar(tester);

    expect(api.selecoes, [
      {'lib/main.dart': [0]},
    ]);
    // Só o arquivo aceito fica no registro da conversa.
    expect(find.byKey(const Key('chat-registro-alteracao-lib/novo.dart')), findsNothing);
  });

  testWidgets('recusar tira a revisão e risca o registro', (tester) async {
    final api = _ApiFalsa()..respostas.add(_pronto());
    await _montar(tester, api);
    await _pedir(tester, 'Valide o e-mail');

    await _tocarNoChat(tester, 'recusar-proposta');
    await _esperar(tester);

    expect(api.chamadas, contains('recusar'));
    expect(find.byKey(const Key('revisao-refatoracao')), findsNothing);
    expect(find.text('Desfez '), findsNWidgets(2));
    expect(find.byKey(const Key('btn-salvar-refatoracao')), findsNothing);
  });

  testWidgets('regra de negócio: aviso no lugar do código; continuar leva à proposta', (tester) async {
    final api = _ApiFalsa()
      ..respostas.addAll(const [
        PedidoRefatoracao(
          id: 'p1',
          texto: 'Limite 20',
          status: StatusPedido.conflito,
          regras: [
            MudancaRegra(
              tipo: 'alterar',
              requisitoId: 3,
              codigo: 'RF-003',
              textoAtual: 'Até 10 itens',
              textoProposto: 'Até 20 itens',
              motivo: 'Pedido',
            ),
          ],
        ),
      ]);
    await _montar(tester, api);
    await _pedir(tester, 'Limite 20');

    expect(find.byKey(const Key('cartao-conflito')), findsOneWidget);
    expect(find.text('RF-003'), findsOneWidget);
    expect(find.textContaining('Veja ao lado e confirme'), findsOneWidget);

    api.respostas.add(_pronto());
    await tester.tap(find.byKey(const Key('confirmar-regras')));
    await _esperar(tester);

    expect(api.chamadas, contains('confirmar-regras'));
    expect(find.byKey(const Key('cartao-conflito')), findsNothing);
    await _verNoChat(tester, find.byKey(const Key('aceitar-tudo')));
    expect(find.byKey(const Key('aceitar-tudo')), findsOneWidget);
  });

  testWidgets('cancelar o aviso de regra não muda nada', (tester) async {
    final api = _ApiFalsa()
      ..respostas.add(const PedidoRefatoracao(
        id: 'p1',
        texto: 'Limite 20',
        status: StatusPedido.conflito,
        regras: [MudancaRegra(tipo: 'novo', textoProposto: 'Novo', motivo: 'x')],
      ));
    await _montar(tester, api);
    await _pedir(tester, 'Limite 20');

    await tester.tap(find.byKey(const Key('cancelar-conflito')));
    await _esperar(tester);

    expect(api.chamadas, contains('cancelar'));
    expect(find.byKey(const Key('cartao-conflito')), findsNothing);
    expect(find.text('Pedido cancelado. Nenhuma regra nem arquivo mudou.'), findsOneWidget);
  });

  testWidgets('outro pedido com a proposta aberta: a IA pede para responder antes', (tester) async {
    final api = _ApiFalsa()..respostas.add(_pronto());
    await _montar(tester, api);
    await _pedir(tester, 'Valide o e-mail');
    await _pedir(tester, 'Outra coisa');

    expect(api.pedidos, ['Valide o e-mail']);
    expect(find.text('Antes de pedir outra mudança, aceite ou recuse a proposta acima.'), findsOneWidget);
  });

  testWidgets('salvar versão: confirma os commits, envia ao GitHub e avisa o estúdio da versão nova',
      (tester) async {
    final api = _ApiFalsa()..respostas.add(_pronto());
    final novas = <int>[];
    await _montar(tester, api, novasVersoes: novas);
    await _pedir(tester, 'Valide o e-mail');
    await _tocarNoChat(tester, 'aceitar-tudo');
    await _esperar(tester);

    await tester.tap(find.byKey(const Key('seta-btn-publicar-mudancas')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-btn-salvar-refatoracao')));
    await tester.pumpAndSettle();
    expect(find.text('Commit 1: Valida e-mail'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirmar-salvar-refatoracao')));
    await tester.pumpAndSettle();
    expect(api.publicou, isTrue);
    expect(find.text('v0.1.5 · Valida e-mail'), findsOneWidget);

    await tester.tap(find.byKey(const Key('abrir-versao-nova')));
    await tester.pumpAndSettle();
    expect(novas, [99]);
  });

  testWidgets('sair do estúdio descarta a sessão aberta no servidor', (tester) async {
    final api = _ApiFalsa()..respostas.add(_pronto());
    await _montar(tester, api);
    await _pedir(tester, 'Valide o e-mail');

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(api.chamadas, contains('descartar'));
  });

  testWidgets('fora do estúdio (tela cheia) não há assistente', (tester) async {
    await _montar(tester, _ApiFalsa(), embutido: false);
    expect(find.byKey(const Key('assistente-ia')), findsNothing);
  });

  test('cópia de trabalho: troca, cria e remove arquivos sobre a versão', () async {
    final api = _ApiFalsa()
      ..respostas.add(const PedidoRefatoracao(
        id: 'p1',
        texto: 'x',
        status: StatusPedido.pronto,
        proposta: PropostaRefatoracao(
          id: 'pr1',
          titulo: 't',
          arquivos: [
            ArquivoProposta(caminho: 'lib/main.dart', acao: 'alterar'),
            ArquivoProposta(caminho: 'lib/novo.dart', acao: 'criar', conteudoNovo: 'novo'),
            ArquivoProposta(caminho: 'README.md', acao: 'remover'),
          ],
        ),
      ))
      ..arquivos['lib/novo.dart'] = 'novo';
    final controle = ControleRefatoracao(documentoId: 42, api: api);
    await controle.enviar('x');
    expect(await controle.aplicar(tudo: true), isNull);

    final codigo = codigoComCopiaDeTrabalho(_codigo, controle);
    final porCaminho = {for (final a in codigo.arquivos) a.caminho: a.conteudo};
    expect(porCaminho.keys, ['lib/main.dart', 'lib/novo.dart']);
    expect(porCaminho['lib/main.dart'], contains('nova'));
    expect(porCaminho['lib/novo.dart'], 'novo');
    controle.dispose();
  });
}
