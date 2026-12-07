/// Configuração única da API (antes havia uma cópia em services/).
class ApiConfig {
  /// Endereço padrão da API. No dia a dia é o backend local; no build
  /// publicado (ex.: AWS) passe outro com --dart-define=API_URL=/api.
  static const String padrao = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:3000/api',
  );

  /// Endereço em uso. Começa no [padrao] e pode ser trocado ao abrir o app:
  /// no desktop, pelo assistente de instalação; na web, pelo
  /// `configuracao.json` publicado junto do site.
  static String baseUrl = padrao;

  /// Troca o endereço da API (sem a barra no final).
  static void definir(String url) {
    var u = url.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    if (u.isNotEmpty) baseUrl = u;
  }

  static Map<String, String> getAuthHeaders(String? token) {
    final headers = {
      'Content-Type': 'application/json',
    };

    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  // Endpoints
  static const String usuarios = '/usuarios';
  static const String clientes = '/clientes';
  static const String enderecos = '/enderecos';
  static const String projetos = '/projetos';
  static const String recursos = '/recursos';
  static const String tecnologias = '/tecnologias';
  static const String contribuidores = '/contribuidores';
  static const String requisitos = '/requisitos';
  static const String documentos = '/documentos';
  static const String treinamentos = '/treinamentos';
  static const String testes = '/testes';
  static const String logs = '/logs';

  // Endpoints de relacionamentos
  static const String recursosProjeto = '/recursos-projeto';
  static const String tecnologiasProjeto = '/tecnologias-projeto';
  static const String contribuidoresProjeto = '/contribuidores-projeto';
  static const String requisitosProjeto = '/requisitos-projeto';
}
