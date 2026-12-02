import 'dart:convert';
import 'dart:typed_data';

import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/models/documento_conteudo.dart';
import 'package:fabrica_software_app/providers/documento_editor_provider.dart';
import 'package:fabrica_software_app/providers/secao_hover_provider.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/screens/Documento/Refatorar_Codigo_Screen.dart';
import 'package:fabrica_software_app/screens/Documento/components/Codigo_Fonte_Viewer.dart';
import 'package:fabrica_software_app/screens/Documento/components/moldura_documento.dart';
import 'package:fabrica_software_app/screens/Documento/components/SecaoRevisao_Widget.dart';
import 'package:fabrica_software_app/screens/Documento/components/Secao_Widget.dart';
import 'package:fabrica_software_app/screens/Documento/components/Tabela_Editavel.dart';
import 'package:fabrica_software_app/screens/Documento/components/texto_documento.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/services/documento_pdf_builder.dart';
import 'package:fabrica_software_app/services/documento_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/Chat_IA_Panel.dart';

// =====================================================================
// Documentos e artefatos no jeito do Google Docs, com a IDV do projeto:
// - topo com o nome, os menus (Arquivo, Inserir, Ver, Ferramentas) e o
//   estado do salvamento (salva sozinho);
// - barra de ferramentas em pílula (zoom, estilo do título, inserir, IA);
// - "Estrutura do documento" à esquerda e a folha no centro, editável
//   direto no texto;
// - o que é só daqui continua: retrabalhar seções com IA, ver as
//   alterações desde que abriu e o formato de diagrama Mermaid.
// =====================================================================

const _vermelho = Color(0xFFD62A1E);

class VisualizarDocumentoScreen extends StatefulWidget {
  final int documentoId;
  final String nomeArquivo;
  final String arquivoUrl;

  /// Nome do projeto dono do documento. Só serve ao formato "codigo" (sugere
  /// o nome do repositório ao publicar no GitHub); opcional.
  final String? nomeProjeto;

  /// O projeto tem tela (não é API): no formato "codigo", a publicação oferece o
  /// GitHub Pages.
  final bool aceitaPages;

  const VisualizarDocumentoScreen({
    super.key,
    required this.documentoId,
    required this.nomeArquivo,
    required this.arquivoUrl,
    this.nomeProjeto,
    this.aceitaPages = false,
  });

  @override
  State<VisualizarDocumentoScreen> createState() =>
      _VisualizarDocumentoScreenState();
}

class _VisualizarDocumentoScreenState extends State<VisualizarDocumentoScreen> {
  late final SecaoHoverProvider _hoverProvider;
  DocumentoEditorProvider? _editorProvider; // só no formato "texto"

  bool _carregando = true;
  String? _erro;
  Map<String, dynamic>? _conteudoDiagrama; // não-nulo = formato "mermaid"
  CodigoFonte? _codigoFonte; // não-nulo = formato "codigo" (documento Código-Fonte)

  @override
  void initState() {
    super.initState();
    _hoverProvider = SecaoHoverProvider();
    _decidirFormatoECarregar();
  }

  // "Texto", "diagrama Mermaid" e "código" são diferentes demais para o
  // mesmo editor (o editor é todo em volta de seções editáveis, retrabalho
  // com IA, PDF por seção; o código é uma árvore de arquivos). O formato é
  // decidido antes, pelo conteudo_json bruto.
  /// "Refatorar com IA": a versão nova é outro documento; volta à tela
  /// anterior com o id dela (a aba Código do projeto já a abre).
  Future<void> _refatorarCodigo() async {
    final novaVersao = await mostrarDialogo<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ModalRefatorarCodigo(documentoId: widget.documentoId, nomeArquivo: widget.nomeArquivo),
    );
    if (novaVersao == null || !mounted) return;
    avisarApp('Versão nova do código salva.', tipo: TipoAviso.sucesso);
    Navigator.pop(context, novaVersao);
  }

  Future<void> _decidirFormatoECarregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final conteudo =
          await DocumentoService().getConteudoDocumento(widget.documentoId);
      if (!mounted) return;

      if (conteudo != null && conteudo['formato'] == 'mermaid') {
        setState(() {
          _conteudoDiagrama = conteudo;
          _carregando = false;
        });
        return;
      }

      // Documento "Código-Fonte" (gerado em "Gerar Código com IA"): árvore de
      // arquivos + publicação no GitHub, sem editor de seções.
      if (conteudo != null && conteudo['formato'] == 'codigo') {
        setState(() {
          _codigoFonte = CodigoFonte.fromJson(conteudo);
          _carregando = false;
        });
        return;
      }

      _editorProvider?.dispose();
      _editorProvider = DocumentoEditorProvider(
          documentoId: widget.documentoId, hoverProvider: _hoverProvider);
      // O conteúdo já veio acima: não baixa de novo (antes eram 2 pedidos).
      _editorProvider!.carregarDe(conteudo);
      if (!mounted) return;
      setState(() => _carregando = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar o documento.';
        _carregando = false;
      });
    }
  }

  @override
  void dispose() {
    _hoverProvider.dispose();
    _editorProvider?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return MolduraDocumento(
        cabecalho: CabecalhoDocumento(nome: widget.nomeArquivo),
        corpo: const Center(
            child: CircularProgressIndicator(color: CoresIdv.laranja)),
      );
    }

    if (_erro != null) {
      return MolduraDocumento(
        cabecalho: CabecalhoDocumento(nome: widget.nomeArquivo),
        corpo: _EstadoVazio(
          icone: FontAwesomeIcons.circleExclamation,
          titulo: _erro!,
          acao: BotaoSecundarioIdv(
            rotulo: 'Tentar novamente',
            icone: FontAwesomeIcons.rotateRight,
            aoTocar: _decidirFormatoECarregar,
          ),
        ),
      );
    }

    if (_conteudoDiagrama != null) {
      return _DiagramaMermaid(
          nomeArquivo: widget.nomeArquivo, conteudo: _conteudoDiagrama!);
    }

    if (_codigoFonte != null) {
      return CodigoFonteViewer(
        codigo: _codigoFonte!,
        documentoId: widget.documentoId,
        nomeArquivo: widget.nomeArquivo,
        nomeProjeto: widget.nomeProjeto,
        aceitaPages: widget.aceitaPages,
        acoesExtras: [
          BotaoSecundarioIdv(
            key: const Key('refatorar-codigo'),
            rotulo: 'Refatorar com IA',
            icone: FontAwesomeIcons.wandMagicSparkles,
            aoTocar: _refatorarCodigo,
          ),
        ],
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _hoverProvider),
        ChangeNotifierProvider.value(value: _editorProvider!),
      ],
      child: _EditorDocumento(
          nomeArquivo: widget.nomeArquivo, arquivoUrl: widget.arquivoUrl),
    );
  }
}

// =====================================================================
// Editor (formato texto)
// =====================================================================

class _EditorDocumento extends StatefulWidget {
  const _EditorDocumento({required this.nomeArquivo, required this.arquivoUrl});
  final String nomeArquivo;
  final String arquivoUrl;

  @override
  State<_EditorDocumento> createState() => _EditorDocumentoState();
}

class _EditorDocumentoState extends State<_EditorDocumento> {
  static const double _larguraPagina = 820;
  static const _zooms = [0.5, 0.75, 0.9, 1.0, 1.25, 1.5];

  double _zoom = 1.0;
  bool _mostrarEstrutura = true;

  // Chat com a IA para editar o documento inteiro em linguagem natural.
  // Tela larga: painel à direita da folha; estreita: folha por baixo.
  bool _mostrarChat = false;
  final _rolagem = ScrollController();

  late final DocumentoEditorProvider _p =
      context.read<DocumentoEditorProvider>();
  late final ControladorDoc _tituloCtrl;
  late final ControladorDoc _sumarioCtrl;
  late final ControladorDoc _conclusaoCtrl;

  // Busca (Ctrl+F)
  bool _buscando = false;
  final _buscaCtrl = TextEditingController();
  final _focoBusca = FocusNode();

  ControladorDoc _ctrl(
      String? texto, String campo, ValueChanged<String> aoMudar) {
    final doc = _p.documento;
    return ControladorDoc(
      text: doc?.paraExibicao(texto ?? '') ?? (texto ?? ''),
      campo: () => campo,
      busca: _p.busca,
      aoMudar: (t) => aoMudar(_p.documento?.paraModelo(t) ?? t),
    );
  }

