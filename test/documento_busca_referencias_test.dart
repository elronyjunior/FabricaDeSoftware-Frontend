import 'package:fabrica_software_app/models/documento_conteudo.dart';
import 'package:fabrica_software_app/screens/Documento/components/texto_documento.dart';
import 'package:flutter_test/flutter_test.dart';

DocumentoConteudo _doc() => DocumentoConteudo(
      titulo: 'Arquitetura',
      sumarioExecutivo: 'Cadastro de tutores e pets.',
      secoes: [
        SecaoDocumento(
            titulo: 'Visão',
            conteudo: 'Ver {{tabela:b}} e {{tabela:x}}.',
            itens: ['Tutores']),
      ],
      tabelas: [
        TabelaDocumento(id: 'a', titulo: 'Tecnologias', cabecalhos: ['Camada']),
        TabelaDocumento(id: 'b', titulo: 'Riscos', cabecalhos: ['Risco']),
      ],
    );

void main() {
  test('referência mostra o número atual e volta para o id', () {
    final d = _doc();
    expect(d.paraExibicao('Ver {{tabela:b}} e {{tabela:x}}.'),
        'Ver [Tabela 2] e [Tabela removida].');
    expect(d.paraModelo('Ver [Tabela 2] e [Tabela 9].'),
        'Ver {{tabela:b}} e [Tabela 9].');
    d.tabelas.removeAt(0); // a tabela "b" vira a 1
    expect(d.paraExibicao('Ver {{tabela:b}}.'), 'Ver [Tabela 1].');
  });

  test('tabela antiga sem id ganha um e o id vai para o JSON', () {
    final t = TabelaDocumento.fromJson({
      'titulo': 'X',
      'cabecalhos': ['A'],
      'linhas': []
    });
    expect(t.id, isNotEmpty);
    expect(t.toJson()['id'], t.id);
  });

  test('busca ignora acento e caixa e acha em seções e tabelas', () {
    final b = BuscaDocumento()..definir('TUTORES', _doc());
    expect(
        b.ocorrencias.map((o) => o.campo).toList(), ['doc-sumario', 's0-i0']);
    b.definir('visao', _doc());
    expect(b.ocorrencias.single.campo, 's0-t');
    b.definir('riscos', _doc());
    expect(b.ocorrencias.single.ancora, 'tab:b');
  });
}
