// Refatorar com IA: conversa sem histórico salvo sobre UMA versão do código.
//
//  * Coluna da conversa: cada pedido é independente (a IA vê o código já com
//    o que foi aceito, mas não lembra dos pedidos anteriores). Se o pedido
//    muda uma regra de negócio, aparece o cartão com a regra atual e a
//    proposta: "Alterar regra e continuar" ou "Cancelar".
//  * Painel da proposta: arquivos e trechos (diff) com caixas de seleção;
//    "Aceitar tudo", "Aceitar selecionados" ou "Recusar". Sem proposta aberta,
//    o painel mostra os arquivos (editar, novo arquivo, remover) e as mudanças
//    aceitas.
//  * Concluir: salva uma versão nova do código e, se a versão base está no
//    GitHub, envia um commit vX.Y.Z por mudança aceita.
//
// Fecha com Navigator.pop(id da versão nova) ou null.

import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/refatoracao.dart';
import 'package:fabrica_software_app/screens/Documento/components/Codigo_Fonte_Viewer.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/services/refatoracao_service.dart';
import 'package:fabrica_software_app/utils/cancelamento_polling.dart';
import 'package:fabrica_software_app/utils/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Tamanho máximo do pedido (o backend recusa acima disso).
const maxCaracteresPedidoRefatoracao = 4000;

/// Linhas de um arquivo novo mostradas na proposta (o resto é resumido).
const _maxLinhasArquivoNovo = 400;

const _verdeDiff = Color(0xFF1F9D55);

class ModalRefatorarCodigo extends StatefulWidget {
  const ModalRefatorarCodigo({
    super.key,
    required this.documentoId,
    required this.nomeArquivo,
    this.api,
  });

  final int documentoId;
  final String nomeArquivo;

  /// Injetável para testes.
  final RefatoracaoApi? api;

  @override
  State<ModalRefatorarCodigo> createState() => _ModalRefatorarCodigoState();
}

class _ModalRefatorarCodigoState extends State<ModalRefatorarCodigo> {
  late final RefatoracaoApi _api = widget.api ?? RefatoracaoService();
  final _cancelamento = CancelamentoPolling();
  final _pedido = TextEditingController();
  final _rolagemConversa = ScrollController();

  SessaoRefatoracao? _sessao;
  EstadoRefatoracao? _estado;
  String? _erroAbrir;

  /// Pedidos desta sessão, na ordem (a versão mais recente de cada um).
  final List<PedidoRefatoracao> _pedidos = [];

  /// Proposta aberta e o que está marcado nela: caminho -> trechos marcados
  /// (arquivos criados/removidos usam o índice 0 como "o arquivo todo").
  PropostaRefatoracao? _proposta;
  final Map<String, Set<int>> _marcados = {};

  bool _enviando = false;
  bool _ocupado = false;
  bool _concluido = false;
  int _abaEstreita = 0;

  bool get _iaTrabalhando => _pedidos.any((p) => p.status.emAndamento);
  PedidoRefatoracao? get _pedidoEmConflito {
    for (final p in _pedidos.reversed) {
      if (p.status == StatusPedido.conflito) return p;
    }
    return null;
  }

  List<MudancaAceita> get _mudancas => _estado?.mudancas ?? const [];

  @override
  void initState() {
    super.initState();
    _abrir();
  }

  @override
  void dispose() {
    _cancelamento.cancelar();
    _pedido.dispose();
    _rolagemConversa.dispose();
    super.dispose();
  }

  Future<void> _abrir() async {
    setState(() => _erroAbrir = null);
    try {
      final sessao = await _api.abrir(widget.documentoId);
      if (!mounted) return;
      setState(() {
        _sessao = sessao;
        _estado = sessao.estado;
      });
    } catch (erro) {
      if (!mounted) return;
      setState(() => _erroAbrir = mensagemDeErro(erro));
    }
  }

  void _avisarErro(Object erro) {
    if (!mounted) return;
    avisar(context, mensagemDeErro(erro));
  }

  // ---------------------------------------------------------------------
  // Conversa
  // ---------------------------------------------------------------------

  void _atualizarPedido(PedidoRefatoracao pedido) {
    final i = _pedidos.indexWhere((p) => p.id == pedido.id);
    if (i >= 0) {
      _pedidos[i] = pedido;
    } else {
      _pedidos.add(pedido);
    }
    final proposta = pedido.proposta;
    if (pedido.status == StatusPedido.pronto && proposta != null && proposta.aberta) {
      _abrirProposta(proposta);
    }
  }

  void _abrirProposta(PropostaRefatoracao proposta) {
    _proposta = proposta;
    _marcados
      ..clear()
      ..addAll({
        for (final a in proposta.arquivos) a.caminho: a.alterar ? {for (final t in a.trechos) t.indice} : {0},
      });
    _abaEstreita = 1;
  }

