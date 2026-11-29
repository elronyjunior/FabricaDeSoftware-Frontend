import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

// =====================================================================
// Aurora de luz: manchas grandes e bem desfocadas de luz laranja e azul
// que passeiam pela tela, cada cor do seu lado, encontrando-se nas bordas.
// Ocupa a tela inteira; feita com gradientes radiais (sem blur, que é caro).
// =====================================================================

class AuroraDeLuz extends StatefulWidget {
  const AuroraDeLuz({
    super.key,
    this.fundo = const Color(0xFF07081C),
    this.velocidade = 1.0,
    this.intensidade = 1.0,
  });

  final Color fundo;

  /// 1 = ritmo padrão (um ciclo completo leva cerca de 10 segundos).
  final double velocidade;

  /// 0 a 1+: força das luzes.
  final double intensidade;

  @override
  State<AuroraDeLuz> createState() => _AuroraDeLuzState();
}

/// Uma mancha: cor, tamanho e o caminho (curva de Lissajous) que percorre.
class _Mancha {
  const _Mancha({
    required this.cor,
    required this.opacidade,
    required this.raio,
    required this.centro,
    required this.amplitude,
    required this.frequencia,
    required this.fase,
  });

  final Color cor;
  final double opacidade;

  /// Em fração do maior lado da tela.
  final double raio;

  /// Posição média (0..1 em x e y).
  final Offset centro;

  /// Quanto se afasta da posição média (fração da tela).
  final Offset amplitude;

  /// Voltas por ciclo em x e y (diferentes = caminho que não se repete fácil).
  final Offset frequencia;
  final double fase;
}

// Só as cores da marca: azul/índigo (desenhados primeiro, à direita e em
// cima) e laranja (por cima, à esquerda e embaixo). Cada cor fica no seu
// lado e elas só se encontram nas bordas; antes, âmbar e roxo somados ao
// laranja e ao azul viravam marrom ou rosa em alguns momentos.
const _manchas = [
  _Mancha(
      cor: Color(0xFF1E2280),
      opacidade: 0.75,
      raio: 0.75,
      centro: Offset(0.85, 0.15),
      amplitude: Offset(0.08, 0.10),
      frequencia: Offset(1, 2),
      fase: 0.6),
  _Mancha(
      cor: Color(0xFF3A3FD9),
      opacidade: 0.45,
      raio: 0.48,
      centro: Offset(0.78, 0.45),
      amplitude: Offset(0.12, 0.16),
      frequencia: Offset(2, 1),
      fase: 2.1),
  _Mancha(
      cor: Color(0xFF2B2FA8),
      opacidade: 0.35,
      raio: 0.40,
      centro: Offset(0.55, 0.10),
      amplitude: Offset(0.14, 0.06),
      frequencia: Offset(1, 1),
      fase: 4.0),
  _Mancha(
      cor: Color(0xFFFF5F00),
      opacidade: 0.55,
      raio: 0.50,
      centro: Offset(0.18, 0.78),
      amplitude: Offset(0.12, 0.12),
      frequencia: Offset(1, 2),
      fase: 0),
  _Mancha(
      cor: Color(0xFFFF8A1F),
      opacidade: 0.35,
      raio: 0.38,
      centro: Offset(0.38, 0.95),
      amplitude: Offset(0.16, 0.06),
      frequencia: Offset(2, 1),
      fase: 3.1),
  _Mancha(
      cor: Color(0xFFFF5F00),
      opacidade: 0.28,
      raio: 0.34,
      centro: Offset(0.08, 0.32),
      amplitude: Offset(0.06, 0.16),
      frequencia: Offset(1, 3),
      fase: 5.0),
];

class _AuroraDeLuzState extends State<AuroraDeLuz>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _tempo = ValueNotifier<double>(0);
  Duration _anterior = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((agora) {
      final dt = ((agora - _anterior).inMicroseconds / 1e6).clamp(0.0, 0.05);
      _anterior = agora;
      _tempo.value += dt * widget.velocidade;
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _tempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Movimento reduzido no sistema: fica parada.
    final parado = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (parado && _ticker.isActive) _ticker.stop();
    if (!parado && !_ticker.isActive) _ticker.start();
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _PintorAurora(
          tempo: _tempo,
          fundo: widget.fundo,
          intensidade: widget.intensidade,
        ),
      ),
    );
  }
}

class _PintorAurora extends CustomPainter {
  _PintorAurora({
    required this.tempo,
    required this.fundo,
    required this.intensidade,
  }) : super(repaint: tempo);

  final ValueNotifier<double> tempo;
  final Color fundo;
  final double intensidade;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final area = Offset.zero & size;
    canvas.drawRect(area, Paint()..color = fundo);

    final maior = math.max(size.width, size.height);
    // Um ciclo leva cerca de 10 s (antes 30 s, devagar demais).
    final t = tempo.value * 2 * math.pi / 10;

    // Mistura por sobreposição (sem somar luz), na ordem da lista.
    for (final m in _manchas) {
      final c = Offset(
        (m.centro.dx +
                m.amplitude.dx * math.sin(t * m.frequencia.dx + m.fase)) *
            size.width,
        (m.centro.dy +
                m.amplitude.dy * math.cos(t * m.frequencia.dy + m.fase)) *
            size.height,
      );
      // "Respira": o tamanho varia um pouco.
      final raio = maior * m.raio * (1 + 0.12 * math.sin(t * 2 + m.fase));
      final a = (m.opacidade * intensidade).clamp(0.0, 1.0);
      final paint = Paint()
        ..shader = ui.Gradient.radial(c, raio, [
          m.cor.withOpacity(a),
          m.cor.withOpacity(a * 0.45),
          m.cor.withOpacity(0),
        ], const [
          0,
          0.45,
          1
        ]);
      canvas.drawCircle(c, raio, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PintorAurora old) =>
      old.fundo != fundo || old.intensidade != intensidade;
}
