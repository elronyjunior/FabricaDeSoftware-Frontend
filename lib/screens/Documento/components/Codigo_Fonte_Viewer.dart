// ignore_for_file: file_names

import 'dart:math' as math;

import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/Chat_IA_Panel.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/screens/Documento/components/Publicar_GitHub_Dialog.dart';
import 'package:fabrica_software_app/screens/Documento/estudio/analise_codigo.dart';
import 'package:fabrica_software_app/screens/Documento/estudio/quadro_html.dart';
import 'package:fabrica_software_app/screens/Documento/components/moldura_documento.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/services/github_service.dart';
import 'package:fabrica_software_app/utils/abrir_url.dart';
import 'package:fabrica_software_app/utils/destaque_sintaxe.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';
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

  /// Chamado quando a publicação no GitHub muda o repositório do código.
  final ValueChanged<RepositorioGithub>? aoPublicar;

  /// O projeto é do tipo Web: a publicação oferece o GitHub Pages.
  final bool projetoWeb;

  /// Tipo do projeto (Web, API, Mobile...): escolhe as abas (prévia web,
  /// rotas da API). Sem ele, um projeto Web conta como "Web".
  final String? tipoProjeto;

  /// Injetáveis para testes.
  final GithubApi? githubService;
  final AbrirUrlExterna? abrirUrl;

  const CodigoFonteViewer({
    super.key,
    required this.codigo,
    required this.documentoId,
    required this.nomeArquivo,
    this.nomeProjeto,
    this.embutido = false,
    this.acoesExtras = const [],
    this.acaoExcluir,
    this.aoPublicar,
    this.projetoWeb = false,
    this.tipoProjeto,
    this.githubService,
    this.abrirUrl,
  });

  @override
  State<CodigoFonteViewer> createState() => _CodigoFonteViewerState();
}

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
  PreviaMontada? _previaCache;
  List<EndpointEncontrado>? _endpointsCache;

  PreviaMontada get _previa => _previaCache ??= montarPrevia(widget.codigo.arquivos);
  List<EndpointEncontrado> get _endpoints => _endpointsCache ??= extrairEndpoints(widget.codigo.arquivos);

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  @override
  void didUpdateWidget(covariant CodigoFonteViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.codigo, widget.codigo)) _inicializar();
  }

  void _inicializar() {
    _raiz = construirArvoreArquivos(widget.codigo.arquivos);
    _selecionado = _arquivoInicial();
    _pastasAbertas = pastasIniciaisAbertas(_raiz, caminhoArquivo: _selecionado?.caminho);
    _linhas = aplanarArvore(_raiz, _pastasAbertas);
    _repositorio = widget.codigo.repositorio;
    _previaCache = null;
    _endpointsCache = null;
    _visualizacao = visualizacaoDoTipo(widget.tipoProjeto ?? (widget.projetoWeb ? 'Web' : null));
    _aba = _abasEstudio.first;
    _dispositivo = _visualizacao == VisualizacaoProjeto.mobile ? _Dispositivo.celular : _Dispositivo.computador;
  }

  /// README (se houver) ou o primeiro arquivo que não falhou.
  ArquivoCodigo? _arquivoInicial() {
    final arquivos = widget.codigo.arquivos;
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
    final titulo = widget.codigo.titulo.trim();
    if (titulo.isNotEmpty) return titulo;
    return widget.nomeArquivo;
  }

  Future<void> _publicar() async {
    // Mesmo caminho dos outros diálogos do app (CamadaModal do layout).
    final repositorio = await mostrarDialogo<RepositorioGithub>(
      context: context,
      builder: (_) => PublicarGithubDialog(
        documentoId: widget.documentoId,
        nomeBase: _nomeBaseParaRepositorio(),
        repositorioExistente: _repositorio,
        projetoWeb: widget.projetoWeb,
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
      return Column(
        key: const Key('codigo-embutido'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildBarraFerramentas(),
          const SizedBox(height: 12),
          Expanded(child: corpo),
        ],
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
    final site = _repositorio?.publicado == true && arquivoUrlAbrivel(_repositorio!.pagesUrl)
        ? _repositorio!.pagesUrl
        : null;
    final acoes = [
      ...widget.acoesExtras,
      if (site != null)
        BotaoIconeIdv(
          key: const Key('btn-ver-site'),
          dica: 'Ver site',
          icone: FontAwesomeIcons.globe,
          aoTocar: () => _abrirSite(site),
        ),
      if (widget.acaoExcluir != null) widget.acaoExcluir!,
      if (widget.embutido)
        BotaoIconeIdv(
          key: const Key('btn-assistente'),
          dica: _assistenteVisivel ? 'Fechar assistente de IA' : 'Abrir assistente de IA',
          icone: FontAwesomeIcons.wandMagicSparkles,
          cor: _assistenteVisivel ? StyleProjetos.laranja : null,
          aoTocar: () => setState(() => _assistenteAberto = !_assistenteVisivel),
        ),
      const SizedBox(width: 6),
      _buildAcoesPublicacao(compacta: true),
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

  /// Espaço reservado para o assistente que vai alterar o site por pedidos
  /// à IA. Ainda não existe no sistema: só mostra o lugar, sem fazer nada.
  /// Aberto pelo botão da barra; sem escolha, abre sozinho em tela larga.
  bool get _assistenteVisivel =>
      widget.embutido && (_assistenteAberto ?? MediaQuery.sizeOf(context).width >= 1200);

  Widget _comAssistente(Widget conteudo) {
    if (!_assistenteVisivel) return conteudo;
    return LayoutBuilder(
      builder: (context, c) {
        // Tela estreita: o assistente cobre a prévia (o botão da barra fecha).
        if (c.maxWidth < 700) return const _AssistenteEmBreve();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: conteudo),
            const SizedBox(width: 16),
            SizedBox(width: c.maxWidth >= 1000 ? 320 : 280, child: const _AssistenteEmBreve()),
          ],
        );
      },
    );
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
        final repositorio = _repositorio;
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
                    if (widget.embutido) ...[
                      if (repositorio != null && !repositorio.publicado) ...[
                        _buildAvisoPublicacaoIncompleta(),
                        const SizedBox(height: 10),
                      ],
                    ] else
                      _buildBarraResumo(comAcoes: !acoesNoCabecalho),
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
        if (temPrevia(_visualizacao) && _previa.html != null) _AbaEstudio.previa,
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
    final texto = previa.html != null ? 'prévia local · ${previa.arquivo}' : 'prévia ao vivo indisponível';
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: CoresIdv.campo,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CoresIdv.borda),
      ),
      child: Row(children: [
        Icon(previa.html != null ? FontAwesomeIcons.lock : FontAwesomeIcons.circleInfo,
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
          onPressed: previa.html == null ? null : () => setState(() => _recarregar++),
          icon: Icon(Icons.refresh_rounded, size: 18, color: CoresIdv.textoSecundario),
        ),
      ]),
    );
  }

  Widget _buildPrevia() {
    final previa = _previa;
    final quadro = previa.html == null
        ? null
        : quadroHtml(previa.html!, key: ValueKey('previa-$_recarregar-${_dispositivo.name}'));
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
    final arquivo = widget.codigo.arquivos.where((a) => a.caminho == caminho).firstOrNull;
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
    final titulo = widget.codigo.titulo.trim();
    return titulo.isNotEmpty && titulo != widget.nomeArquivo.trim();
  }

  bool get _temDetalhes {
    final codigo = widget.codigo;
    return _tituloDiferenteDoNome ||
        _repositorio != null ||
        codigo.resumoArquitetura.trim().isNotEmpty ||
        codigo.convencoes.isNotEmpty ||
        codigo.camadas.isNotEmpty;
  }

  /// Stack, números e repositório numa linha (rola para o lado se faltar
  /// espaço).
  Widget _buildInfoLinha() {
    final codigo = widget.codigo;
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
    final repositorio = _repositorio;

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
          if (repositorio != null && !repositorio.publicado)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 10, 6),
              child: _buildAvisoPublicacaoIncompleta(),
            ),
        ],
      ),
    );
  }

  /// O que sai da barra: título (se diferente do nome), repositório,
  /// resumo da arquitetura, camadas e convenções.
  Widget _buildDetalhes() {
    final codigo = widget.codigo;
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
    final codigo = widget.codigo;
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

  /// Aviso do estado "repositório criado, mas o envio não foi concluído".
  Widget _buildAvisoPublicacaoIncompleta() {
    return Container(
      key: const Key('aviso-publicacao-incompleta'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _corAtencao.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(FontAwesomeIcons.triangleExclamation, size: 15, color: _corAtencao),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Repositório criado, mas o envio dos arquivos não foi concluído. Os arquivos ainda podem não '
              'estar no GitHub: use “Publicar novamente” para concluir (o mesmo repositório é reaproveitado).',
              style: fonteIdv(tamanho: 13, altura: 1.4),
            ),
          ),
        ],
      ),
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
    final total = widget.codigo.totalArquivos;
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
    final codigo = widget.codigo;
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
    return PainelCodigoArquivo(key: ValueKey(arquivo.caminho), arquivo: arquivo);
  }
}