  void _rolarConversaParaOFim() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_rolagemConversa.hasClients) return;
      _rolagemConversa.animateTo(
        _rolagemConversa.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _enviarPedido() async {
    final texto = _pedido.text.trim();
    final sessao = _sessao;
    if (texto.isEmpty || sessao == null || _enviando || _iaTrabalhando) return;
    if (_proposta != null) {
      avisar(context, 'Aceite ou recuse a proposta aberta antes de pedir outra mudança.', tipo: TipoAviso.info);
      return;
    }
    setState(() => _enviando = true);
    try {
      final pedido = await _api.pedir(sessao.id, texto);
      if (!mounted) return;
      _pedido.clear();
      setState(() {
        _enviando = false;
        _atualizarPedido(pedido);
      });
      _rolarConversaParaOFim();
      await _acompanhar(pedido);
    } catch (erro) {
      if (!mounted) return;
      setState(() => _enviando = false);
      _avisarErro(erro);
    }
  }

  Future<void> _acompanhar(PedidoRefatoracao pedido) async {
    final sessao = _sessao;
    if (sessao == null) return;
    try {
      final fim = await _api.acompanharPedido(
        sessao.id,
        pedido,
        cancelamento: _cancelamento,
        aoMudar: (p) {
          if (mounted) setState(() => _atualizarPedido(p));
        },
      );
      if (!mounted || _cancelamento.cancelado) return;
      setState(() => _atualizarPedido(fim));
      _rolarConversaParaOFim();
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _atualizarPedido(PedidoRefatoracao(
          id: pedido.id,
          texto: pedido.texto,
          status: StatusPedido.erro,
          erro: mensagemDeErro(erro),
        ));
      });
    }
  }

  Future<void> _confirmarRegras(PedidoRefatoracao pedido) async {
    final sessao = _sessao;
    if (sessao == null || _ocupado) return;
    setState(() => _ocupado = true);
    try {
      final atualizado = await _api.confirmarRegras(sessao.id, pedido.id);
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _atualizarPedido(atualizado);
      });
      await _acompanhar(atualizado);
    } catch (erro) {
      if (!mounted) return;
      setState(() => _ocupado = false);
      _avisarErro(erro);
    }
  }

  Future<void> _cancelarPedido(PedidoRefatoracao pedido) async {
    final sessao = _sessao;
    if (sessao == null || _ocupado) return;
    setState(() => _ocupado = true);
    try {
      final atualizado = await _api.cancelarPedido(sessao.id, pedido.id);
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _atualizarPedido(atualizado);
      });
    } catch (erro) {
      if (!mounted) return;
      setState(() => _ocupado = false);
      _avisarErro(erro);
    }
  }

  // ---------------------------------------------------------------------
  // Proposta
  // ---------------------------------------------------------------------

  bool _arquivoMarcado(ArquivoProposta a) => (_marcados[a.caminho] ?? const {}).isNotEmpty;

  /// Arquivo com só parte dos trechos marcada (caixa em "-").
  bool? _estadoCaixaArquivo(ArquivoProposta a) {
    final marcados = _marcados[a.caminho] ?? const <int>{};
    if (marcados.isEmpty) return false;
    if (!a.alterar || marcados.length == a.trechos.length) return true;
    return null;
  }

  void _alternarArquivo(ArquivoProposta a) {
    setState(() {
      _marcados[a.caminho] = _arquivoMarcado(a) ? <int>{} : (a.alterar ? {for (final t in a.trechos) t.indice} : {0});
    });
  }

  void _alternarTrecho(ArquivoProposta a, int indice) {
    setState(() {
      final marcados = _marcados.putIfAbsent(a.caminho, () => <int>{});
      if (!marcados.remove(indice)) marcados.add(indice);
    });
  }

  int get _totalMarcados => _proposta?.arquivos.where(_arquivoMarcado).length ?? 0;

  Future<void> _aplicar({required bool tudo}) async {
    final sessao = _sessao;
    final proposta = _proposta;
    if (sessao == null || proposta == null || _ocupado) return;

    final SelecaoProposta selecao;
    if (tudo) {
      selecao = const SelecaoProposta.tudo();
    } else {
      final porArquivo = <String, List<int>?>{};
      for (final a in proposta.arquivos) {
        final marcados = _marcados[a.caminho] ?? const <int>{};
        if (marcados.isEmpty) continue;
        porArquivo[a.caminho] = !a.alterar || marcados.length == a.trechos.length ? null : (marcados.toList()..sort());
      }
      if (porArquivo.isEmpty) {
        avisar(context, 'Marque ao menos um arquivo ou trecho (ou recuse a proposta).', tipo: TipoAviso.info);
        return;
      }
      selecao = SelecaoProposta.arquivos(porArquivo);
    }

    setState(() => _ocupado = true);
    try {
      final estado = await _api.aplicarProposta(sessao.id, proposta.id, selecao);
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _estado = estado;
        _proposta = null;
        _marcados.clear();
      });
      avisar(context, 'Mudanças aceitas. Elas viram um commit ao concluir.', tipo: TipoAviso.sucesso);
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        // Desatualizada: o arquivo mudou depois da proposta; não dá mais.
        if (erro is RefatoracaoException && erro.codigo == 'proposta_desatualizada') _proposta = null;
      });
      _avisarErro(erro);
    }
  }

  Future<void> _recusar() async {
    final sessao = _sessao;
    final proposta = _proposta;
    if (sessao == null || proposta == null || _ocupado) return;
    setState(() => _ocupado = true);
    try {
      await _api.recusarProposta(sessao.id, proposta.id);
    } catch (_) {
      // Recusar só descarta a proposta: mesmo sem resposta, ela sai da tela.
    }
    if (!mounted) return;
    setState(() {
      _ocupado = false;
      _proposta = null;
      _marcados.clear();
    });
  }

  // ---------------------------------------------------------------------
  // Edição manual
  // ---------------------------------------------------------------------

  Future<void> _editarArquivo(ArquivoSessao? arquivo) async {
    final sessao = _sessao;
    if (sessao == null || _ocupado) return;
    String conteudoAtual = '';
    if (arquivo != null) {
      setState(() => _ocupado = true);
      try {
        conteudoAtual = (await _api.lerArquivo(sessao.id, arquivo.caminho)).conteudo;
      } catch (erro) {
        if (mounted) setState(() => _ocupado = false);
        _avisarErro(erro);
        return;
      }
      if (!mounted) return;
      setState(() => _ocupado = false);
    }

    final edicao = await showDialog<_Edicao>(
      context: context,
      builder: (_) => _DialogoEdicao(caminho: arquivo?.caminho, conteudo: conteudoAtual),
    );
    if (edicao == null || !mounted) return;
    await _salvarEdicao(
      () => _api.edicaoManual(sessao.id, caminho: edicao.caminho, conteudo: edicao.conteudo, titulo: edicao.titulo),
      arquivo == null ? 'Arquivo criado.' : 'Edição salva.',
    );
  }

  Future<void> _removerArquivo(ArquivoSessao arquivo) async {
    final sessao = _sessao;
    if (sessao == null || _ocupado) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => ConfirmacaoIdv(
        titulo: 'Remover arquivo',
        mensagem: '${arquivo.caminho} sai da versão nova (e do repositório, se for publicada). '
            'A versão atual não muda.',
        rotuloAcao: 'Remover',
        aoConfirmar: () => Navigator.pop(ctx, true),
      ),
    );
    if (confirmar != true || !mounted) return;
    await _salvarEdicao(
      () => _api.edicaoManual(sessao.id, caminho: arquivo.caminho, remover: true),
      'Arquivo removido.',
    );
  }

  Future<void> _salvarEdicao(Future<EstadoRefatoracao> Function() salvar, String sucesso) async {
    setState(() => _ocupado = true);
    try {
      final estado = await salvar();
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _estado = estado;
      });
      avisar(context, sucesso, tipo: TipoAviso.sucesso);
    } catch (erro) {
      if (!mounted) return;
      setState(() => _ocupado = false);
      _avisarErro(erro);
    }
  }

  Future<void> _verArquivo(ArquivoSessao arquivo) async {
    final sessao = _sessao;
    if (sessao == null) return;
    try {
      final conteudo = await _api.lerArquivo(sessao.id, arquivo.caminho);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: StyleProjetos.superficie,
          insetPadding: const EdgeInsets.all(32),
          child: SizedBox(
            width: 900,
            height: 640,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: PainelCodigoArquivo(
                arquivo: ArquivoCodigo(
                  caminho: conteudo.caminho,
                  linguagem: conteudo.linguagem,
                  conteudo: conteudo.conteudo,
                ),
              ),
            ),
          ),
        ),
      );
    } catch (erro) {
      _avisarErro(erro);
    }
  }

  // ---------------------------------------------------------------------
  // Concluir / fechar
  // ---------------------------------------------------------------------

  Future<void> _concluir() async {
    final sessao = _sessao;
    if (sessao == null || _mudancas.isEmpty || _ocupado || _iaTrabalhando) return;
    if (_pedidoEmConflito != null) {
      avisar(context, 'Responda ao aviso de regra de negócio (alterar ou cancelar) antes de concluir.',
          tipo: TipoAviso.info);
      return;
    }
    final publicar = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogoConcluir(
        mudancas: _mudancas,
        repositorioUrl: sessao.repositorioUrl,
        branch: sessao.branch,
        podePublicar: sessao.podePublicar,
        propostaAberta: _proposta != null,
      ),
    );
    if (publicar == null || !mounted) return;

    setState(() => _ocupado = true);
    try {
      final resultado = await _api.concluir(sessao.id, publicar: publicar);
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _concluido = true;
      });
      await showDialog<void>(
        context: context,
        builder: (_) => _DialogoResultado(resultado: resultado, publicou: publicar),
      );
      if (!mounted) return;
      Navigator.pop(context, resultado.documentoId);
    } catch (erro) {
      if (!mounted) return;
      setState(() => _ocupado = false);
      _avisarErro(erro);
    }
  }

  Future<void> _fechar() async {
    if (_ocupado) return;
    final sessao = _sessao;
    if (sessao != null && !_concluido && (_mudancas.isNotEmpty || _iaTrabalhando)) {
      final n = _mudancas.length;
      final descartar = await showDialog<bool>(
        context: context,
        builder: (ctx) => ConfirmacaoIdv(
          titulo: 'Descartar a refatoração?',
          mensagem: n > 0
              ? '${n == 1 ? 'A mudança aceita ainda não foi salva' : 'As $n mudanças aceitas ainda não foram salvas'}. '
                  'Fechar agora descarta tudo e nada vai para o GitHub.'
              : 'A IA ainda está trabalhando no pedido. Fechar agora descarta a refatoração.',
          rotuloAcao: 'Descartar',
          aoConfirmar: () => Navigator.pop(ctx, true),
        ),
      );
      if (descartar != true || !mounted) return;
    }
    _cancelamento.cancelar();
    if (sessao != null && !_concluido) {
      // Libera a memória do servidor; se falhar, a sessão expira sozinha.
      _api.descartar(sessao.id).catchError((_) {});
    }
    if (mounted) Navigator.pop(context);
  }

  // ---------------------------------------------------------------------
  // Layout
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final tela = MediaQuery.sizeOf(context);
    final largura = (tela.width - 32).clamp(0.0, 1320.0).toDouble();
    final estreito = largura < 900;

    final painel = SizedBox(
      width: largura,
      height: double.infinity,
      child: Material(
        color: StyleProjetos.superficie,
        borderRadius: BorderRadius.circular(StyleProjetos.sidebarAbertaRaio),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: temaIdv(Theme.of(context)),
          child: AvisosIdv(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _cabecalho(),
                Divider(height: 1, color: StyleProjetos.tinta(0x1F)),
                Expanded(child: _corpo(estreito)),
                Divider(height: 1, color: StyleProjetos.tinta(0x1F)),
                _rodape(estreito),
              ],
            ),
          ),
        ),
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _fechar();
      },
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(padding: const EdgeInsets.all(16), child: painel),
      ),
    );
  }

  Widget _cabecalho() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 16, 16),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: StyleProjetos.gradienteLaranja),
            child: const FaIcon(FontAwesomeIcons.wandMagicSparkles, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Refatorar com IA', style: fonteIdv(tamanho: 20, peso: FontWeight.w700)),
                Text(
                  widget.nomeArquivo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('fechar-refatoracao'),
            tooltip: 'Fechar',
            onPressed: _ocupado ? null : _fechar,
            icon: Icon(Icons.close, color: StyleProjetos.azulEscuro),
          ),
        ],
      ),
    );
  }

  Widget _corpo(bool estreito) {
    if (_erroAbrir != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_erroAbrir!, textAlign: TextAlign.center, style: fonteIdv(tamanho: 15)),
              const SizedBox(height: 16),
              BotaoSecundarioIdv(rotulo: 'Tentar novamente', icone: FontAwesomeIcons.rotateRight, aoTocar: _abrir),
            ],
          ),
        ),
      );
    }
    if (_sessao == null) {
      return const Center(child: CircularProgressIndicator(color: CoresIdv.laranja));
    }
    if (estreito) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: AbasIdv(
              rotulos: [
                'Conversa',
                _proposta != null ? 'Proposta' : 'Arquivos (${_mudancas.length})',
              ],
              atual: _abaEstreita,
              aoTocar: (i) => setState(() => _abaEstreita = i),
            ),
          ),
          Expanded(child: _abaEstreita == 0 ? _conversa() : _painelDireito()),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: 400, child: _conversa()),
        VerticalDivider(width: 1, color: StyleProjetos.tinta(0x1F)),
        Expanded(child: _painelDireito()),
      ],
    );
  }

  Widget _conversa() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _pedidos.isEmpty
              ? _conversaVazia()
              : ListView(
                  key: const Key('conversa-refatoracao'),
                  controller: _rolagemConversa,
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                  children: [
                    for (final pedido in _pedidos) ...[
                      _BalaoPessoa(texto: pedido.texto),
                      const SizedBox(height: 8),
                      _BalaoIa(
                        pedido: pedido,
                        ocupado: _ocupado,
                        aoConfirmarRegras: () => _confirmarRegras(pedido),
                        aoCancelar: () => _cancelarPedido(pedido),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ],
                ),
        ),
        _compositor(),
      ],
    );
  }

  Widget _conversaVazia() {
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text('O que você quer mudar no código?', style: fonteIdv(tamanho: 16, peso: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          'Descreva a mudança ou cole o erro que apareceu ao rodar. A IA propõe as alterações e você '
          'escolhe o que aceitar: tudo, por arquivo ou por trecho.\n\n'
          'Cada pedido é independente: a conversa não é salva e a IA não lembra dos pedidos anteriores, '
          'mas vê o código já com o que você aceitou. Se o pedido mudar uma regra de negócio do projeto, '
          'ela mostra qual regra muda antes de mexer no código.',
          style: fonteIdv(tamanho: 13.5, cor: CoresIdv.textoSecundario, altura: 1.5),
        ),
      ],
    );
  }

  Widget _compositor() {
    final bloqueado = _enviando || _iaTrabalhando || _pedidoEmConflito != null || _concluido;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: StyleProjetos.tinta(0x1F)))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              key: const Key('campo-pedido-refatoracao'),
              controller: _pedido,
              enabled: !bloqueado,
              minLines: 1,
              maxLines: 6,
              maxLength: maxCaracteresPedidoRefatoracao,
              style: fonteIdv(tamanho: 14),
              decoration: InputDecoration(
                hintText: _pedidoEmConflito != null
                    ? 'Responda ao aviso de regra de negócio acima.'
                    : 'Ex.: corrija o import que falta em server.dart',
                counterText: '',
                filled: true,
                fillColor: CoresIdv.campo,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: CoresIdv.borda),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            key: const Key('enviar-pedido-refatoracao'),
            tooltip: 'Enviar pedido',
            onPressed: bloqueado ? null : _enviarPedido,
            style: IconButton.styleFrom(backgroundColor: StyleProjetos.laranja),
            icon: _enviando
                ? const SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _painelDireito() {
    final proposta = _proposta;
    if (proposta != null) return _painelProposta(proposta);
    return _painelArquivos();
  }

  Widget _painelProposta(PropostaRefatoracao proposta) {
    return Column(
      key: const Key('painel-proposta'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
            children: [
              Text('Proposta: ${proposta.titulo}', style: fonteIdv(tamanho: 17, peso: FontWeight.w700)),
              if (proposta.descricao.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(proposta.descricao, style: fonteIdv(tamanho: 13.5, cor: CoresIdv.textoSecundario, altura: 1.4)),
              ],
              for (final aviso in proposta.avisos) _Faixa(texto: aviso, cor: StyleProjetos.laranja),
              const SizedBox(height: 12),
              for (final arquivo in proposta.arquivos)
                _CartaoArquivoProposta(
                  key: ValueKey('proposta-${arquivo.caminho}'),
                  arquivo: arquivo,
                  estadoCaixa: _estadoCaixaArquivo(arquivo),
                  marcados: _marcados[arquivo.caminho] ?? const {},
                  aoAlternarArquivo: _ocupado ? null : () => _alternarArquivo(arquivo),
                  aoAlternarTrecho: _ocupado ? null : (i) => _alternarTrecho(arquivo, i),
                ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 14),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: StyleProjetos.tinta(0x1F)))),
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              BotaoSecundarioIdv(
                key: const Key('recusar-proposta'),
                rotulo: 'Recusar',
                aoTocar: _ocupado ? null : _recusar,
              ),
              BotaoSecundarioIdv(
                key: const Key('aceitar-selecionados'),
                rotulo: 'Aceitar selecionados ($_totalMarcados)',
                aoTocar: _ocupado || _totalMarcados == 0 ? null : () => _aplicar(tudo: false),
              ),
              BotaoPrincipalIdv(
                key: const Key('aceitar-tudo'),
                rotulo: 'Aceitar tudo',
                carregando: _ocupado,
                aoTocar: () => _aplicar(tudo: true),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _painelArquivos() {
    final estado = _estado;
    final arquivos = estado?.arquivos ?? const <ArquivoSessao>[];
    return ListView(
      key: const Key('painel-arquivos'),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      children: [
        Row(
          children: [
            Expanded(
              child:
                  Text('Mudanças aceitas (${_mudancas.length})', style: fonteIdv(tamanho: 16, peso: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _mudancas.isEmpty
              ? 'Nenhuma ainda. Peça uma mudança à IA ou edite um arquivo à mão.'
              : 'Cada mudança vira um commit vX.Y.Z ao concluir, nesta ordem.',
          style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _mudancas.length; i++) _LinhaMudanca(numero: i + 1, mudanca: _mudancas[i]),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text('Arquivos (${arquivos.length})', style: fonteIdv(tamanho: 16, peso: FontWeight.w700)),
            ),
            BotaoSecundarioIdv(
              key: const Key('novo-arquivo'),
              rotulo: 'Novo arquivo',
              icone: FontAwesomeIcons.fileCirclePlus,
              aoTocar: _ocupado || _concluido ? null : () => _editarArquivo(null),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final arquivo in arquivos)
          _LinhaArquivo(
            key: ValueKey('arquivo-${arquivo.caminho}'),
            arquivo: arquivo,
            aoVer: () => _verArquivo(arquivo),
            aoEditar: _ocupado || _concluido ? null : () => _editarArquivo(arquivo),
            aoRemover: _ocupado || _concluido ? null : () => _removerArquivo(arquivo),
          ),
      ],
    );
  }

  Widget _rodape(bool estreito) {
    final n = _mudancas.length;
    return Padding(
      padding: EdgeInsets.fromLTRB(estreito ? 16 : 28, 14, estreito ? 16 : 28, 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              n == 0 ? 'Nenhuma mudança aceita' : '$n ${n == 1 ? 'mudança aceita' : 'mudanças aceitas'}',
              key: const Key('contador-mudancas'),
              style: fonteIdv(tamanho: 13.5, peso: FontWeight.w600, cor: CoresIdv.textoSecundario),
            ),
          ),
          BotaoSecundarioIdv(rotulo: n == 0 ? 'Fechar' : 'Descartar', aoTocar: _ocupado ? null : _fechar),
          const SizedBox(width: 12),
          BotaoPrincipalIdv(
            key: const Key('concluir-refatoracao'),
            rotulo: 'Concluir',
            carregando: _ocupado && _proposta == null,
            aoTocar: n == 0 || _iaTrabalhando ? null : _concluir,
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// Conversa
// =====================================================================

class _BalaoPessoa extends StatelessWidget {
  const _BalaoPessoa({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: CoresIdv.laranjaSuave,
          borderRadius: BorderRadius.circular(14),
        ),
        child: SelectableText(texto, style: fonteIdv(tamanho: 13.5, altura: 1.4)),
      ),
    );
  }
}

class _BalaoIa extends StatelessWidget {
  const _BalaoIa({
    required this.pedido,
    required this.ocupado,
    required this.aoConfirmarRegras,
    required this.aoCancelar,
  });

  final PedidoRefatoracao pedido;
  final bool ocupado;
  final VoidCallback aoConfirmarRegras;
  final VoidCallback aoCancelar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: StyleProjetos.linhaHover,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _conteudo(),
      ),
    );
  }

  List<Widget> _conteudo() {
    final entendimento = pedido.entendimento;
    final texto = fonteIdv(tamanho: 13.5, altura: 1.45);
    switch (pedido.status) {
      case StatusPedido.analisando:
      case StatusPedido.aplicandoRegras:
      case StatusPedido.reescrevendo:
        return [
          Row(children: [
            const SizedBox(
                width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: CoresIdv.laranja)),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                switch (pedido.status) {
                  StatusPedido.aplicandoRegras => 'Alterando as regras de negócio…',
                  StatusPedido.reescrevendo => 'Reescrevendo os arquivos…',
                  _ => 'Analisando o pedido…',
                },
                style: texto,
              ),
            ),
          ]),
          if (entendimento != null) ...[const SizedBox(height: 8), Text(entendimento, style: texto)],
        ];
      case StatusPedido.conflito:
        return [
          if (entendimento != null) ...[Text(entendimento, style: texto), const SizedBox(height: 10)],
          _CartaoConflito(
            regras: pedido.regras,
            ocupado: ocupado,
            aoConfirmar: aoConfirmarRegras,
            aoCancelar: aoCancelar,
          ),
        ];
      case StatusPedido.pronto:
        final proposta = pedido.proposta;
        return [
          if (entendimento != null) Text(entendimento, style: texto),
          if (proposta != null) ...[
            const SizedBox(height: 6),
            Text(
              '${switch (proposta.status) {
                'aplicada' => 'Proposta aceita',
                'recusada' => 'Proposta recusada',
                _ => 'Proposta pronta',
              }}: ${proposta.arquivos.length} ${proposta.arquivos.length == 1 ? 'arquivo' : 'arquivos'}.',
              style: fonteIdv(tamanho: 13, peso: FontWeight.w600, cor: CoresIdv.textoSecundario),
            ),
          ],
          ..._regrasAplicadas(),
          for (final aviso in pedido.avisos) _Faixa(texto: aviso, cor: StyleProjetos.laranja),
        ];
      case StatusPedido.semMudancas:
        return [
          Text(entendimento ?? 'Nada a mudar no código para este pedido.', style: texto),
          const SizedBox(height: 4),
          Text('Nenhum arquivo precisou mudar.',
              style: fonteIdv(tamanho: 13, peso: FontWeight.w600, cor: CoresIdv.textoSecundario)),
          ..._regrasAplicadas(),
          for (final aviso in pedido.avisos) _Faixa(texto: aviso, cor: StyleProjetos.laranja),
        ];
      case StatusPedido.recusado:
        return [Text(pedido.erro ?? 'A IA não conseguiu atender a este pedido.', style: texto)];
      case StatusPedido.erro:
        return [_Faixa(texto: pedido.erro ?? 'Falha ao processar o pedido.', cor: CoresIdv.vermelho)];
      case StatusPedido.cancelado:
        return [Text('Pedido cancelado. Nenhuma regra nem arquivo mudou.', style: texto)];
    }
  }

  List<Widget> _regrasAplicadas() {
    if (pedido.regrasAplicadas.isEmpty) return const [];
    return [
      const SizedBox(height: 8),
      Text('Regras de negócio alteradas:', style: fonteIdv(tamanho: 13, peso: FontWeight.w600)),
      for (final r in pedido.regrasAplicadas)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '• ${r.codigo ?? 'Requisito'}${switch (r.tipo) {
              'criado' => ' (novo)',
              'separado' => ' (só neste projeto)',
              _ => '',
            }}: ${r.descricao}',
            style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario, altura: 1.4),
          ),
        ),
    ];
  }
}

