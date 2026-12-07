import 'dart:io';

import 'estado.dart';

/// Acha as pastas que vêm no pacote completo da release, ao lado do
/// executável: `servidor/` (código do back-end + modelos da AWS) e `site/`
/// (versão web do app, publicada no bucket na AWS).
class Pacote {
  static List<Directory> _bases() {
    final exe = File(Platform.resolvedExecutable).parent;
    return [
      exe, // Windows e Linux: ao lado do executável
      Directory('${exe.parent.path}/Resources'), // macOS: dentro do .app
      Directory('${exe.path}/data'),
    ];
  }

  static Directory? _achar(String nome, bool Function(Directory) valida) {
    for (final b in _bases()) {
      final d = Directory('${b.path}${Platform.pathSeparator}$nome');
      if (d.existsSync() && valida(d)) return d;
    }
    return null;
  }

  static bool servidorValido(Directory d) =>
      File('${d.path}/Dockerfile').existsSync() &&
      File('${d.path}/package.json').existsSync();

  /// Pasta do servidor: a do pacote ou a escolhida à mão no assistente.
  static Directory? servidor(EstadoInstalacao estado) {
    final escolhida = estado.pastaServidor;
    if (escolhida != null) {
      final d = Directory(escolhida);
      if (d.existsSync() && servidorValido(d)) return d;
    }
    return _achar('servidor', servidorValido);
  }

  /// Versão web do app (opcional).
  static Directory? site() =>
      _achar('site', (d) => File('${d.path}/index.html').existsSync());

  /// Modelos do CloudFormation dentro da pasta do servidor.
  static String modelo(Directory servidor, String arquivo) =>
      '${servidor.path}${Platform.pathSeparator}infra'
      '${Platform.pathSeparator}cloudformation${Platform.pathSeparator}$arquivo';
}
