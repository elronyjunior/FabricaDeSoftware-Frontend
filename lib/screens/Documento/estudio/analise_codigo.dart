import 'package:fabrica_software_app/models/codigo_fonte.dart';

/// O que o estúdio mostra além do código, conforme o tipo do projeto.
enum VisualizacaoProjeto {
  /// Web e híbrido: prévia no navegador, com tamanhos de tela.
  web,

  /// Mobile: prévia num celular (troca para tablet).
  mobile,

  /// Desktop: prévia numa janela larga.
  desktop,

  /// API: não tem tela; mostra as rotas (endpoints) encontradas.
  api,

  /// IA, dados e outros: visão geral (arquitetura, camadas, README).
  geral,
}

String _normalizar(String t) => t
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[áàâã]'), 'a')
    .replaceAll(RegExp('[éê]'), 'e')
    .replaceAll('í', 'i')
    .replaceAll(RegExp('[óôõ]'), 'o')
    .replaceAll('ú', 'u');

/// Tipo do projeto (texto livre do cadastro) para a visualização.
VisualizacaoProjeto visualizacaoDoTipo(String? tipo) {
  final t = _normalizar(tipo ?? '');
  if (t.isEmpty) return VisualizacaoProjeto.geral;
  if (t.contains('hibrid') || t.contains('web') || t.contains('site') ||
      t.contains('pwa') || t.contains('landing') || t.contains('e-commerce')) {
    return VisualizacaoProjeto.web;
  }
  if (t.contains('mobile') || t.contains('app') || t.contains('android') ||
      t.contains('ios') || t.contains('celular')) {
    return VisualizacaoProjeto.mobile;
  }
  if (t.contains('desktop')) return VisualizacaoProjeto.desktop;
  if (t.contains('api') || t.contains('backend') || t.contains('back-end') ||
      t.contains('servico') || t.contains('microsservic')) {
    return VisualizacaoProjeto.api;
  }
  return VisualizacaoProjeto.geral;
}

bool temPrevia(VisualizacaoProjeto v) =>
    v == VisualizacaoProjeto.web ||
    v == VisualizacaoProjeto.mobile ||
    v == VisualizacaoProjeto.desktop;

// ------------------------------------------------------------------ Rotas

/// Uma rota da API encontrada no código.
class EndpointEncontrado {
  const EndpointEncontrado(this.metodo, this.caminho, this.arquivo, this.linha);
  final String metodo;
  final String caminho;
  final String arquivo;
  final int linha;
}

final _padroesRota = <RegExp>[
  // Express / Koa / shelf_router / Fastify: app.get('/x', ...)
  RegExp(r'''\b(?:app|router|rotas|routes|server|api)\s*\.\s*(get|post|put|patch|delete)\s*\(\s*['"`]([^'"`]+)['"`]''',
      caseSensitive: false),
  // FastAPI / APIRouter: @app.get("/x")
  RegExp(r'''@\w+\s*\.\s*(get|post|put|patch|delete)\s*\(\s*['"]([^'"]+)['"]''',
      caseSensitive: false),
  // Spring: @GetMapping("/x") ou @GetMapping(value = "/x")
  RegExp(r'''@(Get|Post|Put|Patch|Delete)Mapping\s*\(\s*(?:value\s*=\s*|path\s*=\s*)?"([^"]+)"'''),
  // ASP.NET: [HttpGet("x")]
  RegExp(r'''\[Http(Get|Post|Put|Patch|Delete)\s*\(\s*"([^"]+)"'''),
];

// Flask: @app.route('/x', methods=['GET', 'POST'])
final _flask = RegExp(
    r'''@\w+\.route\(\s*['"]([^'"]+)['"](?:[^)]*methods\s*=\s*\[([^\]]*)\])?''');