  @override
  void initState() {
    super.initState();
    final doc = _p.documento;
    _tituloCtrl = _ctrl(doc?.titulo, 'doc-titulo', _p.atualizarTituloDocumento);
    _sumarioCtrl =
        _ctrl(doc?.sumarioExecutivo, 'doc-sumario', _p.atualizarSumario);
    _conclusaoCtrl =
        _ctrl(doc?.conclusao, 'doc-conclusao', _p.atualizarConclusao);
    _p.busca.addListener(_irParaOcorrencia);
  }

  @override
  void dispose() {
    _p.busca.removeListener(_irParaOcorrencia);
    _rolagem.dispose();
    _tituloCtrl.dispose();
    _sumarioCtrl.dispose();
    _conclusaoCtrl.dispose();
    _buscaCtrl.dispose();
    _focoBusca.dispose();
    super.dispose();
  }

  void _abrirBusca() {
    setState(() => _buscando = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focoBusca.requestFocus();
      _buscaCtrl.selection =
          TextSelection(baseOffset: 0, extentOffset: _buscaCtrl.text.length);
    });
    if (_buscaCtrl.text.isNotEmpty)
      _p.busca.definir(_buscaCtrl.text, _p.documento);
  }

  void _fecharBusca() {
    setState(() => _buscando = false);
    _p.busca.limpar();
  }

  int? _ultimaOcorrencia;

  /// Rola até o resultado atual da busca.
  void _irParaOcorrencia() {
    final o = _p.busca.ocorrenciaAtual;
    if (o == null) return;
    final chave = Object.hash(o.campo, o.inicio, _p.busca.atual);
    if (chave == _ultimaOcorrencia) return;
    _ultimaOcorrencia = chave;
    _rolarAte(o.ancora, alinhamento: 0.15);
  }

  /// Altura medida de cada parte da folha (lista preguiçosa).
  final Map<int, double> _alturas = {};

  /// Leva a folha até a [ancora]. Se a parte ainda não foi montada (fora da
  /// tela), pula para a posição estimada pelas alturas já medidas e ajusta
  /// quando ela aparece.
  void _rolarAte(String ancora, {double alinhamento = 0.1}) {
    void ajustar(BuildContext ctx) => Scrollable.ensureVisible(ctx,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        alignment: alinhamento);
    final ctx = _p.ancora(ancora).currentContext;
    if (ctx != null) {
      ajustar(ctx);
      return;
    }
    final doc = _p.documento;
    if (doc == null || !_rolagem.hasClients) return;
    final pecas = pecasDaFolha(doc,
        editando: _p.editMode,
        revisao: _p.modoRevisao,
        nRevisao: _p.modoRevisao ? _p.arvoreRevisao.length : 0);
    final alvo = indiceDaAncora(doc, pecas, ancora);
    if (alvo == null) return;
    // Posição estimada pelas alturas já medidas (média para as outras).
    // Cada salto mede mais partes: recalcula até a parte ser montada.
    void saltar() {
      final medidas = _alturas.values;
      final media =
          medidas.isEmpty ? 300.0 : medidas.reduce((a, b) => a + b) / medidas.length;
      var offset = 0.0;
      for (var i = 0; i < alvo; i++) {
        offset += _alturas[i] ?? media;
      }
      final pos = _rolagem.position;
      _rolagem.jumpTo(offset.clamp(pos.minScrollExtent, pos.maxScrollExtent));
    }

    saltar();
    var tentativas = 0;
    void depois(_) {
      if (!mounted || !_rolagem.hasClients) return;
      final c = _p.ancora(ancora).currentContext;
      if (c != null) {
        ajustar(c);
      } else if (++tentativas < 8) {
        saltar();
        WidgetsBinding.instance.addPostFrameCallback(depois);
      }
    }
    WidgetsBinding.instance.addPostFrameCallback(depois);
  }

  /// Insere "[Tabela N]" no campo com o cursor.
  void _referenciarTabela(int numero) {
    final campo = _p.campoAtivo;
    if (campo == null) {
      avisar(context, 'Clique no texto onde a referência deve entrar.',
          tipo: TipoAviso.info);
      return;
    }
    campo.inserir('[Tabela $numero]');
  }

  void _mudarZoom(int passo) {
    final i = _zooms.indexWhere((z) => (z - _zoom).abs() < 0.01);
    final novo = (i < 0 ? 3 : i) + passo;
    if (novo < 0 || novo >= _zooms.length) return;
    setState(() => _zoom = _zooms[novo]);
  }

  Future<void> _abrirNoGoogleDocs() async {
    // Só abre links http(s): documentos que ainda não têm link externo (ex.:
    // marcador "codigo-fonte://pendente") nunca vão para o url_launcher.
    final uri = Uri.tryParse(widget.arquivoUrl);
    final abriu = uri != null &&
        arquivoUrlAbrivel(widget.arquivoUrl) &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abriu && mounted)
      avisar(context, 'Não foi possível abrir o Google Docs.');
  }

  Future<void> _baixarPdf(DocumentoEditorProvider p) async {
    final documento = p.documento;
    if (documento == null) return;
    try {
      final bytes = await construirPdfDocumento(documento);
      await Printing.sharePdf(
          bytes: bytes, filename: '${widget.nomeArquivo}.pdf');
    } catch (_) {
      if (mounted) avisar(context, 'Não foi possível gerar o PDF.');
    }
  }

  /// Tela sem espaço para o painel da estrutura: abre por baixo e fecha
  /// ao escolher uma seção.
  void _estruturaEmFolha(DocumentoEditorProvider p) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: StyleProjetos.superficie,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
            child: _Estrutura(
              documento: p.documento!,
              selecionada: p.selectedSecaoId,
              aoEscolher: (id) {
                Navigator.pop(ctx);
                _irPara(id, p);
              },
            ),
          ),
        ),
      ),
    );
  }

  static const _placeholderChat =
      'ex: adicione uma seção sobre backup, detalhe mais a seção 5...';

  Widget _painelChat(DocumentoEditorProvider p, {VoidCallback? aoFechar}) =>
      ListenableBuilder(
        listenable: p,
        builder: (_, __) => ChatIAPanel(
          mensagens: p.mensagensChat,
          isLoading: p.isConversando,
          onEnviar: p.enviarMensagemChat,
          placeholder: _placeholderChat,
          subtitulo: 'Peça mudanças no documento inteiro.',
          aoFechar: aoFechar,
        ),
      );

  void _alternarChat(DocumentoEditorProvider p, bool largo) {
    if (largo) {
      setState(() => _mostrarChat = !_mostrarChat);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(ctx).height * 0.8,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: _painelChat(p, aoFechar: () => Navigator.pop(ctx)),
          ),
        ),
      ),
    );
  }

  Future<void> _salvarAgora(DocumentoEditorProvider p) async {
    final ok = await p.salvar();
    if (!mounted) return;
    avisar(context,
        ok ? 'Documento salvo.' : 'Não foi possível salvar o documento.',
        tipo: ok ? TipoAviso.sucesso : TipoAviso.erro);
  }

  void _irPara(int localId, DocumentoEditorProvider p) {
    _rolarAte('sec:$localId');
    if (p.editMode) p.selecionar(localId);
  }

  void _novaSecao(DocumentoEditorProvider p) {
    final sel = p.selectedSecaoId;
    if (sel != null) {
      p.adicionarSecaoIrma(sel);
    } else {
      p.adicionarSecaoRaiz();
    }
  }

  Future<void> _removerSecao(DocumentoEditorProvider p) async {
    final sel = p.selectedSecaoId;
    if (sel == null) return;
    final confirmar = await mostrarDialogo<bool>(
      context: context,
      builder: (ctx) => ConfirmacaoIdv(
        titulo: 'Remover seção',
        mensagem:
            'Esta seção e tudo o que estiver dentro dela serão removidos.',
        rotuloAcao: 'Remover seção',
        aoConfirmar: () => Navigator.pop(ctx, true),
      ),
    );
    if (confirmar == true) p.removerSecao(sel);
  }

  Future<void> _retrabalharComIA(DocumentoEditorProvider p) async {
    // A seção com o cursor já vem marcada.
    final sel = p.selectedSecaoId;
    if (p.secoesSelecionadasParaRetrabalho.isEmpty && sel != null) {
      p.alternarSelecaoParaRetrabalho(sel);
    }
    final instrucao = await mostrarDialogo<String>(
      context: context,
      builder: (_) => _PainelRetrabalho(provider: p),
    );
    if (instrucao == null || !mounted) return;
    final ok = await p.retrabalharSelecionadasComIA(instrucao);
    if (!mounted) return;
    avisar(
      context,
      ok
          ? 'Seções reescritas. Veja o que mudou em "Ver alterações".'
          : 'Não foi possível retrabalhar as seções com a IA.',
      tipo: ok ? TipoAviso.sucesso : TipoAviso.erro,
    );
  }

  Future<bool> _confirmarSaida() async {
    final p = context.read<DocumentoEditorProvider>();
    if (await p.salvar()) return true;
    if (!mounted) return false;
    final escolha = await mostrarDialogo<String>(
      context: context,
      builder: (ctx) =>
          _DialogoAlteracoesPendentes(aoEscolher: (e) => Navigator.pop(ctx, e)),
    );
    if (escolha == 'salvar') return p.salvar();
    return escolha == 'descartar';
  }

  // A raiz só se redesenha quando muda o modo, o carregamento ou a IA.
  // Seleção, estrutura e status ficam com a barra, a folha e o cabeçalho,
  // cada um escutando só o que usa.
  @override
  Widget build(BuildContext context) {
    final p = context.read<DocumentoEditorProvider>();
    final (carregando, temDoc, modo, retrabalhando) = context
        .select<DocumentoEditorProvider, (bool, bool, String, bool)>((p) =>
            (p.carregando, p.documento != null, p.modo, p.retrabalhandoComIA));
    final largo = MediaQuery.of(context).size.width >= 1100;

    // Os itens dos menus são montados na hora de abrir (pegam a seleção atual).
    List<_ItemMenu> arquivo() => [
          _ItemMenu('Salvar agora', FontAwesomeIcons.floppyDisk,
              !temDoc || p.isSaving ? null : () => _salvarAgora(p)),
          _ItemMenu('Baixar PDF', FontAwesomeIcons.filePdf,
              !temDoc ? null : () => _baixarPdf(p)),
          _ItemMenu(
              'Abrir no Google Docs',
              FontAwesomeIcons.arrowUpRightFromSquare,
              widget.arquivoUrl.isEmpty ? null : _abrirNoGoogleDocs),
        ];
    List<_ItemMenu> inserir() {
      final editando = p.editMode && temDoc;
      final sel = p.selectedSecaoId;
      return [
        _ItemMenu('Seção', FontAwesomeIcons.plus,
            editando ? () => _novaSecao(p) : null),
        _ItemMenu('Subseção', FontAwesomeIcons.turnDown,
            editando && sel != null ? () => p.adicionarSubsecao(sel) : null),
        _ItemMenu('Item de lista', FontAwesomeIcons.listUl,
            editando && sel != null ? () => p.adicionarItem(sel) : null),
        _ItemMenu('Tabela', FontAwesomeIcons.table,
            editando ? p.adicionarTabela : null),
      ];
    }

    List<_ItemMenu> ver() => [
          _ItemMenu(
              _mostrarEstrutura ? 'Ocultar estrutura' : 'Mostrar estrutura',
              FontAwesomeIcons.listOl,
              () => setState(() => _mostrarEstrutura = !_mostrarEstrutura)),
          _ItemMenu('Editando', FontAwesomeIcons.penToSquare,
              !temDoc ? null : () => p.definirModo('editando')),
          _ItemMenu('Visualizando', FontAwesomeIcons.eye,
              !temDoc ? null : () => p.definirModo('visualizando')),
          _ItemMenu('Ver alterações', FontAwesomeIcons.codeCompare,
              !temDoc ? null : () => p.definirModo('alteracoes')),
        ];
    List<_ItemMenu> ferramentas() => [
          _ItemMenu(
              'Retrabalhar com IA',
              FontAwesomeIcons.wandMagicSparkles,
              !temDoc || p.retrabalhandoComIA
                  ? null
                  : () => _retrabalharComIA(p)),
          _ItemMenu(
              largo && _mostrarChat
                  ? 'Fechar conversa com a IA'
                  : 'Conversar com a IA',
              FontAwesomeIcons.comments,
              !temDoc ? null : () => _alternarChat(p, largo)),
        ];

    final menus = [
      _Menu('Arquivo', arquivo),
      _Menu('Inserir', inserir),
      _Menu('Ver', ver),
      _Menu('Ferramentas', ferramentas),
    ];

    final acoes = <Widget>[
      if (temDoc) _SeletorModo(modo: modo, aoMudar: p.definirModo),
      if (largo && temDoc)
        BotaoSecundarioIdv(
          rotulo: _mostrarChat ? 'Fechar chat' : 'Conversar com a IA',
          icone: FontAwesomeIcons.comments,
          aoTocar: () => _alternarChat(p, largo),
        ),
      if (largo && temDoc)
        BotaoSecundarioIdv(
          rotulo: 'Baixar PDF',
          icone: FontAwesomeIcons.filePdf,
          aoTocar: () => _baixarPdf(p),
        ),
    ];

    final moldura = MolduraDocumento(
      cabecalho: CabecalhoDocumento(
        nome: widget.nomeArquivo,
        menus: menus,
        status: ListenableBuilder(
          listenable: Listenable.merge([p.status, p]),
          builder: (_, __) =>
              _StatusDocumento(provider: p, aoTentarDeNovo: () => p.salvar()),
        ),
        acoes: acoes,
      ),
      barra: !temDoc
          ? null
          : Consumer<DocumentoEditorProvider>(
              builder: (_, prov, __) => _BarraFerramentas(
                zoom: _zoom,
                aoZoom: _mudarZoom,
                provider: prov,
                aoNovaSecao: () => _novaSecao(prov),
                aoRemoverSecao: () => _removerSecao(prov),
                aoIA: () => _retrabalharComIA(prov),
                buscando: _buscando,
                aoBuscar: _buscando ? _fecharBusca : _abrirBusca,
                aoReferenciar: _referenciarTabela,
                estruturaVisivel: largo && _mostrarEstrutura,
                aoEstrutura: largo
                    ? () =>
                        setState(() => _mostrarEstrutura = !_mostrarEstrutura)
                    : () => _estruturaEmFolha(prov),
              ),
            ),
      corpo: _corpo(p, carregando, temDoc, retrabalhando, largo),
    );

    // A saída depende de haver algo não salvo: escuta só o status.
    final comAtalhos = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true):
            _abrirBusca,
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true): _abrirBusca,
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_buscando) _fecharBusca();
        },
      },
      child: Focus(autofocus: true, child: moldura),
    );
    return ValueListenableBuilder<int>(
      valueListenable: p.status,
      builder: (context, _, filho) => PopScope(
        canPop: !p.isDirty && !p.isSaving,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          if (await _confirmarSaida() && context.mounted) {
            Navigator.of(context).pop();
          }
        },
        child: filho!,
      ),
      child: comAtalhos,
    );
  }

  Widget _corpo(DocumentoEditorProvider p, bool carregando, bool temDoc,
      bool retrabalhando, bool largo) {
    if (carregando) {
      return const Center(
          child: CircularProgressIndicator(color: CoresIdv.laranja));
    }
    if (!temDoc) {
      return _EstadoVazio(
        icone: FontAwesomeIcons.fileLines,
        titulo: 'Este documento não tem conteúdo editável no app.',
        texto:
            'Documentos gerados antes desta atualização só abrem no Google Docs.',
        acao: widget.arquivoUrl.isEmpty
            ? null
            : BotaoSecundarioIdv(
                rotulo: 'Abrir no Google Docs',
                icone: FontAwesomeIcons.arrowUpRightFromSquare,
                aoTocar: _abrirNoGoogleDocs,
              ),
      );
    }

    return Column(
      children: [
        if (retrabalhando)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: const LinearProgressIndicator(
                minHeight: 3,
                color: CoresIdv.laranja,
                backgroundColor: Color(0x33FF5F00),
              ),
            ),
          ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_mostrarEstrutura && largo) ...[
                SizedBox(
                  width: 250,
                  // Redesenha com seleção/estrutura (Consumer) e com o texto
                  // dos títulos (titulos), sem mexer na folha.
                  child: Consumer<DocumentoEditorProvider>(
                    builder: (_, prov, __) => ValueListenableBuilder<int>(
                      valueListenable: prov.titulos,
                      builder: (_, __, ___) => _Estrutura(
                        documento: prov.documento!,
                        selecionada: prov.selectedSecaoId,
                        aoEscolher: (id) => _irPara(id, prov),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 18),
              ],
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _Folha(
                        rolagem: _rolagem,
                        zoom: _zoom,
                        larguraPagina: _larguraPagina,
                        tituloCtrl: _tituloCtrl,
                        sumarioCtrl: _sumarioCtrl,
                        conclusaoCtrl: _conclusaoCtrl,
                        alturas: _alturas,
                      ),
                    ),
                    if (_buscando)
                      Positioned(
                        top: 8,
                        right: MediaQuery.sizeOf(context).width < 600 ? 8 : 16,
                        child: _BarraBusca(
                          controle: _buscaCtrl,
                          foco: _focoBusca,
                          busca: _p.busca,
                          aoMudar: (t) => _p.busca.definir(t, _p.documento),
                          aoFechar: _fecharBusca,
                        ),
                      ),
                  ],
                ),
              ),
              if (_mostrarChat && largo) ...[
                const SizedBox(width: 18),
                SizedBox(
                  width: 320,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _painelChat(p,
                        aoFechar: () => setState(() => _mostrarChat = false)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A folha. Só se redesenha quando muda o modo ou a estrutura (seção,
/// item, tabela): digitar não redesenha nada aqui.
class _Folha extends StatelessWidget {
  const _Folha({
    required this.rolagem,
    required this.zoom,
    required this.larguraPagina,
    required this.tituloCtrl,
    required this.sumarioCtrl,
    required this.conclusaoCtrl,
    required this.alturas,
  });

  /// Altura medida de cada parte (para rolar até uma parte ainda não montada).
  final Map<int, double> alturas;

  final ScrollController rolagem;
  final double zoom;
  final double larguraPagina;
  final ControladorDoc tituloCtrl;
  final ControladorDoc sumarioCtrl;
  final ControladorDoc conclusaoCtrl;

  @override
  Widget build(BuildContext context) {
    final (editando, revisao, _) =
        context.select<DocumentoEditorProvider, (bool, bool, int)>(
            (p) => (p.editMode, p.modoRevisao, p.versao));
    final p = context.read<DocumentoEditorProvider>();
    final doc = p.documento!;

    // Partes da folha, na ordem. Só as visíveis são montadas (lista
    // preguiçosa): um documento grande tem centenas de campos, e montar todos
    // de uma vez travava abrir, buscar e trocar de modo.
    final pecas = pecasDaFolha(doc, editando: editando, revisao: revisao,
        nRevisao: revisao ? p.arvoreRevisao.length : 0);
    final estreito = MediaQuery.sizeOf(context).width < 700;

    Widget peca(_PecaFolha x) => switch (x.tipo) {
          _TipoPeca.cabecalho => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if ((doc.tipoDocumento ?? '').isNotEmpty ||
                    (doc.versao ?? '').isNotEmpty) ...[
                  Wrap(spacing: 8, children: [
                    if ((doc.tipoDocumento ?? '').isNotEmpty)
                      TagIdv(texto: doc.tipoDocumento!, cor: StyleProjetos.laranja),
                    if ((doc.versao ?? '').isNotEmpty)
                      TagIdv(
                          texto: 'Versão ${doc.versao}',
                          cor: StyleProjetos.azulEscuro),
                  ]),
                  const SizedBox(height: 14),
                ],
                KeyedSubtree(
                  key: p.ancora('doc-topo'),
                  child: _campo(
                    editando: editando,
                    controle: tituloCtrl,
                    estilo: fonteIdv(
                        tamanho: estreito ? 22 : 28,
                        peso: FontWeight.w700,
                        altura: 1.25),
                    dica: 'Título do documento',
                    semQuebra: true,
                  ),
                ),
                const SizedBox(height: 26),
                if ((doc.sumarioExecutivo ?? '').isNotEmpty || editando) ...[
                  const _Rotulo('Sumário executivo'),
                  _campo(
                    editando: editando,
                    controle: sumarioCtrl,
                    estilo: estiloTextoDocumento(),
                    dica: 'Resumo do documento…',
                  ),
                  const SizedBox(height: 22),
                ],
              ],
            ),
          _TipoPeca.secao => SecaoWidget(secao: doc.secoes[x.indice]),
          _TipoPeca.revisao => SecaoRevisaoWidget(no: p.arvoreRevisao[x.indice]),
          _TipoPeca.inserir => Padding(
              padding: const EdgeInsets.only(top: 10, left: 4, bottom: 18),
              child: Wrap(spacing: 4, children: [
                _BotaoInserir('Adicionar seção', FontAwesomeIcons.plus,
                    p.adicionarSecaoRaiz),
                _BotaoInserir('Adicionar tabela', FontAwesomeIcons.table,
                    p.adicionarTabela),
              ]),
            ),
          _TipoPeca.tabela => TabelaEditavel(
              key: ObjectKey(doc.tabelas[x.indice]),
              tabela: doc.tabelas[x.indice],
              indice: x.indice,
              editando: editando,
            ),
          _TipoPeca.conclusao => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 18),
                KeyedSubtree(
                    key: p.ancora('doc-conclusao'),
                    child: const _Rotulo('Conclusão')),
                _campo(
                  editando: editando,
                  controle: conclusaoCtrl,
                  estilo: estiloTextoDocumento(),
                  dica: 'Conclusão do documento…',
                ),
              ],
            ),
        };

    final margem = estreito ? 20.0 : 72.0;
    final topo = estreito ? 24.0 : 64.0;
    final base = estreito ? 32.0 : 72.0;
    final corBorda = StyleProjetos.tinta(0x14);

    // Zoom diferente de 100%: a folha inteira escalada (montada de uma vez).
    if (zoom != 1.0) {
      final pagina = Container(
        constraints: BoxConstraints(minHeight: estreito ? 0 : larguraPagina * 1.414),
        padding: EdgeInsets.fromLTRB(margem, topo, margem, base),
        decoration: BoxDecoration(
          color: StyleProjetos.superficie,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: corBorda),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final x in pecas) peca(x)],
        ),
      );
      return SingleChildScrollView(
        controller: rolagem,
        padding: const EdgeInsets.only(bottom: 40, left: 4, right: 4, top: 2),
        child: Center(
          child: SizedBox(
            width: larguraPagina * zoom,
            child: FittedBox(
              fit: BoxFit.fitWidth,
              alignment: Alignment.topCenter,
              child: SizedBox(width: larguraPagina, child: pagina),
            ),
          ),
        ),
      );
    }

    // 100%: lista preguiçosa. Cada parte é uma faixa da mesma folha (fundo,
    // bordas laterais; cantos arredondados na primeira e na última).
    return ListView.builder(
      key: const PageStorageKey('folha-documento'),
      controller: rolagem,
      padding: EdgeInsets.only(
          bottom: 40, left: estreito ? 0 : 4, right: estreito ? 0 : 4, top: 2),
      cacheExtent: 600,
      itemCount: pecas.length,
      // Com chave por parte, trocar de modo (que tira/põe "Adicionar seção")
      // só move as partes, em vez de remontar as tabelas seguintes.
      findChildIndexCallback: (chave) {
        final i = pecas.indexWhere((x) => ValueKey(x.chave(doc)) == chave);
        return i < 0 ? null : i;
      },
      itemBuilder: (context, i) {
        final primeira = i == 0;
        final ultima = i == pecas.length - 1;
        return Center(
          key: ValueKey(pecas[i].chave(doc)),
          child: SizedBox(
            width: larguraPagina,
            child: _MedirAltura(
              aoMedir: (h) => alturas[i] = h,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                    margem, primeira ? topo : 0, margem, ultima ? base : 0),
                // Documento curto: a folha mantém a altura de uma página.
                constraints: ultima && pecas.length < 6 && !estreito
                    ? const BoxConstraints(minHeight: 420)
                    : null,
                decoration: BoxDecoration(
                  color: StyleProjetos.superficie,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(primeira ? 10 : 0),
                    bottom: Radius.circular(ultima ? 10 : 0),
                  ),
                  border: Border(
                    left: BorderSide(color: corBorda),
                    right: BorderSide(color: corBorda),
                    top: primeira ? BorderSide(color: corBorda) : BorderSide.none,
                    bottom: ultima ? BorderSide(color: corBorda) : BorderSide.none,
                  ),
                ),
                child: peca(pecas[i]),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _campo({
    required bool editando,
    required ControladorDoc controle,
    required TextStyle estilo,
    required String dica,
    bool semQuebra = false,
  }) {
    return TextField(
      controller: controle,
      readOnly: !editando,
      maxLines: null,
      style: estilo,
      inputFormatters: semQuebra ? [SemQuebraDeLinha(() {})] : null,
      decoration: decoracaoDocumento(editando ? dica : ''),
      onChanged: controle.aoMudar,
    );
  }
}

class _BotaoInserir extends StatelessWidget {
  const _BotaoInserir(this.rotulo, this.icone, this.aoTocar);
  final String rotulo;
  final IconData icone;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: aoTocar,
      style: TextButton.styleFrom(
        foregroundColor: StyleProjetos.laranja,
        textStyle: fonteIdv(tamanho: 13.5, peso: FontWeight.w600),
      ),
      icon: FaIcon(icone, size: 12),
      label: Text(rotulo),
    );
  }
}

