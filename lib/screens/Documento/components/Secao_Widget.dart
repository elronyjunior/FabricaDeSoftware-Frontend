import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fabrica_software_app/models/documento_conteudo.dart';
import 'package:fabrica_software_app/providers/documento_editor_provider.dart';
import 'package:fabrica_software_app/screens/Documento/components/texto_documento.dart';
import 'package:fabrica_software_app/screens/Documento/components/campo_leve.dart';

int nivelClampSecao(int nivel) => nivel < 1 ? 1 : (nivel > 3 ? 3 : nivel);

/// Texto da folha (Inter, como o resto do app).
TextStyle estiloTextoDocumento({double tamanho = 14.5, Color? cor}) =>
    GoogleFonts.inter(
        fontSize: tamanho, height: 1.6, color: cor ?? StyleProjetos.textoDocumento);

TextStyle estiloTituloSecao(int nivel) {
  switch (nivelClampSecao(nivel)) {
    case 1:
      return GoogleFonts.inter(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          height: 1.35,
          color: StyleProjetos.azulEscuro);
    case 2:
      return GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          height: 1.4,
          color: StyleProjetos.azulEscuro);
    default:
      return GoogleFonts.inter(
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          height: 1.45,
          color: StyleProjetos.tituloH3);
  }
}

/// Campo sem borda: na folha, editar é só clicar no texto (como no Docs).
InputDecoration decoracaoDocumento(String dica) => InputDecoration.collapsed(
      hintText: dica,
      hintStyle: GoogleFonts.inter(color: StyleProjetos.dica),
      // Sem o fade da dica: com a folha montando conforme rola, cada campo
      // vazio que entrava na tela aparecia "surgindo".
      hintFadeDuration: Duration.zero,
    );

// Uma seção e as subseções dela. Editando, título, texto e itens são
// campos sempre abertos: clicar põe o cursor ali, e a seção com o foco é a
// "selecionada" (a barra de ferramentas age nela). Visualizando, só texto.
class SecaoWidget extends StatefulWidget {
  final SecaoDocumento secao;

  SecaoWidget({required this.secao}) : super(key: ValueKey(secao.localId));

  @override
  State<SecaoWidget> createState() => _SecaoWidgetState();
}

class _SecaoWidgetState extends State<SecaoWidget> {
  late final DocumentoEditorProvider _p =
      context.read<DocumentoEditorProvider>();
  late final ControladorDoc _tituloCtrl;
  late final ControladorDoc _conteudoCtrl;
  final _focoTitulo = FocusNode();
  final _focoConteudo = FocusNode();
  List<ControladorDoc> _itemCtrls = [];
  List<FocusNode> _itemFocos = [];

  int get _id => widget.secao.localId;

  /// O modelo guarda {{tabela:ID}}; o campo mostra "[Tabela N]".
  String _exibir(String texto) => _p.documento?.paraExibicao(texto) ?? texto;
  String _modelo(String texto) => _p.documento?.paraModelo(texto) ?? texto;

  ControladorDoc _controlador(String texto, String Function() campo,
          ValueChanged<String> aoMudar) =>
      ControladorDoc(
        text: _exibir(texto),
        campo: campo,
        busca: _p.busca,
        aoMudar: aoMudar,
      );

  @override
  void initState() {
    super.initState();
    _tituloCtrl = _controlador(widget.secao.titulo, () => 's$_id-t',
        (t) => _p.atualizarTitulo(_id, _modelo(t)));
    _conteudoCtrl = _controlador(widget.secao.conteudo, () => 's$_id-c',
        (t) => _p.atualizarConteudo(_id, _modelo(t)));
    _recriarItens();
    _focoTitulo.addListener(() => _aoMudarFoco(_focoTitulo, _tituloCtrl));
    _focoConteudo.addListener(() => _aoMudarFoco(_focoConteudo, _conteudoCtrl));
  }

  void _aoMudarFoco(FocusNode foco, ControladorDoc ctrl) {
    if (!foco.hasFocus) return;
    _p.campoAtivo = ctrl;
    if (_p.editMode) _p.selecionar(_id);
  }