/// Painel de um arquivo: cabeçalho (caminho, linguagem, copiar), avisos de
/// truncamento/falha e o código monoespaçado selecionável, com números de
/// linha, destaque de sintaxe e rolagem nos dois eixos.
class PainelCodigoArquivo extends StatefulWidget {
  final ArquivoCodigo arquivo;

  const PainelCodigoArquivo({super.key, required this.arquivo});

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
          Expanded(child: _buildCodigo(arquivo)),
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

/// TEMPORÁRIO: liga uma demonstração do chat (conversa de exemplo e
/// respostas prontas, sem chamar a IA nem o back). Voltar para false antes de
/// subir: aí o painel fica desligado ("Indisponível por enquanto").
const bool demonstracaoAssistente = false;

/// Assistente de IA do estúdio ("peça mudanças no site"), no mesmo visual do
/// chat de criar projetos ([ChatIAPanel]). Ainda não existe no back: fica
/// desligado, a não ser na [demonstracaoAssistente].
class _AssistenteEmBreve extends StatefulWidget {
  const _AssistenteEmBreve();

  @override
  State<_AssistenteEmBreve> createState() => _AssistenteEmBreveState();
}

class _AssistenteEmBreveState extends State<_AssistenteEmBreve> {
  bool _pensando = false;
  late final List<ChatMensagem> _mensagens = demonstracaoAssistente
      ? [
          ChatMensagem(texto: 'Deixe o botão "Agendar agora" verde.', deUsuario: true),
          _resposta(
            'Pronto! Troquei a cor do botão principal para verde e ajustei o tom ao passar o mouse.',
            ['css/estilo.css'],
          ),
          ChatMensagem(texto: 'Agora mostre o telefone da clínica no rodapé.', deUsuario: true),
          _resposta(
            'Adicionei o telefone (11) 4002-8922 no rodapé, ao lado do nome da clínica. Veja na prévia.',
            ['index.html', 'css/estilo.css'],
          ),
        ]
      : [];

