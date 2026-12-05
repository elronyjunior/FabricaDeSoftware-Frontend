// ignore_for_file: file_names

import 'dart:math' as math;

import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/Chat_IA_Panel.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/refatoracao.dart';
import 'package:fabrica_software_app/screens/Documento/components/Publicar_GitHub_Dialog.dart';
import 'package:fabrica_software_app/screens/Documento/estudio/analise_codigo.dart';
import 'package:fabrica_software_app/screens/Documento/estudio/botoes_estudio.dart';
import 'package:fabrica_software_app/screens/Documento/estudio/quadro_html.dart';
import 'package:fabrica_software_app/screens/Documento/estudio/refatoracao_estudio.dart';
import 'package:fabrica_software_app/screens/Documento/components/moldura_documento.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/services/github_service.dart';
import 'package:fabrica_software_app/services/refatoracao_service.dart';
import 'package:fabrica_software_app/utils/abrir_url.dart';
import 'package:fabrica_software_app/utils/destaque_sintaxe.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';
import 'package:fabrica_software_app/utils/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

/// A partir desta largura de tela a árvore de arquivos fica à esquerda e o
/// código à direita; abaixo disso a árvore vira uma lista colapsável no topo.
const double larguraMinimaLayoutLargo = 800;

/// Arquivos maiores que isto são exibidos cortados (o "Copiar" continua
/// copiando o conteúdo completo) para não travar a interface.
const int limiteCaracteresExibicao = 200000;

/// Amarelo dos avisos (truncado, aviso de consistência).
const _corAtencao = Color(0xFFE0A100);

/// Fonte do código: monoespaçada de verdade (RobotoMono, a mesma que a IDV
/// já usa). O nome genérico "monospace" não existe no Flutter web/desktop
/// e caía numa fonte proporcional, desalinhando a indentação.
TextStyle estiloCodigoFonte({Color cor = CoresSintaxe.texto}) => GoogleFonts.robotoMono(
      fontSize: 12.5,
      height: 1.6,
      color: cor,
    ).copyWith(fontFamilyFallback: const ['RobotoMono', 'monospace', 'Consolas', 'Menlo', 'Courier New']);

/// Altura de linha travada: os números de linha e o código (com trechos em
/// itálico/negrito do destaque) ficam sempre alinhados.
StrutStyle _strutCodigo() {
  final estilo = estiloCodigoFonte();
  return StrutStyle(
    fontFamily: estilo.fontFamily,
    fontFamilyFallback: estilo.fontFamilyFallback,
    fontSize: estilo.fontSize,
    height: estilo.height,
    forceStrutHeight: true,
  );
}

/// Visualizador do documento "Código-Fonte" (conteudo_json com formato
/// 'codigo'): árvore de arquivos agrupada por pasta, painel de código
/// selecionável e publicação no GitHub. Usa a mesma moldura e cabeçalho do
/// editor de documentos (IDV).
class CodigoFonteViewer extends StatefulWidget {
  final CodigoFonte codigo;
  final int documentoId;
  final String nomeArquivo;

  /// Nome do projeto, usado para sugerir o nome do repositório (senão usa o
  /// título do documento).
  final String? nomeProjeto;

  /// Dentro de outra tela (aba "Código" do projeto): sem a moldura de página
  /// (sem Scaffold nem "Voltar"); nome, aviso de IA e ações numa linha só.
  final bool embutido;

  /// Botões extras da linha de cima no modo [embutido] (versão, gerar de
  /// novo, tela cheia...), antes das ações de publicação.
  final List<Widget> acoesExtras;

  /// Botão de excluir a versão (modo [embutido]): fica depois dos outros
  /// ícones, antes dos botões de publicação.
  final Widget? acaoExcluir;

  /// Ações pouco usadas da barra (modo [embutido]): ficam no menu "⋯"
  /// (tela cheia, gerar do zero, excluir versão...).
  final List<OpcaoEstudio> acoesMenu;

  /// Chamado quando a publicação no GitHub muda o repositório do código.
  final ValueChanged<RepositorioGithub>? aoPublicar;

  /// O projeto tem tela (não é API): a publicação oferece o GitHub Pages.
  final bool aceitaPages;

  /// Tipo do projeto (Web, API, Mobile...): escolhe as abas (prévia web,
  /// rotas da API). Sem ele, o estúdio fica só com Código e Detalhes.
  final String? tipoProjeto;

  /// Chamado com o id da versão nova quando a refatoração do assistente é
  /// salva (o estúdio passa a mostrar essa versão).
  final ValueChanged<int>? aoNovaVersao;

  /// Injetáveis para testes.
  final GithubApi? githubService;
  final AbrirUrlExterna? abrirUrl;
  final RefatoracaoApi? refatoracaoApi;

  const CodigoFonteViewer({
    super.key,
    required this.codigo,
    required this.documentoId,
    required this.nomeArquivo,
    this.nomeProjeto,
    this.embutido = false,
    this.acoesExtras = const [],
    this.acaoExcluir,
    this.acoesMenu = const [],
    this.aoPublicar,
    this.aceitaPages = false,
    this.tipoProjeto,
    this.aoNovaVersao,
    this.githubService,
    this.abrirUrl,
    this.refatoracaoApi,
  });

  @override
  State<CodigoFonteViewer> createState() => _CodigoFonteViewerState();
}

/// Conversa do assistente esperando a versão nova abrir (id do documento).
final Map<int, List<ChatMensagem>> _conversasDasVersoesNovas = {};

/// Aba do estúdio aberta quando a versão nova foi criada (id do documento).
final Map<int, _AbaEstudio> _abaDasVersoesNovas = {};

class _CodigoFonteViewerState extends State<CodigoFonteViewer> {
  // A árvore é construída UMA vez (e quando as pastas abrem/fecham só a lista
  // achatada é recalculada): o conteúdo dos arquivos pode ter dezenas de KB e
  // só o arquivo selecionado é renderizado.
  late NoArvoreCodigo _raiz;
  late Set<String> _pastasAbertas;
  late List<LinhaArvoreCodigo> _linhas;
  ArquivoCodigo? _selecionado;
  RepositorioGithub? _repositorio;
  bool _arvoreAberta = false; // só no layout estreito

  // Estúdio: aba aberta, tamanho da prévia e o que é calculado do código.
  late VisualizacaoProjeto _visualizacao;
  late _AbaEstudio _aba;
  _Dispositivo _dispositivo = _Dispositivo.computador;

  /// Assistente de IA aberto ou fechado pelo botão da barra; `null` = ainda
  /// não mexeu (abre sozinho só em tela larga).
  bool? _assistenteAberto;
  int _recarregar = 0;

  /// O GitHub Pages manda cache de 10 min: cada abertura/recarga da prévia do
  /// site leva um carimbo novo na URL para buscar a versão publicada agora.
  int _carimboSite = DateTime.now().millisecondsSinceEpoch;

  /// Refatoração pelo assistente (só no estúdio) e a cópia de trabalho que
  /// já está na tela.
  ControleRefatoracao? _refatoracao;
  int _copiaNaTela = 0;
  CodigoFonte? _codigoCache;
  final Map<String, GlobalKey> _chavesRevisao = {};

  /// O código na tela: o da versão com as mudanças já aceitas por cima.
  CodigoFonte get _codigo {
    final controle = _refatoracao;
    if (controle == null || controle.versaoCopia == 0) return widget.codigo;
    return _codigoCache ??= codigoComCopiaDeTrabalho(widget.codigo, controle);
  }

  PreviaMontada? _previaCache;
  List<EndpointEncontrado>? _endpointsCache;

  /// Com proposta aberta, a prévia já mostra o que está marcado nela (ver
  /// como fica antes de aceitar).
  PreviaMontada get _previa => _previaCache ??= montarPrevia(codigoComProposta(_codigo, _refatoracao).arquivos);

  /// Código que precisa ser compilado (React, Flutter...) não roda na prévia
  /// local; se já está no GitHub Pages, a prévia mostra o site publicado.
  String? get _siteNoAr {
    if (_previa.html != null) return null;
    final url = _repositorio?.pagesUrl;
    return arquivoUrlAbrivel(url) ? url : null;
  }

  /// Proposta aberta e o que está marcado; muda -> a prévia é montada de novo.
  String _propostaNaTela = '';

  String get _assinaturaProposta {
    final controle = _refatoracao;
    final proposta = controle?.proposta;
    if (controle == null || proposta == null) return '';
    return [
      proposta.id,
      for (final a in proposta.arquivos) '${a.caminho}:${(controle.marcados[a.caminho] ?? const {}).join(',')}',
    ].join('|');
  }

  List<EndpointEncontrado> get _endpoints => _endpointsCache ??= extrairEndpoints(_codigo.arquivos);

  @override
  void initState() {
    super.initState();
    _criarRefatoracao();
    _inicializar();
  }

