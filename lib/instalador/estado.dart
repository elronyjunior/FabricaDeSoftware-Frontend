import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// O que o assistente instalou neste computador. Fica em um arquivo na pasta
/// de dados do usuário e é o que o desinstalador usa para apagar tudo.
/// Não guarda segredos (chaves, senhas, credenciais da AWS).
class EstadoInstalacao {
  EstadoInstalacao(this.dados);

  final Map<String, dynamic> dados;

  /// Pasta de dados do app (fora da pasta do programa, que pode ser só leitura).
  static Directory pasta() {
    final env = Platform.environment;
    if (Platform.isWindows) {
      final base = env['APPDATA'] ?? env['USERPROFILE'] ?? '.';
      return Directory('$base\\FabricaDeSoftware');
    }
    final home = env['HOME'] ?? '.';
    if (Platform.isMacOS) {
      return Directory('$home/Library/Application Support/FabricaDeSoftware');
    }
    final xdg = env['XDG_DATA_HOME'];
    final base = (xdg != null && xdg.isNotEmpty) ? xdg : '$home/.local/share';
    return Directory('$base/fabrica-software');
  }

  static File get _arquivo =>
      File('${pasta().path}${Platform.pathSeparator}instalacao.json');

  /// Caminho de um arquivo dentro da pasta de dados.
  static String caminho(String nome) =>
      '${pasta().path}${Platform.pathSeparator}$nome';

  static EstadoInstalacao carregar() {
    try {
      final f = _arquivo;
      if (f.existsSync()) {
        final m = jsonDecode(f.readAsStringSync());
        if (m is Map<String, dynamic>) return EstadoInstalacao(m);
      }
    } catch (_) {}
    return EstadoInstalacao({});
  }

  Future<void> salvar() async {
    final d = pasta();
    if (!d.existsSync()) d.createSync(recursive: true);
    await _arquivo
        .writeAsString(const JsonEncoder.withIndent('  ').convert(dados));
  }

  /// Apaga a pasta de dados inteira (compose, estado, arquivos temporários).
  static Future<void> apagarTudo() async {
    final d = pasta();
    if (d.existsSync()) await d.delete(recursive: true);
  }

  /// 'local', 'aws' ou 'externo'.
  String? get modo => dados['modo'] as String?;
  set modo(String? v) => dados['modo'] = v;

  /// A instalação terminou e o app já pode abrir direto.
  bool get concluida => dados['concluida'] == true;
  set concluida(bool v) => dados['concluida'] = v;

  String? get apiUrl => dados['apiUrl'] as String?;
  set apiUrl(String? v) => dados['apiUrl'] = v;

  /// Pasta do código do servidor escolhida à mão (sem o pacote completo).
  String? get pastaServidor => dados['pastaServidor'] as String?;
  set pastaServidor(String? v) => dados['pastaServidor'] = v;

  Map<String, dynamic> get aws =>
      (dados['aws'] ??= <String, dynamic>{}) as Map<String, dynamic>;
  Map<String, dynamic> get local =>
      (dados['local'] ??= <String, dynamic>{}) as Map<String, dynamic>;

  /// Lista guardada em [mapa][chave], criando se não existir.
  static List<String> lista(Map<String, dynamic> mapa, String chave) {
    final l = (mapa[chave] as List?)?.cast<String>() ?? <String>[];
    mapa[chave] = l;
    return l;
  }

  bool get temAlgoInstalado =>
      modo != null &&
      (modo == 'externo' ||
          local.isNotEmpty ||
          lista(aws, 'stacks').isNotEmpty ||
          lista(aws, 'imagens').isNotEmpty);
}

/// Chaves externas que o servidor precisa. Só ficam na memória: no modo
/// local vão para o compose (na pasta do usuário) e na AWS para o Secrets
/// Manager.
class ChavesServidor {
  String firebaseJson = '';
  String claudeApi = '';
  String googleOAuthJson = '';
  String googleApiTokenJson = '';
  String githubClientId = '';
  String githubClientSecret = '';

  /// Lê o JSON da conta de serviço do Firebase. Lança se estiver inválido.
  Map<String, String> firebase() {
    final Object? m;
    try {
      m = jsonDecode(firebaseJson.trim());
    } catch (_) {
      throw const FormatException(
          'O JSON da conta de serviço do Firebase está inválido.');
    }
    if (m is! Map ||
        m['project_id'] == null ||
        m['private_key'] == null ||
        m['client_email'] == null) {
      throw const FormatException(
          'O JSON do Firebase precisa ter project_id, private_key e client_email.');
    }
    String v(String k) => (m as Map)[k]?.toString() ?? '';
    return {
      'FIREBASE_PROJECT_ID': v('project_id'),
      'FIREBASE_CLIENT_EMAIL': v('client_email'),
      'FIREBASE_PRIVATE_KEY': v('private_key'),
      'FIREBASE_PRIVATE_KEY_ID': v('private_key_id'),
      'FIREBASE_CLIENT_ID': v('client_id'),
      'FIREBASE_CLIENT_X509_CERT_URL': v('client_x509_cert_url'),
    };
  }

  /// Todas as variáveis do servidor que vêm de fora (sem banco e JWT).
  Map<String, String> variaveis() => {
        ...firebase(),
        'Claude_API': claudeApi.trim(),
        'GOOGLE_OAUTH_CLIENT_JSON': googleOAuthJson.trim(),
        'GOOGLE_API_TOKEN_JSON': googleApiTokenJson.trim(),
        'GITHUB_CLIENT_ID': githubClientId.trim(),
        'GITHUB_CLIENT_SECRET': githubClientSecret.trim(),
        // Chave AES-256 que cifra o token do GitHub no banco: gerada aqui.
        'GITHUB_TOKEN_ENC_KEY': base64Encode(bytesAleatorios(32)),
      };
}

List<int> bytesAleatorios(int n) {
  final r = Random.secure();
  return List<int>.generate(n, (_) => r.nextInt(256));
}

/// Senha aleatória só com letras e números (segura para URLs e env).
String senhaAleatoria([int tamanho = 32]) {
  const letras =
      'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';
  final r = Random.secure();
  return List.generate(tamanho, (_) => letras[r.nextInt(letras.length)]).join();
}

/// Credenciais da AWS coladas pela pessoa (bloco do Learner Lab). Só na
/// memória, nunca no disco.
class CredenciaisAws {
  String chave = '';
  String segredo = '';
  String token = '';

  bool get preenchidas => chave.isNotEmpty && segredo.isNotEmpty;

  /// Lê o bloco `[default] aws_access_key_id=... aws_secret_access_key=...
  /// aws_session_token=...` copiado do AWS Details.
  static CredenciaisAws? doTexto(String texto) {
    final c = CredenciaisAws();
    for (final linha in texto.split(RegExp(r'[\r\n]+'))) {
      final i = linha.indexOf('=');
      if (i < 0) continue;
      final k = linha.substring(0, i).trim().toLowerCase();
      final v = linha.substring(i + 1).trim();
      if (k == 'aws_access_key_id') c.chave = v;
      if (k == 'aws_secret_access_key') c.segredo = v;
      if (k == 'aws_session_token') c.token = v;
    }
    return c.preenchidas ? c : null;
  }

  Map<String, String> ambiente() => {
        'AWS_ACCESS_KEY_ID': chave,
        'AWS_SECRET_ACCESS_KEY': segredo,
        if (token.isNotEmpty) 'AWS_SESSION_TOKEN': token,
      };
}
