import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/models/documento_conteudo.dart';
import 'package:fabrica_software_app/providers/documento_editor_provider.dart';
import 'package:fabrica_software_app/screens/Documento/components/Secao_Widget.dart';
import 'package:fabrica_software_app/screens/Documento/components/texto_documento.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

const _vermelho = Color(0xFFD62A1E);

/// Tabela do documento, numerada ("Tabela 1") para poder ser referenciada
/// no texto. Editando: título, cabeçalhos e células editáveis direto (como
/// no Docs), mais linha, coluna e excluir. Visualizando: os mesmos campos,
/// só leitura (trocar de modo não remonta a tabela).
class TabelaEditavel extends StatefulWidget {
  const TabelaEditavel({
    super.key,
    required this.tabela,
    required this.indice,
    required this.editando,
  });

  final TabelaDocumento tabela;
  final int indice;
  final bool editando;

  @override
  State<TabelaEditavel> createState() => _TabelaEditavelState();
}

class _TabelaEditavelState extends State<TabelaEditavel> {
  late final DocumentoEditorProvider _p =
      context.read<DocumentoEditorProvider>();
  late final ControladorDoc _titulo;
  List<ControladorDoc> _cabecalhos = [];
  List<List<ControladorDoc>> _celulas = [];

  String get _id => widget.tabela.id;

  ControladorDoc _ctrl(
          String texto, String campo, ValueChanged<String> aoMudar) =>
      ControladorDoc(
          text: texto, campo: () => campo, busca: _p.busca, aoMudar: aoMudar);

  @override
  void initState() {
    super.initState();
    _titulo = _ctrl(widget.tabela.titulo ?? '', 't$_id-titulo',
        (v) => _p.atualizarTituloTabela(widget.indice, v));
    _recriar();
  }

  // Linha ou coluna entrou/saiu (o provider avisa a folha, que redesenha):
  // recria os campos com o texto atual.
  void _recriar() {
    for (final c in _cabecalhos) {
      c.dispose();
    }
    for (final l in _celulas) {
      for (final c in l) {
        c.dispose();
      }
    }
    final t = widget.tabela;
    _cabecalhos = [
      for (var c = 0; c < t.cabecalhos.length; c++)
        _ctrl(t.cabecalhos[c], 't$_id-h$c',
            (v) => _p.atualizarCelula(widget.indice, -1, c, v)),
    ];
    _celulas = [
      for (var l = 0; l < t.linhas.length; l++)
        [
          for (var c = 0; c < t.cabecalhos.length; c++)
            _ctrl(c < t.linhas[l].length ? t.linhas[l][c] : '', 't$_id-$l-$c',
                (v) => _p.atualizarCelula(widget.indice, l, c, v)),
        ],
    ];
  }

  bool get _mudouTamanho {
    final t = widget.tabela;
    return _cabecalhos.length != t.cabecalhos.length ||
        _celulas.length != t.linhas.length;
  }

