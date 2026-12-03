import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/documento.dart';
import 'package:fabrica_software_app/screens/Documento/components/Codigo_Fonte_Viewer.dart';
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
        if (versoes.length > 1) _SeletorVersao(versoes: versoes, atual: documento, aoSelecionar: aoSelecionar),
        BotaoIconeIdv(
          key: const Key('btn-gerar-versao'),
          dica: 'Gerar nova versão',
          icone: FontAwesomeIcons.code,
          aoTocar: aoGerar,
        ),
        if (aoTelaCheia != null)
          BotaoIconeIdv(
            dica: 'Tela cheia',
            icone: FontAwesomeIcons.expand,
            aoTocar: () => aoTelaCheia!(documento),
          ),
      ],
      acaoExcluir: BotaoIconeIdv(
        dica: 'Excluir versão',
        icone: FontAwesomeIcons.trashCan,
        cor: const Color(0xFFD62A1E),
        aoTocar: () => aoExcluir(documento),
      ),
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
    this.acaoExcluir,
    this.aoPublicar,
    this.aceitaPages = false,
    this.tipoProjeto,
    this.aoNovaVersao,
  });

  final Documento documento;
  final String nomeProjeto;
  final CarregarConteudoCodigo carregarConteudo;
  final List<Widget> acoes;
  final Widget? acaoExcluir;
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
      acaoExcluir: widget.acaoExcluir,
      aoPublicar: widget.aoPublicar == null ? null : (_) => widget.aoPublicar!(),
      aceitaPages: widget.aceitaPages,
      tipoProjeto: widget.tipoProjeto,
      aoNovaVersao: widget.aoNovaVersao,
    );
  }
}

/// "Versão de dd/MM/yyyy às HH:mm" com a lista das gerações do projeto.
class _SeletorVersao extends StatelessWidget {
  const _SeletorVersao({required this.versoes, required this.atual, required this.aoSelecionar});

  final List<Documento> versoes;
  final Documento atual;
  final ValueChanged<Documento> aoSelecionar;

  /// No botão: só a data e a hora ("03/12 18:28").
  static String _curto(Documento d) => d.dataCriacao == null
      ? d.nomeDoArquivo
      : 'v. ${_dataHora.format(d.dataCriacao!.toLocal()).replaceAll(RegExp(r'/\d{4}'), '').replaceAll(' às', '')}';

  static String rotulo(Documento d) =>
      d.dataCriacao == null ? d.nomeDoArquivo : 'Versão de ${_dataHora.format(d.dataCriacao!.toLocal())}';

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<Documento>(
      key: const Key('seletor-versao-codigo'),
      tooltip: 'Trocar de versão',
      onSelected: aoSelecionar,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 6,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: StyleProjetos.tinta(0x1F)),
      ),
      itemBuilder: (_) => [
        for (var i = 0; i < versoes.length; i++)
          PopupMenuItem<Documento>(
            value: versoes[i],
            height: 38,
            child: Row(
              children: [
                Icon(
                  versoes[i].id == atual.id ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  size: 14,
                  color: StyleProjetos.laranja,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    rotulo(versoes[i]) + (i == 0 ? ' · atual' : ''),
                    style: fonteIdv(tamanho: 12.5, peso: versoes[i].id == atual.id ? FontWeight.w600 : FontWeight.w400),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: StyleProjetos.tinta(0x1F)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(FontAwesomeIcons.clockRotateLeft, size: 11, color: StyleProjetos.azulEscuro),
            const SizedBox(width: 6),
            Text(
              '${_curto(atual)} · ${versoes.length}',
              style: fonteIdv(tamanho: 12, peso: FontWeight.w500),
            ),
            const SizedBox(width: 2),
            Icon(Icons.expand_more, size: 16, color: StyleProjetos.azulEscuro),
          ],
        ),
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