  /// Resposta da IA com o registro dos arquivos alterados e o desfazer.
  ChatMensagem _resposta(String texto, List<String> arquivos, {bool desfeita = false}) {
    late final ChatMensagem msg;
    msg = ChatMensagem(
      texto: texto,
      deUsuario: false,
      arquivosAlterados: arquivos,
      desfeita: desfeita,
      aoDesfazer: () => _desfazer(msg),
    );
    return msg;
  }

  // Demonstração: só marca como desfeita (não mexe no código de verdade).
  void _desfazer(ChatMensagem msg) {
    final i = _mensagens.indexOf(msg);
    if (i < 0) return;
    setState(() => _mensagens[i] = _resposta(msg.texto, msg.arquivosAlterados, desfeita: true));
  }

  Future<void> _enviar(String texto) async {
    setState(() {
      _mensagens.add(ChatMensagem(texto: texto, deUsuario: true));
      _pensando = true;
    });
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    setState(() {
      _pensando = false;
      _mensagens.add(_resposta(
        'Isto é uma demonstração: quando o recurso existir, eu altero os arquivos do site e a prévia '
        'atualiza aqui ao lado. Sempre guardo a versão anterior para você poder desfazer.',
        ['index.html'],
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChatIAPanel(
      key: const Key('assistente-em-breve'),
      mensagens: _mensagens,
      isLoading: _pensando,
      onEnviar: _enviar,
      placeholder: 'Ex.: mude o botão para verde',
      subtitulo: 'Peça mudanças no site e veja na prévia.',
      avisoDesabilitado: demonstracaoAssistente
          ? null
          : 'Em breve você vai poder pedir à IA para alterar o site e ver o resultado na prévia.',
      sugestoes: const ['Mude as cores do site', 'Adicione uma seção de contato'],
    );
  }
}