  @override
  void dispose() {
    _titulo.dispose();
    for (final c in _cabecalhos) {
      c.dispose();
    }
    for (final l in _celulas) {
      for (final c in l) {
        c.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _excluir() async {
    final ok = await mostrarDialogo<bool>(
      context: context,
      builder: (ctx) => ConfirmacaoIdv(
        titulo: 'Excluir tabela',
        mensagem: 'A tabela e todo o conteúdo dela serão removidos. '
            'As referências a ela no texto passam a mostrar "[Tabela removida]".',
        rotuloAcao: 'Excluir tabela',
        aoConfirmar: () => Navigator.pop(ctx, true),
      ),
    );
    if (ok == true) _p.removerTabela(widget.indice);
  }

  Widget _campo(ControladorDoc c, String dica, {bool cabecalho = false}) =>
      _CelulaLeve(
        controle: c,
        editando: widget.editando,
        dica: dica,
        estilo: cabecalho
            ? fonteIdv(tamanho: 12.5, peso: FontWeight.w600)
            : estiloTextoDocumento(tamanho: 12.5),
      );

  Widget _icone(IconData icone, String dica, VoidCallback? aoTocar,
          {Color? cor}) =>
      Tooltip(
        message: dica,
        child: InkResponse(
          onTap: aoTocar,
          radius: 14,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: FaIcon(icone,
                size: 11,
                color: aoTocar == null
                    ? StyleProjetos.tinta(0x40)
                    : (cor ?? StyleProjetos.textoSecundario)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_mudouTamanho) _recriar();
    final t = widget.indice;
    final editando = widget.editando;
    final colunas = _cabecalhos.length;
    final borda = BorderSide(color: StyleProjetos.azulEscuro.withOpacity(0.12));

    return Padding(
      key: _p.ancora('tab:$_id'),
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Número fixo da legenda: é o que as referências "[Tabela N]" usam.
            Padding(
              padding: const EdgeInsets.only(top: 1, right: 8),
              child: Text('Tabela ${t + 1} —',
                  style: fonteIdv(
                      tamanho: 14,
                      peso: FontWeight.w700,
                      cor: StyleProjetos.laranja)),
            ),
            Expanded(
              child: TextField(
                controller: _titulo,
                readOnly: !editando,
                maxLines: null,
                style: fonteIdv(tamanho: 14, peso: FontWeight.w600),
                decoration:
                    decoracaoDocumento(editando ? 'Título da tabela' : ''),
                onChanged: _titulo.aoMudar,
              ),
            ),
            if (editando)
              _icone(FontAwesomeIcons.trashCan, 'Excluir tabela', _excluir,
                  cor: _vermelho),
          ]),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (context, c) {
            // Celular: cada coluna com largura mínima e a tabela rola para
            // o lado (espremida, o texto quebrava letra a letra).
            final minima = colunas * 130.0 + (editando ? 34 : 0);
            final tabela = Table(
            border: TableBorder(
              horizontalInside: borda,
              verticalInside: borda,
              top: borda,
              bottom: borda,
              left: borda,
              right: borda,
              borderRadius: BorderRadius.circular(10),
            ),
            columnWidths:
                editando ? {colunas: const FixedColumnWidth(34)} : null,
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: StyleProjetos.cabecalhoTabela,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                ),
                children: [
                  for (var c = 0; c < colunas; c++)
                    Padding(
                      padding: EdgeInsets.fromLTRB(10, 8, editando ? 4 : 10, 8),
                      child: Row(children: [
                        Expanded(
                            child: _campo(_cabecalhos[c], 'Coluna',
                                cabecalho: true)),
                        if (editando)
                          _icone(
                              FontAwesomeIcons.xmark,
                              'Remover coluna',
                              colunas > 1
                                  ? () => _p.removerColuna(t, c)
                                  : null),
                      ]),
                    ),
                  if (editando)
                    Center(
                      child: _icone(FontAwesomeIcons.plus, 'Adicionar coluna',
                          () => _p.adicionarColuna(t),
                          cor: StyleProjetos.laranja),
                    ),
                ],
              ),
              for (var l = 0; l < _celulas.length; l++)
                TableRow(children: [
                  for (var c = 0; c < colunas; c++)
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: _campo(_celulas[l][c], ''),
                    ),
                  if (editando)
                    Center(
                      child: _icone(FontAwesomeIcons.xmark, 'Remover linha',
                          () => _p.removerLinha(t, l)),
                    ),
                ]),
            ],
          );
            if (c.maxWidth >= minima) return tabela;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: minima, child: tabela),
            );
          }),
          if (editando) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => _p.adicionarLinha(t),
              style: TextButton.styleFrom(
                foregroundColor: StyleProjetos.laranja,
                visualDensity: VisualDensity.compact,
                textStyle: fonteIdv(tamanho: 12.5, peso: FontWeight.w600),
              ),
              icon: const FaIcon(FontAwesomeIcons.plus, size: 11),
              label: const Text('Adicionar linha'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Célula da tabela: texto simples até ser clicada (editando), quando vira
/// um campo com o cursor. Uma tabela tem dezenas de células e um campo de
/// texto é caro de montar: com todas abertas, trocar de modo ou rolar até as
/// tabelas travava. Os destaques da busca e das referências continuam.
class _CelulaLeve extends StatefulWidget {
  const _CelulaLeve({
    required this.controle,
    required this.editando,
    required this.dica,
    required this.estilo,
  });

  final ControladorDoc controle;
  final bool editando;
  final String dica;
  final TextStyle estilo;

  @override
  State<_CelulaLeve> createState() => _CelulaLeveState();
}

class _CelulaLeveState extends State<_CelulaLeve> {
  bool _ativa = false;
  FocusNode? _foco;

  void _ativar() {
    if (!widget.editando || _ativa) return;
    _foco = FocusNode()..addListener(_aoMudarFoco);
    setState(() => _ativa = true);
  }

  void _aoMudarFoco() {
    if (_foco != null && !_foco!.hasFocus && mounted) {
      _foco!.removeListener(_aoMudarFoco);
      final f = _foco;
      WidgetsBinding.instance.addPostFrameCallback((_) => f?.dispose());
      _foco = null;
      setState(() => _ativa = false);
    }
  }

  @override
  void didUpdateWidget(covariant _CelulaLeve antigo) {
    super.didUpdateWidget(antigo);
    if (!widget.editando && _ativa) {
      _foco?.removeListener(_aoMudarFoco);
      _foco?.dispose();
      _foco = null;
      _ativa = false;
    }
  }

  @override
  void dispose() {
    _foco?.removeListener(_aoMudarFoco);
    _foco?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controle;
    if (_ativa) {
      return TextField(
        controller: c,
        focusNode: _foco,
        autofocus: true,
        maxLines: null,
        style: widget.estilo,
        decoration: decoracaoDocumento(widget.dica),
        onChanged: c.aoMudar,
      );
    }
    return MouseRegion(
      cursor: widget.editando ? SystemMouseCursors.text : MouseCursor.defer,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _ativar,
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) => c.text.isEmpty
              ? Text(widget.editando ? widget.dica : '',
                  style: widget.estilo.copyWith(color: StyleProjetos.dica))
              : Text.rich(
                  c.buildTextSpan(context: context, style: widget.estilo, withComposing: false),
                  style: widget.estilo,
                ),
        ),
      ),
    );
  }
}
