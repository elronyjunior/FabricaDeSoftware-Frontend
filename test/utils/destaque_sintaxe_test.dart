import 'package:fabrica_software_app/utils/destaque_sintaxe.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

String _texto(List<TextSpan> trechos) => trechos.map((t) => t.text).join();

Color? _corDe(List<TextSpan> trechos, String texto) =>
    trechos.firstWhere((t) => t.text == texto, orElse: () => const TextSpan(text: '')).style?.color;

void main() {
  test('o texto dos trechos é exatamente o do arquivo (o destaque só pinta)', () {
    const codigo = "import x from 'y';\n// comentário\nconst n = 42; /* fim */\n\tvar s = \"a\\\"b\";";
    final trechos = destacarSintaxe(codigo, linguagem: 'javascript')!;
    expect(_texto(trechos), codigo);
  });

  test('JavaScript: palavras-chave, strings, números e comentários com cores próprias', () {
    final trechos = destacarSintaxe("const total = 42; // soma\nreturn 'ok';", linguagem: 'javascript')!;
    expect(_corDe(trechos, 'const'), CoresSintaxe.palavraChave);
    expect(_corDe(trechos, 'return'), CoresSintaxe.palavraChave);
    expect(_corDe(trechos, '42'), CoresSintaxe.numero);
    expect(_corDe(trechos, '// soma'), CoresSintaxe.comentario);
    expect(_corDe(trechos, "'ok'"), CoresSintaxe.string);
    // Identificador comum não ganha cor.
    expect(trechos.any((t) => t.text == 'total' && t.style != null), isFalse);
  });

  test('palavra-chave dentro de string ou comentário não é pintada como palavra-chave', () {
    final trechos = destacarSintaxe("// return aqui\nx = 'const';", linguagem: 'typescript')!;
    expect(trechos.where((t) => t.style?.color == CoresSintaxe.palavraChave), isEmpty);
  });

  test('Python usa # como comentário; SQL compara palavras sem diferenciar caixa', () {
    final py = destacarSintaxe('def f():\n    return 1  # fim', linguagem: 'python')!;
    expect(_corDe(py, 'def'), CoresSintaxe.palavraChave);
    expect(_corDe(py, '# fim'), CoresSintaxe.comentario);

    final sql = destacarSintaxe('SELECT id FROM produtos -- todos', linguagem: 'sql')!;
    expect(_corDe(sql, 'SELECT'), CoresSintaxe.palavraChave);
    expect(_corDe(sql, 'FROM'), CoresSintaxe.palavraChave);
    expect(_corDe(sql, '-- todos'), CoresSintaxe.comentario);
  });

  test('sem linguagem, a extensão do arquivo decide; Dockerfile e .env usam #', () {
    expect(destacarSintaxe('const a = 1;', caminho: 'src/app.ts'), isNotNull);
    expect(destacarSintaxe('const a = 1;', caminho: 'src/app.mjs'), isNotNull);
    final docker = destacarSintaxe('FROM node:20 # base', caminho: 'Dockerfile')!;
    expect(_corDe(docker, '# base'), CoresSintaxe.comentario);
    expect(destacarSintaxe('PORT=3000 # porta', caminho: '.env.example'), isNotNull);
  });

  test('JSON: chaves/strings, números e true/false/null', () {
    final trechos = destacarSintaxe('{"ativo": true, "n": 3, "x": null}', linguagem: 'json')!;
    expect(_corDe(trechos, '"ativo"'), CoresSintaxe.string);
    expect(_corDe(trechos, 'true'), CoresSintaxe.palavraChave);
    expect(_corDe(trechos, '3'), CoresSintaxe.numero);
    expect(_corDe(trechos, 'null'), CoresSintaxe.palavraChave);
  });

  test('Markdown, texto puro, vazio e arquivos enormes ficam sem destaque', () {
    expect(destacarSintaxe('# Título', linguagem: 'markdown'), isNull);
    expect(destacarSintaxe('qualquer coisa', caminho: 'LEIA.txt'), isNull);
    expect(destacarSintaxe('', linguagem: 'javascript'), isNull);
    expect(destacarSintaxe('x' * (limiteCaracteresDestaque + 1), linguagem: 'javascript'), isNull);
  });

  test('string ou comentário sem fechar não quebra nem perde texto', () {
    const codigo = "const s = 'aberta\n/* sem fim";
    final trechos = destacarSintaxe(codigo, linguagem: 'javascript')!;
    expect(_texto(trechos), codigo);
  });
}
