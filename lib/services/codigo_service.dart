// Serviço da geração de código com IA (backend: /ai/gerar-codigo/...).
//
// A geração roda como job assíncrono no servidor e pode levar de 5 a 15
// minutos. O fluxo é: iniciar (202 + jobId) -> polling do status a cada 2 s
// até 'done' | 'error'. Se já existe uma geração ativa para o projeto, o
// backend responde 409 com o jobId dela e o app se REANEXA a esse job.
//
// Estrutura pensada para teste:
//  * [CodigoApi] é a "interface" usada pela UI. Os três métodos de acesso
//    ao backend são abstratos; o polling (gerarCodigo/acompanharGeracao) é
//    concreto e só depende deles. Um fake de teste estende CodigoApi,
//    implementa os três métodos e herda o polling real.
//  * [CodigoService] é a implementação HTTP (usa BaseApiService, que injeta
//    o Bearer e renova o token em 401). Pode receber um BaseApiService
//    próprio e intervalos de polling curtos.

import 'dart:math' as math;

import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/resposta_http.dart';
import 'package:fabrica_software_app/utils/cancelamento_polling.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';
import 'package:fabrica_software_app/utils/mensagem_erro.dart';

/// O acompanhamento foi cancelado pelo app (ex.: modal fechado). Não é um
/// erro para o usuário: o job continua no servidor.
class GeracaoCanceladaException implements Exception {
  const GeracaoCanceladaException();

  @override
  String toString() => 'Acompanhamento da geração cancelado.';
}

/// O job sumiu do servidor no meio do polling (404): expirou ou o servidor
/// foi reiniciado.
class GeracaoExpiradaException extends ApiException {
  GeracaoExpiradaException()
      : super(
          'A geração expirou ou foi perdida no servidor (ele pode ter sido reiniciado). '
          'Confira a lista de documentos ou gere o código novamente.',
          404,
        );
}

/// Resultado de iniciar a geração: o job novo (202) ou o job que já estava
/// ativo para o projeto (409 com jobId -> [reanexado] = true).
class IniciarGeracaoResultado {
  final String jobId;
  final bool reanexado;

  const IniciarGeracaoResultado({required this.jobId, this.reanexado = false});
}

abstract class CodigoApi {
  const CodigoApi();

  /// GET /ai/gerar-codigo/contexto/:projetoId
  Future<ContextoCodigo> getContextoCodigo(int projetoId);

  /// POST /ai/gerar-codigo: 202 -> job novo; 409 com jobId -> reanexa.
  /// [repositorio]: onde publicar no GitHub ao final (null = só no sistema).
  /// O backend valida o destino ANTES de começar (conexão, nome livre,
  /// permissão) e responde 4xx com a mensagem se ele não servir.
  Future<IniciarGeracaoResultado> iniciarGeracaoCodigo({
    required int projetoId,
    String? instrucoesExtras,
    List<int>? documentosIds,
    DestinoCodigo? repositorio,
  });

  /// GET /ai/gerar-codigo/status/:jobId (404 -> [GeracaoExpiradaException]).
  Future<StatusGeracaoCodigo> statusGeracaoCodigo(String jobId);

  /// Igual a [statusGeracaoCodigo], pedindo em `parcial.arquivos` só os
  /// arquivos a partir da posição [desde] (os que o app ainda não tem). O
  /// padrão ignora [desde] e devolve tudo; [CodigoService] manda `?desde=N`.
  Future<StatusGeracaoCodigo> statusGeracaoCodigoDesde(String jobId, int desde) => statusGeracaoCodigo(jobId);

  // --- Parâmetros do polling (sobrescreva em testes) ---

  Duration get intervaloPolling => const Duration(seconds: 2);

  /// Tempo máximo acompanhando um job (~25 min).
  Duration get tempoLimite => const Duration(minutes: 25);

  /// Quantas falhas transitórias seguidas (rede/5xx) o polling tolera.
  int get maxFalhasSeguidas => 5;

