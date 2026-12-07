import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/api_config.dart';
import 'assistente.dart';
import 'desinstalador.dart';
import 'estado.dart';
import 'telas_comuns.dart';

/// Decide se o app de desktop abre o assistente de instalação, o
/// desinstalador ou direto o sistema. Devolve true quando assumiu a tela
/// (o [abrirApp] é chamado depois, ao concluir o assistente).
///
/// - `--desinstalar` ou `FABRICA_MODO=desinstalar`: desinstalador.
/// - `--configurar` ou `FABRICA_MODO=configurar`: assistente de novo.
/// - Primeira vez (sem instalação concluída): assistente.
/// - Em `flutter run` (debug) o assistente só abre se pedido, para não
///   atrapalhar quem desenvolve contra o back local.
Future<bool> iniciarInstalador(
    List<String> args, void Function() abrirApp) async {
  if (!(Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
    return false;
  }
  final pedido = Platform.environment['FABRICA_MODO'] ?? '';
  final desinstalar = args.contains('--desinstalar') || pedido == 'desinstalar';
  final configurar = args.contains('--configurar') || pedido == 'configurar';
  final estado = EstadoInstalacao.carregar();

  if (desinstalar) {
    runApp(MaterialApp(
      title: 'Desinstalar Fábrica de Software',
      debugShowCheckedModeBanner: false,
      theme: temaInstalador(),
      home: const Desinstalador(),
    ));
    return true;
  }

  if (estado.concluida && estado.apiUrl != null && !configurar) {
    ApiConfig.definir(estado.apiUrl!);
    return false;
  }
  if (kDebugMode && !configurar) return false;

  runApp(MaterialApp(
    title: 'Instalar Fábrica de Software',
    debugShowCheckedModeBanner: false,
    theme: temaInstalador(),
    home: AssistenteInstalacao(aoConcluir: (url) {
      ApiConfig.definir(url);
      abrirApp();
    }),
  ));
  return true;
}