/// "Este pedido muda regras de negócio": cada regra com o texto atual e o
/// proposto, e os botões de continuar ou cancelar.
class _CartaoConflito extends StatelessWidget {
  const _CartaoConflito({
    required this.regras,
    required this.ocupado,
    required this.aoConfirmar,
    required this.aoCancelar,
  });

  final List<MudancaRegra> regras;
  final bool ocupado;
  final VoidCallback aoConfirmar;
  final VoidCallback aoCancelar;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('cartao-conflito'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: StyleProjetos.superficie,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: StyleProjetos.laranja.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const FaIcon(FontAwesomeIcons.scaleBalanced, size: 14, color: StyleProjetos.laranja),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                regras.length == 1
                    ? 'Este pedido muda uma regra de negócio do projeto'
                    : 'Este pedido muda ${regras.length} regras de negócio do projeto',
                style: fonteIdv(tamanho: 14, peso: FontWeight.w700),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          for (final regra in regras) _regra(regra),
          const SizedBox(height: 6),
          Text(
            'Se continuar, os requisitos são alterados primeiro e só depois o código é refatorado.',
            style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario, altura: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              BotaoPrincipalIdv(
                key: const Key('confirmar-regras'),
                rotulo: 'Alterar regra e continuar',
                carregando: ocupado,
                aoTocar: aoConfirmar,
              ),
              BotaoSecundarioIdv(
                key: const Key('cancelar-conflito'),
                rotulo: 'Cancelar',
                aoTocar: ocupado ? null : aoCancelar,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _regra(MudancaRegra regra) {
    final pequeno = fonteIdv(tamanho: 12.5, altura: 1.4);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            regra.nova
                ? 'Novo requisito${regra.tipoRequisito != null ? ' (${regra.tipoRequisito})' : ''}'
                : (regra.codigo ?? 'Requisito'),
            style: fonteIdv(tamanho: 13, peso: FontWeight.w700),
          ),
          if (!regra.nova && regra.textoAtual != null)
            Text('Hoje: ${regra.textoAtual}',
                style: pequeno.copyWith(color: CoresIdv.vermelho, decoration: TextDecoration.lineThrough)),
          Text('${regra.nova ? 'Texto' : 'Passa a ser'}: ${regra.textoProposto}',
              style: pequeno.copyWith(color: _verdeDiff)),
          if (regra.motivo.isNotEmpty)
            Text('Motivo: ${regra.motivo}', style: pequeno.copyWith(color: CoresIdv.textoSecundario)),
        ],
      ),
    );
  }
}

