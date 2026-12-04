import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/documento.dart';
import 'package:fabrica_software_app/screens/Documento/components/Codigo_Fonte_Viewer.dart';
import 'package:fabrica_software_app/screens/Documento/estudio/botoes_estudio.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/services/documento_service.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

/// Busca o conteudo_json de um documento (injetável para testes).
typedef CarregarConteudoCodigo = Future<Map<String, dynamic>?> Function(int documentoId);

final _dataHora = DateFormat("dd/MM/yyyy 'às' HH:mm");

/// Aba "Código" do Visualizar projeto com código gerado: abre direto o
/// código (a versão escolhida ou a mais recente), com troca de versão, gerar
/// nova versão, estúdio (tela cheia), excluir e publicar no GitHub. Sem
/// código, a aba mostra o cartão "Código do projeto" (na tela do projeto).
class AbaCodigoProjeto extends StatelessWidget {
  const AbaCodigoProjeto({
    super.key,
    required this.versoes,
    required this.selecionado,
    required this.nomeProjeto,
    required this.aoSelecionar,
    required this.aoGerar,
    this.aoTelaCheia,
    required this.aoExcluir,
    this.aoPublicar,
    this.carregarConteudo,
    this.aceitaPages = false,
    this.tipoProjeto,
    this.aoNovaVersao,
  });

  /// Documentos "Código-Fonte" do projeto, do mais recente para o mais antigo.
  final List<Documento> versoes;

  /// A versão aberta (uma de [versoes]).
  final Documento? selecionado;
  final String nomeProjeto;
  final ValueChanged<Documento> aoSelecionar;
  final VoidCallback aoGerar;
  final ValueChanged<Documento>? aoTelaCheia;
  final ValueChanged<Documento> aoExcluir;
  final VoidCallback? aoPublicar;
  final CarregarConteudoCodigo? carregarConteudo;

  /// O projeto tem tela (não é API): a publicação oferece o GitHub Pages.
  final bool aceitaPages;

  /// Tipo do projeto: escolhe as abas do estúdio (prévia web, rotas...).
  final String? tipoProjeto;

  /// A refatoração do assistente salvou uma versão nova (id dela).
  final ValueChanged<int>? aoNovaVersao;

  @override
  Widget build(BuildContext context) {
    final documento = selecionado;
    if (documento == null || documento.id == null) return const SizedBox.shrink();
    return _CodigoDoDocumento(
      // Outra versão = outro estado (carrega o conteúdo dela).
      key: ValueKey('codigo-${documento.id}'),
      documento: documento,
      nomeProjeto: nomeProjeto,
      carregarConteudo: carregarConteudo ?? DocumentoService().getConteudoDocumento,
      aoPublicar: aoPublicar,
      aceitaPages: aceitaPages,
      tipoProjeto: tipoProjeto,
      aoNovaVersao: aoNovaVersao,
      acoes: [
        if (versoes.length > 1)
          _SeletorVersao(
            versoes: versoes,
            atual: documento,
            aoSelecionar: aoSelecionar,
            carregarConteudo: carregarConteudo ?? DocumentoService().getConteudoDocumento,
          ),
      ],
      // Pouco usadas: ficam no "⋯" da barra.
      acoesMenu: [
        if (aoTelaCheia != null)
          OpcaoEstudio(
            chave: 'btn-tela-cheia',
            rotulo: 'Tela cheia',
            icone: FontAwesomeIcons.expand,
            aoTocar: () => aoTelaCheia!(documento),
          ),
        OpcaoEstudio(
          chave: 'btn-gerar-versao',
          rotulo: 'Gerar nova versão',
          descricao: 'A IA refaz o código do zero (5 a 15 min)',
          icone: FontAwesomeIcons.code,
          aoTocar: aoGerar,
        ),
        OpcaoEstudio(
          chave: 'btn-excluir-versao',
          rotulo: 'Excluir versão',
          icone: FontAwesomeIcons.trashCan,
          perigosa: true,
          aoTocar: () => aoExcluir(documento),
        ),
      ],
    );
  }
}

class _CodigoDoDocumento extends StatefulWidget {
  const _CodigoDoDocumento({
    super.key,
    required this.documento,
    required this.nomeProjeto,
    required this.carregarConteudo,
    required this.acoes,
    this.acoesMenu = const [],
    this.aoPublicar,
    this.aceitaPages = false,
    this.tipoProjeto,
    this.aoNovaVersao,
  });

  final Documento documento;
  final String nomeProjeto;
  final CarregarConteudoCodigo carregarConteudo;
  final List<Widget> acoes;
  final List<OpcaoEstudio> acoesMenu;
  final VoidCallback? aoPublicar;
  final bool aceitaPages;
  final String? tipoProjeto;
  final ValueChanged<int>? aoNovaVersao;

  @override
  State<_CodigoDoDocumento> createState() => _CodigoDoDocumentoState();
}

