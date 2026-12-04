// Serviço da refatoração de código com IA (backend: POST
// /codigo/:documentoId/refatoracao e /refatoracao/:sessaoId/...).
//
// Cada pedido roda no servidor (a IA analisa e reescreve os arquivos) e o app
// acompanha por polling até ele parar: proposta pronta, conflito com regra de
// negócio, recusa ou erro.
//
// Como no CodigoApi: [RefatoracaoApi] é a interface usada pela tela, com o
// polling concreto ([acompanharPedido]); o fake de teste implementa só o
// acesso ao backend. [RefatoracaoService] é a implementação HTTP.

import 'package:fabrica_software_app/models/refatoracao.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/resposta_http.dart';
import 'package:fabrica_software_app/utils/cancelamento_polling.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';
import 'package:http/http.dart' as http;

/// Erro das rotas da refatoração, com o `codigo` do backend (ex.:
/// sessao_nao_encontrada, pedido_em_andamento, proposta_desatualizada).
class RefatoracaoException extends ApiException {
  final String? codigo;

  RefatoracaoException(String message, {int? statusCode, this.codigo}) : super(message, statusCode);

  /// A sessão expirou (2 h sem uso) ou o servidor reiniciou.
  bool get sessaoPerdida => codigo == 'sessao_nao_encontrada';
}

/// "Aceitar" de uma proposta: tudo, ou por arquivo (todos os trechos ou só
/// alguns índices).
class SelecaoProposta {
  final bool tudo;
  final Map<String, List<int>?> porArquivo;

  const SelecaoProposta.tudo()
      : tudo = true,
        porArquivo = const {};

  /// `null` num arquivo = o arquivo inteiro.
  const SelecaoProposta.arquivos(this.porArquivo) : tudo = false;

  Object toJson() => tudo
      ? 'tudo'
      : {for (final e in porArquivo.entries) e.key: e.value ?? 'tudo'};
}

abstract class RefatoracaoApi {
  const RefatoracaoApi();

  Future<SessaoRefatoracao> abrir(int documentoId);
  Future<ConteudoArquivoSessao> lerArquivo(String sessaoId, String caminho);
  Future<PedidoRefatoracao> pedir(String sessaoId, String texto);
  Future<PedidoRefatoracao> statusPedido(String sessaoId, String pedidoId);
  Future<PedidoRefatoracao> confirmarRegras(String sessaoId, String pedidoId);
  Future<PedidoRefatoracao> cancelarPedido(String sessaoId, String pedidoId);
  Future<EstadoRefatoracao> aplicarProposta(String sessaoId, String propostaId, SelecaoProposta selecao);
  Future<void> recusarProposta(String sessaoId, String propostaId);

  /// Edita/cria ([conteudo]) ou remove ([remover]) um arquivo à mão.
  Future<EstadoRefatoracao> edicaoManual(
    String sessaoId, {
    required String caminho,
    String? conteudo,
    bool remover = false,
    String? titulo,
  });

  Future<ResultadoRefatoracao> concluir(String sessaoId, {required bool publicar});
  Future<void> descartar(String sessaoId);

  /// Envia ao GitHub as mudanças salvas sem enviar desta versão (um commit
  /// por mudança, em ordem). Sem sessão aberta.
  Future<ResultadoRefatoracao> enviarPendentes(int documentoId) =>
      throw UnimplementedError('enviarPendentes');

  Duration get intervaloPolling => const Duration(seconds: 2);

  /// Um pedido reescreve até 12 arquivos; passado isso, algo travou.
  Duration get tempoLimite => const Duration(minutes: 15);

  /// Consulta o pedido até ele parar (qualquer status fora de "em andamento").
  /// [aoMudar] recebe cada status intermediário (analisando, reescrevendo).
  Future<PedidoRefatoracao> acompanharPedido(
    String sessaoId,
    PedidoRefatoracao pedido, {
    void Function(PedidoRefatoracao pedido)? aoMudar,
    CancelamentoPolling? cancelamento,
  }) async {
    final limite = DateTime.now().add(tempoLimite);
    var atual = pedido;
    var falhas = 0;
    while (atual.status.emAndamento) {
      if (cancelamento != null) {
        await cancelamento.esperar(intervaloPolling);
        if (cancelamento.cancelado) return atual;
      } else {
        await Future<void>.delayed(intervaloPolling);
      }
      if (DateTime.now().isAfter(limite)) {
        throw ApiException('A IA está demorando demais para responder. Tente de novo.');
      }
      try {
        final novo = await statusPedido(sessaoId, pedido.id);
        falhas = 0;
        if (novo.status != atual.status) aoMudar?.call(novo);
        atual = novo;
      } on RefatoracaoException {
        rethrow;
      } catch (erro) {
        // Rede instável: tenta mais algumas vezes antes de desistir.
        if (++falhas >= 5) rethrow;
      }
    }
    return atual;
  }
}

class RefatoracaoService extends RefatoracaoApi {
  final BaseApiService _http;

  @override
  final Duration intervaloPolling;

  RefatoracaoService({BaseApiService? http, this.intervaloPolling = const Duration(seconds: 2)})
      : _http = http ?? BaseApiService('');

  String _sessao(String sessaoId) => '/refatoracao/${Uri.encodeComponent(sessaoId)}';