// =====================================================================
// Peças do topo
// =====================================================================

class _ItemMenu {
  const _ItemMenu(this.rotulo, this.icone, this.aoTocar);
  final String rotulo;
  final IconData icone;
  final VoidCallback? aoTocar;
}

/// Menu de texto do topo ("Arquivo", "Inserir"...), como no Docs.
class _Menu extends StatelessWidget {
  const _Menu(this.rotulo, this.montarItens);
  final String rotulo;

  /// Montados ao abrir o menu (pegam a seleção e o modo do momento).
  final List<_ItemMenu> Function() montarItens;

  @override
  Widget build(BuildContext context) {
    var itens = const <_ItemMenu>[];
    return PopupMenuButton<int>(
      tooltip: '',
      offset: const Offset(0, 30),
      color: StyleProjetos.superficie,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (i) => itens[i].aoTocar?.call(),
      itemBuilder: (_) {
        itens = montarItens();
        return [
          for (var i = 0; i < itens.length; i++)
            PopupMenuItem<int>(
              value: i,
              enabled: itens[i].aoTocar != null,
              height: 40,
              child: Row(children: [
                SizedBox(
                  width: 22,
                  child: FaIcon(itens[i].icone,
                      size: 14,
                      color: itens[i].aoTocar == null
                          ? StyleProjetos.tinta(0x66)
                          : StyleProjetos.azulEscuro),
                ),
                const SizedBox(width: 10),
                Text(itens[i].rotulo,
                    style: fonteIdv(
                        tamanho: 13.5,
                        cor: itens[i].aoTocar == null
                            ? StyleProjetos.tinta(0x66)
                            : StyleProjetos.texto)),
              ]),
            ),
        ];
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(rotulo,
            style: fonteIdv(tamanho: 13.5, cor: StyleProjetos.textoSecundario)),
      ),
    );
  }
}