  /// Alto nível: inicia (ou reanexa) e acompanha até terminar.
  ///
  ///  * [onIniciado] recebe o jobId e se houve reanexo (409).
  ///  * [onProgress] recebe cada status "processing" (stage + progress).
  ///  * [onCodigoParcial] recebe o código que já saiu da IA sempre que chega
  ///    algo novo (plano ou arquivos), para a tela mostrar em tempo real.
  ///  * [cancelamento] interrompe o acompanhamento (o job segue no servidor)
  ///    e faz o Future terminar com [GeracaoCanceladaException].
  ///
  /// Falhas do job, 404 no meio ([GeracaoExpiradaException]) e estouro do
  /// tempo limite terminam com ApiException.
  Future<ResultadoGeracaoCodigo> gerarCodigo({
    required int projetoId,
    String? instrucoesExtras,
    List<int>? documentosIds,
    DestinoCodigo? repositorio,
    void Function(String jobId, bool reanexado)? onIniciado,
    void Function(StatusGeracaoCodigo status)? onProgress,
    void Function(CodigoAoVivo codigo)? onCodigoParcial,
    CancelamentoPolling? cancelamento,
  }) async {
    final inicio = await iniciarGeracaoCodigo(
      projetoId: projetoId,
      instrucoesExtras: instrucoesExtras,
      documentosIds: documentosIds,
      repositorio: repositorio,
    );
    if (cancelamento?.cancelado ?? false) throw const GeracaoCanceladaException();

    onIniciado?.call(inicio.jobId, inicio.reanexado);
    return acompanharGeracao(
      inicio.jobId,
      onProgress: onProgress,
      onCodigoParcial: onCodigoParcial,
      cancelamento: cancelamento,
    );
  }

  /// Faz o polling de um job já iniciado.
  Future<ResultadoGeracaoCodigo> acompanharGeracao(
    String jobId, {
    void Function(StatusGeracaoCodigo status)? onProgress,
    void Function(CodigoAoVivo codigo)? onCodigoParcial,
    CancelamentoPolling? cancelamento,
  }) async {
    final intervalo = intervaloPolling;
    final aoVivo = CodigoAoVivo();
    final maxTentativas = math.max(1, (tempoLimite.inMilliseconds / math.max(1, intervalo.inMilliseconds)).ceil());
    var falhasSeguidas = 0;

    bool cancelado() => cancelamento?.cancelado ?? false;

    for (var tentativa = 0; tentativa < maxTentativas; tentativa++) {
      if (cancelado()) throw const GeracaoCanceladaException();

      StatusGeracaoCodigo? status;
      try {
        // Só os arquivos novos (o código de dezenas de arquivos não é baixado
        // de novo a cada consulta).
        status = await statusGeracaoCodigoDesde(jobId, aoVivo.recebidos);
        falhasSeguidas = 0;
      } on GeracaoExpiradaException {
        rethrow;
      } catch (erro) {
        if (cancelado()) throw const GeracaoCanceladaException();
        if (!_ehFalhaTransitoria(erro)) rethrow;
        falhasSeguidas++;
        if (falhasSeguidas >= maxFalhasSeguidas) {
          throw ApiException(
            'Não foi possível acompanhar a geração: ${mensagemDeErro(erro)} '
            'Ela pode continuar no servidor: clique em “Gerar código” novamente para voltar a acompanhá-la.',
          );
        }
      }

      if (cancelado()) throw const GeracaoCanceladaException();

      if (status != null) {
        // Também no último status ("done"): os arquivos finais chegam à tela.
        if (aoVivo.aplicar(status.parcial)) onCodigoParcial?.call(aoVivo);
        if (status.concluido) {
          final resultado = status.result;
          if (resultado == null || resultado.documento == null) {
            throw ApiException(
              'A geração terminou, mas o servidor não informou o documento criado. '
              'Confira a lista de documentos do projeto.',
            );
          }
          return resultado;
        }
        if (status.comErro) {
          throw ApiException(status.error ?? 'Erro ao gerar o código.');
        }
        onProgress?.call(status);
      }

      if (cancelamento != null) {
        await cancelamento.esperar(intervalo);
      } else {
        await Future<void>.delayed(intervalo);
      }
    }

    throw ApiException(
      'Tempo limite excedido aguardando a geração do código. Ela pode continuar no servidor: '
      'abra “Gerar Código com IA” e clique em “Gerar código” para voltar a acompanhá-la.',
    );
  }

