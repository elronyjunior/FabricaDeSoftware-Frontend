import 'package:flutter/painting.dart';

// Destaque de sintaxe leve para o visualizador de código gerado pela IA.
//
// Não é um parser: uma única expressão regular separa comentários, strings,
// números, anotações e palavras-chave (um conjunto comum às linguagens mais
// geradas: JS/TS, Dart, Java, Kotlin, C#, Go, Python, SQL...). Linguagens sem
// regra (Markdown, texto puro) ficam sem cor. É só para leitura: o texto de
// cada trecho é exatamente o do arquivo (o "Copiar" não é afetado).

/// Acima disto o arquivo é exibido sem cores (evita travar a interface).
const int limiteCaracteresDestaque = 60000;

/// Cores do destaque, pensadas para o fundo azul-escuro do bloco de código.
class CoresSintaxe {
  CoresSintaxe._();
  static const texto = Color(0xFFE5E7EB);
  static const comentario = Color(0xFF8A8FB3);
  static const string = Color(0xFF9BE3B0);
  static const numero = Color(0xFF7CC4FF);
  static const palavraChave = Color(0xFFFF9A52);
  static const anotacao = Color(0xFFFFD27A);
}

enum _Familia { cLike, hash, sql, marcacao, json, nenhuma }

const _porLinguagem = <String, _Familia>{
  'javascript': _Familia.cLike,
  'js': _Familia.cLike,
  'jsx': _Familia.cLike,
  'typescript': _Familia.cLike,
  'ts': _Familia.cLike,
  'tsx': _Familia.cLike,
  'dart': _Familia.cLike,
  'java': _Familia.cLike,
  'kotlin': _Familia.cLike,
  'kt': _Familia.cLike,
  'c': _Familia.cLike,
  'cpp': _Familia.cLike,
  'c++': _Familia.cLike,
  'csharp': _Familia.cLike,
  'c#': _Familia.cLike,
  'cs': _Familia.cLike,
  'go': _Familia.cLike,
  'rust': _Familia.cLike,
  'rs': _Familia.cLike,
  'swift': _Familia.cLike,
  'php': _Familia.cLike,
  'scala': _Familia.cLike,
  'css': _Familia.cLike,
  'scss': _Familia.cLike,
  'less': _Familia.cLike,
  'prisma': _Familia.cLike,
  'graphql': _Familia.hash,
  'python': _Familia.hash,
  'py': _Familia.hash,
  'ruby': _Familia.hash,
  'rb': _Familia.hash,
  'shell': _Familia.hash,
  'bash': _Familia.hash,
  'sh': _Familia.hash,
  'yaml': _Familia.hash,
  'yml': _Familia.hash,
  'toml': _Familia.hash,
  'dockerfile': _Familia.hash,
  'docker': _Familia.hash,
  'makefile': _Familia.hash,
  'ini': _Familia.hash,
  'env': _Familia.hash,
  'dotenv': _Familia.hash,
  'r': _Familia.hash,
  'sql': _Familia.sql,
  'postgresql': _Familia.sql,
  'plpgsql': _Familia.sql,
  'mysql': _Familia.sql,
  'lua': _Familia.sql,
  'html': _Familia.marcacao,
  'xml': _Familia.marcacao,
  'svg': _Familia.marcacao,
  'vue': _Familia.marcacao,
  'json': _Familia.json,
  'jsonc': _Familia.json,
};

const _porExtensao = <String, String>{
  'mjs': 'js',
  'cjs': 'js',
  'h': 'c',
  'hpp': 'cpp',
  'cc': 'cpp',
  'gradle': 'java',
  'kts': 'kotlin',
  'htm': 'html',
};

_Familia _familia(String? linguagem, String? caminho) {
  final ling = linguagem?.trim().toLowerCase();
  if (ling != null && _porLinguagem.containsKey(ling)) return _porLinguagem[ling]!;

  final nome = (caminho ?? '').split('/').last.toLowerCase();
  if (nome == 'dockerfile' || nome == 'makefile' || nome.startsWith('.env')) return _Familia.hash;
  final ponto = nome.lastIndexOf('.');
  if (ponto < 0) return _Familia.nenhuma;
  var ext = nome.substring(ponto + 1);
  ext = _porExtensao[ext] ?? ext;
  return _porLinguagem[ext] ?? _Familia.nenhuma;
}

const _palavrasChave = <String>{
  // JS/TS/Dart/Java/Kotlin/C#/Go/Rust/Swift/PHP
  'abstract', 'as', 'async', 'await', 'break', 'case', 'catch', 'class', 'const',
  'continue', 'default', 'delete', 'do', 'else', 'enum', 'export', 'extends',
  'false', 'final', 'finally', 'for', 'from', 'fun', 'func', 'function', 'get',
  'if', 'implements', 'import', 'in', 'instanceof', 'interface', 'is', 'late',
  'let', 'new', 'null', 'nil', 'of', 'override', 'package', 'private',
  'protected', 'public', 'required', 'return', 'set', 'static', 'struct',
  'super', 'switch', 'this', 'throw', 'throws', 'true', 'try', 'type',
  'typeof', 'undefined', 'val', 'var', 'void', 'while', 'with', 'yield',
  'namespace', 'using', 'readonly', 'declare', 'module', 'require', 'impl',
  'pub', 'fn', 'mut', 'match', 'use', 'where', 'go', 'defer', 'chan', 'map',
  'select', 'range', 'dynamic', 'factory', 'mixin', 'part', 'show', 'hide',
  // Python/Ruby/Shell
  'def', 'elif', 'except', 'global', 'lambda', 'nonlocal', 'not', 'and', 'or',
  'pass', 'raise', 'None', 'True', 'False', 'self', 'end', 'then', 'fi',
  'done', 'echo',
};

