import 'package:fabrica_software_app/utils/json_tolerante.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('lerInt (bigint do Postgres chega como String)', () {
    test('aceita int, num e String numérica', () {
      expect(lerInt(12), 12);
      expect(lerInt('12'), 12);
      expect(lerInt(' 12 '), 12);
      expect(lerInt(12.0), 12);
      expect(lerInt('-3'), -3);
      expect(lerInt('9007199254740'), 9007199254740);
    });

    test('devolve null para ausente ou inválido, sem lançar', () {
      expect(lerInt(null), isNull);
      expect(lerInt(''), isNull);
      expect(lerInt('abc'), isNull);
      expect(lerInt('12.5'), isNull);
      expect(lerInt(double.nan), isNull);
      expect(lerInt(double.infinity), isNull);
      expect(lerInt(<String, dynamic>{}), isNull);
      expect(lerInt([1]), isNull);
    });
  });

  group('lerBool', () {
    test('aceita bool, 0/1 e textos usuais', () {
      expect(lerBool(true), isTrue);
      expect(lerBool(false), isFalse);
      expect(lerBool(1), isTrue);
      expect(lerBool(0), isFalse);
      expect(lerBool('true'), isTrue);
      expect(lerBool('T'), isTrue);
      expect(lerBool('false'), isFalse);
      expect(lerBool('f'), isFalse);
    });

    test('devolve null para ausente ou desconhecido', () {
      expect(lerBool(null), isNull);
      expect(lerBool('talvez'), isNull);
    });
  });

  group('textos e listas', () {
    test('lerString preserva espaços; lerTextoOpcional descarta vazio', () {
      expect(lerString(null), isNull);
      expect(lerString('  x '), '  x ');
      expect(lerString(5), '5');
      expect(lerTextoOpcional('  x '), 'x');
      expect(lerTextoOpcional('   '), isNull);
      expect(lerTextoOpcional(null), isNull);
    });

    test('lerListaTexto descarta nulos e vazios e lê o nome de mapas', () {
      expect(lerListaTexto(null), isEmpty);
      expect(lerListaTexto('x'), isEmpty);
      expect(
        lerListaTexto([
          'a',
          null,
          '  ',
          3,
          {'nome': 'b'},
          {'name': 'c'},
          {'x': 1},
        ]),
        ['a', '3', 'b', 'c'],
      );
    });

    test('lerMapa converte chaves para String e rejeita não-mapas', () {
      expect(lerMapa({'a': 1}), {'a': 1});
      expect(lerMapa(<dynamic, dynamic>{1: 'x'}), {'1': 'x'});
      expect(lerMapa([1]), isNull);
      expect(lerMapa(null), isNull);
    });
  });

  group('datas', () {
    test('lerData tolera formatos inválidos', () {
      expect(lerData('2026-11-02T14:30:00.000Z'), DateTime.utc(2026, 11, 2, 14, 30));
      expect(lerData('lixo'), isNull);
      expect(lerData(null), isNull);
    });

    test('formatarData e formatarDataHora usam dd/MM/yyyy', () {
      final data = DateTime(2026, 11, 2, 9, 5);
      expect(formatarData(data), '02/11/2026');
      expect(formatarDataHora(data), '02/11/2026 09:05');
      expect(formatarData(null), '-');
      expect(formatarDataHora(null), '-');
    });
  });
}