/// "Salvando…", "Salvo às 14:32", erro com "Tentar de novo"…
class _StatusDocumento extends StatelessWidget {
  const _StatusDocumento(
      {required this.provider, required this.aoTentarDeNovo});
  final DocumentoEditorProvider provider;
  final VoidCallback aoTentarDeNovo;

  @override
  Widget build(BuildContext context) {
    final p = provider;
    Widget linha(Widget icone, String texto,
            {Color? cor}) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          icone,
          const SizedBox(width: 6),
          Flexible(
            child: Text(texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: fonteIdv(
                    tamanho: 12.5, cor: cor ?? StyleProjetos.textoSecundario)),
          ),
        ]);
    const carregando = SizedBox(
      width: 11,
      height: 11,
      child:
          CircularProgressIndicator(strokeWidth: 1.6, color: CoresIdv.laranja),
    );

    if (p.retrabalhandoComIA) {
      return linha(
          carregando,
          p.estagioRetrabalho == 'gerando_reescrita_com_ia'
              ? 'Reescrevendo com IA…'
              : 'Enviando para a IA…');
    }
    if (p.erroSalvar != null && !p.isSaving) {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        linha(
            const FaIcon(FontAwesomeIcons.circleExclamation,
                size: 11, color: _vermelho),
            'Não foi possível salvar',
            cor: _vermelho),
        TextButton(
          onPressed: aoTentarDeNovo,
          style: TextButton.styleFrom(
            foregroundColor: StyleProjetos.laranja,
            visualDensity: VisualDensity.compact,
            textStyle: fonteIdv(tamanho: 12.5, peso: FontWeight.w600),
          ),
          child: const Text('Tentar de novo'),
        ),
      ]);
    }
    if (p.isSaving || p.isDirty) return linha(carregando, 'Salvando…');
    if (p.salvoEm != null) {
      return linha(
          FaIcon(FontAwesomeIcons.cloud,
              size: 11, color: StyleProjetos.textoSecundario),
          'Salvo às ${DateFormat('HH:mm').format(p.salvoEm!)}');
    }
    if (!p.editMode) {
      return linha(
          FaIcon(FontAwesomeIcons.eye,
              size: 11, color: StyleProjetos.textoSecundario),
          p.modoRevisao ? 'Vendo alterações' : 'Somente leitura');
    }
    return linha(
        FaIcon(FontAwesomeIcons.cloud,
            size: 11, color: StyleProjetos.textoSecundario),
        'Salvamento automático');
  }
}