// SQL é comparado em minúsculas (é comum vir em maiúsculas).
const _palavrasSql = <String>{
  'select', 'from', 'where', 'insert', 'into', 'values', 'update', 'set',
  'delete', 'create', 'table', 'alter', 'drop', 'add', 'primary', 'key',
  'foreign', 'references', 'not', 'null', 'unique', 'default', 'index', 'on',
  'join', 'left', 'right', 'inner', 'outer', 'group', 'by', 'order', 'having',
  'limit', 'offset', 'and', 'or', 'as', 'in', 'is', 'exists', 'distinct',
  'returning', 'cascade', 'constraint', 'check', 'serial', 'bigserial',
  'integer', 'int', 'bigint', 'varchar', 'text', 'boolean', 'timestamp',
  'date', 'numeric', 'decimal', 'true', 'false', 'begin', 'commit',
  'rollback', 'if', 'then', 'else', 'end', 'case', 'when', 'function',
  'returns', 'language', 'declare', 'trigger', 'view', 'with', 'union', 'all',
  'local', 'return', 'nil',
};

final _expressoes = <_Familia, RegExp>{
  _Familia.cLike: RegExp(
    r'(?<c>//[^\n]*|/\*[\s\S]*?(?:\*/|$))'
    r'|(?<s>"(?:\\.|[^"\\\n])*"?|' r"'(?:\\.|[^'\\\n])*'?" r'|`(?:\\[\s\S]|[^`\\])*`?)'
    r'|(?<a>@[A-Za-z_]\w*)'
    r'|(?<n>\b(?:0x[0-9A-Fa-f]+|\d+(?:\.\d+)?)\b)'
    r'|(?<w>\b[A-Za-z_]\w*\b)',
  ),
  _Familia.hash: RegExp(
    r'(?<s>"""[\s\S]*?(?:"""|$)|' r"'''[\s\S]*?(?:'''|$)|" r'"(?:\\.|[^"\\\n])*"?|' r"'(?:\\.|[^'\\\n])*'?)"
    r'|(?<c>#[^\n]*)'
    r'|(?<a>@[A-Za-z_]\w*)'
    r'|(?<n>\b\d+(?:\.\d+)?\b)'
    r'|(?<w>\b[A-Za-z_]\w*\b)',
  ),
  _Familia.sql: RegExp(
    r'(?<c>--[^\n]*|/\*[\s\S]*?(?:\*/|$))'
    r"|(?<s>'(?:''|[^'])*'?)"
    r'|(?<n>\b\d+(?:\.\d+)?\b)'
    r'|(?<w>\b[A-Za-z_]\w*\b)',
  ),
  _Familia.marcacao: RegExp(
    r'(?<c><!--[\s\S]*?(?:-->|$))'
    r'|(?<s>"[^"\n]*"?|' r"'[^'\n]*'?)"
    r'|(?<w></?[A-Za-z][\w:-]*)',
  ),
  _Familia.json: RegExp(
    r'(?<s>"(?:\\.|[^"\\\n])*"?)'
    r'|(?<n>-?\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b)'
    r'|(?<w>\b(?:true|false|null)\b)',
  ),
};

/// Trechos coloridos de [codigo]. Devolve null quando não há regra para a
/// linguagem ou o arquivo é grande demais (o chamador mostra texto puro).
List<TextSpan>? destacarSintaxe(String codigo, {String? linguagem, String? caminho}) {
  if (codigo.isEmpty || codigo.length > limiteCaracteresDestaque) return null;
  final familia = _familia(linguagem, caminho);
  final expressao = _expressoes[familia];
  if (expressao == null) return null;

  final trechos = <TextSpan>[];
  var posicao = 0;

  void simples(int ate) {
    if (ate > posicao) trechos.add(TextSpan(text: codigo.substring(posicao, ate)));
  }

  for (final m in expressao.allMatches(codigo)) {
    if (m.end == m.start) continue;
    final texto = m.group(0)!;
    TextStyle? estilo;
    if (_temGrupo(m, 'c')) {
      estilo = const TextStyle(color: CoresSintaxe.comentario, fontStyle: FontStyle.italic);
    } else if (_temGrupo(m, 's')) {
      estilo = const TextStyle(color: CoresSintaxe.string);
    } else if (_temGrupo(m, 'a')) {
      estilo = const TextStyle(color: CoresSintaxe.anotacao);
    } else if (_temGrupo(m, 'n')) {
      estilo = const TextStyle(color: CoresSintaxe.numero);
    } else if (_temGrupo(m, 'w')) {
      final ehChave = switch (familia) {
        _Familia.sql => _palavrasSql.contains(texto.toLowerCase()),
        _Familia.marcacao || _Familia.json => true,
        _ => _palavrasChave.contains(texto),
      };
      if (ehChave) estilo = const TextStyle(color: CoresSintaxe.palavraChave);
    }
    if (estilo == null) continue; // identificador comum: fica no trecho simples
    simples(m.start);
    trechos.add(TextSpan(text: texto, style: estilo));
    posicao = m.end;
  }
  simples(codigo.length);
  return trechos;
}

/// Nem toda expressão tem todos os grupos (namedGroup lança se não existir).
bool _temGrupo(RegExpMatch m, String nome) => m.groupNames.contains(nome) && m.namedGroup(nome) != null;
