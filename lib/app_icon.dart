import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Renderiza ícones Material e Font Awesome sem misturar seus tipos.
Widget appIcon(
  Object? data, {
  double? size,
  Color? color,
}) {
  if (data is FaIconData) {
    return FaIcon(data, size: size, color: color);
  }
  if (data is IconData) {
    return Icon(data, size: size, color: color);
  }
  return const SizedBox.shrink();
}
