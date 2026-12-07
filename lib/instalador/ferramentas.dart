import 'dart:io';

import 'processos.dart';

/// Programas de terceiros que a pessoa instala à mão (o assistente só
/// orienta). No fim da desinstalação o app pergunta se quer removê-los.
enum Ferramenta { docker, awsCli }

extension FerramentaInfo on Ferramenta {
  String get nome => this == Ferramenta.docker ? 'Docker Desktop' : 'AWS CLI';
  String get comando => this == Ferramenta.docker ? 'docker' : 'aws';

  /// Página oficial de instalação.
  String get urlInstalacao => this == Ferramenta.docker
      ? 'https://docs.docker.com/get-started/get-docker/'
      : 'https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html';

  bool get instalada => Programas.localizar(comando) != null;
}

/// Desinstala [f] do sistema. Pede permissão de administrador pelo próprio
/// sistema (UAC, senha do macOS ou pkexec). Devolve uma mensagem do que
/// aconteceu; se não der para remover sozinho, abre a tela do sistema.
Future<String> desinstalarFerramenta(Ferramenta f, Registro log) async {
  if (Platform.isWindows) return _windows(f, log);
  if (Platform.isMacOS) return _macos(f, log);
  return _linux(f, log);
}

Future<String> _windows(Ferramenta f, Registro log) async {
  final pf = Platform.environment['ProgramFiles'] ?? r'C:\Program Files';
  if (f == Ferramenta.docker) {
    final local = Platform.environment['LOCALAPPDATA'] ?? '';
    // Instalação para todos (pede administrador) ou só para o usuário.
    final opcoes = [
      ('$pf\\Docker\\Docker\\Docker Desktop Installer.exe', true),
      ('$local\\Programs\\DockerDesktop\\Docker Desktop Installer.exe', false),
    ];
    for (final (instalador, admin) in opcoes) {
      if (!File(instalador).existsSync()) continue;
      // Start-Process -Verb RunAs abre o pedido de administrador (UAC).
      final r = await executar('powershell', [
        '-NoProfile',
        '-Command',
        "\$p = Start-Process -FilePath '$instalador' -ArgumentList 'uninstall','--quiet' "
            "${admin ? '-Verb RunAs ' : ''}-Wait -PassThru; exit \$p.ExitCode"
      ], log: log);
      if (r.ok) return 'Docker Desktop desinstalado.';
    }
  }
  final id = f == Ferramenta.docker ? 'Docker.DockerDesktop' : 'Amazon.AWSCLI';
  if (Programas.localizar('winget') != null) {
    final r = await executar('winget', [
      'uninstall', '--id', id, '-e', '--silent',
      '--accept-source-agreements'
    ], log: log);
    if (r.ok) return '${f.nome} desinstalado.';
  }
  await Process.start('explorer.exe', ['ms-settings:appsfeatures']);
  return 'Não deu para remover sozinho: abri "Aplicativos instalados" para '
      'você desinstalar o ${f.nome}.';
}

Future<String> _macos(Ferramenta f, Registro log) async {
  final String script;
  if (f == Ferramenta.docker) {
    const uninstall = '/Applications/Docker.app/Contents/MacOS/uninstall';
    if (File(uninstall).existsSync()) {
      await executar(uninstall, [], log: log);
    }
    script = 'rm -rf /Applications/Docker.app';
  } else {
    script = 'rm -rf /usr/local/aws-cli /usr/local/bin/aws /usr/local/bin/aws_completer';
  }
  // Pede a senha do Mac pela janela do próprio sistema.
  final r = await executar('osascript', [
    '-e',
    'do shell script "$script" with administrator privileges'
  ], log: log);
  return r.ok
      ? '${f.nome} desinstalado.'
      : 'Não foi possível remover o ${f.nome} (permissão negada?).';
}

Future<String> _linux(Ferramenta f, Registro log) async {
  List<String> comando;
  if (f == Ferramenta.docker) {
    final temDpkg = Programas.localizar('dpkg') != null;
    final desktop = temDpkg &&
        (await executar('dpkg', ['-s', 'docker-desktop'], silencioso: true)).ok;
    final pacotes = desktop
        ? ['docker-desktop']
        : [
            'docker-ce',
            'docker-ce-cli',
            'containerd.io',
            'docker-buildx-plugin',
            'docker-compose-plugin'
          ];
    if (Programas.localizar('apt-get') != null) {
      comando = ['apt-get', 'purge', '-y', ...pacotes];
    } else if (Programas.localizar('dnf') != null) {
      comando = ['dnf', 'remove', '-y', ...pacotes];
    } else {
      return 'Gerenciador de pacotes não reconhecido: desinstale o Docker '
          'pelo gerenciador da sua distribuição.';
    }
  } else {
    comando = [
      'rm', '-rf', '/usr/local/aws-cli', '/usr/local/bin/aws',
      '/usr/local/bin/aws_completer'
    ];
  }
  // pkexec mostra a janela de senha do sistema.
  final r = await executar('pkexec', comando, log: log);
  return r.ok
      ? '${f.nome} desinstalado.'
      : 'Não foi possível remover o ${f.nome} (permissão negada?).';
}