  RefatoracaoException _erro(http.Response resposta, String padrao) {
    final corpo = decodificarCorpo(resposta);
    final codigo = lerTextoOpcional(lerMapa(corpo)?['codigo']);
    final mensagem = mensagemDoCorpo(corpo) ??
        mensagemPadraoDoStatus(resposta.statusCode,
            padrao: padrao, naoEncontrado: 'A refatoração expirou ou não existe. Abra de novo.');
    return RefatoracaoException(mensagem, statusCode: resposta.statusCode, codigo: codigo);
  }

  Map<String, dynamic> _ok(http.Response resposta, String padrao) {
    if (respostaOk(resposta)) return corpoComoMapa(resposta);
    throw _erro(resposta, padrao);
  }

  @override
  Future<SessaoRefatoracao> abrir(int documentoId) async {
    final resposta = await _http.post('/codigo/$documentoId/refatoracao', <String, dynamic>{});
    return SessaoRefatoracao.fromJson(_ok(resposta, 'Não foi possível abrir a refatoração.'));
  }

  @override
  Future<ConteudoArquivoSessao> lerArquivo(String sessaoId, String caminho) async {
    final resposta = await _http.get('${_sessao(sessaoId)}/arquivo?caminho=${Uri.encodeQueryComponent(caminho)}');
    return ConteudoArquivoSessao.fromJson(_ok(resposta, 'Não foi possível abrir o arquivo.'));
  }

  @override
  Future<PedidoRefatoracao> pedir(String sessaoId, String texto) async {
    final resposta = await _http.post('${_sessao(sessaoId)}/pedidos', {'texto': texto});
    return PedidoRefatoracao.fromJson(_ok(resposta, 'Não foi possível enviar o pedido.'));
  }

  @override
  Future<PedidoRefatoracao> statusPedido(String sessaoId, String pedidoId) async {
    final resposta = await _http.get('${_sessao(sessaoId)}/pedidos/${Uri.encodeComponent(pedidoId)}');
    return PedidoRefatoracao.fromJson(_ok(resposta, 'Não foi possível consultar o pedido.'));
  }

  @override
  Future<PedidoRefatoracao> confirmarRegras(String sessaoId, String pedidoId) async {
    final resposta =
        await _http.post('${_sessao(sessaoId)}/pedidos/${Uri.encodeComponent(pedidoId)}/confirmar-regras', {});
    return PedidoRefatoracao.fromJson(_ok(resposta, 'Não foi possível alterar as regras.'));
  }

  @override
  Future<PedidoRefatoracao> cancelarPedido(String sessaoId, String pedidoId) async {
    final resposta = await _http.post('${_sessao(sessaoId)}/pedidos/${Uri.encodeComponent(pedidoId)}/cancelar', {});
    return PedidoRefatoracao.fromJson(_ok(resposta, 'Não foi possível cancelar o pedido.'));
  }

  @override
  Future<EstadoRefatoracao> aplicarProposta(String sessaoId, String propostaId, SelecaoProposta selecao) async {
    final resposta = await _http.post(
      '${_sessao(sessaoId)}/propostas/${Uri.encodeComponent(propostaId)}/aplicar',
      {'selecao': selecao.toJson()},
    );
    return EstadoRefatoracao.fromJson(_ok(resposta, 'Não foi possível aplicar as mudanças.'));
  }

  @override
  Future<void> recusarProposta(String sessaoId, String propostaId) async {
    final resposta = await _http.post('${_sessao(sessaoId)}/propostas/${Uri.encodeComponent(propostaId)}/recusar', {});
    _ok(resposta, 'Não foi possível recusar a proposta.');
  }

  @override
  Future<EstadoRefatoracao> edicaoManual(
    String sessaoId, {
    required String caminho,
    String? conteudo,
    bool remover = false,
    String? titulo,
  }) async {
    final resposta = await _http.post('${_sessao(sessaoId)}/edicao-manual', {
      'caminho': caminho,
      if (remover) 'remover': true else 'conteudo': conteudo ?? '',
      if (titulo != null && titulo.trim().isNotEmpty) 'titulo': titulo.trim(),
    });
    return EstadoRefatoracao.fromJson(_ok(resposta, 'Não foi possível salvar a edição.'));
  }

  @override
  Future<ResultadoRefatoracao> concluir(String sessaoId, {required bool publicar}) async {
    final resposta = await _http.post('${_sessao(sessaoId)}/concluir', {'publicar': publicar});
    return ResultadoRefatoracao.fromJson(_ok(resposta, 'Não foi possível concluir a refatoração.'));
  }

  @override
  Future<ResultadoRefatoracao> enviarPendentes(int documentoId) async {
    final resposta = await _http.post('/refatoracao/documento/$documentoId/enviar-pendentes', const <String, dynamic>{});
    return ResultadoRefatoracao.fromJson(_ok(resposta, 'Não foi possível enviar os commits ao GitHub.'));
  }

  @override
  Future<void> descartar(String sessaoId) async {
    final resposta = await _http.deleteByPath(_sessao(sessaoId));
    // Já expirada: nada a descartar.
    if (resposta.statusCode == 404 || respostaOk(resposta)) return;
    throw _erro(resposta, 'Não foi possível descartar a refatoração.');
  }
}
