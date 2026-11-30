import 'dart:async';

/// Token de cancelamento para loops de polling (geração de código, conexão
/// com o GitHub...).
///
/// A UI chama [cancelar] no dispose: o timer pendente é descartado na hora
/// (nada fica agendado depois que a tela fecha) e quem estiver esperando em
/// [esperar] é liberado para perceber o cancelamento e encerrar o loop.
class CancelamentoPolling {
  bool _cancelado = false;
  Timer? _timer;
  Completer<void>? _espera;

  bool get cancelado => _cancelado;

  /// Espera [duracao] ou até [cancelar] ser chamado, o que vier primeiro.
  Future<void> esperar(Duration duracao) {
    if (_cancelado) return Future<void>.value();
    _timer?.cancel();
    final espera = Completer<void>();
    _espera = espera;
    _timer = Timer(duracao, () {
      if (!espera.isCompleted) espera.complete();
    });
    return espera.future;
  }

  void cancelar() {
    _cancelado = true;
    _timer?.cancel();
    final espera = _espera;
    if (espera != null && !espera.isCompleted) espera.complete();
  }
}
