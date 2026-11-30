import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Resposta JSON (UTF-8) para o MockClient.
http.Response respostaJson(int status, Object? corpo) {
  return http.Response(
    jsonEncode(corpo),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

/// Roda [corpo] com todas as chamadas `http.get/post/...` (inclusive as do
/// BaseApiService) desviadas para [handler], sem rede.
Future<T> comHttpFalso<T>(MockClientHandler handler, Future<T> Function() corpo) {
  return http.runWithClient(corpo, () => MockClient(handler));
}

/// Simula um usuário logado: o AuthService lê o token das SharedPreferences.
void simularUsuarioLogado({String token = 'token-de-teste'}) {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({'auth_token': token});
}

/// Corpo JSON de uma requisição capturada.
Map<String, dynamic> corpoDaRequisicao(http.Request requisicao) {
  return jsonDecode(utf8.decode(requisicao.bodyBytes)) as Map<String, dynamic>;
}
