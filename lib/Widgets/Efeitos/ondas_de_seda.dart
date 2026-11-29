import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

// =====================================================================
// Ondas de seda: fitas de luz desfocadas que ondulam devagar, no estilo do
// "Silk Waves" do React Bits, feitas do zero com um shader próprio
// (shaders/ondas_de_seda.frag) e as cores da IDV: fitas laranja com brilho
// claro sobre o azul-escuro, com azul nos vãos entre elas.
// Sem suporte a shader, fica um degradê parado nas mesmas cores.
// =====================================================================

class OndasDeSeda extends StatefulWidget {
  const OndasDeSeda({
    super.key,
    this.fundo = const Color(0xFF07081C),
    this.borda = const Color(0xFF2A2C9C),
    this.corpo = const Color(0xFFFF5F00),
    this.brilho = const Color(0xFFFFB27A),
    this.velocidade = 1.0,
  });

  final Color fundo;
  final Color borda;
  final Color corpo;
  final Color brilho;
  final double velocidade;

  @override
  State<OndasDeSeda> createState() => _OndasDeSedaState();
}

class _OndasDeSedaState extends State<OndasDeSeda>
    with SingleTickerProviderStateMixin {
  // Carregado uma vez para o app inteiro.
  static Future<ui.FragmentProgram>? _programa;

  // Relógio único do app: trocar de tela (login → cadastro → recuperar
  // senha) recria o widget, mas a animação continua de onde estava.
  static final _relogio = Stopwatch()..start();

  ui.FragmentShader? _shader;
  late final Ticker _ticker;
  final _tempo = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _programa ??= ui.FragmentProgram.fromAsset('shaders/ondas_de_seda.frag');
    _programa!.then((p) {
      if (mounted) setState(() => _shader = p.fragmentShader());
    }).catchError((_) {});
    _tempo.value = _segundos;
    _ticker = createTicker((_) => _tempo.value = _segundos)..start();
  }

  double get _segundos =>
      _relogio.elapsedMicroseconds / 1e6 * widget.velocidade;

  @override
  void dispose() {
    _ticker.dispose();
    _tempo.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parado = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (parado && _ticker.isActive) _ticker.stop();
    if (!parado && !_ticker.isActive) _ticker.start();

    final shader = _shader;
    if (shader == null) {
      // Enquanto carrega (ou se o navegador não suportar): degradê parado.
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.6, 0),
            radius: 1.2,
            colors: [
              widget.corpo.withOpacity(0.35),
              widget.borda.withOpacity(0.35),
              widget.fundo,
            ],
            stops: const [0, 0.45, 1],
          ),
          color: widget.fundo,
        ),
      );
    }
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _PintorSeda(
          shader: shader,
          tempo: _tempo,
          cores: [widget.fundo, widget.borda, widget.corpo, widget.brilho],
        ),
      ),
    );
  }
}

class _PintorSeda extends CustomPainter {
  _PintorSeda({required this.shader, required this.tempo, required this.cores})
      : super(repaint: tempo);

  final ui.FragmentShader shader;
  final ValueNotifier<double> tempo;
  final List<Color> cores;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    var i = 0;
    shader
      ..setFloat(i++, size.width)
      ..setFloat(i++, size.height)
      ..setFloat(i++, tempo.value);
    for (final c in cores) {
      shader
        ..setFloat(i++, c.red / 255)
        ..setFloat(i++, c.green / 255)
        ..setFloat(i++, c.blue / 255);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _PintorSeda old) =>
      old.shader != shader || old.cores != cores;
}