class _Faixa extends StatelessWidget {
  const _Faixa({required this.texto, required this.cor});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cor.withValues(alpha: 0.35)),
      ),
      child: Text(texto, style: fonteIdv(tamanho: 12.5, altura: 1.4)),
    );
  }
}

// =====================================================================
// Proposta (diff)
// =====================================================================

class _CartaoArquivoProposta extends StatefulWidget {
  const _CartaoArquivoProposta({
    super.key,
    required this.arquivo,
    required this.estadoCaixa,
    required this.marcados,
    required this.aoAlternarArquivo,
    required this.aoAlternarTrecho,
  });

  final ArquivoProposta arquivo;
  final bool? estadoCaixa;
  final Set<int> marcados;
  final VoidCallback? aoAlternarArquivo;
  final ValueChanged<int>? aoAlternarTrecho;

  @override
  State<_CartaoArquivoProposta> createState() => _CartaoArquivoPropostaState();
}

class _CartaoArquivoPropostaState extends State<_CartaoArquivoProposta> {
  bool _aberto = true;

  @override
  Widget build(BuildContext context) {
    final a = widget.arquivo;
    final (rotuloAcao, corAcao) = switch (a.acao) {
      'criar' => ('novo', _verdeDiff),
      'remover' => ('removido', CoresIdv.vermelho),
      _ => ('alterado', CoresIdv.azul),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: StyleProjetos.painel(raio: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _aberto = !_aberto),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
              child: Row(
                children: [
                  Checkbox(
                    key: Key('marcar-arquivo-${a.caminho}'),
                    tristate: true,
                    value: widget.estadoCaixa,
                    activeColor: StyleProjetos.laranja,
                    onChanged: widget.aoAlternarArquivo == null ? null : (_) => widget.aoAlternarArquivo!(),
                  ),
                  Expanded(
                    child: Text(
                      a.caminho,
                      overflow: TextOverflow.ellipsis,
                      style: estiloCodigoFonte(cor: CoresIdv.texto).copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Etiqueta(texto: rotuloAcao, cor: corAcao),
                  const SizedBox(width: 8),
                  Text('+${a.adicionadas}', style: fonteIdv(tamanho: 12.5, peso: FontWeight.w600, cor: _verdeDiff)),
                  const SizedBox(width: 6),
                  Text('−${a.removidas}',
                      style: fonteIdv(tamanho: 12.5, peso: FontWeight.w600, cor: CoresIdv.vermelho)),
                  Icon(_aberto ? Icons.expand_less : Icons.expand_more, color: StyleProjetos.azulEscuro),
                ],
              ),
            ),
          ),
          if (_aberto) ...[
            Divider(height: 1, color: StyleProjetos.tinta(0x1F)),
            if (a.remover)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text('O arquivo será removido.', style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario)),
              )
            else if (a.criar)
              _LinhasDiff(linhas: [
                for (final (i, linha) in (a.conteudoNovo ?? '').split('\n').take(_maxLinhasArquivoNovo).indexed)
                  _LinhaDiff(tipo: '+', texto: linha, numero: i + 1),
                if ((a.conteudoNovo ?? '').split('\n').length > _maxLinhasArquivoNovo)
                  const _LinhaDiff(tipo: ' ', texto: '… (arquivo continua)'),
              ])
            else
              for (final trecho in a.trechos)
                _TrechoView(
                  trecho: trecho,
                  marcado: widget.marcados.contains(trecho.indice),
                  aoAlternar: widget.aoAlternarTrecho == null ? null : () => widget.aoAlternarTrecho!(trecho.indice),
                  caminho: a.caminho,
                ),
          ],
        ],
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.texto, required this.cor});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(texto, style: fonteIdv(tamanho: 11.5, peso: FontWeight.w600, cor: cor)),
    );
  }
}

