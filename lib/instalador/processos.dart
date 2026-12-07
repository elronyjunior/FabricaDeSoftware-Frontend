import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Recebe cada linha de saída dos comandos (vai para o console do assistente).
typedef Registro = void Function(String linha);

/// Resultado de um comando externo (docker, aws...).
class Resultado {
  Resultado(this.codigo, this.saida, this.erro);

  final int codigo;
  final String saida;
  final String erro;

  bool get ok => codigo == 0;

  /// Saída sem espaços nas pontas (bom para `--output text`).
  String get texto => saida.trim();
}

/// Erro de uma etapa, com uma mensagem para a pessoa ler.
class FalhaInstalacao implements Exception {
  FalhaInstalacao(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

/// Acha e executa os programas de linha de comando que o assistente usa.
///
/// Apps de desktop abertos pelo Finder/menu não herdam o PATH do terminal, e
/// quem instala o Docker com o app aberto não teria o PATH novo. Por isso as
/// pastas padrão de instalação entram na busca.
class Programas {
  static List<String> _pastasExtras() {
    final env = Platform.environment;
    if (Platform.isWindows) {
      final pf = env['ProgramFiles'] ?? r'C:\Program Files';
      final local = env['LOCALAPPDATA'] ?? '';
      return [
        '$pf\\Docker\\Docker\\resources\\bin',
        // Docker Desktop instalado só para o usuário.
        '$local\\Programs\\DockerDesktop\\resources\\bin',
        '$pf\\Amazon\\AWSCLIV2',
        '${env['LOCALAPPDATA']}\\Microsoft\\WindowsApps',
      ];
    }
    final home = env['HOME'] ?? '';
    return [
      '/usr/local/bin',
      '/opt/homebrew/bin',
      '/usr/bin',
      '/bin',
      '/usr/sbin',
      '/Applications/Docker.app/Contents/Resources/bin',
      '$home/.docker/bin',
      '$home/.local/bin',
      '/snap/bin',
    ];
  }

  /// PATH do sistema mais as pastas padrão.
  static String caminho() {
    final sep = Platform.isWindows ? ';' : ':';
    final atual = Platform.environment['PATH'] ?? Platform.environment['Path'] ?? '';
    return [atual, ..._pastasExtras()].where((p) => p.isNotEmpty).join(sep);
  }

  /// Ambiente para os processos: PATH completo + [extra].
  static Map<String, String> ambiente([Map<String, String>? extra]) {
    return {'PATH': caminho(), ...?extra};
  }

  /// Caminho completo do executável [nome], ou null se não estiver instalado.
  static String? localizar(String nome) {
    final sep = Platform.isWindows ? ';' : ':';
    final exts = Platform.isWindows ? ['.exe', '.cmd', '.bat', ''] : [''];
    for (final pasta in caminho().split(sep)) {
      if (pasta.trim().isEmpty) continue;
      for (final ext in exts) {
        final f = File('$pasta${Platform.pathSeparator}$nome$ext');
        if (f.existsSync()) return f.path;
      }
    }
    return null;
  }
}

/// Executa [programa] com [args], mandando cada linha para [log].
///
/// [entrada] é escrita no stdin (usado no `docker login --password-stdin`).
/// [silencioso] não manda a saída para o log (ex.: comandos que devolvem
/// tokens). Nunca registra os argumentos, que podem ter valores sensíveis.
Future<Resultado> executar(
  String programa,
  List<String> args, {
  Registro? log,
  Map<String, String>? ambiente,
  String? pasta,
  String? entrada,
  bool silencioso = false,
}) async {
  final exe = Programas.localizar(programa) ?? programa;
  final Process p;
  try {
    p = await Process.start(
      exe,
      args,
      environment: Programas.ambiente(ambiente),
      workingDirectory: pasta,
      runInShell: Platform.isWindows && exe.toLowerCase().endsWith('.cmd'),
    );
  } on ProcessException catch (e) {
    throw FalhaInstalacao('Não foi possível executar "$programa": ${e.message}');
  }
  if (entrada != null) {
    p.stdin.write(entrada);
  }
  await p.stdin.close();

  final saida = StringBuffer();
  final erro = StringBuffer();
  Future<void> ler(Stream<List<int>> s, StringBuffer b) {
    final fim = Completer<void>();
    s
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((linha) {
      b.writeln(linha);
      if (!silencioso && linha.trim().isNotEmpty) log?.call(linha);
    }, onDone: fim.complete, onError: (_) => fim.complete());
    return fim.future;
  }

  final leituras = [ler(p.stdout, saida), ler(p.stderr, erro)];
  final codigo = await p.exitCode;
  await Future.wait(leituras);
  return Resultado(codigo, saida.toString(), erro.toString());
}
