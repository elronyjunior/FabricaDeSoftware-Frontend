// Serviço da integração com o GitHub: cada usuário conecta a PRÓPRIA conta
// (OAuth no navegador) e depois publica o código gerado num repositório novo.
//
// Backend: GET /github/status, POST /github/oauth/iniciar,
// DELETE /github/conexao e POST /documentos/:id/publicar-github.
//
// Os erros de publicação chegam com corpo { codigo, message, repositorio_url? }
// e viram [GithubApiException] tipada (o BaseApiService.handleResponse
// descartaria esse corpo, por isso usamos as respostas cruas).
//
// [GithubApi] é a interface usada pela UI e facilita o fake nos testes.

import 'package:fabrica_software_app/models/codigo_fonte.dart' show arquivoUrlAbrivel;
import 'package:fabrica_software_app/models/github_publicacao.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/resposta_http.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';
import 'package:http/http.dart' as http;

/// Erro do backend nas rotas do GitHub, com o `codigo` do contrato:
///  * 412 github_nao_conectado | github_token_invalido -> reconectar;
///  * 409 nome_em_uso (erro no campo) | publicacao_em_andamento;
///  * 400 validação (só `message`, codigo == null);
///  * 502 github_erro | github_sem_permissao (token sem permissão), podendo
///    trazer [repositorioUrl];
///  * 500 (o código foi enviado mas não foi possível registrar no sistema),
///    também podendo trazer [repositorioUrl];
///  * 503 github_nao_configurado.
///
/// O backend NUNCA usa 401/403 para falhas do GitHub (para não confundir com
/// JWT inválido): um 502 não significa sessão expirada.
class GithubApiException extends ApiException {
  final String? codigo;

  /// Em erros 502/500 de uma publicação parcial: o repositório que já existe.
  final String? repositorioUrl;

  GithubApiException(
    String message, {
    int? statusCode,
    this.codigo,
    this.repositorioUrl,
  }) : super(message, statusCode);

  /// A conta precisa ser (re)conectada: volta ao passo "Conectar ao GitHub".
  bool get precisaConectar =>
      statusCode == 412 || codigo == 'github_nao_conectado' || codigo == 'github_token_invalido';

  bool get tokenInvalido => codigo == 'github_token_invalido';

  /// O token salvo não tem permissão para criar/atualizar o repositório: a
  /// saída é "Reconectar GitHub" (refazer a autorização).
  bool get semPermissao => codigo == 'github_sem_permissao';

  bool get nomeEmUso => codigo == 'nome_em_uso';
  bool get publicacaoEmAndamento => codigo == 'publicacao_em_andamento';
  bool get erroGithub => codigo == 'github_erro' || statusCode == 502;
  bool get naoConfigurado => codigo == 'github_nao_configurado' || statusCode == 503;

  /// Falha do servidor (500/502...): vale oferecer "Tentar de novo".
  bool get erroDeServidor => (statusCode ?? 0) >= 500 && !naoConfigurado;

  /// O repositório parcial pode ser aberto no navegador?
  bool get temRepositorioAbrivel => arquivoUrlAbrivel(repositorioUrl);
}

abstract class GithubApi {
  /// GET /github/status
  Future<GithubStatus> status();

  /// POST /github/oauth/iniciar -> URL de autorização (503 se o servidor não
  /// tem o GitHub configurado).
  Future<ConexaoGithubIniciada> iniciarConexao();

  /// DELETE /github/conexao (idempotente).
  Future<void> desconectar();

  /// GET /github/repositorios: repositórios da conta conectada em que ela
  /// pode escrever (412 se não conectada).
  Future<ListaRepositoriosGithub> listarRepositorios();

  /// POST /documentos/:id/publicar-github. [pages] liga o GitHub Pages depois
  /// do envio (só projeto do tipo Web: o backend responde 400 nos outros).
  Future<ResultadoPublicacao> publicar(
    int documentoId, {
    required String nomeRepo,
    required bool privado,
    String? descricao,
    bool pages = false,
  });
}

class GithubService implements GithubApi {
  final BaseApiService _http;

  /// As rotas ficam em /github/... e /documentos/..., então o endpoint base
  /// é vazio e cada chamada informa o caminho completo.
  GithubService({BaseApiService? http}) : _http = http ?? BaseApiService('');

