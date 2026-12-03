import 'package:fabrica_software_app/models/refatoracao.dart';
import 'package:fabrica_software_app/screens/Documento/Refatorar_Codigo_Screen.dart';
import 'package:fabrica_software_app/services/refatoracao_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// API falsa: herda o polling REAL de RefatoracaoApi; o "servidor" responde
/// o que o teste roteirizar.
class _ApiFalsa extends RefatoracaoApi {
  _ApiFalsa({this.podePublicar = true});

  final bool podePublicar;
  final List<MudancaAceita> mudancas = [];

  /// Status devolvidos pelas consultas do pedido, em ordem (o último se repete).
  final List<PedidoRefatoracao> respostas = [];
  int consultas = 0;

  final List<String> pedidos = [];
  final List<Object> selecoes = [];
  final List<Map<String, Object?>> edicoes = [];
  final List<String> chamadas = [];
  bool? publicou;

  @override
  Duration get intervaloPolling => const Duration(milliseconds: 10);

  EstadoRefatoracao _estado() => EstadoRefatoracao(
        sessaoId: 's1',
        arquivos: const [
          ArquivoSessao(caminho: 'lib/main.dart', linguagem: 'dart'),
          ArquivoSessao(caminho: 'lib/velho.dart', linguagem: 'dart'),
        ],
        mudancas: List.of(mudancas),
      );

  @override
  Future<SessaoRefatoracao> abrir(int documentoId) async => SessaoRefatoracao(
        estado: _estado(),
        repositorioUrl: 'https://github.com/octocat/loja',
        branch: 'main',
        podePublicar: podePublicar,
      );

  @override
  Future<ConteudoArquivoSessao> lerArquivo(String sessaoId, String caminho) async =>
      ConteudoArquivoSessao(caminho: caminho, linguagem: 'dart', conteudo: 'void main() {}\n');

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
  }) async {
    edicoes.add({'caminho': caminho, 'conteudo': conteudo, 'remover': remover, 'titulo': titulo});
    mudancas.add(MudancaAceita(
      id: 'm${mudancas.length + 1}',
      origem: 'manual',
      titulo: remover ? 'Remoção de $caminho' : 'Novo arquivo $caminho',
      arquivos: [ArquivoMudanca(caminho: caminho, acao: remover ? 'remover' : 'criar')],
    ));
    return _estado();
  }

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
      entendimento: 'Trocar a validação de e-mail por regex',
      proposta: _proposta,
    );

class _Host {
  Object? resultado = 'aberto';
}