class _TrechoView extends StatelessWidget {
  const _TrechoView({required this.trecho, required this.marcado, required this.aoAlternar, required this.caminho});

  final TrechoDiff trecho;
  final bool marcado;
  final VoidCallback? aoAlternar;
  final String caminho;

  @override
  Widget build(BuildContext context) {
    final inicioContexto = trecho.linhaAntiga - trecho.contextoAntes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: StyleProjetos.linhaHover,
          padding: const EdgeInsets.fromLTRB(4, 0, 12, 0),
          child: Row(
            children: [
              Checkbox(
                key: Key('marcar-trecho-$caminho-${trecho.indice}'),
                value: marcado,
                activeColor: StyleProjetos.laranja,
                onChanged: aoAlternar == null ? null : (_) => aoAlternar!(),
              ),
              Text(
                'Trecho ${trecho.indice + 1} · linha ${trecho.linhaAntiga}',
                style: fonteIdv(tamanho: 12, peso: FontWeight.w600, cor: CoresIdv.textoSecundario),
              ),
            ],
          ),
        ),
        Opacity(
          opacity: marcado ? 1 : 0.55,
          child: _LinhasDiff(linhas: [
            for (final (i, l) in trecho.contextoAntes.indexed)
              _LinhaDiff(tipo: ' ', texto: l, numero: inicioContexto + i),
            for (final (i, l) in trecho.removidas.indexed)
              _LinhaDiff(tipo: '-', texto: l, numero: trecho.linhaAntiga + i),
            for (final (i, l) in trecho.adicionadas.indexed)
              _LinhaDiff(tipo: '+', texto: l, numero: trecho.linhaNova + i),
            for (final l in trecho.contextoDepois) _LinhaDiff(tipo: ' ', texto: l),
          ]),
        ),
      ],
    );
  }
}

