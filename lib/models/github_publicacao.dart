// Modelos da integração com o GitHub (conexão da conta + publicação do
// código gerado). RepositorioGithub fica em codigo_fonte.dart porque também
// faz parte do conteudo_json do documento "Código-Fonte".

import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';

/// Resposta de GET /github/status.
class GithubStatus {
  /// O servidor tem o app OAuth do GitHub configurado.
  final bool configurado;

  /// O usuário logado conectou a própria conta do GitHub.
  final bool conectado;
  final String? login;

  const GithubStatus({this.configurado = false, this.conectado = false, this.login});

  factory GithubStatus.fromJson(Map<String, dynamic> json) {
    return GithubStatus(
      configurado: lerBool(json['configurado']) ?? false,
      conectado: lerBool(json['conectado']) ?? false,
      login: lerTextoOpcional(json['login']),
    );
  }
}

/// Resposta de POST /github/oauth/iniciar.
class ConexaoGithubIniciada {
  /// URL de autorização do GitHub (abrir no navegador externo).
  final String url;
  final int? expiraEmSegundos;

  const ConexaoGithubIniciada({required this.url, this.expiraEmSegundos});

  factory ConexaoGithubIniciada.fromJson(Map<String, dynamic> json) {
    return ConexaoGithubIniciada(
      url: lerTextoOpcional(json['url']) ?? '',
      expiraEmSegundos: lerInt(json['expiraEmSegundos']),
    );
  }
}

/// Arquivo que o backend não enviou ao repositório (ex.: grande demais).
class ArquivoIgnorado {
  final String caminho;
  final String? motivo;

  const ArquivoIgnorado({required this.caminho, this.motivo});

  factory ArquivoIgnorado.fromJson(Map<String, dynamic> json) {
    return ArquivoIgnorado(
      caminho: lerString(json['caminho']) ?? '',
      motivo: lerTextoOpcional(json['motivo']),
    );
  }
}

/// Resposta de POST /documentos/:id/publicar-github.
class ResultadoPublicacao {
  final RepositorioGithub repositorio;
  final int publicados;
  final List<ArquivoIgnorado> ignorados;

  const ResultadoPublicacao({required this.repositorio, this.publicados = 0, this.ignorados = const []});

  /// null se a resposta não trouxe o repositório. Uma resposta de sucesso
  /// sempre descreve um repositório PUBLICADO: se vier sem commit_sha e sem
  /// publicado_em, ele é marcado como publicado.
  static ResultadoPublicacao? tryFromJson(Map<String, dynamic> json) {
    final repositorio = RepositorioGithub.tryParse(json['repositorio'])?.comoPublicado();
    if (repositorio == null) return null;

    final ignorados = <ArquivoIgnorado>[];
    for (final item in lerLista(json['ignorados'])) {
      if (item is Map) {
        ignorados.add(ArquivoIgnorado.fromJson(lerMapa(item)!));
      } else {
        final caminho = lerTextoOpcional(item);
        if (caminho != null) ignorados.add(ArquivoIgnorado(caminho: caminho));
      }
    }

    return ResultadoPublicacao(
      repositorio: repositorio,
      publicados: lerInt(json['publicados']) ?? 0,
      ignorados: ignorados,
    );
  }
}
