import 'package:fabrica_software_app/screens/Documento/components/texto_documento.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Campo da folha que é só texto até ser clicado, quando vira um campo de
/// edição com o cursor no ponto do clique (como as células das tabelas).
///
/// Um campo de texto é caro de montar: com a folha montando as partes
/// conforme rola, cada título, texto e tópico que entrava na tela aparecia
/// um instante depois ("efeito de entrada"). Texto simples aparece na hora.
/// Visualizando, o clique também abre o campo (só leitura) para selecionar
/// e copiar.
class CampoLeve extends StatefulWidget {
  const CampoLeve({
    super.key,
    required this.controle,
    required this.foco,
    required this.estilo,
    required this.decoracao,
    required this.editando,
    this.dica = '',
    this.formatadores,
  });

  final ControladorDoc controle;
  final FocusNode foco;
  final TextStyle estilo;
  final InputDecoration decoracao;
  final bool editando;

  /// Mostrada no lugar do texto vazio.
  final String dica;
  final List<TextInputFormatter>? formatadores;

  static final Map<FocusNode, _CampoLeveState> _abertos = {};

  /// Põe o cursor no campo do [foco] (abre o campo se ainda for texto). Usado
  /// pelo Enter (próximo campo) e pelo Backspace (campo anterior).
  static void focar(FocusNode foco, {bool noFim = true}) {
    final campo = _abertos[foco];
    if (campo == null) {
      foco.requestFocus();
    } else {
      campo._abrir(cursor: noFim ? -1 : 0);
    }
  }

  @override
  State<CampoLeve> createState() => _CampoLeveState();
}

class _CampoLeveState extends State<CampoLeve> {
  bool _aberto = false;

  @override
  void initState() {
    super.initState();
    CampoLeve._abertos[widget.foco] = this;
    widget.foco.addListener(_aoMudarFoco);
  }

  @override
  void didUpdateWidget(covariant CampoLeve antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.foco != widget.foco) {
      antigo.foco.removeListener(_aoMudarFoco);
      if (CampoLeve._abertos[antigo.foco] == this) CampoLeve._abertos.remove(antigo.foco);
      CampoLeve._abertos[widget.foco] = this;
      widget.foco.addListener(_aoMudarFoco);
    }
  }

  @override
  void dispose() {
    widget.foco.removeListener(_aoMudarFoco);
    if (CampoLeve._abertos[widget.foco] == this) CampoLeve._abertos.remove(widget.foco);
    super.dispose();
  }

  /// Saiu do campo: volta a ser texto.
  void _aoMudarFoco() {
    if (!widget.foco.hasFocus && _aberto && mounted) {
      setState(() => _aberto = false);
    }
  }

  /// Abre o campo com o cursor em [cursor] (-1 = no fim).
  void _abrir({required int cursor}) {
    if (!mounted) return;
    final texto = widget.controle.text;
    final pos = cursor < 0 || cursor > texto.length ? texto.length : cursor;
    if (!_aberto) setState(() => _aberto = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controle.selection = TextSelection.collapsed(offset: pos);
      widget.foco.requestFocus();
    });
  }

  /// Posição do texto no ponto clicado (mesma quebra de linha do texto).
  int _posicaoNoClique(Offset local) {
    final caixa = context.findRenderObject() as RenderBox?;
    if (caixa == null || widget.controle.text.isEmpty) return 0;
    final pintor = TextPainter(
      text: widget.controle.buildTextSpan(
          context: context, style: widget.estilo, withComposing: false),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: caixa.size.width);
    final pos = pintor.getPositionForOffset(local).offset;
    pintor.dispose();
    return pos;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controle;
    if (_aberto) {
      return TextField(
        controller: c,
        focusNode: widget.foco,
        readOnly: !widget.editando,
        maxLines: null,
        style: widget.estilo,
        inputFormatters: widget.editando ? widget.formatadores : null,
        decoration: widget.decoracao,
        onChanged: c.aoMudar,
      );
    }
    return MouseRegion(
      cursor: SystemMouseCursors.text,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => _abrir(cursor: _posicaoNoClique(d.localPosition)),
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) {
            if (c.text.isEmpty) {
              return Text(widget.dica,
                  style: widget.estilo.merge(widget.decoracao.hintStyle));
            }
            return Text.rich(
              c.buildTextSpan(context: context, style: widget.estilo, withComposing: false),
              style: widget.estilo,
            );
          },
        ),
      ),
    );
  }
}
