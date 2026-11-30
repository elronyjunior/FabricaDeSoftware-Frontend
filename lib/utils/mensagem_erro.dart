import 'dart:async';

import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:http/http.dart' as http;

/// Mensagem amigável (pt-BR) para exibir ao usuário a partir de qualquer erro.
///
/// ApiException já carrega a mensagem do backend; falhas de rede e timeouts
/// ganham texto próprio; o resto cai em [padrao] (nunca mostra "Exception: ...").
String mensagemDeErro(Object erro, {String padrao = 'Ocorreu um erro inesperado. Tente novamente.'}) {
  if (erro is ApiException) {
    final mensagem = erro.message.trim();
    return mensagem.isEmpty ? padrao : mensagem;
  }
  if (erro is TimeoutException) {
    return 'A operação demorou mais do que o esperado. Tente novamente.';
  }
  if (erro is http.ClientException) {
    return 'Não foi possível conectar ao servidor. Verifique sua conexão e tente novamente.';
  }
  return padrao;
}
