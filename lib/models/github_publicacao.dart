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

/// Um repositório da conta conectada em que ela pode escrever
/// (item de GET /github/repositorios).
class RepositorioDisponivel {
  final String owner;
  final String nome;
  final String url;
  final bool privado;
  final String branchPadrao;

  const RepositorioDisponivel({
    required this.owner,
    required this.nome,
    this.url = '',
    this.privado = false,
    this.branchPadrao = 'main',
  });

  String get nomeCompleto => '$owner/$nome';

  /// null se o item não tem dono e nome.
  static RepositorioDisponivel? tryFromJson(Map<String, dynamic> json) {
    final owner = lerTextoOpcional(json['owner']);
    final nome = lerTextoOpcional(json['nome']);
    if (owner == null || nome == null) return null;
    return RepositorioDisponivel(
      owner: owner,
      nome: nome,
      url: lerTextoOpcional(json['url']) ?? '',
      privado: lerBool(json['privado']) ?? false,
      branchPadrao: lerTextoOpcional(json['branch_padrao']) ?? 'main',
    );
  }
}

/// Resposta de GET /github/repositorios.
class ListaRepositoriosGithub {
  final String? login;
  final List<RepositorioDisponivel> repositorios;

  const ListaRepositoriosGithub({this.login, this.repositorios = const []});

  factory ListaRepositoriosGithub.fromJson(Map<String, dynamic> json) {
    final repositorios = <RepositorioDisponivel>[];
    for (final item in lerLista(json['repositorios'])) {
      final mapa = lerMapa(item);
      final repo = mapa == null ? null : RepositorioDisponivel.tryFromJson(mapa);
      if (repo != null) repositorios.add(repo);
    }
    return ListaRepositoriosGithub(login: lerTextoOpcional(json['login']), repositorios: repositorios);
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

  /// Se o workflow do GitHub Actions (CI) foi junto; null em backends antigos.
  final ResultadoCi? ci;

  /// GitHub Pages: null quando não foi pedido.
  final ResultadoPages? pages;

  const ResultadoPublicacao({
    required this.repositorio,
    this.publicados = 0,
    this.ignorados = const [],
    this.ci,
    this.pages,
  });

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
      ci: ResultadoCi.tryFromJson(json['ci']),
      pages: ResultadoPages.tryFromJson(json['pages']),
    );
  }
}