class _CodigoDoDocumentoState extends State<_CodigoDoDocumento> {
  CodigoFonte? _codigo;
  String? _erro;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final conteudo = await widget.carregarConteudo(widget.documento.id!);
      if (!mounted) return;
      setState(() {
        _carregando = false;
        if (conteudo != null && conteudo['formato'] == 'codigo') {
          _codigo = CodigoFonte.fromJson(conteudo);
        } else {
          _erro = 'Este documento não tem o código salvo.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = 'Não foi possível carregar o código.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator(color: CoresIdv.laranja));
    }
    final codigo = _codigo;
    if (codigo == null) {
      return _Aviso(
        icone: FontAwesomeIcons.circleExclamation,
        titulo: _erro ?? 'Não foi possível carregar o código.',
        acoes: [
          BotaoSecundarioIdv(
            rotulo: 'Tentar novamente',
            icone: FontAwesomeIcons.rotateRight,
            aoTocar: _carregar,
          ),
          ...widget.acoes,
          if (widget.acoesMenu.isNotEmpty) MenuMaisEstudio(opcoes: widget.acoesMenu),
        ],
      );
    }
    return CodigoFonteViewer(
      codigo: codigo,
      documentoId: widget.documento.id!,
      nomeArquivo: widget.documento.nomeDoArquivo,
      nomeProjeto: widget.nomeProjeto,
      embutido: true,
      acoesExtras: widget.acoes,
      acoesMenu: widget.acoesMenu,
      aoPublicar: widget.aoPublicar == null ? null : (_) => widget.aoPublicar!(),
      aceitaPages: widget.aceitaPages,
      tipoProjeto: widget.tipoProjeto,
      aoNovaVersao: widget.aoNovaVersao,
    );
  }
}

/// Versões que já foram ao GitHub (id do documento → publicada). Uma versão
/// publicada não deixa de ser; as outras são conferidas de novo.
final Map<int, bool> _versaoPublicada = {};

/// "Versão de dd/MM/yyyy às HH:mm": a versão atual (a mais recente), a que
/// está aberta e as que foram enviadas ao GitHub. As intermediárias (cada
/// "Salvar versão" cria uma) não aparecem.
class _SeletorVersao extends StatefulWidget {
  const _SeletorVersao({
    required this.versoes,
    required this.atual,
    required this.aoSelecionar,
    required this.carregarConteudo,
  });

  final List<Documento> versoes;
  final Documento atual;
  final ValueChanged<Documento> aoSelecionar;
  final CarregarConteudoCodigo carregarConteudo;

  static String rotulo(Documento d) =>
      d.dataCriacao == null ? d.nomeDoArquivo : 'Versão de ${_dataHora.format(d.dataCriacao!.toLocal())}';

  @override
  State<_SeletorVersao> createState() => _SeletorVersaoState();
}

class _SeletorVersaoState extends State<_SeletorVersao> {
  bool _conferindo = false;

  /// Lê o conteúdo das versões ainda não conferidas para saber se foram
  /// publicadas (o repositório fica no conteudo_json). Só ao abrir o menu.
  Future<void> _conferir() async {
    final pendentes = [
      for (final d in widget.versoes.skip(1))
        if (d.id != null && d.id != widget.atual.id && _versaoPublicada[d.id] != true) d.id!,
    ];
    await Future.wait(pendentes.map((id) async {
      try {
        final conteudo = await widget.carregarConteudo(id);
        _versaoPublicada[id] = conteudo != null && RepositorioGithub.tryParse(conteudo['repositorio']) != null;
      } catch (_) {
        // Sem conseguir conferir, a versão continua na lista.
      }
    }));
  }

  Future<void> _abrir(BuildContext botao) async {
    if (_conferindo) return;
    setState(() => _conferindo = true);
    await _conferir();
    if (!mounted || !botao.mounted) return;
    setState(() => _conferindo = false);

    final versoes = widget.versoes;
    final atual = widget.atual;
    final visiveis = <(int, Documento)>[
      for (var i = 0; i < versoes.length; i++)
        if (i == 0 || versoes[i].id == atual.id || _versaoPublicada[versoes[i].id] != false) (i, versoes[i]),
    ];
    final caixa = botao.findRenderObject()! as RenderBox;
    final tela = Overlay.of(botao).context.findRenderObject()! as RenderBox;
    final posicao = RelativeRect.fromRect(
      Rect.fromPoints(
        caixa.localToGlobal(Offset(0, caixa.size.height + 4), ancestor: tela),
        caixa.localToGlobal(caixa.size.bottomRight(Offset.zero), ancestor: tela),
      ),
      Offset.zero & tela.size,
    );
    final escolhida = await comMenuAberto(showMenu<Documento>(
      context: botao,
      position: posicao,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: StyleProjetos.tinta(0x1F)),
      ),
      items: [
        for (final (i, versao) in visiveis)
          PopupMenuItem<Documento>(
            value: versao,
            height: 38,
            child: Row(
              children: [
                Icon(
                  versao.id == atual.id ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  size: 14,
                  color: StyleProjetos.laranja,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _SeletorVersao.rotulo(versao) +
                        (i == 0 ? ' · atual' : (_versaoPublicada[versao.id] == true ? ' · no GitHub' : '')),
                    style: fonteIdv(tamanho: 12.5, peso: versao.id == atual.id ? FontWeight.w600 : FontWeight.w400),
                  ),
                ),
              ],
            ),
          ),
      ],
    ));
    if (escolhida != null && escolhida.id != atual.id) widget.aoSelecionar(escolhida);
  }

  @override
  Widget build(BuildContext context) {
    // Só o ícone, igual aos outros botões da barra; o menu abre ao tocar.
    return Builder(
      builder: (botao) => BotaoIconeIdv(
        key: const Key('seletor-versao-codigo'),
        dica: 'Versões · ${_SeletorVersao.rotulo(widget.atual)}',
        icone: _conferindo ? FontAwesomeIcons.hourglassHalf : FontAwesomeIcons.clockRotateLeft,
        aoTocar: () => _abrir(botao),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icone, required this.titulo, this.acoes = const []});

  final IconData icone;
  final String titulo;
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: StyleProjetos.painel(raio: 20),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: StyleProjetos.gradienteLaranja),
            child: FaIcon(icone, size: 22, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Text(titulo, textAlign: TextAlign.center, style: fonteIdv(tamanho: 18, peso: FontWeight.w700)),
          if (acoes.isNotEmpty) ...[
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: acoes,
            ),
          ],
        ],
      ),
    );
  }
}