  /// Falhas de rede, timeouts e 5xx valem uma nova tentativa; 4xx não.
  static bool _ehFalhaTransitoria(Object erro) {
    if (erro is ApiException) {
      final status = erro.statusCode;
      return status == null || status >= 500 || status == 408 || status == 429;
    }
    return true;
  }
}

class CodigoService extends CodigoApi {
  final BaseApiService _http;

  @override
  final Duration intervaloPolling;

  @override
  final Duration tempoLimite;

  @override
  final int maxFalhasSeguidas;

  CodigoService({
    BaseApiService? http,
    this.intervaloPolling = const Duration(seconds: 2),
    this.tempoLimite = const Duration(minutes: 25),
    this.maxFalhasSeguidas = 5,
  }) : _http = http ?? BaseApiService('/ai');

  @override
  Future<ContextoCodigo> getContextoCodigo(int projetoId) async {
    final resposta = await _http.get('/gerar-codigo/contexto/$projetoId');
    if (resposta.statusCode == 200) {
      return ContextoCodigo.fromJson(corpoComoMapa(resposta));
    }
    throw erroDaResposta(
      resposta,
      naoEncontrado: 'Projeto não encontrado.',
      padrao: 'Não foi possível carregar os dados da geração de código.',
    );
  }

  @override
  Future<IniciarGeracaoResultado> iniciarGeracaoCodigo({
    required int projetoId,
    String? instrucoesExtras,
    List<int>? documentosIds,
    DestinoCodigo? repositorio,
  }) async {
    final instrucoes = instrucoesExtras?.trim();
    final corpo = <String, dynamic>{
      'projetoId': projetoId,
      if (instrucoes != null && instrucoes.isNotEmpty) 'instrucoesExtras': instrucoes,
      if (documentosIds != null) 'documentosIds': documentosIds,
      if (repositorio != null) 'repositorio': repositorio.toJson(),
    };

    final resposta = await _http.post('/gerar-codigo', corpo);

    if (respostaOk(resposta)) {
      final jobId = lerTextoOpcional(corpoComoMapa(resposta)['jobId']);
      if (jobId == null) {
        throw ApiException('Resposta inválida do servidor: a geração não retornou um jobId.', resposta.statusCode);
      }
      return IniciarGeracaoResultado(jobId: jobId);
    }

    if (resposta.statusCode == 409) {
      // Já existe uma geração ativa para o projeto: reanexa ao job dela.
      final jobId = lerTextoOpcional(lerMapa(decodificarCorpo(resposta))?['jobId']);
      if (jobId != null) return IniciarGeracaoResultado(jobId: jobId, reanexado: true);
    }

    throw erroDaResposta(
      resposta,
      naoEncontrado: 'Projeto não encontrado.',
      padrao: 'Não foi possível iniciar a geração de código.',
    );
  }

  @override
  Future<StatusGeracaoCodigo> statusGeracaoCodigo(String jobId) => statusGeracaoCodigoDesde(jobId, 0);

  @override
  Future<StatusGeracaoCodigo> statusGeracaoCodigoDesde(String jobId, int desde) async {
    final consulta = desde > 0 ? '?desde=$desde' : '';
    final resposta = await _http.get('/gerar-codigo/status/${Uri.encodeComponent(jobId)}$consulta');
    if (resposta.statusCode == 200) {
      return StatusGeracaoCodigo.fromJson(corpoComoMapa(resposta));
    }
    if (resposta.statusCode == 404) throw GeracaoExpiradaException();
    throw erroDaResposta(resposta, padrao: 'Erro ao consultar o andamento da geração de código.');
  }
}
