import 'dart:async';

import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/github_publicacao.dart';
import 'package:fabrica_software_app/services/github_service.dart';

/// Fake da integração com o GitHub, roteirizado pelo teste.
///
/// Os campos de "respostas" aceitam o valor de sucesso OU um erro a lançar;
/// quando há vários itens eles são consumidos em ordem e o último se repete.
class GithubApiFalsa implements GithubApi {
  GithubApiFalsa({GithubStatus? status}) {
    statuses.add(status ?? const GithubStatus(configurado: true, conectado: true, login: 'maria'));
  }

  /// Respostas de status() (GithubStatus ou erro).
  final List<Object> statuses = [];
  int chamadasStatus = 0;

  /// Se definido, status() só responde quando o teste completar.
  Completer<GithubStatus>? statusPendente;

  /// Resposta de iniciarConexao() (ConexaoGithubIniciada ou erro).
  Object conexao = const ConexaoGithubIniciada(
    url: 'https://github.com/login/oauth/authorize?client_id=abc&state=xyz',
    expiraEmSegundos: 600,
  );
  int chamadasIniciarConexao = 0;

  /// Resposta de desconectar() (null = sucesso; senão o erro a lançar).
  Object? erroAoDesconectar;
  int chamadasDesconectar = 0;

  /// Respostas de publicar() (ResultadoPublicacao ou erro).
  final List<Object> publicacoesResposta = [];
  Completer<ResultadoPublicacao>? publicacaoPendente;
  final List<Map<String, dynamic>> publicacoes = [];

  @override
  Future<GithubStatus> status() async {
    chamadasStatus++;
    final pendente = statusPendente;
    if (pendente != null) return pendente.future;

    final item = statuses.length > 1 ? statuses.removeAt(0) : statuses.first;
    if (item is GithubStatus) return item;
    throw item;
  }

  @override
  Future<ConexaoGithubIniciada> iniciarConexao() async {
    chamadasIniciarConexao++;
    final resposta = conexao;
    if (resposta is ConexaoGithubIniciada) return resposta;
    throw resposta;
  }

  @override
  Future<void> desconectar() async {
    chamadasDesconectar++;
    final erro = erroAoDesconectar;
    if (erro != null) throw erro;
  }

  /// Resposta de listarRepositorios() (ListaRepositoriosGithub ou erro).
  Object repositorios = const ListaRepositoriosGithub(
    login: 'maria',
    repositorios: [
      RepositorioDisponivel(owner: 'maria', nome: 'loja-virtual', url: 'https://github.com/maria/loja-virtual'),
      RepositorioDisponivel(owner: 'maria', nome: 'site-pessoal', url: 'https://github.com/maria/site-pessoal'),
    ],
  );
  int chamadasListarRepositorios = 0;

  @override
  Future<ListaRepositoriosGithub> listarRepositorios() async {
    chamadasListarRepositorios++;
    final resposta = repositorios;
    if (resposta is ListaRepositoriosGithub) return resposta;
    throw resposta;
  }

  @override
  Future<ResultadoPublicacao> publicar(
    int documentoId, {
    required String nomeRepo,
    required bool privado,
    String? descricao,
    bool pages = false,
  }) async {
    publicacoes.add({
      'documentoId': documentoId,
      'nomeRepo': nomeRepo,
      'privado': privado,
      'descricao': descricao,
      'pages': pages,
    });
    final pendente = publicacaoPendente;
    if (pendente != null) return pendente.future;

    final item = publicacoesResposta.length > 1 ? publicacoesResposta.removeAt(0) : publicacoesResposta.first;
    if (item is ResultadoPublicacao) return item;
    throw item;
  }
}

/// Repositório já publicado (com commit nosso).
RepositorioGithub repositorioPublicadoDeTeste({bool privado = true}) {
  return RepositorioGithub(
    url: 'https://github.com/maria/loja-virtual',
    owner: 'maria',
    nome: 'loja-virtual',
    privado: privado,
    branch: 'main',
    commitSha: 'a1b2c3d4e5f60718293a',
    publicadoEm: DateTime.utc(2026, 11, 2, 15),
  );
}

/// Repositório criado no GitHub, mas SEM o nosso commit (envio incompleto).
RepositorioGithub repositorioIncompletoDeTeste({bool privado = true}) {
  return RepositorioGithub(
    url: 'https://github.com/maria/loja-virtual',
    owner: 'maria',
    nome: 'loja-virtual',
    privado: privado,
    branch: 'main',
  );
}

ResultadoPublicacao publicacaoComSucessoDeTeste({int publicados = 24, List<ArquivoIgnorado> ignorados = const []}) {
  return ResultadoPublicacao(
    repositorio: repositorioPublicadoDeTeste(),
    publicados: publicados,
    ignorados: ignorados,
  );
}