  @override
  void didUpdateWidget(covariant CodigoFonteViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.documentoId != widget.documentoId) {
      _encerrarRefatoracao();
      _criarRefatoracao();
    }
    if (!identical(oldWidget.codigo, widget.codigo)) {
      _codigoCache = null;
      _inicializar();
    }
  }

  @override
  void dispose() {
    _encerrarRefatoracao();
    super.dispose();
  }

  /// O assistente só existe no estúdio (modo embutido).
  void _criarRefatoracao() {
    if (!widget.embutido || widget.documentoId <= 0) return;
    _refatoracao = ControleRefatoracao(documentoId: widget.documentoId, api: widget.refatoracaoApi)
      ..mensagens.addAll(_conversasDasVersoesNovas.remove(widget.documentoId) ?? const [])
      ..addListener(_aoMudarRefatoracao)
      ..aoPrazoAcabando = _aoPrazoAcabando;
    _propostaNaTela = '';
    _copiaNaTela = 0;
    _codigoCache = null;
  }

  void _encerrarRefatoracao() {
    final controle = _refatoracao;
    if (controle == null) return;
    controle.removeListener(_aoMudarRefatoracao);
    controle.dispose();
    _refatoracao = null;
    _chavesRevisao.clear();
  }

  /// Mudança aceita: a árvore, o arquivo aberto e a prévia passam a mostrar
  /// a cópia de trabalho (mesma aba, mesmo arquivo se ele ainda existe).
  void _aoMudarRefatoracao() {
    if (!mounted) return;
    final controle = _refatoracao!;
    for (final a in controle.proposta?.arquivos ?? const <ArquivoProposta>[]) {
      _chavesRevisao.putIfAbsent(a.caminho, GlobalKey.new);
    }
    setState(() {
      final assinatura = _assinaturaProposta;
      if (assinatura != _propostaNaTela) {
        // Proposta nova: mostra o código com a mudança; a prévia web já
        // monta com o que está marcado.
        if (_propostaNaTela.isEmpty && assinatura.isNotEmpty) _aba = _AbaEstudio.codigo;
        _propostaNaTela = assinatura;
        _previaCache = null;
        _recarregar++;
      }
      if (controle.versaoCopia == _copiaNaTela) return;
      _copiaNaTela = controle.versaoCopia;
      _codigoCache = null;
      final caminho = _selecionado?.caminho;
      _raiz = construirArvoreArquivos(_codigo.arquivos);
      _selecionado = _codigo.arquivos.where((a) => a.caminho == caminho).firstOrNull ?? _arquivoInicial();
      _linhas = aplanarArvore(_raiz, _pastasAbertas);
      _previaCache = null;
      _endpointsCache = null;
      _recarregar++;
    });
  }

  void _inicializar() {
    _raiz = construirArvoreArquivos(_codigo.arquivos);
    _selecionado = _arquivoInicial();
    _pastasAbertas = pastasIniciaisAbertas(_raiz, caminhoArquivo: _selecionado?.caminho);
    _linhas = aplanarArvore(_raiz, _pastasAbertas);
    _repositorio = _codigo.repositorio;
    _previaCache = null;
    _endpointsCache = null;
    _visualizacao = visualizacaoDoTipo(widget.tipoProjeto);
    // Versão nova saída do estúdio (salvar, publicar, editar à mão): fica na
    // mesma aba em que a pessoa estava.
    final abaAnterior = _abaDasVersoesNovas.remove(widget.documentoId);
    _aba = abaAnterior != null && _abasEstudio.contains(abaAnterior) ? abaAnterior : _abasEstudio.first;
    _dispositivo = _visualizacao == VisualizacaoProjeto.mobile ? _Dispositivo.celular : _Dispositivo.computador;
  }

  /// README (se houver) ou o primeiro arquivo que não falhou.
  ArquivoCodigo? _arquivoInicial() {
    final arquivos = _codigo.arquivos;
    if (arquivos.isEmpty) return null;
    for (final arquivo in arquivos) {
      if (arquivo.nome.toLowerCase().startsWith('readme') && arquivo.pasta.isEmpty && !arquivo.falhou) {
        return arquivo;
      }
    }
    for (final arquivo in arquivos) {
      if (!arquivo.falhou) return arquivo;
    }
    return arquivos.first;
  }

  void _alternarPasta(String caminho) {
    setState(() {
      if (!_pastasAbertas.remove(caminho)) _pastasAbertas.add(caminho);
      _linhas = aplanarArvore(_raiz, _pastasAbertas);
    });
  }

  void _selecionar(ArquivoCodigo arquivo) {
    setState(() {
      _selecionado = arquivo;
      _arvoreAberta = false;
    });
  }

  String _nomeBaseParaRepositorio() {
    final projeto = widget.nomeProjeto?.trim();
    if (projeto != null && projeto.isNotEmpty) return projeto;
    final titulo = _codigo.titulo.trim();
    if (titulo.isNotEmpty) return titulo;
    return widget.nomeArquivo;
  }

  Future<void> _publicar() async {
    // Mudanças aceitas e ainda não enviadas: sobem um commit por mudança.
    // Sem repositório publicado na versão base, o "Salvar versão" resolve.
    final controle = _refatoracao;
    if (controle != null && controle.mudancas.isNotEmpty) {
      if (controle.sessao?.podePublicar == true) {
        await _publicarMudancas();
      } else {
        await _salvarRefatoracao();
      }
      return;
    }
    // Mesmo caminho dos outros diálogos do app (CamadaModal do layout).
    final repositorio = await mostrarDialogo<RepositorioGithub>(
      context: context,
      builder: (_) => PublicarGithubDialog(
        documentoId: widget.documentoId,
        nomeBase: _nomeBaseParaRepositorio(),
        repositorioExistente: _repositorio,
        aceitaPages: widget.aceitaPages,
        service: widget.githubService,
        abrirUrl: widget.abrirUrl,
      ),
    );

    // O botão passa a "Ver repositório" sem precisar recarregar o documento.
    if (repositorio != null && mounted) {
      setState(() => _repositorio = repositorio);
      widget.aoPublicar?.call(repositorio);
    }
  }

  bool _enviandoSalvos = false;

  /// Envia as mudanças salvas sem enviar (um commit por mudança).
  Future<void> _enviarSalvos() async {
    if (_enviandoSalvos) return;
    setState(() => _enviandoSalvos = true);
    try {
      final resultado = await (widget.refatoracaoApi ?? RefatoracaoService()).enviarPendentes(widget.documentoId);
      if (!mounted) return;
      final repositorio = resultado.repositorio;
      if (repositorio != null) {
        setState(() => _repositorio = repositorio);
        widget.aoPublicar?.call(repositorio);
      }
      if (resultado.erroGithub != null) {
        avisar(context, resultado.erroGithub!);
      } else {
        final n = resultado.commits.length;
        avisar(context, n == 1 ? '1 commit enviado ao GitHub.' : '$n commits enviados ao GitHub.',
            tipo: TipoAviso.sucesso);
      }
    } catch (erro) {
      if (mounted) avisar(context, mensagemDeErro(erro));
    } finally {
      if (mounted) setState(() => _enviandoSalvos = false);
    }
  }

  Future<void> _abrirRepositorio(RepositorioGithub repositorio) async {
    final aberto = await abrirUrlSegura(repositorio.url, abrir: widget.abrirUrl);
    if (!aberto && mounted) avisar(context, 'Não foi possível abrir o repositório.');
  }

  Future<void> _abrirSite(String url) async {
    final aberto = await abrirUrlSegura(url, abrir: widget.abrirUrl);
    if (!aberto && mounted) avisar(context, 'Não foi possível abrir o site.');
  }

  // --------------------------------------------------------------------- Build

  @override
  Widget build(BuildContext context) {
    // Com espaço, as ações de publicação ficam no cabeçalho (como o "Baixar
    // PDF" do editor); em tela estreita, dentro do cartão do resumo.
    // Embutido, a linha de cima quebra em vez de apertar: as ações de
    // publicação ficam sempre nela.
    final acoesNoCabecalho = widget.embutido || MediaQuery.sizeOf(context).width >= 900;

    final corpo = _buildCorpo(acoesNoCabecalho);
    if (widget.embutido) {
      return PopScope(
        canPop: !(_refatoracao?.temPendencias ?? false),
        onPopInvokedWithResult: (saiu, _) {
          if (!saiu) _confirmarSaida();
        },
        child: Column(
          key: const Key('codigo-embutido'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildBarraFerramentas(),
            const SizedBox(height: 12),
            Expanded(child: corpo),
          ],
        ),
      );
    }

    return MolduraDocumento(
      cabecalho: CabecalhoDocumento(
        nome: widget.nomeArquivo,
        icone: FontAwesomeIcons.code,
        status: _buildFaixaIA(),
        acoes: [if (acoesNoCabecalho) _buildAcoesPublicacao()],
      ),
      corpo: corpo,
    );
  }

  /// Barra do estúdio: abas (Prévia web, Rotas, Código, Detalhes) à
  /// esquerda e as ações (versão, gerar, excluir, publicação) à direita;
  /// em tela estreita as ações descem para a linha de baixo.
  Widget _buildBarraFerramentas() {
    // O site no ar (GitHub Pages) é o mesmo, publicada ou não esta versão.
    final site = arquivoUrlAbrivel(_repositorio?.pagesUrl) ? _repositorio!.pagesUrl : null;
    final menu = [..._opcoesRepositorio(site), ...widget.acoesMenu];
    final acoes = [
      ...widget.acoesExtras,
      if (widget.acaoExcluir != null) widget.acaoExcluir!,
      if (widget.embutido)
        BotaoIconeIdv(
          key: const Key('btn-assistente'),
          dica: _assistenteVisivel ? 'Fechar assistente de IA' : 'Abrir assistente de IA',
          icone: FontAwesomeIcons.wandMagicSparkles,
          cor: _assistenteVisivel ? StyleProjetos.laranja : null,
          aoTocar: () => setState(() => _assistenteAberto = !_assistenteVisivel),
        ),
      if (menu.isNotEmpty) MenuMaisEstudio(opcoes: menu),
      const SizedBox(width: 6),
      _buildBotaoEnviar(),
    ];
    return LayoutBuilder(
      key: const Key('cabecalho-codigo-embutido'),
      builder: (context, c) {
        // Celular: as ações descem para a linha de baixo.
        if (c.maxWidth < 900) {
          return Wrap(
            spacing: 16,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildAbas(),
              Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: acoes),
            ],
          );
        }
        // Na mesma linha das abas, encostadas à direita (encolhem um pouco
        // se a tela não couber tudo).
        return Row(
          children: [
            _buildAbas(),
            const SizedBox(width: 16),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < acoes.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        acoes[i],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Assistente de IA do estúdio: pedidos de mudança no código (a
  /// refatoração). Aberto pelo botão da barra; sem escolha, abre sozinho em
  /// tela larga.
  bool get _assistenteVisivel => widget.embutido && (_assistenteAberto ?? MediaQuery.sizeOf(context).width >= 1200);

  Widget _comAssistente(Widget conteudo) {
    // Aviso de regra ou proposta esperando resposta: a revisão fica no lugar
    // do código (ou da prévia).
    final controle = _refatoracao;
    // Na prévia web, a proposta aparece aplicada (sem o painel por cima).
    final naPrevia = _aba == _AbaEstudio.previa && controle?.proposta != null;
    final principal = controle != null && controle.emRevisao && !naPrevia
        ? PainelRevisaoRefatoracao(controle: controle, aoAplicar: _aceitarProposta, chaves: _chavesRevisao)
        : conteudo;
    if (!_assistenteVisivel) return principal;
    return LayoutBuilder(
      builder: (context, c) {
        // Tela estreita: o assistente cobre a prévia (o botão da barra fecha).
        if (c.maxWidth < 700) return _buildAssistente();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: principal),
            const SizedBox(width: 16),
            SizedBox(width: c.maxWidth >= 1000 ? 320 : 280, child: _buildAssistente()),
          ],
        );
      },
    );
  }

  Widget _buildAssistente() {
    final controle = _refatoracao;
    final site = temPrevia(_visualizacao);
    return ChatIAPanel(
      key: const Key('assistente-ia'),
      mensagens: controle?.mensagens ?? const [],
      isLoading: controle?.pensando ?? false,
      onEnviar: (texto) => controle?.enviar(texto),
      placeholder: site ? 'Ex.: mude o botão para verde' : 'Ex.: corrija o import que falta em server.dart',
      subtitulo: site
          ? 'Peça mudanças no site e revise antes de aceitar.'
          : 'Peça mudanças no código e revise antes de aceitar.',
      avisoDesabilitado: controle == null ? 'O assistente precisa de uma versão salva do código.' : null,
      sugestoes: site
          ? const ['Mude as cores do site', 'Adicione uma seção de contato']
          : const ['Revise os imports e as versões das dependências', 'Adicione testes para a lógica principal'],
      aoTocarArquivo: _irParaArquivo,
      rodapeConversa: acoesRefatoracaoNoChat(controle, aoAplicar: _aceitarProposta),
    );
  }

  /// "Editou (arquivo)" na conversa: com a proposta aberta, rola até o
  /// arquivo; depois de aceita, abre o arquivo no código.
  void _irParaArquivo(String caminho) {
    final controle = _refatoracao;
    if (controle != null && controle.proposta != null) {
      final alvo = _chavesRevisao[caminho]?.currentContext;
      if (alvo != null) Scrollable.ensureVisible(alvo, duration: const Duration(milliseconds: 250));
      return;
    }
    final arquivo = _codigo.arquivos.where((a) => a.caminho == caminho).firstOrNull;
    if (arquivo == null) return;
    setState(() {
      _aba = _AbaEstudio.codigo;
      _selecionado = arquivo;
      _pastasAbertas.addAll(pastasIniciaisAbertas(_raiz, caminhoArquivo: caminho));
      _linhas = aplanarArvore(_raiz, _pastasAbertas);
    });
  }

  Future<void> _aceitarProposta({required bool tudo}) async {
    final controle = _refatoracao;
    if (controle == null) return;
    final erro = await controle.aplicar(tudo: tudo);
    if (!mounted) return;
    if (erro != null) avisar(context, erro, tipo: TipoAviso.info);
  }

  /// A sessão vai expirar com mudança não enviada: publica sozinho (um
  /// commit por mudança) ou, sem GitHub, salva a versão.
  void _aoPrazoAcabando() {
    final controle = _refatoracao;
    if (controle == null || controle.pensando || controle.ocupado) return;
    if (controle.sessao?.podePublicar == true) {
      _publicarMudancas(automatico: true);
    } else {
      _salvarAutomatico();
    }
  }

  /// "Publicar novamente" com mudanças aceitas: cria a versão nova e envia
  /// um commit vX.Y.Z por mudança, em ordem, no mesmo repositório.
  Future<void> _publicarMudancas({bool automatico = false}) async {
    final controle = _refatoracao;
    if (controle == null || controle.mudancas.isEmpty || controle.ocupado) return;
    if (controle.pensando || controle.emRevisao) {
      if (!automatico) {
        avisar(context, 'Responda à proposta (ou espere a IA terminar) antes de publicar.', tipo: TipoAviso.info);
      }
      return;
    }
    try {
      final resultado = await controle.concluir(publicar: true);
      _conversasDasVersoesNovas[resultado.documentoId] = [
        ...controle.mensagens,
        ChatMensagem(
          texto: automatico
              ? 'A sessão ia expirar: publiquei sozinho as mudanças, um commit por mudança.'
              : 'Publicado: um commit por mudança.',
          deUsuario: false,
        ),
      ];
      if (!mounted) return;
      if (!automatico) {
        await mostrarDialogo<void>(
          context: context,
          builder: (_) => DialogoResultadoRefatoracao(resultado: resultado, publicou: true),
        );
      }
      _abaDasVersoesNovas[resultado.documentoId] = _aba;
      widget.aoNovaVersao?.call(resultado.documentoId);
    } catch (erro) {
      if (mounted) avisar(context, mensagemDeErro(erro));
    }
  }

  /// Mudança aceita é salva na hora como versão nova do código (sem ir ao
  /// GitHub). O "Publicar novamente" envia depois, num commit novo. A
  /// conversa continua na versão nova.
  Future<void> _salvarAutomatico() async {
    final controle = _refatoracao;
    if (controle == null || controle.mudancas.isEmpty || controle.ocupado) return;
    try {
      final resultado = await controle.concluir(publicar: false);
      _conversasDasVersoesNovas[resultado.documentoId] = [
        ...controle.mensagens,
        ChatMensagem(texto: 'Versão nova salva.', deUsuario: false),
      ];
      if (!mounted) return;
      avisar(context, 'Mudança salva numa versão nova. Quando quiser, use "Enviar ao GitHub" na barra.',
          tipo: TipoAviso.sucesso);
      _abaDasVersoesNovas[resultado.documentoId] = _aba;
      widget.aoNovaVersao?.call(resultado.documentoId);
    } catch (erro) {
      // Sem salvar, o botão "Salvar versão" continua na barra.
      if (mounted) avisar(context, mensagemDeErro(erro));
    }
  }

  /// "Salvar versão": confirma os commits, salva a versão nova e o estúdio
  /// passa a mostrá-la.
  Future<void> _salvarRefatoracao() async {
    final controle = _refatoracao;
    final sessao = controle?.sessao;
    if (controle == null || sessao == null || controle.mudancas.isEmpty || controle.ocupado) return;
    if (controle.pensando || controle.conflito != null) {
      avisar(context, 'Espere a IA terminar o pedido (ou responda ao aviso de regra) antes de salvar.',
          tipo: TipoAviso.info);
      return;
    }
    final publicar = await mostrarDialogo<bool>(
      context: context,
      builder: (_) => DialogoSalvarRefatoracao(
        mudancas: controle.mudancas,
        repositorioUrl: sessao.repositorioUrl,
        branch: sessao.branch,
        podePublicar: sessao.podePublicar,
        propostaAberta: controle.proposta != null,
      ),
    );
    if (publicar == null || !mounted) return;
    try {
      final resultado = await controle.concluir(publicar: publicar);
      if (!mounted) return;
      await mostrarDialogo<void>(
        context: context,
        builder: (_) => DialogoResultadoRefatoracao(resultado: resultado, publicou: publicar),
      );
      _abaDasVersoesNovas[resultado.documentoId] = _aba;
      widget.aoNovaVersao?.call(resultado.documentoId);
    } catch (erro) {
      if (mounted) avisar(context, mensagemDeErro(erro));
    }
  }

  /// Sair do estúdio com mudança aceita e não salva (ou a IA trabalhando)
  /// pede confirmação.
  Future<void> _confirmarSaida() async {
    final controle = _refatoracao;
    if (controle == null) return;
    final n = controle.mudancas.length;
    final sair = await mostrarDialogo<bool>(
      context: context,
      builder: (ctx) => ConfirmacaoIdv(
        titulo: 'Descartar as mudanças?',
        mensagem: n > 0
            ? '${n == 1 ? 'A mudança aceita ainda não foi salva' : 'As $n mudanças aceitas ainda não foram salvas'}. '
                'Sair agora descarta tudo e nada vai para o GitHub.'
            : 'A IA ainda está trabalhando no pedido. Sair agora descarta o pedido.',
        rotuloAcao: 'Descartar',
        aoConfirmar: () => Navigator.pop(ctx, true),
      ),
    );
    if (sair != true || !mounted) return;
    controle.descartar();
    Navigator.of(context).pop();
  }

  /// Topo dos detalhes no estúdio: o que antes ficava no bloco de cima
  /// (nome, aviso de IA, stack, números e repositório).
  Widget _buildIdentificacao() {
    return Padding(
      key: const Key('identificacao-codigo'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF59A4C), Color(0xFFE5671B)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const FaIcon(FontAwesomeIcons.code, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.nomeArquivo, style: fonteIdv(tamanho: 17, peso: FontWeight.w700)),
                const SizedBox(height: 2),
                _buildFaixaIA(),
                const SizedBox(height: 8),
                _buildInfoLinha(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCorpo(bool acoesNoCabecalho) {
    return LayoutBuilder(
      builder: (context, restricoes) {
        // Pela largura da tela, como o editor de documentos.
        final largo = MediaQuery.sizeOf(context).width >= larguraMinimaLayoutLargo;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // O seletor (Prévia web, Rotas, Código, Detalhes) numa linha. Rola
            // se passar de 40% da altura (celular com o aviso de envio
            // incompleto), sem esmagar o conteúdo.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: restricoes.maxHeight * 0.4),
              child: SingleChildScrollView(
                key: const Key('topo-codigo'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.embutido) ...[] else _buildBarraResumo(comAcoes: !acoesNoCabecalho),
                  ],
                ),
              ),
            ),
            if (!widget.embutido) const SizedBox(height: 10),
            Expanded(
              child: _comAssistente(switch (_aba) {
                _AbaEstudio.codigo => largo ? _buildLayoutLargo() : _buildLayoutEstreito(),
                _AbaEstudio.visao => Container(
                    key: const Key('detalhes-codigo'),
                    decoration: StyleProjetos.painel(raio: 14),
                    clipBehavior: Clip.antiAlias,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.embutido) ...[
                            _buildIdentificacao(),
                            Divider(height: 24, indent: 18, endIndent: 18, color: CoresIdv.tinta(0x1F)),
                          ],
                          _buildDetalhes(),
                        ],
                      ),
                    ),
                  ),
                _AbaEstudio.previa => _buildPainelEstudio(_buildPrevia(), comBarraPrevia: true),
                _AbaEstudio.rotas => _buildPainelEstudio(_buildRotas()),
              }),
            ),
          ],
        );
      },
    );
  }

  // -------------------------------------------------------------------- Estúdio

  /// Só as abas que funcionam para este código: a prévia web aparece quando
  /// há uma página estática para abrir; as rotas, em projetos de API; os
  /// detalhes, quando há o que mostrar.
  List<_AbaEstudio> get _abasEstudio => [
        if (temPrevia(_visualizacao) && (_previa.html != null || _siteNoAr != null)) _AbaEstudio.previa,
        if (_visualizacao == VisualizacaoProjeto.api) _AbaEstudio.rotas,
        _AbaEstudio.codigo,
        if (_temDetalhes || widget.embutido) _AbaEstudio.visao,
      ];

  /// Seletor único: ver a versão web, as rotas, o código ou os detalhes.
  /// Largura que as AbasIdv pedem com a letra cheia (mesma conta delas).
  double _larguraAbas(List<_AbaEstudio> abas) {
    final estilo = GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600);
    var total = 10.0; // padding do fundo
    for (final a in abas) {
      final tp = TextPainter(
        text: TextSpan(text: a.rotulo, style: estilo),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      total += tp.width + 40;
      tp.dispose();
    }
    return total;
  }

  /// Mesmas abas do "Criar projeto" (AbasIdv), na largura que os rótulos
  /// pedem.
  Widget _buildAbas() {
    final abas = _abasEstudio;
    return LayoutBuilder(
      builder: (context, c) => SizedBox(
        key: const Key('abas-codigo'),
        width: math.min(c.maxWidth, _larguraAbas(abas)),
        child: AbasIdv(
          rotulos: [for (final a in abas) a.rotulo],
          atual: math.max(0, abas.indexOf(_aba)),
          aoTocar: (i) => setState(() => _aba = abas[i]),
        ),
      ),
    );
  }

  /// Cartão da prévia e das rotas (o código e os detalhes têm os seus).
  Widget _buildPainelEstudio(Widget conteudo, {bool comBarraPrevia = false}) {
    return Container(
      decoration: StyleProjetos.painel(raio: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (comBarraPrevia) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              child: Row(
                children: [
                  Expanded(child: _buildBarraUrl()),
                  const SizedBox(width: 6),
                  // Um botão só: computador -> tablet -> celular -> computador.
                  IconButton(
                    key: const Key('dispositivo-alternar'),
                    tooltip: 'Tela: ${_dispositivo.rotulo} (tocar para trocar)',
                    onPressed: () => setState(() =>
                        _dispositivo = _Dispositivo.values[(_dispositivo.index + 1) % _Dispositivo.values.length]),
                    icon: FaIcon(_dispositivo.icone, size: 16, color: StyleProjetos.laranja),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: CoresIdv.tinta(0x1F)),
          ],
          Expanded(child: conteudo),
        ],
      ),
    );
  }

  Widget _buildBarraUrl() {
    final previa = _previa;
    final site = _siteNoAr;
    final texto = previa.html != null
        ? 'prévia local · ${previa.arquivo}'
        : site != null
            ? 'site publicado (atualiza 1 a 2 min depois de enviar ao GitHub; use recarregar) · ${site.replaceFirst(RegExp('^https?://'), '')}'
            : 'prévia ao vivo indisponível';
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: CoresIdv.campo,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CoresIdv.borda),
      ),
      child: Row(children: [
        Icon(previa.html != null || site != null ? FontAwesomeIcons.lock : FontAwesomeIcons.circleInfo,
            size: 11, color: CoresIdv.textoSecundario),
        const SizedBox(width: 8),
        Expanded(
          child: Text(texto,
              key: const Key('url-previa'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario)),
        ),
        IconButton(
          tooltip: 'Recarregar prévia',
          visualDensity: VisualDensity.compact,
          onPressed: previa.html == null && site == null
              ? null
              : () => setState(() {
                    _recarregar++;
                    _carimboSite = DateTime.now().millisecondsSinceEpoch;
                  }),
          icon: Icon(Icons.refresh_rounded, size: 18, color: CoresIdv.textoSecundario),
        ),
      ]),
    );
  }

  Widget _buildPrevia() {
    final previa = _previa;
    final site = _siteNoAr;
    final quadro = previa.html != null
        ? quadroHtml(previa.html!, key: ValueKey('previa-$_recarregar-${_dispositivo.name}'))
        : site != null
            ? quadroSite('$site${site.contains('?') ? '&' : '?'}v=$_carimboSite', key: ValueKey('site-$_carimboSite-${_dispositivo.name}'))
            : null;
    final conteudo = quadro ??
        _SemPrevia(
          motivo: previa.html != null
              ? 'A prévia abre na versão web do sistema.'
              : (previa.motivo ?? 'Sem prévia para este código.'),
          aoVerCodigo: () => setState(() => _aba = _AbaEstudio.codigo),
        );
    return LayoutBuilder(builder: (context, c) {
      if (_dispositivo == _Dispositivo.computador) {
        return Padding(
          padding: const EdgeInsets.all(12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: DecoratedBox(
              decoration: BoxDecoration(border: Border.all(color: CoresIdv.borda)),
              child: conteudo,
            ),
          ),
        );
      }
      final tamanho = _dispositivo.tamanho!;
      return Container(
        color: CoresIdv.tinta(0x08),
        padding: const EdgeInsets.all(16),
        child: Center(
          child: FittedBox(
            child: Container(
              key: Key('moldura-${_dispositivo.name}'),
              width: tamanho.width + 20,
              height: tamanho.height + 20,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF15162E),
                borderRadius: BorderRadius.circular(_dispositivo == _Dispositivo.celular ? 40 : 28),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_dispositivo == _Dispositivo.celular ? 30 : 18),
                child: ColoredBox(color: StyleProjetos.superficie, child: conteudo),
              ),
            ),
          ),
        ),
      );
    });
  }

  void _abrirArquivo(String caminho) {
    final arquivo = _codigo.arquivos.where((a) => a.caminho == caminho).firstOrNull;
    if (arquivo == null) return;
    setState(() {
      _selecionado = arquivo;
      _pastasAbertas = pastasIniciaisAbertas(_raiz, caminhoArquivo: caminho);
      _linhas = aplanarArvore(_raiz, _pastasAbertas);
      _aba = _AbaEstudio.codigo;
    });
  }

  Widget _buildRotas() {
    final rotas = _endpoints;
    if (rotas.isEmpty) {
      return _SemPrevia(
        icone: FontAwesomeIcons.route,
        titulo: 'Nenhuma rota encontrada',
        motivo: 'Não achei rotas declaradas no código (Express, shelf_router, '
            'FastAPI, Flask, Spring ou ASP.NET). Veja os arquivos na aba Código.',
        aoVerCodigo: () => setState(() => _aba = _AbaEstudio.codigo),
      );
    }
    return ListView(
      key: const Key('lista-rotas'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      children: [
        Text(rotas.length == 1 ? '1 rota encontrada no código' : '${rotas.length} rotas encontradas no código',
            style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario)),
        const SizedBox(height: 10),
        for (final r in rotas)
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _abrirArquivo(r.arquivo),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                child: Row(children: [
                  _MetodoHttp(r.metodo),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(r.caminho,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: estiloCodigoFonte(cor: CoresIdv.texto)),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text('${r.arquivo}:${r.linha}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: fonteIdv(tamanho: 11.5, cor: CoresIdv.textoSecundario)),
                  ),
                ]),
              ),
            ),
          ),
      ],
    );
  }

  /// Lembrete discreto (no lugar do status do cabeçalho) de que o código foi
  /// gerado por IA.
  Widget _buildFaixaIA() {
    return Row(
      key: const Key('faixa-ia'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(FontAwesomeIcons.wandMagicSparkles, size: 11, color: CoresIdv.textoSecundario),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Gerado por IA — revise antes de usar',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: fonteIdv(tamanho: 12, cor: CoresIdv.textoSecundario),
          ),
        ),
      ],
    );
  }

  /// O título só aparece nos detalhes quando é diferente do nome já mostrado
  /// no cabeçalho.
  bool get _tituloDiferenteDoNome {
    final titulo = _codigo.titulo.trim();
    return titulo.isNotEmpty && titulo != widget.nomeArquivo.trim();
  }

  bool get _temDetalhes {
    final codigo = _codigo;
    return _tituloDiferenteDoNome ||
        _repositorio != null ||
        codigo.resumoArquitetura.trim().isNotEmpty ||
        codigo.convencoes.isNotEmpty ||
        codigo.camadas.isNotEmpty;
  }

  /// Stack, números e repositório numa linha (rola para o lado se faltar
  /// espaço).
  Widget _buildInfoLinha() {
    final codigo = _codigo;
    final repositorio = _repositorio;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (codigo.stack.isNotEmpty) ...[
            Row(
              key: const Key('chips-stack'),
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final nome in codigo.stack)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _Etiqueta(texto: nome, cor: StyleProjetos.laranja),
                  ),
              ],
            ),
            const SizedBox(width: 6),
          ],
          Text(
            _linhaResumo(),
            key: const Key('linha-resumo'),
            maxLines: 1,
            style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario),
          ),
          if (repositorio != null) ...[
            const SizedBox(width: 12),
            Icon(FontAwesomeIcons.github, size: 12, color: CoresIdv.textoSecundario),
            const SizedBox(width: 6),
            Text(
              repositorio.nomeCompleto,
              maxLines: 1,
              style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario),
            ),
          ],
        ],
      ),
    );
  }

  /// Barra fina acima do código (tela cheia): resumo numa linha e o seletor
  /// (Prévia web, Rotas, Código, Detalhes). Só o que exige ação fica sempre
  /// à vista: os botões de publicação (em tela estreita) e o aviso de envio
  /// incompleto.
  Widget _buildBarraResumo({required bool comAcoes}) {
    return Container(
      key: const Key('barra-resumo'),
      decoration: StyleProjetos.painel(raio: 14),
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: _buildInfoLinha()),
              _buildAbas(),
            ],
          ),
          if (comAcoes)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 10, 6),
              child: _buildAcoesPublicacao(),
            ),
        ],
      ),
    );
  }

  /// O que sai da barra: título (se diferente do nome), repositório,
  /// resumo da arquitetura, camadas e convenções.
  Widget _buildDetalhes() {
    final codigo = _codigo;
    final resumo = codigo.resumoArquitetura.trim();
    final estiloSecao = fonteIdv(tamanho: 13, peso: FontWeight.w600);

    return Padding(
      key: const Key('resumo-arquitetura'),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_tituloDiferenteDoNome) ...[
            Text(codigo.titulo, key: const Key('titulo-codigo'), style: fonteIdv(tamanho: 15, peso: FontWeight.w700)),
            const SizedBox(height: 8),
          ],
          if (_repositorio != null) ...[
            _buildInfoRepositorio(_repositorio!),
            const SizedBox(height: 10),
          ],
          if (resumo.isNotEmpty) ...[
            Text('Resumo da arquitetura', style: estiloSecao),
            const SizedBox(height: 6),
            SelectableText(resumo, style: fonteIdv(tamanho: 13.5, cor: CoresIdv.textoDocumento, altura: 1.5)),
          ],
          if (codigo.camadas.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Camadas', style: estiloSecao),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                // Sem assumir quantidade nem nomes: o backend pode acrescentar
                // uma camada final ("Complementos (imports que faltavam)").
                for (final camada in codigo.camadas)
                  _Etiqueta(texto: '${camada.nome} · ${camada.arquivos.length}', cor: CoresIdv.azul),
              ],
            ),
          ],
          if (codigo.convencoes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Convenções', style: estiloSecao),
            const SizedBox(height: 6),
            for (final convencao in codigo.convencoes)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: fonteIdv(tamanho: 13.5, cor: StyleProjetos.laranja)),
                    Expanded(
                      child:
                          Text(convencao, style: fonteIdv(tamanho: 13.5, cor: CoresIdv.textoDocumento, altura: 1.45)),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _linhaResumo() {
    final codigo = _codigo;
    final total = codigo.totalArquivos;
    final partes = <String>[total == 1 ? '1 arquivo' : '$total arquivos'];

    final problemas = codigo.arquivosComProblema;
    if (problemas > 0) partes.add('$problemas com problema');
    if (codigo.camadas.isNotEmpty) {
      partes.add(codigo.camadas.length == 1 ? '1 camada' : '${codigo.camadas.length} camadas');
    }
    if (codigo.geradoEm != null) partes.add('gerado em ${formatarDataHora(codigo.geradoEm)}');
    return partes.join(' · ');
  }

  /// "Ver repositório" e "Ver site" (no menu "⋯").
  List<OpcaoEstudio> _opcoesRepositorio(String? site) {
    final repositorio = _repositorio;
    if (repositorio == null || !repositorio.urlAbrivel) return const [];
    return [
        OpcaoEstudio(
          chave: repositorio.publicado ? 'btn-ver-repositorio' : 'btn-abrir-repositorio',
          rotulo: 'Ver repositório',
          descricao: repositorio.nomeCompleto,
          icone: FontAwesomeIcons.github,
          aoTocar: () => _abrirRepositorio(repositorio),
        ),
        if (site != null)
          OpcaoEstudio(
            chave: 'btn-ver-site',
            rotulo: 'Ver site',
            descricao: 'GitHub Pages',
            icone: FontAwesomeIcons.globe,
            aoTocar: () => _abrirSite(site),
          ),
    ];
  }

  /// Salvar e publicar num botão só, com seta. Com mudança aceita e não
  /// enviada, a primeira opção é sempre enviar ao GitHub um commit por
  /// mudança (se a versão base já foi publicada); "Salvar versão" vem depois.
  Widget _buildBotaoEnviar() {
    final controle = _refatoracao;
    final pendentes = controle?.mudancas.length ?? 0;
    final repositorio = _repositorio;
    final publicarTudo = OpcaoEstudio(
      chave: repositorio == null ? 'btn-publicar' : 'btn-publicar-novamente',
      rotulo: repositorio == null ? 'Publicar no GitHub' : 'Publicar novamente',
      descricao: repositorio == null ? 'Cria o repositório com esta versão' : 'Envia esta versão inteira num commit novo',
      icone: repositorio == null ? FontAwesomeIcons.github : FontAwesomeIcons.rotateRight,
      aoTocar: _publicar,
    );
    final salvos = repositorio?.commitsPendentes.length ?? 0;
    if (controle == null || pendentes == 0) {
      // Mudanças salvas antes, sem enviar: sobem uma a uma.
      if (salvos > 0 && repositorio!.publicado) {
        return BotaoDivididoEstudio(
          carregando: _enviandoSalvos,
          opcoes: [
            OpcaoEstudio(
              chave: 'btn-enviar-salvos',
              rotulo: 'Enviar ao GitHub ($salvos)',
              descricao: salvos == 1 ? 'A mudança salva vai em 1 commit' : 'Um commit por mudança salva',
              icone: FontAwesomeIcons.github,
              aoTocar: _enviarSalvos,
            ),
            OpcaoEstudio(
              chave: 'btn-publicar-novamente',
              rotulo: 'Enviar tudo num commit só',
              descricao: 'A versão inteira num commit novo',
              icone: FontAwesomeIcons.rotateRight,
              aoTocar: _publicar,
            ),
          ],
        );
      }
      return BotaoDivididoEstudio(opcoes: [publicarTudo]);
    }
    final podeCommitar = controle.sessao?.podePublicar == true;
    return BotaoDivididoEstudio(
      carregando: controle.ocupado && controle.proposta == null,
      opcoes: [
        if (podeCommitar)
          OpcaoEstudio(
            chave: 'btn-publicar-mudancas',
            rotulo: 'Enviar ao GitHub (${pendentes + salvos})',
            descricao: pendentes == 1 ? 'Envia ao GitHub em 1 commit' : 'Envia ao GitHub, um commit por mudança',
            icone: FontAwesomeIcons.github,
            aoTocar: _publicarMudancas,
          ),
        OpcaoEstudio(
          chave: 'btn-salvar-refatoracao',
          rotulo: 'Salvar versão ($pendentes)',
          descricao: 'Salva sem enviar ao GitHub',
          icone: FontAwesomeIcons.floppyDisk,
          aoTocar: _salvarRefatoracao,
        ),
      ],
    );
  }

  /// Três estados dos botões de publicação:
  ///  * sem repositório: "Publicar no GitHub";
  ///  * repositório criado mas SEM o nosso commit (envio incompleto):
  ///    "Publicar novamente" + abrir o repositório - nunca "Ver repositório",
  ///    para não parecer que está tudo certo;
  ///  * publicado: "Ver repositório" (+ "Ver site" com o GitHub Pages ligado)
  ///    + "Publicar novamente".
  /// [compacta] (barra do estúdio): sem o "Ver site" (vira ícone na
  /// barra), com ícone nos botões e o principal por último.
  Widget _buildAcoesPublicacao({bool compacta = false}) {
    final repositorio = _repositorio;

    if (repositorio == null) {
      return BotaoPrincipalIdv(
        key: const Key('btn-publicar'),
        rotulo: 'Publicar no GitHub',
        icone: compacta ? FontAwesomeIcons.github : null,
        aoTocar: _publicar,
      );
    }

    if (compacta) {
      final publicado = repositorio.publicado;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (publicado)
            BotaoSecundarioIdv(
              key: const Key('btn-publicar-novamente'),
              rotulo: 'Publicar novamente',
              icone: FontAwesomeIcons.rotateRight,
              aoTocar: _publicar,
            )
          else if (repositorio.urlAbrivel)
            BotaoSecundarioIdv(
              key: const Key('btn-abrir-repositorio'),
              rotulo: 'Abrir repositório',
              icone: FontAwesomeIcons.arrowUpRightFromSquare,
              aoTocar: () => _abrirRepositorio(repositorio),
            ),
          const SizedBox(width: 10),
          if (publicado)
            BotaoPrincipalIdv(
              key: const Key('btn-ver-repositorio'),
              rotulo: 'Ver repositório',
              icone: FontAwesomeIcons.github,
              aoTocar: repositorio.urlAbrivel ? () => _abrirRepositorio(repositorio) : null,
            )
          else
            BotaoPrincipalIdv(
              key: const Key('btn-publicar-novamente'),
              rotulo: 'Publicar novamente',
              icone: FontAwesomeIcons.rotateRight,
              aoTocar: _publicar,
            ),
        ],
      );
    }

    if (!repositorio.publicado) {
      return Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          BotaoPrincipalIdv(
            key: const Key('btn-publicar-novamente'),
            rotulo: 'Publicar novamente',
            aoTocar: _publicar,
          ),
          if (repositorio.urlAbrivel)
            BotaoSecundarioIdv(
              key: const Key('btn-abrir-repositorio'),
              rotulo: 'Abrir repositório',
              icone: FontAwesomeIcons.arrowUpRightFromSquare,
              aoTocar: () => _abrirRepositorio(repositorio),
            ),
        ],
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        BotaoPrincipalIdv(
          key: const Key('btn-ver-repositorio'),
          rotulo: 'Ver repositório',
          aoTocar: repositorio.urlAbrivel ? () => _abrirRepositorio(repositorio) : null,
        ),
        if (arquivoUrlAbrivel(repositorio.pagesUrl))
          BotaoSecundarioIdv(
            key: const Key('btn-ver-site'),
            rotulo: 'Ver site',
            icone: FontAwesomeIcons.globe,
            aoTocar: () => _abrirSite(repositorio.pagesUrl!),
          ),
        BotaoSecundarioIdv(
          key: const Key('btn-publicar-novamente'),
          rotulo: 'Publicar novamente',
          icone: FontAwesomeIcons.rotateRight,
          aoTocar: _publicar,
        ),
      ],
    );
  }

  Widget _buildInfoRepositorio(RepositorioGithub repositorio) {
    final partes = <String>[
      repositorio.nomeCompleto,
      repositorio.privado ? 'privado' : 'público',
      if (!repositorio.publicado) 'envio não concluído',
      if (repositorio.branch != null) 'branch ${repositorio.branch}',
      if (repositorio.commitCurto != null) 'commit ${repositorio.commitCurto}',
      if (repositorio.publicadoEm != null) 'publicado em ${formatarDataHora(repositorio.publicadoEm)}',
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(FontAwesomeIcons.github, size: 13, color: CoresIdv.textoSecundario),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            partes.join(' · '),
            key: const Key('info-repositorio'),
            style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------- Layouts

  Widget _buildLayoutLargo() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: 290, child: _buildPainelArvore()),
        const SizedBox(width: 18),
        Expanded(child: _buildPainelCodigo()),
      ],
    );
  }

  Widget _buildLayoutEstreito() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSeletorArvore(),
        const SizedBox(height: 10),
        // Com a lista aberta, ela ganha a maior parte do espaço (é para
        // escolher um arquivo); fechada, o código ocupa tudo.
        if (_arvoreAberta) ...[
          Expanded(flex: 3, child: _buildPainelArvore()),
          const SizedBox(height: 10),
        ],
        Expanded(flex: 2, child: _buildPainelCodigo()),
      ],
    );
  }

  Widget _buildSeletorArvore() {
    final total = _codigo.totalArquivos;
    return Container(
      decoration: StyleProjetos.painel(raio: 14),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('seletor-arquivos'),
          onTap: () => setState(() => _arvoreAberta = !_arvoreAberta),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(FontAwesomeIcons.folderOpen, size: 15, color: StyleProjetos.laranja),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _selecionado?.caminho ?? 'Selecione um arquivo',
                    overflow: TextOverflow.ellipsis,
                    style: fonteIdv(tamanho: 13, peso: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  total == 1 ? '1 arquivo' : '$total arquivos',
                  style: fonteIdv(tamanho: 12, cor: CoresIdv.textoSecundario),
                ),
                const SizedBox(width: 6),
                Icon(_arvoreAberta ? Icons.expand_less : Icons.expand_more, color: CoresIdv.textoSecundario),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------------- Árvore

  /// Painel da árvore no mesmo formato da "Estrutura" do editor.
  Widget _buildPainelArvore() {
    final codigo = _codigo;
    final problemas = codigo.arquivosComProblema;

    return Container(
      decoration: StyleProjetos.painel(),
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'Arquivos (${codigo.totalArquivos})',
              style: fonteIdv(tamanho: 14.5, peso: FontWeight.w600),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
            child: problemas > 0
                ? Text(
                    '$problemas com problema',
                    style: fonteIdv(tamanho: 12, peso: FontWeight.w600, cor: StyleProjetos.laranja),
                  )
                : Text('Toque em um arquivo para ver o código',
                    style: fonteIdv(tamanho: 12, cor: CoresIdv.textoSecundario)),
          ),
          Expanded(
            child: _linhas.isEmpty
                ? Center(
                    child: Text('Nenhum arquivo.', style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario)),
                  )
                : ListView.builder(
                    key: const Key('arvore-arquivos'),
                    itemCount: _linhas.length,
                    itemExtent: 34,
                    itemBuilder: (context, indice) => _buildLinhaArvore(_linhas[indice]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinhaArvore(LinhaArvoreCodigo linha) {
    final no = linha.no;
    final arquivo = no.arquivo;
    final selecionado = arquivo != null && _selecionado?.caminho == arquivo.caminho;
    final corTexto = selecionado ? StyleProjetos.laranja : CoresIdv.texto;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selecionado ? CoresIdv.laranjaSuave : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          key: Key('no-${no.caminho}'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => arquivo == null ? _alternarPasta(no.caminho) : _selecionar(arquivo),
          child: Padding(
            padding: EdgeInsets.only(left: 6.0 + linha.nivel * 14, right: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 16,
                  child: no.ehPasta
                      ? Icon(
                          linha.aberta ? FontAwesomeIcons.chevronDown : FontAwesomeIcons.chevronRight,
                          size: 9,
                          color: CoresIdv.textoSecundario,
                        )
                      : null,
                ),
                const SizedBox(width: 4),
                Icon(
                  no.ehPasta
                      ? (linha.aberta ? FontAwesomeIcons.folderOpen : FontAwesomeIcons.folder)
                      : FontAwesomeIcons.fileCode,
                  size: 13,
                  color: no.ehPasta ? StyleProjetos.laranja.withValues(alpha: 0.85) : CoresIdv.textoSecundario,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    no.nome,
                    overflow: TextOverflow.ellipsis,
                    style: fonteIdv(
                      tamanho: 13,
                      peso: selecionado || no.ehPasta ? FontWeight.w600 : FontWeight.w400,
                      cor: corTexto,
                    ),
                  ),
                ),
                if (no.ehPasta) ...[
                  if (!linha.aberta && no.arquivosComProblema > 0)
                    const Padding(
                      padding: EdgeInsets.only(right: 6),
                      child: Icon(Icons.circle, size: 7, color: StyleProjetos.laranja),
                    ),
                  Text('${no.totalArquivos}', style: fonteIdv(tamanho: 11.5, cor: CoresIdv.textoSecundario)),
                ],
                if (arquivo != null && arquivo.falhou)
                  Tooltip(
                    key: Key('falhou-${no.caminho}'),
                    message: arquivo.detalheProblema ?? 'Falha ao gerar este arquivo',
                    child: const Icon(Icons.error_outline, size: 16, color: CoresIdv.vermelho),
                  ),
                if (arquivo != null && arquivo.truncado)
                  Tooltip(
                    key: Key('truncado-${no.caminho}'),
                    message: arquivo.detalheProblema ?? 'Arquivo truncado',
                    child: const Icon(Icons.warning_amber_rounded, size: 16, color: StyleProjetos.laranja),
                  ),
                // Arquivo "ok" com aviso (ex.: import que não existe no projeto):
                // indicador sutil, diferente dos ícones de falha e de truncamento.
                if (arquivo != null && arquivo.ok && arquivo.temAviso)
                  Tooltip(
                    key: Key('aviso-${no.caminho}'),
                    message: arquivo.aviso!,
                    child: const Icon(Icons.info_outline, size: 15, color: _corAtencao),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------- Código

  Widget _buildPainelCodigo() {
    final arquivo = _selecionado;
    if (arquivo == null) {
      return Container(
        decoration: StyleProjetos.painel(),
        alignment: Alignment.center,
        child: Text('Nenhum arquivo para exibir.', style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario)),
      );
    }
    // A key recria o painel (e zera a rolagem) a cada arquivo selecionado.
    final controle = _refatoracao;
    return PainelCodigoArquivo(
      key: ValueKey('${arquivo.caminho}#$_copiaNaTela'),
      arquivo: arquivo,
      aoSalvarEdicao: controle == null || arquivo.truncado || arquivo.conteudo.length > limiteCaracteresExibicao
          ? null
          : (conteudo) => _salvarEdicaoManual(arquivo.caminho, conteudo),
    );
  }

  /// "Salvar" da edição manual: registra na sessão e salva a versão nova.
  Future<bool> _salvarEdicaoManual(String caminho, String conteudo) async {
    final controle = _refatoracao;
    if (controle == null) return false;
    final erro = await controle.editarArquivo(caminho, conteudo);
    if (!mounted) return false;
    if (erro != null) {
      avisar(context, erro, tipo: TipoAviso.info);
      return false;
    }
    return true;
  }
}

/// Painel de um arquivo: cabeçalho (caminho, linguagem, copiar), avisos de
/// truncamento/falha e o código monoespaçado selecionável, com números de
/// linha, destaque de sintaxe e rolagem nos dois eixos.
class PainelCodigoArquivo extends StatefulWidget {
  final ArquivoCodigo arquivo;

  /// Com valor, aparece "Editar": o arquivo vira um campo de texto e
  /// "Salvar" chama isto (true = salvou e a edição fecha).
  final Future<bool> Function(String conteudo)? aoSalvarEdicao;

  const PainelCodigoArquivo({super.key, required this.arquivo, this.aoSalvarEdicao});

  @override
  State<PainelCodigoArquivo> createState() => _PainelCodigoArquivoState();
}

class _PainelCodigoArquivoState extends State<PainelCodigoArquivo> {
  final _rolagemVertical = ScrollController();
  final _rolagemHorizontal = ScrollController();
  late final String _textoExibicao;
  late final bool _cortado;
  late final List<TextSpan>? _trechos;
  late final String _numerosLinha;
  TextEditingController? _edicao;
  bool _salvando = false;

  void _editar() => setState(() => _edicao = TextEditingController(text: widget.arquivo.conteudo));

  void _cancelarEdicao() {
    _edicao?.dispose();
    setState(() => _edicao = null);
  }

  Future<void> _salvarEdicao() async {
    final edicao = _edicao;
    final salvar = widget.aoSalvarEdicao;
    if (edicao == null || salvar == null || _salvando) return;
    setState(() => _salvando = true);
    final ok = await salvar(edicao.text);
    if (!mounted) return;
    setState(() => _salvando = false);
    if (ok) _cancelarEdicao();
  }

  @override
  void initState() {
    super.initState();
    var conteudo = widget.arquivo.conteudo;
    _cortado = conteudo.length > limiteCaracteresExibicao;
    if (_cortado) conteudo = conteudo.substring(0, limiteCaracteresExibicao);
    // Normaliza quebras de linha e troca tabs por espaços só para exibir
    // (o "Copiar" usa o conteúdo original).
    _textoExibicao = conteudo.replaceAll('\r\n', '\n').replaceAll('\r', '\n').replaceAll('\t', '    ');
    _trechos = destacarSintaxe(
      _textoExibicao,
      linguagem: widget.arquivo.linguagem,
      caminho: widget.arquivo.caminho,
    );
    final linhas = '\n'.allMatches(_textoExibicao).length + 1;
    _numerosLinha = List<String>.generate(linhas, (i) => '${i + 1}').join('\n');
  }

  @override
  void dispose() {
    _rolagemVertical.dispose();
    _rolagemHorizontal.dispose();
    _edicao?.dispose();
    super.dispose();
  }

  Future<void> _copiar() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.arquivo.conteudo));
      if (!mounted) return;
      avisar(context, 'Código copiado: ${widget.arquivo.caminho}', tipo: TipoAviso.sucesso);
    } catch (_) {
      if (!mounted) return;
      avisar(context, 'Não foi possível copiar o código.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final arquivo = widget.arquivo;

    return Container(
      decoration: StyleProjetos.painel(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCabecalhoArquivo(arquivo),
          if (arquivo.truncado)
            _buildFaixa(
              key: const Key('aviso-truncado'),
              cor: StyleProjetos.laranja,
              icone: FontAwesomeIcons.triangleExclamation,
              texto: 'Arquivo truncado: ${arquivo.aviso ?? arquivo.erro ?? 'o conteúdo pode estar incompleto.'}',
            ),
          if (arquivo.falhou)
            _buildFaixa(
              key: const Key('aviso-falhou'),
              cor: CoresIdv.vermelho,
              icone: FontAwesomeIcons.circleExclamation,
              texto: 'A geração deste arquivo falhou: ${arquivo.erro ?? arquivo.aviso ?? 'sem detalhes.'}',
            ),
          // `aviso` pode vir preenchido mesmo com status "ok" (ex.: import que
          // não existe no projeto): mostra sempre que houver, sem repetir o
          // texto que as faixas de truncamento/falha já exibem.
          if (_avisoAdicional(arquivo) != null)
            _buildFaixa(
              key: const Key('aviso-arquivo'),
              cor: _corAtencao,
              icone: FontAwesomeIcons.circleInfo,
              texto: 'Aviso: ${_avisoAdicional(arquivo)}',
            ),
          if (_cortado)
            _buildFaixa(
              key: const Key('aviso-cortado'),
              cor: CoresIdv.azul,
              icone: FontAwesomeIcons.scissors,
              texto: 'Arquivo muito grande: exibindo só os primeiros $limiteCaracteresExibicao caracteres. '
                  '“Copiar” copia o conteúdo completo.',
            ),
          Expanded(
            child: _edicao == null
                ? _buildCodigo(arquivo)
                : TextField(
                    key: const Key('campo-edicao-manual'),
                    controller: _edicao,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: estiloCodigoFonte(cor: CoresIdv.texto).copyWith(fontSize: 13, height: 1.5),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(16),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// O aviso do arquivo que ainda NÃO aparece em outra faixa: o de truncamento
  /// já mostra o aviso; o de falha mostra o erro (e só cai no aviso quando
  /// não há erro).
  String? _avisoAdicional(ArquivoCodigo arquivo) {
    final aviso = arquivo.aviso;
    if (aviso == null) return null;
    if (arquivo.truncado) return null;
    if (arquivo.falhou && (arquivo.erro == null || arquivo.erro == aviso)) return null;
    return aviso;
  }

  Widget _buildCabecalhoArquivo(ArquivoCodigo arquivo) {
    final descricao = arquivo.descricao;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: StyleProjetos.divisoria))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tooltip(
                  message: arquivo.caminho,
                  child: Text(
                    arquivo.caminho,
                    key: const Key('caminho-arquivo'),
                    overflow: TextOverflow.ellipsis,
                    style: estiloCodigoFonte(cor: CoresIdv.texto).copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                if (descricao != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    descricao,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario),
                  ),
                ],
              ],
            ),
          ),
          if (arquivo.linguagem != null) ...[
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: CoresIdv.azul.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  arquivo.linguagem!,
                  key: const Key('linguagem-arquivo'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: fonteIdv(tamanho: 11, peso: FontWeight.w600, cor: CoresIdv.azul),
                ),
              ),
            ),
          ],
          const SizedBox(width: 6),
          if (_edicao != null) ...[
            TextButton(
              key: const Key('btn-cancelar-edicao'),
              onPressed: _salvando ? null : _cancelarEdicao,
              style: TextButton.styleFrom(
                foregroundColor: CoresIdv.textoSecundario,
                textStyle: fonteIdv(tamanho: 13, peso: FontWeight.w600),
              ),
              child: const Text('Cancelar'),
            ),
            TextButton.icon(
              key: const Key('btn-salvar-edicao'),
              onPressed: _salvando ? null : _salvarEdicao,
              icon: const Icon(FontAwesomeIcons.floppyDisk, size: 13),
              label: Text(_salvando ? 'Salvando…' : 'Salvar'),
              style: TextButton.styleFrom(
                foregroundColor: StyleProjetos.laranja,
                textStyle: fonteIdv(tamanho: 13, peso: FontWeight.w600),
              ),
            ),
          ] else if (widget.aoSalvarEdicao != null)
            TextButton.icon(
              key: const Key('btn-editar-arquivo'),
              onPressed: _editar,
              icon: const Icon(FontAwesomeIcons.penToSquare, size: 13),
              label: const Text('Editar'),
              style: TextButton.styleFrom(
                foregroundColor: StyleProjetos.laranja,
                textStyle: fonteIdv(tamanho: 13, peso: FontWeight.w600),
              ),
            ),
          if (_edicao == null)
            TextButton.icon(
              key: const Key('btn-copiar'),
              onPressed: arquivo.conteudo.isEmpty ? null : _copiar,
              icon: const Icon(FontAwesomeIcons.copy, size: 13),
              label: const Text('Copiar'),
              style: TextButton.styleFrom(
                foregroundColor: StyleProjetos.laranja,
                textStyle: fonteIdv(tamanho: 13, peso: FontWeight.w600),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFaixa({
    required Key key,
    required Color cor,
    required IconData icone,
    required String texto,
  }) {
    return Container(
      key: key,
      color: cor.withValues(alpha: 0.1),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icone, size: 13, color: cor),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: fonteIdv(tamanho: 12.5, altura: 1.4))),
        ],
      ),
    );
  }

  Widget _buildCodigo(ArquivoCodigo arquivo) {
    if (_textoExibicao.isEmpty) {
      return Container(
        color: StyleProjetos.azulFundo,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: Text(
          arquivo.falhou ? 'Sem conteúdo: a geração deste arquivo falhou.' : 'Arquivo vazio.',
          style: fonteIdv(tamanho: 13, cor: Colors.white60),
        ),
      );
    }

    final estilo = estiloCodigoFonte();
    final strut = _strutCodigo();
    final trechos = _trechos;
    final codigo = trechos == null
        ? SelectableText(_textoExibicao, key: const Key('conteudo-codigo'), style: estilo, strutStyle: strut)
        : SelectableText.rich(
            TextSpan(children: trechos),
            key: const Key('conteudo-codigo'),
            style: estilo,
            strutStyle: strut,
          );

    // Duas barras de rolagem explícitas (vertical + horizontal); as barras
    // automáticas do desktop são desligadas para não duplicar. Os números de
    // linha rolam junto na vertical e ficam fixos na horizontal.
    return Container(
      color: StyleProjetos.azulFundo,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: Scrollbar(
          controller: _rolagemVertical,
          thumbVisibility: true,
          child: Scrollbar(
            controller: _rolagemHorizontal,
            thumbVisibility: true,
            notificationPredicate: (notificacao) => notificacao.depth == 1,
            child: SingleChildScrollView(
              controller: _rolagemVertical,
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.only(left: 14, right: 12),
                    decoration: BoxDecoration(
                      border: Border(right: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        _numerosLinha,
                        key: const Key('numeros-linha'),
                        textAlign: TextAlign.right,
                        style: estiloCodigoFonte(cor: Colors.white.withValues(alpha: 0.32)),
                        strutStyle: strut,
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _rolagemHorizontal,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(left: 14, right: 18),
                      child: codigo,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mesmo visual da TagIdv (cor com fundo translúcido), mas o texto quebra
/// linha: nomes de camada e de tecnologia vêm da IA e podem ser longos
/// demais para uma linha só no celular.
class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.texto, required this.cor});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(texto, style: fonteIdv(tamanho: 11, peso: FontWeight.w600, cor: cor)),
    );
  }
}

// ------------------------------------------------------------------ Estúdio

enum _AbaEstudio {
  previa('Prévia web', FontAwesomeIcons.eye),
  rotas('Rotas da API', FontAwesomeIcons.route),
  visao('Detalhes', FontAwesomeIcons.circleInfo),
  codigo('Código', FontAwesomeIcons.code);

  const _AbaEstudio(this.rotulo, this.icone);
  final String rotulo;
  final IconData icone;
}

enum _Dispositivo {
  computador('Computador', FontAwesomeIcons.desktop, null),
  tablet('Tablet', FontAwesomeIcons.tabletScreenButton, Size(768, 1024)),
  celular('Celular', FontAwesomeIcons.mobileScreenButton, Size(390, 844));

  const _Dispositivo(this.rotulo, this.icone, this.tamanho);
  final String rotulo;
  final IconData icone;
  final Size? tamanho;
}

class _MetodoHttp extends StatelessWidget {
  const _MetodoHttp(this.metodo);
  final String metodo;

  @override
  Widget build(BuildContext context) {
    final cor = switch (metodo) {
      'GET' => const Color(0xFF1E8E5A),
      'POST' => const Color(0xFF2563EB),
      'PUT' => const Color(0xFFD97706),
      'PATCH' => const Color(0xFF7C3AED),
      'DELETE' => CoresIdv.vermelho,
      _ => CoresIdv.textoSecundario,
    };
    return Container(
      width: 64,
      padding: const EdgeInsets.symmetric(vertical: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(metodo, style: fonteIdv(tamanho: 11.5, peso: FontWeight.w700, cor: cor)),
    );
  }
}

/// Lugar da prévia quando não dá para mostrar (precisa compilar, não é web...).
class _SemPrevia extends StatelessWidget {
  const _SemPrevia({
    required this.motivo,
    required this.aoVerCodigo,
    this.titulo = 'Prévia ao vivo ainda não disponível',
    this.icone = FontAwesomeIcons.display,
  });
  final String titulo;
  final String motivo;
  final IconData icone;
  final VoidCallback aoVerCodigo;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: CoresIdv.laranjaSuave, shape: BoxShape.circle),
                child: FaIcon(icone, size: 20, color: StyleProjetos.laranja),
              ),
              const SizedBox(height: 14),
              Text(titulo, textAlign: TextAlign.center, style: fonteIdv(tamanho: 15, peso: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(motivo,
                  textAlign: TextAlign.center,
                  style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario, altura: 1.45)),
              const SizedBox(height: 14),
              BotaoSecundarioIdv(rotulo: 'Ver o código', icone: FontAwesomeIcons.code, aoTocar: aoVerCodigo),
            ],
          ),
        ),
      ),
    );
  }
}
