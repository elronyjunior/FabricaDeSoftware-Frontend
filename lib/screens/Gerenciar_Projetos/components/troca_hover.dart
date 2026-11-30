import 'package:flutter/material.dart';

/// Rodapé dos cards: mostra [normal] e, no hover, troca por [acoes] com um
/// fade. Os dois ficam sempre montados e encostados à direita:
/// - com AnimatedSwitcher as ações eram desmontadas no meio do fade (com a
///   dica aberta), o que quebrava ao trocar de tela (`_dependents.isEmpty`);
/// - o tamanho do rodapé não muda, então as ações não "pulam" para o meio.
///
/// Em tela de toque (celular/tablet) não existe hover: as ações ficam
/// sempre à vista.
class TrocaHover extends StatelessWidget {
  const TrocaHover({
    super.key,
    required this.hover,
    required this.normal,
    required this.acoes,
  });

  final bool hover;
  final Widget normal;
  final Widget acoes;

  static const _duracao = Duration(milliseconds: 160);

  /// Sem mouse (largura de celular/tablet): ações sempre visíveis.
  static bool semHover(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 900;

  @override
  Widget build(BuildContext context) {
    final mostrarAcoes = hover || semHover(context);
    return Stack(
      alignment: Alignment.centerRight,
      children: [
        IgnorePointer(
          ignoring: mostrarAcoes,
          child: AnimatedOpacity(
            opacity: mostrarAcoes ? 0 : 1,
            duration: _duracao,
            child: normal,
          ),
        ),
        IgnorePointer(
          ignoring: !mostrarAcoes,
          child: AnimatedOpacity(
            opacity: mostrarAcoes ? 1 : 0,
            duration: _duracao,
            child: ExcludeSemantics(excluding: !mostrarAcoes, child: acoes),
          ),
        ),
      ],
    );
  }
}