  // A key (localId) se mantém quando a IA retrabalha a seção ou uma tabela
  // muda de número: os campos são sincronizados com o texto novo, sem
  // atrapalhar quem está digitando (o onChanged já manda o mesmo texto).
  @override
  void didUpdateWidget(covariant SecaoWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sincronizarTexto(_tituloCtrl, _exibir(widget.secao.titulo));
    _sincronizarTexto(_conteudoCtrl, _exibir(widget.secao.conteudo));
  }

  void _sincronizarTexto(TextEditingController ctrl, String novo) {
    if (ctrl.text == novo) return;
    ctrl.value = TextEditingValue(
      text: novo,
      selection: TextSelection.collapsed(offset: novo.length),
    );
  }

  ControladorDoc _novoControladorItem(String texto) {
    late final ControladorDoc ctrl;
    ctrl = _controlador(texto, () => 's$_id-i${_itemCtrls.indexOf(ctrl)}', (t) {
      final i = _itemCtrls.indexOf(ctrl);
      if (i >= 0) _p.atualizarItem(_id, i, _modelo(t));
    });
    return ctrl;
  }

  FocusNode _novoFocoItem(ControladorDoc ctrl) {
    final foco = FocusNode();
    foco.addListener(() => _aoMudarFoco(foco, ctrl));
    return foco;
  }

  void _recriarItens() {
    for (final c in _itemCtrls) {
      c.dispose();
    }
    for (final f in _itemFocos) {
      f.dispose();
    }
    _itemCtrls = [for (final t in widget.secao.itens) _novoControladorItem(t)];
    _itemFocos = [for (final c in _itemCtrls) _novoFocoItem(c)];
  }

  // Itens mudados por fora (IA, botão da barra): recria os campos. Enter e
  // Backspace mexem nos campos aqui mesmo, então o tamanho já bate.
  void _sincronizarItens() {
    final itens = widget.secao.itens;
    if (_itemCtrls.length != itens.length) {
      _recriarItens();
      return;
    }
    for (var i = 0; i < itens.length; i++) {
      _sincronizarTexto(_itemCtrls[i], _exibir(itens[i]));
    }
  }

  @override
  void dispose() {
    if (_p.campoAtivo == _tituloCtrl ||
        _p.campoAtivo == _conteudoCtrl ||
        _itemCtrls.contains(_p.campoAtivo)) {
      _p.campoAtivo = null;
    }
    _tituloCtrl.dispose();
    _conteudoCtrl.dispose();
    _focoTitulo.dispose();
    _focoConteudo.dispose();
    for (final c in _itemCtrls) {
      c.dispose();
    }
    for (final f in _itemFocos) {
      f.dispose();
    }
    super.dispose();
  }

  /// Enter num item: cria outro logo abaixo, com o cursor nele.
  void _novoItemDepois(int i) {
    final ctrl = _novoControladorItem('');
    final foco = _novoFocoItem(ctrl);
    setState(() {
      _itemCtrls.insert(i + 1, ctrl);
      _itemFocos.insert(i + 1, foco);
    });
    _p.inserirItem(_id, i + 1);
    WidgetsBinding.instance.addPostFrameCallback((_) => CampoLeve.focar(foco));
  }