/// Pílula do modo (Editando / Visualizando / Ver alterações), como o seletor
/// de modo do Docs.
class _SeletorModo extends StatelessWidget {
  const _SeletorModo({required this.modo, required this.aoMudar});
  final String modo;
  final ValueChanged<String> aoMudar;

  static const _modos = [
    (
      'editando',
      'Editando',
      FontAwesomeIcons.penToSquare,
      'Edite direto no texto'
    ),
    (
      'visualizando',
      'Visualizando',
      FontAwesomeIcons.eye,
      'Leia ou copie, sem editar'
    ),
    (
      'alteracoes',
      'Ver alterações',
      FontAwesomeIcons.codeCompare,
      'O que mudou desde que abriu'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final atual =
        _modos.firstWhere((m) => m.$1 == modo, orElse: () => _modos.first);
    final compacto = MediaQuery.sizeOf(context).width < 600;
    return PopupMenuButton<String>(
      tooltip: 'Modo',
      offset: const Offset(0, 50),
      color: StyleProjetos.superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: aoMudar,
      itemBuilder: (_) => [
        for (final m in _modos)
          PopupMenuItem<String>(
            value: m.$1,
            height: 56,
            child: Row(children: [
              SizedBox(
                  width: 24,
                  child: FaIcon(m.$3,
                      size: 15,
                      color: m.$1 == modo
                          ? StyleProjetos.laranja
                          : StyleProjetos.azulEscuro)),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(m.$2,
                      style: fonteIdv(tamanho: 13.5, peso: FontWeight.w600)),
                  Text(m.$4,
                      style: fonteIdv(
                          tamanho: 12, cor: StyleProjetos.textoSecundario)),
                ],
              ),
            ]),
          ),
      ],
      child: Container(
        height: compacto ? 40 : 46,
        padding: EdgeInsets.symmetric(horizontal: compacto ? 12 : 18),
        decoration: ShapeDecoration(
          color: StyleProjetos.superficie,
          shape:
              StadiumBorder(side: BorderSide(color: StyleProjetos.tinta(0x33))),
        ),
        // Celular: só o ícone do modo (o nome aparece no menu).
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          FaIcon(atual.$3, size: 14, color: StyleProjetos.laranja),
          if (!compacto) ...[
            const SizedBox(width: 10),
            Text(atual.$2,
                style: fonteIdv(tamanho: 14, peso: FontWeight.w600)),
          ],
          const SizedBox(width: 8),
          FaIcon(FontAwesomeIcons.chevronDown,
              size: 10, color: StyleProjetos.textoSecundario),
        ]),
      ),
    );
  }
}

// =====================================================================
// Barra de ferramentas (pílula)
// =====================================================================

class _BarraFerramentas extends StatelessWidget {
  const _BarraFerramentas({
    required this.zoom,
    required this.aoZoom,
    required this.provider,
    required this.aoNovaSecao,
    required this.aoRemoverSecao,
    required this.aoIA,
    required this.buscando,
    required this.aoBuscar,
    required this.aoReferenciar,
    required this.estruturaVisivel,
    required this.aoEstrutura,
  });

