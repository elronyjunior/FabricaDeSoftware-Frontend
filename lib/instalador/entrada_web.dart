import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;

import '../config/api_config.dart';

/// Na web não há instalador. Só lê o `configuracao.json` publicado junto do
/// site (o assistente grava nele o endereço da API criada na AWS). Sem o
/// arquivo, fica o endereço do build (--dart-define=API_URL).
Future<bool> iniciarInstalador(
    List<String> args, void Function() abrirApp) async {
  try {
    final base = Uri.parse(web.document.baseURI);
    final resp = await http
        .get(base.resolve('configuracao.json'))
        .timeout(const Duration(seconds: 3));
    if (resp.statusCode == 200) {
      final m = jsonDecode(resp.body);
      if (m is Map && m['apiUrl'] is String) {
        ApiConfig.definir(m['apiUrl'] as String);
      }
    }
  } catch (_) {}
  return false;
}