  /// Backspace num item vazio: apaga e volta para o anterior.
  void _apagarItem(int i) {
    final ctrl = _itemCtrls.removeAt(i);
    final foco = _itemFocos.removeAt(i);
    setState(() {});
    _p.removerItem(_id, i);
    final anterior = i > 0 ? _itemFocos[i - 1] : _focoConteudo;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      CampoLeve.focar(anterior);
      if (_p.campoAtivo == ctrl) _p.campoAtivo = null;
      ctrl.dispose();
      foco.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    _sincronizarItens();
    // select (e não watch): digitar ou focar outra seção não redesenha
    // todas as seções, só a que mudou de "selecionada".
    final editando =
        context.select<DocumentoEditorProvider, bool>((p) => p.editMode);
    final id = _id;
    final selecionada = context.select<DocumentoEditorProvider, bool>(
        (p) => p.editMode && p.selectedSecaoId == id);
    final secao = widget.secao;

    return Padding(
      padding: EdgeInsets.only(
          left: secao.depth *
              (MediaQuery.sizeOf(context).width < 700 ? 10.0 : 18.0)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Faixa laranja na margem marca a seção com o cursor.
          Container(
            key: _p.ancoraDe(secao.localId),
            padding: const EdgeInsets.only(left: 12, top: 6, bottom: 4),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color:
                      selecionada ? StyleProjetos.laranja : Colors.transparent,
                  width: 2.5,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _titulo(editando),
                if (secao.conteudo.isNotEmpty || editando) ...[
                  const SizedBox(height: 6),
                  _conteudo(editando),
                ],
                if (secao.itens.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  for (var i = 0; i < secao.itens.length; i++)
                    _item(i, editando),
                ],
              ],
            ),
          ),
          for (final sub in secao.subsecoes) SecaoWidget(secao: sub),
        ],
      ),
    );
  }

  // Os campos são os mesmos editando ou não (só ficam somente leitura):
  // trocar de modo não remonta a folha, e o texto continua selecionável.

  Widget _titulo(bool editando) {
    final estilo = estiloTituloSecao(widget.secao.nivel);
    // Enter no título vai para o texto da seção (o título quebra linha
    // sozinho, mas não aceita quebra manual).
    return CampoLeve(
      controle: _tituloCtrl,
      foco: _focoTitulo,
      editando: editando,
      estilo: estilo,
      dica: editando ? 'Título da seção' : 'Sem título',
      formatadores: [
        SemQuebraDeLinha(() => CampoLeve.focar(_focoConteudo, noFim: false)),
      ],
      decoracao:
          decoracaoDocumento(editando ? 'Título da seção' : 'Sem título'),
    );
  }

  Widget _conteudo(bool editando) {
    return CampoLeve(
      controle: _conteudoCtrl,
      foco: _focoConteudo,
      editando: editando,
      estilo: estiloTextoDocumento(),
      dica: editando ? 'Escreva o texto desta seção…' : '',
      decoracao:
          decoracaoDocumento(editando ? 'Escreva o texto desta seção…' : ''),
    );
  }

  Widget _item(int i, bool editando) {
    final marcador = Padding(
      padding: const EdgeInsets.only(top: 9, right: 10),
      child: Container(
        width: 5,
        height: 5,
        decoration: const BoxDecoration(
            color: StyleProjetos.laranja, shape: BoxShape.circle),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          marcador,
          Expanded(
            child: Focus(
              // Backspace com o item vazio apaga o item.
              onKeyEvent: (_, evento) {
                if (editando &&
                    evento is KeyDownEvent &&
                    evento.logicalKey == LogicalKeyboardKey.backspace &&
                    _itemCtrls[i].text.isEmpty) {
                  _apagarItem(i);
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              // Várias linhas (antes era uma linha só e o texto longo
              // ficava cortado no começo); Enter cria o próximo tópico.
              child: CampoLeve(
                controle: _itemCtrls[i],
                foco: _itemFocos[i],
                editando: editando,
                estilo: estiloTextoDocumento(),
                dica: editando ? 'Item da lista' : '',
                formatadores: [SemQuebraDeLinha(() => _novoItemDepois(i))],
                decoracao: decoracaoDocumento(editando ? 'Item da lista' : ''),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tira a quebra de linha digitada (Enter) e avisa [aoEnter]: o campo
/// quebra linha sozinho pelo tamanho, mas Enter vai para o próximo campo.
class SemQuebraDeLinha extends TextInputFormatter {
  SemQuebraDeLinha(this.aoEnter);
  final VoidCallback aoEnter;

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (!newValue.text.contains('\n')) return newValue;
    WidgetsBinding.instance.addPostFrameCallback((_) => aoEnter());
    return oldValue;
  }
}
