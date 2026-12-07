import 'dart:async';
import 'dart:io';

enum SituacaoPasso { pendente, rodando, ok, erro }

/// Uma etapa da instalação ou da desinstalação, mostrada na lista do
/// assistente. Toda etapa pode ser repetida sem estragar o que já foi feito.
class Passo {
  Passo(this.titulo, this.acao, {this.demora});

  final String titulo;
  final Future<void> Function() acao;

  /// Aviso de tempo (ex.: "10 a 20 min").
  final String? demora;

  SituacaoPasso situacao = SituacaoPasso.pendente;

  /// Mensagem de erro ou observação ao terminar.
  String? detalhe;
}

/// Espera a API responder. Uma rota protegida chamada sem token tem que
/// devolver 401 (mesmo critério do health check do ALB).
Future<bool> apiRespondendo(String apiUrl,
    {Duration limite = const Duration(minutes: 2),
    void Function(String)? log}) async {
  final fim = DateTime.now().add(limite);
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  var tentativa = 0;
  try {
    while (DateTime.now().isBefore(fim)) {
      tentativa++;
      try {
        final req = await cliente.getUrl(Uri.parse('$apiUrl/projetos'));
        final resp = await req.close().timeout(const Duration(seconds: 10));
        await resp.drain<void>();
        if (resp.statusCode == 401) return true;
        log?.call('API respondeu ${resp.statusCode}, aguardando...');
      } catch (_) {
        if (tentativa % 6 == 1) log?.call('API ainda não responde, aguardando...');
      }
      await Future<void>.delayed(const Duration(seconds: 5));
    }
    return false;
  } finally {
    cliente.close(force: true);
  }
}