  @override
  Future<GithubStatus> status() async {
    final resposta = await _http.get('/github/status');
    if (resposta.statusCode == 200) {
      return GithubStatus.fromJson(corpoComoMapa(resposta));
    }
    throw _erroGithub(resposta, padrao: 'Não foi possível consultar a conexão com o GitHub.');
  }

  @override
  Future<ConexaoGithubIniciada> iniciarConexao() async {
    final resposta = await _http.post('/github/oauth/iniciar', <String, dynamic>{});
    if (resposta.statusCode == 200) {
      final conexao = ConexaoGithubIniciada.fromJson(corpoComoMapa(resposta));
      if (conexao.url.isEmpty) {
        throw ApiException('Resposta inválida do servidor: URL de autorização ausente.', resposta.statusCode);
      }
      return conexao;
    }
    throw _erroGithub(resposta, padrao: 'Não foi possível iniciar a conexão com o GitHub.');
  }

  @override
  Future<void> desconectar() async {
    final resposta = await _http.deleteByPath('/github/conexao');
    if (respostaOk(resposta)) return;
    throw _erroGithub(resposta, padrao: 'Não foi possível desconectar a conta do GitHub.');
  }

  @override
  Future<ListaRepositoriosGithub> listarRepositorios() async {
    final resposta = await _http.get('/github/repositorios');
    if (resposta.statusCode == 200) {
      return ListaRepositoriosGithub.fromJson(corpoComoMapa(resposta));
    }
    throw _erroGithub(resposta, padrao: 'Não foi possível listar os seus repositórios do GitHub.');
  }

  @override
  Future<ResultadoPublicacao> publicar(
    int documentoId, {
    required String nomeRepo,
    required bool privado,
    String? descricao,
    bool pages = false,
  }) async {
    final texto = descricao?.trim();
    final corpo = <String, dynamic>{
      'nomeRepo': nomeRepo,
      'privado': privado,
      if (texto != null && texto.isNotEmpty) 'descricao': texto,
      if (pages) 'pages': true,
    };

    final resposta = await _http.post('/documentos/$documentoId/publicar-github', corpo);
    if (respostaOk(resposta)) {
      final resultado = ResultadoPublicacao.tryFromJson(corpoComoMapa(resposta));
      if (resultado == null) {
        throw ApiException('Resposta inválida do servidor: dados do repositório ausentes.', resposta.statusCode);
      }
      return resultado;
    }
    throw _erroGithub(resposta, padrao: 'Não foi possível publicar no GitHub.');
  }

  GithubApiException _erroGithub(http.Response resposta, {required String padrao}) {
    final mapa = lerMapa(decodificarCorpo(resposta)) ?? const <String, dynamic>{};
    final status = resposta.statusCode;
    final codigo = lerTextoOpcional(mapa['codigo']) ?? _codigoPadraoDoStatus(status);
    final mensagem = lerTextoOpcional(mapa['message']) ??
        lerTextoOpcional(mapa['error']) ??
        _mensagemPadrao(status, codigo, padrao);

    return GithubApiException(
      mensagem,
      statusCode: status,
      codigo: codigo,
      repositorioUrl: lerTextoOpcional(mapa['repositorio_url']),
    );
  }

  /// Se o backend esquecer o `codigo`, deduz o que dá a partir do status.
  String? _codigoPadraoDoStatus(int status) {
    switch (status) {
      case 412:
        return 'github_nao_conectado';
      case 502:
        return 'github_erro';
      case 503:
        return 'github_nao_configurado';
    }
    return null;
  }

  String _mensagemPadrao(int status, String? codigo, String padrao) {
    switch (codigo) {
      case 'github_nao_conectado':
        return 'Você ainda não conectou sua conta do GitHub.';
      case 'github_token_invalido':
        return 'O GitHub recusou o acesso salvo. Conecte sua conta novamente.';
      case 'nome_em_uso':
        return 'Já existe um repositório com esse nome na sua conta do GitHub.';
      case 'publicacao_em_andamento':
        return 'Já existe uma publicação em andamento para este documento.';
      case 'github_erro':
        return 'O GitHub retornou um erro. Tente novamente em instantes.';
      case 'github_sem_permissao':
        return 'O GitHub negou a permissão para criar ou atualizar o repositório. Reconecte sua conta e autorize o acesso.';
      case 'github_nao_configurado':
        return 'A integração com o GitHub não está configurada neste servidor.';
    }
    return mensagemPadraoDoStatus(status, padrao: padrao);
  }
}