/// Rotas declaradas nos arquivos gerados (Express, shelf_router, FastAPI,
/// Flask, Spring e ASP.NET). Sem repetir método + caminho.
List<EndpointEncontrado> extrairEndpoints(List<ArquivoCodigo> arquivos) {
  final vistos = <String>{};
  final lista = <EndpointEncontrado>[];
  void add(String metodo, String caminho, ArquivoCodigo a, int linha) {
    final m = metodo.toUpperCase();
    final c = caminho.trim();
    if (c.isEmpty) return;
    if (vistos.add('$m $c')) lista.add(EndpointEncontrado(m, c, a.caminho, linha));
  }

  for (final a in arquivos) {
    if (a.falhou || a.conteudo.isEmpty) continue;
    final caminho = a.caminho.toLowerCase();
    if (caminho.contains('test') || caminho.endsWith('.md')) continue;
    final linhas = a.conteudo.split('\n');
    for (var i = 0; i < linhas.length; i++) {
      final l = linhas[i];
      for (final p in _padroesRota) {
        for (final m in p.allMatches(l)) {
          add(m.group(1)!, m.group(2)!, a, i + 1);
        }
      }
      final f = _flask.firstMatch(l);
      if (f != null) {
        final metodos = (f.group(2) ?? "'GET'")
            .split(',')
            .map((x) => x.replaceAll(RegExp('''['"\\s]'''), ''))
            .where((x) => x.isNotEmpty);
        for (final metodo in metodos) {
          add(metodo, f.group(1)!, a, i + 1);
        }
      }
    }
  }
  const ordem = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'];
  lista.sort((a, b) {
    final c = a.caminho.compareTo(b.caminho);
    if (c != 0) return c;
    return ordem.indexOf(a.metodo).compareTo(ordem.indexOf(b.metodo));
  });
  return lista;
}

// ------------------------------------------------------------------ Prévia

/// Resultado da montagem da prévia.
class PreviaMontada {
  const PreviaMontada({this.html, this.arquivo, this.motivo});

  /// Página pronta para o iframe (CSS e JS do projeto embutidos).
  final String? html;

  /// index.html usado.
  final String? arquivo;

  /// Por que não deu para montar (precisa compilar, não tem index.html...).
  final String? motivo;
}

String _juntar(String pasta, String relativo) {
  if (relativo.startsWith('/')) relativo = relativo.substring(1);
  final partes = <String>[
    if (pasta.isNotEmpty) ...pasta.split('/'),
    ...relativo.split('/'),
  ];
  final saida = <String>[];
  for (final p in partes) {
    if (p.isEmpty || p == '.') continue;
    if (p == '..') {
      if (saida.isNotEmpty) saida.removeLast();
    } else {
      saida.add(p);
    }
  }
  return saida.join('/');
}

/// Monta a prévia a partir do index.html gerado, embutindo os arquivos CSS e
/// JS que ele referencia. Projetos que precisam ser compilados (Flutter,
/// React/Vite, Angular...) não têm prévia sem o back (ver md).
PreviaMontada montarPrevia(List<ArquivoCodigo> arquivos) {
  final porCaminho = {for (final a in arquivos) a.caminho: a};
  final candidatos = arquivos
      .where((a) =>
          !a.falhou &&
          a.caminho.toLowerCase().endsWith('index.html') &&
          !a.caminho.contains('node_modules'))
      .toList()
    ..sort((a, b) => '/'.allMatches(a.caminho).length
        .compareTo('/'.allMatches(b.caminho).length));
  if (candidatos.isEmpty) {
    return const PreviaMontada(
        motivo: 'O código gerado não tem uma página HTML pronta para abrir.');
  }
  final indice = candidatos.first;
  var html = indice.conteudo;
  final precisaCompilar = RegExp(
          r'flutter_bootstrap\.js|main\.dart\.js|type\s*=\s*"module"[^>]*src\s*=\s*"[^"]*\.(tsx|ts|jsx)"|<app-root|ng-version',
          caseSensitive: false)
      .hasMatch(html);
  if (precisaCompilar) {
    return PreviaMontada(
      arquivo: indice.caminho,
      motivo: 'Este projeto precisa ser compilado para rodar (ex.: Flutter, '
          'React ou Angular). A prévia ao vivo depende do servidor.',
    );
  }
  final pasta = indice.pasta;
  html = html.replaceAllMapped(
      RegExp(r'''<link\b[^>]*rel\s*=\s*["']stylesheet["'][^>]*>''',
          caseSensitive: false), (m) {
    final href = RegExp(r'''href\s*=\s*["']([^"']+)["']''').firstMatch(m[0]!);
    final alvo = href == null ? null : porCaminho[_juntar(pasta, href.group(1)!)];
    return alvo == null ? m[0]! : '<style>\n${alvo.conteudo}\n</style>';
  });
  html = html.replaceAllMapped(
      RegExp(r'''<script\b([^>]*)\bsrc\s*=\s*["']([^"']+)["']([^>]*)>\s*</script>''',
          caseSensitive: false), (m) {
    final alvo = porCaminho[_juntar(pasta, m[2]!)];
    if (alvo == null) return m[0]!;
    final atributos = '${m[1]} ${m[3]}'.trim();
    return '<script${atributos.isEmpty ? '' : ' $atributos'}>\n${alvo.conteudo}\n</script>';
  });
  return PreviaMontada(html: html, arquivo: indice.caminho);
}