Future<_Host> _abrir(WidgetTester tester, _ApiFalsa api) async {
  tester.view.physicalSize = const Size(1500, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final host = _Host();
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () async {
              host.resultado = await showDialog<int>(
                context: context,
                builder: (_) => ModalRefatorarCodigo(documentoId: 42, nomeArquivo: 'Código-Fonte - Loja', api: api),
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return host;
}

Future<void> _pedir(WidgetTester tester, String texto) async {
  await tester.enterText(find.byKey(const Key('campo-pedido-refatoracao')), texto);
  await tester.tap(find.byKey(const Key('enviar-pedido-refatoracao')));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  testWidgets('pedido vira proposta; aceitar só um trecho manda a seleção parcial', (tester) async {
    final api = _ApiFalsa()..respostas.add(_pronto());
    await _abrir(tester, api);

    await _pedir(tester, 'Valide o e-mail');

    expect(api.pedidos, ['Valide o e-mail']);
    expect(find.text('Trocar a validação de e-mail por regex'), findsOneWidget);
    expect(find.byKey(const Key('painel-proposta')), findsOneWidget);
    expect(find.text('Aceitar selecionados (2)'), findsOneWidget);

    // Desmarca o segundo trecho de main.dart e o arquivo novo.
    await tester.tap(find.byKey(const Key('marcar-trecho-lib/main.dart-1')));
    await tester.tap(find.byKey(const Key('marcar-arquivo-lib/novo.dart')));
    await tester.pump();
    expect(find.text('Aceitar selecionados (1)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('aceitar-selecionados')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(api.selecoes, [
      {
        'lib/main.dart': [0],
      },
    ]);
    expect(find.byKey(const Key('painel-proposta')), findsNothing);
    expect(find.text('1 mudança aceita'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6)); // avisos somem
  });

  testWidgets('conflito com regra de negócio: mostra a regra e só segue ao confirmar', (tester) async {
    final api = _ApiFalsa()
      ..respostas.addAll([
        const PedidoRefatoracao(
          id: 'p1',
          texto: 'Limite 20',
          status: StatusPedido.conflito,
          regras: [
            MudancaRegra(
              tipo: 'alterar',
              requisitoId: 7,
              codigo: 'RF-001',
              textoAtual: 'Limite de 10 itens',
              textoProposto: 'Limite de 20 itens',
              motivo: 'Pedido',
            ),
          ],
        ),
        _pronto(),
      ]);
    await _abrir(tester, api);

    await _pedir(tester, 'Limite 20');

    expect(find.byKey(const Key('cartao-conflito')), findsOneWidget);
    expect(find.text('RF-001'), findsOneWidget);
    expect(find.text('Hoje: Limite de 10 itens'), findsOneWidget);
    expect(find.text('Passa a ser: Limite de 20 itens'), findsOneWidget);
    expect(find.byKey(const Key('painel-proposta')), findsNothing);

    await tester.tap(find.byKey(const Key('confirmar-regras')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }

    expect(api.chamadas, ['confirmar-regras']);
    expect(find.byKey(const Key('painel-proposta')), findsOneWidget);
  });

  testWidgets('cancelar o conflito não mexe em nada', (tester) async {
    final api = _ApiFalsa()
      ..respostas.add(const PedidoRefatoracao(
        id: 'p1',
        texto: 'Limite 20',
        status: StatusPedido.conflito,
        regras: [MudancaRegra(tipo: 'novo', textoProposto: 'Novo requisito X')],
      ));
    await _abrir(tester, api);
    await _pedir(tester, 'Limite 20');

    await tester.tap(find.byKey(const Key('cancelar-conflito')));
    await tester.pump();

    expect(api.chamadas, ['cancelar']);
    expect(find.byKey(const Key('cartao-conflito')), findsNothing);
    expect(find.textContaining('Pedido cancelado'), findsOneWidget);
  });

  testWidgets('aceitar tudo, concluir com commits no GitHub e voltar com a versão nova', (tester) async {
    final api = _ApiFalsa()..respostas.add(_pronto());
    final host = await _abrir(tester, api);
    await _pedir(tester, 'Valide o e-mail');

    await tester.tap(find.byKey(const Key('aceitar-tudo')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(api.selecoes, ['tudo']);

    await tester.tap(find.byKey(const Key('concluir-refatoracao')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Commit 1: Valida e-mail'), findsOneWidget);
    expect(tester.widget<CheckboxListTile>(find.byKey(const Key('publicar-commits'))).value, isTrue);

    await tester.tap(find.byKey(const Key('confirmar-conclusao')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(api.publicou, isTrue);
    expect(find.text('v0.1.5 · Valida e-mail'), findsOneWidget);

    await tester.tap(find.byKey(const Key('abrir-versao-nova')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(host.resultado, 99);
    expect(api.chamadas, isNot(contains('descartar')));
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('versão base não publicada: conclui sem enviar commits', (tester) async {
    final api = _ApiFalsa(podePublicar: false);
    await _abrir(tester, api);

    // Edição manual: arquivo novo com pasta.
    await tester.tap(find.byKey(const Key('novo-arquivo')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('campo-caminho-arquivo')), 'lib/telas/inicio.dart');
    await tester.enterText(find.byKey(const Key('campo-conteudo-arquivo')), 'class Inicio {}');
    await tester.tap(find.byKey(const Key('salvar-edicao')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(api.edicoes.single, {'caminho': 'lib/telas/inicio.dart', 'conteudo': 'class Inicio {}', 'remover': false, 'titulo': ''});

    await tester.tap(find.byKey(const Key('concluir-refatoracao')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<CheckboxListTile>(find.byKey(const Key('publicar-commits'))).onChanged, isNull);

    await tester.tap(find.byKey(const Key('confirmar-conclusao')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(api.publicou, isFalse);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('fechar com mudanças aceitas pede confirmação e descarta a sessão', (tester) async {
    final api = _ApiFalsa();
    final host = await _abrir(tester, api);

    await tester.tap(find.byTooltip('Remover arquivo').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Remover'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(api.edicoes.single['remover'], isTrue);

    await tester.tap(find.byKey(const Key('fechar-refatoracao')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Descartar a refatoração?'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Descartar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(api.chamadas, ['descartar']);
    expect(host.resultado, isNull);
    await tester.pump(const Duration(seconds: 6));
  });
}