class _LinhaDiff {
  const _LinhaDiff({required this.tipo, required this.texto, this.numero});

  /// '+', '-' ou ' ' (contexto).
  final String tipo;
  final String texto;
  final int? numero;
}

/// Linhas monoespaçadas com fundo verde (+) / vermelho (−), rolagem lateral.
class _LinhasDiff extends StatelessWidget {
  const _LinhasDiff({required this.linhas});

  final List<_LinhaDiff> linhas;

  @override
  Widget build(BuildContext context) {
    final estilo = estiloCodigoFonte(cor: CoresIdv.texto).copyWith(fontSize: 12.5, height: 1.5);
    // Linhas longas rolam para o lado; as curtas ocupam a largura do cartão
    // (o fundo verde/vermelho vai até a borda).
    return LayoutBuilder(
      builder: (context, restricoes) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: restricoes.maxWidth),
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final linha in linhas)
                  Container(
                    color: switch (linha.tipo) {
                      '+' => _verdeDiff.withValues(alpha: 0.12),
                      '-' => CoresIdv.vermelho.withValues(alpha: 0.12),
                      _ => null,
                    },
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '${(linha.numero?.toString() ?? '').padLeft(4)} ${linha.tipo == '-' ? '−' : linha.tipo} ${linha.texto.replaceAll('\t', '    ')}',
                      style: estilo.copyWith(
                        color: switch (linha.tipo) {
                          '+' => _verdeDiff,
                          '-' => CoresIdv.vermelho,
                          _ => CoresIdv.textoSecundario,
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Arquivos e mudanças aceitas
// =====================================================================

class _LinhaMudanca extends StatelessWidget {
  const _LinhaMudanca({required this.numero, required this.mudanca});

  final int numero;
  final MudancaAceita mudanca;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 26,
            child: Text('$numero.', style: fonteIdv(tamanho: 13, peso: FontWeight.w700, cor: CoresIdv.textoSecundario)),
          ),
          FaIcon(
            mudanca.manual ? FontAwesomeIcons.penToSquare : FontAwesomeIcons.wandMagicSparkles,
            size: 13,
            color: StyleProjetos.laranja,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mudanca.titulo, style: fonteIdv(tamanho: 13.5, peso: FontWeight.w600)),
                Text(
                  mudanca.arquivos.map((a) => a.caminho).join(', '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: fonteIdv(tamanho: 12, cor: CoresIdv.textoSecundario),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinhaArquivo extends StatelessWidget {
  const _LinhaArquivo({
    super.key,
    required this.arquivo,
    required this.aoVer,
    required this.aoEditar,
    required this.aoRemover,
  });

  final ArquivoSessao arquivo;
  final VoidCallback aoVer;
  final VoidCallback? aoEditar;
  final VoidCallback? aoRemover;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: aoVer,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          children: [
            FaIcon(FontAwesomeIcons.fileCode, size: 13, color: StyleProjetos.azulEscuro),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                arquivo.caminho,
                overflow: TextOverflow.ellipsis,
                style: estiloCodigoFonte(cor: CoresIdv.texto).copyWith(fontSize: 13),
              ),
            ),
            if (arquivo.tocado) ...[
              const _Etiqueta(texto: 'mudou', cor: StyleProjetos.laranja),
              const SizedBox(width: 4),
            ],
            IconButton(
              tooltip: 'Editar à mão',
              onPressed: aoEditar,
              icon: FaIcon(FontAwesomeIcons.penToSquare, size: 14, color: StyleProjetos.azulEscuro),
            ),
            IconButton(
              tooltip: 'Remover arquivo',
              onPressed: aoRemover,
              icon: const FaIcon(FontAwesomeIcons.trashCan, size: 14, color: CoresIdv.vermelho),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// Diálogos
// =====================================================================

class _Edicao {
  const _Edicao({required this.caminho, required this.conteudo, this.titulo});

  final String caminho;
  final String conteudo;
  final String? titulo;
}

/// Editor de um arquivo (ou de um arquivo novo, com o caminho e as pastas).
class _DialogoEdicao extends StatefulWidget {
  const _DialogoEdicao({required this.caminho, required this.conteudo});

  /// null = arquivo novo.
  final String? caminho;
  final String conteudo;

  @override
  State<_DialogoEdicao> createState() => _DialogoEdicaoState();
}

class _DialogoEdicaoState extends State<_DialogoEdicao> {
  late final _caminho = TextEditingController(text: widget.caminho ?? '');
  late final _conteudo = TextEditingController(text: widget.conteudo);
  final _titulo = TextEditingController();
  String? _erro;

  bool get _novo => widget.caminho == null;

  @override
  void dispose() {
    _caminho.dispose();
    _conteudo.dispose();
    _titulo.dispose();
    super.dispose();
  }

  void _salvar() {
    final caminho = _caminho.text.trim().replaceAll('\\', '/');
    if (caminho.isEmpty || caminho.endsWith('/')) {
      setState(() => _erro = 'Informe o caminho do arquivo, com as pastas (ex.: lib/telas/inicio.dart).');
      return;
    }
    if (!_novo && _conteudo.text == widget.conteudo) {
      setState(() => _erro = 'Nada mudou neste arquivo.');
      return;
    }
    Navigator.pop(context, _Edicao(caminho: caminho, conteudo: _conteudo.text, titulo: _titulo.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final tela = MediaQuery.sizeOf(context);
    return Dialog(
      backgroundColor: StyleProjetos.superficie,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(StyleProjetos.sidebarAbertaRaio)),
      child: Theme(
        data: temaIdv(Theme.of(context)),
        child: SizedBox(
          width: (tela.width - 48).clamp(0.0, 960.0).toDouble(),
          height: (tela.height - 48).clamp(0.0, 760.0).toDouble(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_novo ? 'Novo arquivo' : 'Editar ${widget.caminho}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: fonteIdv(tamanho: 18, peso: FontWeight.w700)),
                const SizedBox(height: 12),
                if (_novo) ...[
                  TextField(
                    key: const Key('campo-caminho-arquivo'),
                    controller: _caminho,
                    style: estiloCodigoFonte(cor: CoresIdv.texto).copyWith(fontSize: 13.5),
                    decoration: const InputDecoration(
                      labelText: 'Caminho (as pastas são criadas junto)',
                      hintText: 'lib/telas/inicio.dart',
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Expanded(
                  child: TextField(
                    key: const Key('campo-conteudo-arquivo'),
                    controller: _conteudo,
                    expands: true,
                    maxLines: null,
                    minLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    style: estiloCodigoFonte(cor: CoresIdv.texto).copyWith(fontSize: 13, height: 1.45),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: CoresIdv.campo,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('campo-titulo-mudanca'),
                  controller: _titulo,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Resumo da mudança (título do commit, opcional)',
                    counterText: '',
                  ),
                ),
                if (_erro != null) ...[
                  const SizedBox(height: 8),
                  Text(_erro!, style: fonteIdv(tamanho: 13, cor: CoresIdv.vermelho)),
                ],
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    BotaoSecundarioIdv(rotulo: 'Cancelar', aoTocar: () => Navigator.pop(context)),
                    const SizedBox(width: 12),
                    BotaoPrincipalIdv(
                      key: const Key('salvar-edicao'),
                      rotulo: _novo ? 'Criar arquivo' : 'Salvar edição',
                      aoTocar: _salvar,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Antes de concluir: os commits que vão nascer e se vão para o GitHub.
/// Devolve `publicar` (true/false) ou null se cancelou.
class _DialogoConcluir extends StatefulWidget {
  const _DialogoConcluir({
    required this.mudancas,
    required this.repositorioUrl,
    required this.branch,
    required this.podePublicar,
    required this.propostaAberta,
  });

  final List<MudancaAceita> mudancas;
  final String? repositorioUrl;
  final String? branch;
  final bool podePublicar;
  final bool propostaAberta;

  @override
  State<_DialogoConcluir> createState() => _DialogoConcluirState();
}

class _DialogoConcluirState extends State<_DialogoConcluir> {
  late bool _publicar = widget.podePublicar;

  @override
  Widget build(BuildContext context) {
    final n = widget.mudancas.length;
    final secundario = fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario, altura: 1.45);
    return Dialog(
      backgroundColor: StyleProjetos.superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(StyleProjetos.sidebarAbertaRaio)),
      child: Theme(
        data: temaIdv(Theme.of(context)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Concluir a refatoração', style: fonteIdv(tamanho: 20, peso: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                  'Nasce uma versão nova do código com ${n == 1 ? 'a mudança aceita' : 'as $n mudanças aceitas'}. '
                  'A versão atual não muda.',
                  style: secundario,
                ),
                if (widget.propostaAberta) ...[
                  const SizedBox(height: 8),
                  const _Faixa(
                    texto: 'A proposta aberta (ainda não aceita) fica de fora.',
                    cor: StyleProjetos.laranja,
                  ),
                ],
                const SizedBox(height: 14),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (var i = 0; i < n; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            'Commit ${i + 1}: ${widget.mudancas[i].titulo}',
                            style: fonteIdv(tamanho: 13.5, peso: FontWeight.w500),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (widget.repositorioUrl == null)
                  Text('Esta versão não está no GitHub: a versão nova fica só no sistema.', style: secundario)
                else ...[
                  CheckboxListTile(
                    key: const Key('publicar-commits'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: StyleProjetos.laranja,
                    value: _publicar,
                    onChanged: widget.podePublicar ? (v) => setState(() => _publicar = v ?? false) : null,
                    title: Text('Enviar os commits ao GitHub', style: fonteIdv(tamanho: 14, peso: FontWeight.w600)),
                    subtitle: Text(
                      widget.podePublicar
                          ? 'Um commit por mudança em ${widget.repositorioUrl}${widget.branch != null ? ' (branch ${widget.branch})' : ''}, '
                              'com título vX.Y.Z continuando a numeração do branch.'
                          : 'A versão base não terminou de ser publicada. Depois de concluir, use "Publicar no GitHub" na versão nova.',
                      style: secundario,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    BotaoSecundarioIdv(rotulo: 'Voltar', aoTocar: () => Navigator.pop(context)),
                    const SizedBox(width: 12),
                    BotaoPrincipalIdv(
                      key: const Key('confirmar-conclusao'),
                      rotulo: 'Salvar versão nova',
                      aoTocar: () => Navigator.pop(context, _publicar && widget.podePublicar),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DialogoResultado extends StatelessWidget {
  const _DialogoResultado({required this.resultado, required this.publicou});

  final ResultadoRefatoracao resultado;
  final bool publicou;

  @override
  Widget build(BuildContext context) {
    final secundario = fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario, altura: 1.45);
    return Dialog(
      backgroundColor: StyleProjetos.superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(StyleProjetos.sidebarAbertaRaio)),
      child: Theme(
        data: temaIdv(Theme.of(context)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Versão nova salva', style: fonteIdv(tamanho: 20, peso: FontWeight.w700)),
                const SizedBox(height: 8),
                if (resultado.commits.isNotEmpty) ...[
                  Text('Commits enviados ao GitHub:', style: secundario),
                  const SizedBox(height: 6),
                  for (final c in resultado.commits)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('${c.versao} · ${c.titulo}', style: fonteIdv(tamanho: 13.5, peso: FontWeight.w600)),
                    ),
                ] else if (!publicou || resultado.repositorioUrl == null)
                  Text('O código refatorado está na aba Código como a versão mais recente.', style: secundario),
                if (resultado.erroGithub != null)
                  _Faixa(
                    texto: '${resultado.erroGithub} A versão nova ficou salva no sistema.',
                    cor: CoresIdv.vermelho,
                  ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerRight,
                  child: BotaoPrincipalIdv(
                    key: const Key('abrir-versao-nova'),
                    rotulo: 'Abrir versão nova',
                    aoTocar: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
