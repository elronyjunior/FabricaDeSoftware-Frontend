import 'package:fabrica_software_app/models/codigo_fonte.dart' show arquivoUrlAbrivel;
import 'package:url_launcher/url_launcher.dart';

/// Abre uma URL fora do app. Injetável nos widgets para os testes não
/// dependerem do plugin url_launcher.
typedef AbrirUrlExterna = Future<bool> Function(Uri url);

/// Implementação padrão: navegador externo.
Future<bool> abrirUrlExterna(Uri url) async {
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Abre [url] só se ela for http/https (ver [arquivoUrlAbrivel]); marcadores
/// como `codigo-fonte://pendente` nunca chegam ao url_launcher.
/// Devolve true se a URL foi aberta.
Future<bool> abrirUrlSegura(String? url, {AbrirUrlExterna? abrir}) async {
  if (!arquivoUrlAbrivel(url)) return false;
  final executar = abrir ?? abrirUrlExterna;
  return executar(Uri.parse(url!.trim()));
}
