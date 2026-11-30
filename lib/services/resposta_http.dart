// Helpers para ler respostas HTTP "cruas" (http.Response) dos serviços novos.
//
// O BaseApiService.handleResponse descarta o corpo dos erros 409/412/502 e
// perde o campo `codigo`, por isso os serviços de geração de código e de
// GitHub usam get/post/deleteByPath (que devolvem http.Response) e leem o
// corpo com estes helpers.

import 'dart:convert';

import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';
import 'package:http/http.dart' as http;

/// Decodifica o corpo (sempre como UTF-8, igual ao restante do app) como
/// JSON. Devolve null se o corpo é vazio ou não é JSON válido.
Object? decodificarCorpo(http.Response resposta) {
  if (resposta.bodyBytes.isEmpty) return null;
  try {
    return jsonDecode(utf8.decode(resposta.bodyBytes, allowMalformed: true));
  } catch (_) {
    return null;
  }
}

/// Corpo como objeto JSON; lança ApiException se não for um objeto.
Map<String, dynamic> corpoComoMapa(http.Response resposta) {
  final mapa = lerMapa(decodificarCorpo(resposta));
  if (mapa == null) {
    throw ApiException('Resposta inválida do servidor.', resposta.statusCode);
  }
  return mapa;
}

/// Mensagem de erro do corpo (`message` ou `error`), se houver.
String? mensagemDoCorpo(Object? corpo) {
  final mapa = lerMapa(corpo);
  if (mapa == null) return null;
  return lerTextoOpcional(mapa['message']) ?? lerTextoOpcional(mapa['error']);
}

/// Mensagem padrão (pt-BR) para um status HTTP de erro.
String mensagemPadraoDoStatus(int status, {String padrao = 'Erro na requisição.', String? naoEncontrado}) {
  if (status == 401) return 'Não autorizado. Faça login novamente.';
  if (status == 403) return 'Sem permissão para acessar este recurso.';
  if (status == 404) return naoEncontrado ?? 'Recurso não encontrado.';
  if (status >= 500) return 'Erro interno do servidor.';
  return padrao;
}

/// Transforma uma resposta de erro em ApiException, preferindo a mensagem
/// que o backend enviou.
ApiException erroDaResposta(
  http.Response resposta, {
  String padrao = 'Erro na requisição.',
  String? naoEncontrado,
}) {
  final mensagem = mensagemDoCorpo(decodificarCorpo(resposta)) ??
      mensagemPadraoDoStatus(resposta.statusCode, padrao: padrao, naoEncontrado: naoEncontrado);
  return ApiException(mensagem, resposta.statusCode);
}

/// true para respostas 2xx.
bool respostaOk(http.Response resposta) => resposta.statusCode >= 200 && resposta.statusCode < 300;