  final double zoom;
  final ValueChanged<int> aoZoom;
  final DocumentoEditorProvider provider;
  final VoidCallback aoNovaSecao;
  final VoidCallback aoRemoverSecao;
  final VoidCallback aoIA;
  final bool buscando;
  final VoidCallback aoBuscar;
  final ValueChanged<int> aoReferenciar;
  final bool estruturaVisivel;
  final VoidCallback aoEstrutura;

  @override
  Widget build(BuildContext context) {
    final p = provider;
    final editando = p.editMode;
    final sel = editando ? p.selectedSecaoId : null;
    final nivel =
        sel == null ? null : p.documento?.buscarPorLocalId(sel)?.nivel;
    final estreito = MediaQuery.sizeOf(context).width < 700;

    Widget divisoria() => Container(
          width: 1,
          height: 22,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: StyleProjetos.tinta(0x1F),
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: StyleProjetos.superficie,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: StyleProjetos.tinta(0x14)),
        boxShadow: [
          BoxShadow(
            color: StyleProjetos.azulEscuro.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _Ferramenta(
              icone: FontAwesomeIcons.listOl,
              dica:
                  estruturaVisivel ? 'Ocultar estrutura' : 'Mostrar estrutura',
              ativo: estruturaVisivel,
              aoTocar: aoEstrutura,
            ),
            _Ferramenta(
              icone: FontAwesomeIcons.magnifyingGlass,
              dica: 'Procurar no documento (Ctrl+F)',
              ativo: buscando,
              aoTocar: p.modoRevisao ? null : aoBuscar,
            ),
            divisoria(),
            // Celular: a folha já ocupa a largura toda; zoom só atrapalha.
            if (!estreito) ...[
              _Ferramenta(
                  icone: FontAwesomeIcons.minus,
                  dica: 'Diminuir zoom',
                  aoTocar: zoom > 0.5 ? () => aoZoom(-1) : null),
              SizedBox(
                width: 48,
                child: Text('${(zoom * 100).round()}%',
                    textAlign: TextAlign.center,
                    style: fonteIdv(tamanho: 13, peso: FontWeight.w600)),
              ),
              _Ferramenta(
                  icone: FontAwesomeIcons.plus,
                  dica: 'Aumentar zoom',
                  aoTocar: zoom < 1.5 ? () => aoZoom(1) : null),
              divisoria(),
            ],
            if (p.modoRevisao) ...[
              const _LegendaAlteracoes(compacta: true),
            ] else ...[
              _EstiloTitulo(
                nivel: nivel,
                aoEscolher:
                    sel == null ? null : (n) => p.atualizarNivel(sel, n),
              ),
              divisoria(),
              _Ferramenta(
                  icone: FontAwesomeIcons.squarePlus,
                  dica: 'Nova seção',
                  aoTocar: editando ? aoNovaSecao : null),
              _Ferramenta(
                  icone: FontAwesomeIcons.turnDown,
                  dica: 'Nova subseção',
                  aoTocar: sel == null ? null : () => p.adicionarSubsecao(sel)),
              _Ferramenta(
                  icone: FontAwesomeIcons.listUl,
                  dica: 'Item de lista',
                  aoTocar: sel == null ? null : () => p.adicionarItem(sel)),
              _Ferramenta(
                  icone: FontAwesomeIcons.table,
                  dica: 'Inserir tabela',
                  aoTocar: editando ? p.adicionarTabela : null),
              _ReferenciaTabela(
                tabelas: p.documento?.tabelas ?? const [],
                habilitado: editando,
                aoEscolher: aoReferenciar,
              ),
              _Ferramenta(
                  icone: FontAwesomeIcons.trashCan,
                  dica: 'Remover seção',
                  cor: _vermelho,
                  aoTocar: sel == null ? null : aoRemoverSecao),
              divisoria(),
              _BotaoIA(
                aoTocar: p.retrabalhandoComIA || !editando ? null : aoIA,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Ferramenta extends StatelessWidget {
  const _Ferramenta({
    required this.icone,
    required this.dica,
    required this.aoTocar,
    this.ativo = false,
    this.cor,
  });

  final IconData icone;
  final String dica;
  final VoidCallback? aoTocar;
  final bool ativo;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final cor = this.cor ?? StyleProjetos.azulEscuro;
    final habilitado = aoTocar != null;
    return Tooltip(
      message: dica,
      child: Material(
        color: ativo ? CoresIdv.laranjaSuave : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: aoTocar,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Center(
              child: FaIcon(icone,
                  size: 14,
                  color: !habilitado
                      ? StyleProjetos.tinta(0x40)
                      : ativo
                          ? StyleProjetos.laranja
                          : cor),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Título 1/2/3" da seção com o cursor (como "Texto normal" do Docs).
class _EstiloTitulo extends StatelessWidget {
  const _EstiloTitulo({required this.nivel, required this.aoEscolher});
  final int? nivel;
  final ValueChanged<int>? aoEscolher;

  @override
  Widget build(BuildContext context) {
    final habilitado = aoEscolher != null;
    final rotulo = nivel == null ? 'Estilo' : 'Título $nivel';
    final cor = habilitado ? StyleProjetos.texto : StyleProjetos.tinta(0x66);
    return Tooltip(
      message: habilitado
          ? 'Estilo do título da seção'
          : 'Clique numa seção para mudar o estilo',
      child: PopupMenuButton<int>(
        enabled: habilitado,
        tooltip: '',
        offset: const Offset(0, 40),
        color: StyleProjetos.superficie,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onSelected: (n) => aoEscolher?.call(n),
        itemBuilder: (_) => [
          for (final n in [1, 2, 3])
            PopupMenuItem<int>(
              value: n,
              child: Text('Título $n',
                  style: estiloTituloSecao(n).copyWith(
                      color: n == nivel ? StyleProjetos.laranja : null)),
            ),
        ],
        child: Container(
          width: 118,
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            Expanded(
                child: Text(rotulo,
                    style: fonteIdv(
                        tamanho: 13, peso: FontWeight.w500, cor: cor))),
            FaIcon(FontAwesomeIcons.chevronDown, size: 9, color: cor),
          ]),
        ),
      ),
    );
  }
}

class _BotaoIA extends StatelessWidget {
  const _BotaoIA({required this.aoTocar});
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final habilitado = aoTocar != null;
    return Opacity(
      opacity: habilitado ? 1 : 0.45,
      child: Material(
        color: CoresIdv.laranjaSuave,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const FaIcon(FontAwesomeIcons.wandMagicSparkles,
                  size: 13, color: StyleProjetos.laranja),
              const SizedBox(width: 8),
              Text('Retrabalhar com IA',
                  style: fonteIdv(
                      tamanho: 13,
                      peso: FontWeight.w600,
                      cor: StyleProjetos.laranja)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _LegendaAlteracoes extends StatelessWidget {
  const _LegendaAlteracoes({this.compacta = false});
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    Widget item(Color cor, String texto) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: cor,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: StyleProjetos.tinta(0x26)),
            ),
          ),
          const SizedBox(width: 6),
          Text(texto,
              style:
                  fonteIdv(tamanho: 12.5, cor: StyleProjetos.textoSecundario)),
        ]);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compacta ? 8 : 0),
      child: Wrap(spacing: 16, runSpacing: 6, children: [
        Text('Alterações desde que o documento foi aberto:',
            style: fonteIdv(tamanho: 12.5, peso: FontWeight.w600)),
        item(corFundoAlteracao, 'Adicionado ou alterado'),
        item(corFundoRemovido, 'Removido'),
      ]),
    );
  }
}

// =====================================================================
// Estrutura do documento (à esquerda)
// =====================================================================

class _Estrutura extends StatelessWidget {
  const _Estrutura({
    required this.documento,
    required this.selecionada,
    required this.aoEscolher,
  });

  final DocumentoConteudo documento;
  final int? selecionada;
  final ValueChanged<int> aoEscolher;

  static void _achatar(
      List<SecaoDocumento> secoes, List<SecaoDocumento> saida) {
    for (final s in secoes) {
      saida.add(s);
      _achatar(s.subsecoes, saida);
    }
  }

  @override
  Widget build(BuildContext context) {
    final todas = <SecaoDocumento>[];
    _achatar(documento.secoes, todas);
    return Container(
      decoration: StyleProjetos.painel(),
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text('Estrutura',
                style: fonteIdv(tamanho: 14.5, peso: FontWeight.w600)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 10),
            child: Text(
                todas.length == 1 ? '1 seção' : '${todas.length} seções',
                style:
                    fonteIdv(tamanho: 12, cor: StyleProjetos.textoSecundario)),
          ),
          Expanded(
            child: todas.isEmpty
                ? Center(
                    child: Text('Nenhuma seção ainda.',
                        style: fonteIdv(
                            tamanho: 12.5, cor: StyleProjetos.textoSecundario)))
                : ListView(
                    children: [
                      for (final s in todas) _itemEstrutura(s),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _itemEstrutura(SecaoDocumento s) {
    final ativo = s.localId == selecionada;
    final vazio = s.titulo.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: ativo ? CoresIdv.laranjaSuave : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => aoEscolher(s.localId),
          child: Padding(
            padding: EdgeInsets.fromLTRB(8 + s.depth * 14.0, 7, 8, 7),
            child: Text(
              vazio ? 'Sem título' : s.titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: fonteIdv(
                tamanho: s.depth == 0 ? 13 : 12.5,
                peso: s.depth == 0 ? FontWeight.w600 : FontWeight.w400,
                cor: ativo
                    ? StyleProjetos.laranja
                    : vazio
                        ? StyleProjetos.textoSecundario
                        : StyleProjetos.texto,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Folha: rótulo, tabela e estado vazio
// =====================================================================

class _Rotulo extends StatelessWidget {
  const _Rotulo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(texto.toUpperCase(),
          style: fonteIdv(
                  tamanho: 11.5,
                  peso: FontWeight.w700,
                  cor: StyleProjetos.laranja)
              .copyWith(letterSpacing: 1.1)),
    );
  }
}

class _EstadoVazio extends StatelessWidget {
  const _EstadoVazio({
    required this.icone,
    required this.titulo,
    this.texto,
    this.acao,
  });

  final IconData icone;
  final String titulo;
  final String? texto;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(32),
        decoration: StyleProjetos.painel(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: StyleProjetos.azulFundo),
              child: FaIcon(icone, size: 20, color: Colors.white),
            ),
            const SizedBox(height: 16),
            Text(titulo,
                textAlign: TextAlign.center,
                style: fonteIdv(tamanho: 15.5, peso: FontWeight.w600)),
            if (texto != null) ...[
              const SizedBox(height: 6),
              Text(texto!,
                  textAlign: TextAlign.center,
                  style: fonteIdv(
                      tamanho: 13, cor: StyleProjetos.textoSecundario)),
            ],
            if (acao != null) ...[const SizedBox(height: 20), acao!],
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// Retrabalhar com IA: escolher as seções e a instrução
// =====================================================================

class _PainelRetrabalho extends StatefulWidget {
  const _PainelRetrabalho({required this.provider});
  final DocumentoEditorProvider provider;

  @override
  State<_PainelRetrabalho> createState() => _PainelRetrabalhoState();
}

class _PainelRetrabalhoState extends State<_PainelRetrabalho> {
  final _instrucao = TextEditingController();

  @override
  void dispose() {
    _instrucao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.provider,
      builder: (context, _) {
        final p = widget.provider;
        final todas = <SecaoDocumento>[];
        _Estrutura._achatar(p.documento?.secoes ?? const [], todas);
        final n = p.secoesSelecionadasParaRetrabalho.length;
        return PainelIdv(
          titulo: 'Retrabalhar com IA',
          ajuda: 'A IA reescreve as seções marcadas, com o documento inteiro '
              'como contexto. Depois, "Ver alterações" mostra o que mudou.',
          rotuloAcao: n == 0
              ? 'Enviar para a IA'
              : n == 1
                  ? 'Reescrever 1 seção'
                  : 'Reescrever $n seções',
          aoConfirmar:
              n == 0 ? null : () => Navigator.pop(context, _instrucao.text),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CampoIdv(
                rotulo: 'O que a IA deve mudar?',
                controle: _instrucao,
                linhas: 3,
                dica:
                    'Opcional. Ex.: deixe mais objetivo, inclua riscos, revise o português.',
              ),
              SecaoIdv('Seções',
                  descricao: 'Marque as que a IA deve reescrever. Uma seção e '
                      'a subseção dela não podem ir juntas.'),
              const SizedBox(height: 6),
              for (final s in todas)
                Padding(
                  padding: EdgeInsets.only(left: s.depth * 18.0),
                  child: CheckboxListTile(
                    value:
                        p.secoesSelecionadasParaRetrabalho.contains(s.localId),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: StyleProjetos.laranja,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    title: Text(
                      s.titulo.trim().isEmpty ? 'Sem título' : s.titulo,
                      style: fonteIdv(
                          tamanho: 13.5,
                          peso:
                              s.depth == 0 ? FontWeight.w600 : FontWeight.w400),
                    ),
                    onChanged: (_) {
                      if (!p.alternarSelecaoParaRetrabalho(s.localId)) {
                        avisar(context,
                            'Uma seção e a subseção dela não podem ir juntas.',
                            tipo: TipoAviso.info);
                      }
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// =====================================================================
// Diagrama Mermaid (sem edição)
// =====================================================================

class _DiagramaMermaid extends StatelessWidget {
  final String nomeArquivo;
  final Map<String, dynamic> conteudo;

  const _DiagramaMermaid({required this.nomeArquivo, required this.conteudo});

  @override
  Widget build(BuildContext context) {
    final titulo = (conteudo['titulo'] as String?) ?? nomeArquivo;
    final atores = (conteudo['atores'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    final mermaid = conteudo['mermaid'] as String?;
    final imagemBase64 = conteudo['imagem_base64'] as String?;
    // base64 corrompido: cai na mensagem em vez de derrubar a tela.
    Uint8List? imagem;
    if (imagemBase64 != null) {
      try {
        imagem = base64Decode(imagemBase64);
      } catch (_) {
        imagem = null;
      }
    }
    final semImagem = Text('Não foi possível carregar a imagem do diagrama.',
        style: fonteIdv(tamanho: 13, cor: StyleProjetos.textoSecundario));

    return MolduraDocumento(
      cabecalho: CabecalhoDocumento(
        nome: nomeArquivo,
        status: Text('Diagrama · somente leitura',
            style: fonteIdv(tamanho: 12.5, cor: StyleProjetos.textoSecundario)),
      ),
      corpo: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Center(
          child: Container(
            width: 900,
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: StyleProjetos.superficie,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: StyleProjetos.azulEscuro.withOpacity(0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    style: fonteIdv(tamanho: 26, peso: FontWeight.w700)),
                const SizedBox(height: 20),
                if (atores.isNotEmpty) ...[
                  const _Rotulo('Elementos identificados'),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final a in atores)
                      TagIdv(texto: a, cor: StyleProjetos.laranja),
                  ]),
                  const SizedBox(height: 22),
                ],
                if (imagem != null)
                  Container(
                    height: 460,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border.all(color: StyleProjetos.tinta(0x1F)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 4,
                      boundaryMargin: const EdgeInsets.all(40),
                      child: Center(
                        child: Image.memory(imagem,
                            errorBuilder: (_, __, ___) => semImagem),
                      ),
                    ),
                  )
                else
                  semImagem,
                if (mermaid != null) ...[
                  const SizedBox(height: 24),
                  const _Rotulo('Código Mermaid'),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: StyleProjetos.azulFundo,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(
                      mermaid,
                      style: const TextStyle(
                          color: Color(0xFFFFB27A),
                          fontFamily: 'monospace',
                          fontSize: 12.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Saída com o salvamento falhando: tentar de novo, descartar ou continuar.
/// Devolve 'salvar', 'descartar' ou 'cancelar'.
class _DialogoAlteracoesPendentes extends StatelessWidget {
  const _DialogoAlteracoesPendentes({required this.aoEscolher});
  final ValueChanged<String> aoEscolher;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: StyleProjetos.superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StyleProjetos.sidebarAbertaRaio)),
      child: Theme(
        data: temaIdv(Theme.of(context)),
        child: SizedBox(
          width: 500,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: CoresIdv.laranjaSuave,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.save_outlined,
                      size: 21, color: CoresIdv.laranja),
                ),
                const SizedBox(height: 16),
                Text('Não foi possível salvar',
                    style: fonteIdv(tamanho: 20, peso: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                    'As últimas alterações ainda não foram salvas. Se sair agora, '
                    'elas serão perdidas.',
                    style:
                        fonteIdv(cor: CoresIdv.textoSecundario, altura: 1.45)),
                const SizedBox(height: 26),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    BotaoSecundarioIdv(
                      rotulo: 'Continuar editando',
                      aoTocar: () => aoEscolher('cancelar'),
                    ),
                    BotaoSecundarioIdv(
                      rotulo: 'Sair sem salvar',
                      aoTocar: () => aoEscolher('descartar'),
                    ),
                    BotaoPrincipalIdv(
                      rotulo: 'Tentar salvar',
                      aoTocar: () => aoEscolher('salvar'),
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

// =====================================================================
// Busca e referência a tabela
// =====================================================================

/// Caixa de busca (como o Ctrl+F do Docs): termo, "2 de 5", anterior,
/// próximo e fechar. Enter vai para o próximo; Shift+Enter, o anterior.
class _BarraBusca extends StatelessWidget {
  const _BarraBusca({
    required this.controle,
    required this.foco,
    required this.busca,
    required this.aoMudar,
    required this.aoFechar,
  });

  final TextEditingController controle;
  final FocusNode foco;
  final BuscaDocumento busca;
  final ValueChanged<String> aoMudar;
  final VoidCallback aoFechar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: StyleProjetos.superficie,
      elevation: 8,
      shadowColor: StyleProjetos.tinta(0x33),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        // Nunca mais larga que a tela (no celular ficava cortada à esquerda).
        width: (MediaQuery.sizeOf(context).width - 32).clamp(240.0, 380.0),
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
        child: ListenableBuilder(
          listenable: busca,
          builder: (context, _) {
            final total = busca.ocorrencias.length;
            final contador = !busca.ativa
                ? ''
                : total == 0
                    ? 'Nenhum resultado'
                    : '${busca.atual + 1} de $total';
            return Row(children: [
              FaIcon(FontAwesomeIcons.magnifyingGlass,
                  size: 13, color: StyleProjetos.textoSecundario),
              const SizedBox(width: 10),
              Expanded(
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.enter):
                        busca.proxima,
                    const SingleActivator(LogicalKeyboardKey.enter,
                        shift: true): busca.anterior,
                    const SingleActivator(LogicalKeyboardKey.escape): aoFechar,
                  },
                  child: TextField(
                    controller: controle,
                    focusNode: foco,
                    style: fonteIdv(tamanho: 14),
                    decoration: decoracaoDocumento('Procurar no documento'),
                    onChanged: aoMudar,
                  ),
                ),
              ),
              Text(contador,
                  style: fonteIdv(
                      tamanho: 12.5,
                      cor: total == 0 && busca.ativa
                          ? const Color(0xFFD62A1E)
                          : StyleProjetos.textoSecundario)),
              const SizedBox(width: 4),
              _Ferramenta(
                  icone: FontAwesomeIcons.chevronUp,
                  dica: 'Anterior (Shift+Enter)',
                  aoTocar: total == 0 ? null : busca.anterior),
              _Ferramenta(
                  icone: FontAwesomeIcons.chevronDown,
                  dica: 'Próximo (Enter)',
                  aoTocar: total == 0 ? null : busca.proxima),
              _Ferramenta(
                  icone: FontAwesomeIcons.xmark,
                  dica: 'Fechar (Esc)',
                  aoTocar: aoFechar),
            ]);
          },
        ),
      ),
    );
  }
}

/// Botão "Referenciar tabela": escolhe a tabela e insere "[Tabela N]" no
/// cursor. A referência acompanha a tabela se ela mudar de número.
class _ReferenciaTabela extends StatelessWidget {
  const _ReferenciaTabela({
    required this.tabelas,
    required this.habilitado,
    required this.aoEscolher,
  });

  final List<TabelaDocumento> tabelas;
  final bool habilitado;
  final ValueChanged<int> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final ativo = habilitado && tabelas.isNotEmpty;
    return Tooltip(
      message: tabelas.isEmpty
          ? 'Referenciar tabela (crie uma tabela antes)'
          : 'Referenciar tabela no texto',
      child: PopupMenuButton<int>(
        enabled: ativo,
        tooltip: '',
        offset: const Offset(0, 40),
        color: StyleProjetos.superficie,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onSelected: aoEscolher,
        itemBuilder: (_) => [
          for (var i = 0; i < tabelas.length; i++)
            PopupMenuItem<int>(
              value: i + 1,
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: 'Tabela ${i + 1}',
                    style: fonteIdv(
                        tamanho: 13.5,
                        peso: FontWeight.w600,
                        cor: StyleProjetos.laranja)),
                TextSpan(
                    text: (tabelas[i].titulo ?? '').trim().isEmpty
                        ? ''
                        : ' — ${tabelas[i].titulo}',
                    style: fonteIdv(tamanho: 13.5)),
              ])),
            ),
        ],
        child: SizedBox(
          width: 36,
          height: 36,
          child: Center(
            child: FaIcon(FontAwesomeIcons.link,
                size: 14,
                color:
                    ativo ? StyleProjetos.azulEscuro : StyleProjetos.tinta(0x40)),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Partes da folha (lista preguiçosa)
// =====================================================================

enum _TipoPeca { cabecalho, secao, revisao, inserir, tabela, conclusao }

class _PecaFolha {
  const _PecaFolha(this.tipo, [this.indice = 0]);
  final _TipoPeca tipo;
  final int indice;

  /// Identidade estável da parte (para a lista mover em vez de remontar).
  String chave(DocumentoConteudo doc) => switch (tipo) {
        _TipoPeca.secao => 'sec:${doc.secoes[indice].localId}',
        _TipoPeca.tabela => 'tab:${doc.tabelas[indice].id}',
        _TipoPeca.revisao => 'rev:$indice',
        _ => tipo.name,
      };
}

List<_PecaFolha> pecasDaFolha(DocumentoConteudo doc,
    {required bool editando, required bool revisao, int nRevisao = 0}) {
  return [
    const _PecaFolha(_TipoPeca.cabecalho),
    if (revisao)
      for (var i = 0; i < nRevisao; i++) _PecaFolha(_TipoPeca.revisao, i)
    else
      for (var i = 0; i < doc.secoes.length; i++) _PecaFolha(_TipoPeca.secao, i),
    if (editando) const _PecaFolha(_TipoPeca.inserir),
    for (var i = 0; i < doc.tabelas.length; i++) _PecaFolha(_TipoPeca.tabela, i),
    if ((doc.conclusao ?? '').isNotEmpty || editando)
      const _PecaFolha(_TipoPeca.conclusao),
  ];
}

/// Em que parte da folha está a âncora ('doc-topo', 'sec:<id>', 'tab:<id>',
/// 'doc-conclusao'). Uma subseção leva à seção de primeiro nível dela.
int? indiceDaAncora(DocumentoConteudo doc, List<_PecaFolha> pecas, String ancora) {
  if (ancora == 'doc-topo') return 0;
  if (ancora == 'doc-conclusao') {
    final i = pecas.indexWhere((x) => x.tipo == _TipoPeca.conclusao);
    return i < 0 ? null : i;
  }
  if (ancora.startsWith('tab:')) {
    final id = ancora.substring(4);
    final t = doc.tabelas.indexWhere((x) => '${x.id}' == id);
    if (t < 0) return null;
    final i = pecas.indexWhere((x) => x.tipo == _TipoPeca.tabela && x.indice == t);
    return i < 0 ? null : i;
  }
  if (ancora.startsWith('sec:')) {
    final id = int.tryParse(ancora.substring(4));
    bool contem(SecaoDocumento s) =>
        s.localId == id || s.subsecoes.any(contem);
    final raiz = doc.secoes.indexWhere(contem);
    if (raiz < 0) return null;
    final i = pecas.indexWhere((x) =>
        (x.tipo == _TipoPeca.secao || x.tipo == _TipoPeca.revisao) && x.indice == raiz);
    return i < 0 ? null : i;
  }
  return null;
}

/// Avisa a altura do filho a cada layout (sem redesenhar nada).
class _MedirAltura extends SingleChildRenderObjectWidget {
  const _MedirAltura({required this.aoMedir, super.child});
  final ValueChanged<double> aoMedir;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMedirAltura(aoMedir);

  @override
  void updateRenderObject(BuildContext context, _RenderMedirAltura renderObject) =>
      renderObject.aoMedir = aoMedir;
}

class _RenderMedirAltura extends RenderProxyBox {
  _RenderMedirAltura(this.aoMedir);
  ValueChanged<double> aoMedir;

  @override
  void performLayout() {
    super.performLayout();
    aoMedir(size.height);
  }
}
