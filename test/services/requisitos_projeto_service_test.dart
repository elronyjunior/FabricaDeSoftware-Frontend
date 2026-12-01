import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/casos_uso_service.dart';
import 'package:fabrica_software_app/services/requisitos_projeto_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/http_falso.dart';

const _req = RequisitoDoProjeto(
  requisitoId: 30,
  projetoId: 7,
  codigo: 'RF-03',
  descricao: 'Agendar consulta',
  tipo: 'Funcional',
  prioridade: 'alta',
  dataAprovacao: '2026-11-20T10:00:00.000Z',
  aprovadoPorId: 2,
);

void main() {
  late List<http.Request> chamadas;

  setUp(() {
    chamadas = [];
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'auth_token': 't', 'user_id': 4});
  });

  Future<http.Response> Function(http.Request) backend(
      [Map<String, http.Response> respostas = const {}]) {
    return (r) async {
      chamadas.add(r);
      final chave = '${r.method} ${r.url.path}';
      return respostas[chave] ??
          (r.method == 'POST' && r.url.path.endsWith('/requisitos')
              ? respostaJson(201, {'id': 31})
              : respostaJson(200, {}));
    };
  }

  test('criar: cria o requisito e vincula ao projeto com o código e o autor', () async {
    await comHttpFalso(backend(), () => RequisitosProjetoService().criar(
          projetoId: 7,
          codigo: 'RF-08',
          descricao: 'Cadastrar vacina',
          tipo: 'Funcional',
          prioridade: 'media',
        ));
    expect(chamadas.map((c) => '${c.method} ${c.url.path}'),
        ['POST /api/requisitos', 'POST /api/requisitos-projeto']);
    final vinculo = corpoDaRequisicao(chamadas[1]);
    expect(vinculo['requisito_id'], 31);
    expect(vinculo['projeto_id'], 7);
    expect(vinculo['codigo_requisito'], 'RF-08');
    expect(vinculo['criado_por_id'], 4);
  });

  test('criar: código repetido desfaz o requisito e avisa', () async {
    final falha = backend({
      'POST /api/requisitos-projeto': respostaJson(500, {
        'error': 'duplicate key value violates unique constraint "requisitos_projeto_codigo_requisito_key"'
      }),
    });
    await expectLater(
      comHttpFalso(falha, () => RequisitosProjetoService().criar(
            projetoId: 7,
            codigo: 'RF-01',
            descricao: 'x',
            tipo: 'Funcional',
            prioridade: 'media',
          )),
      throwsA(isA<ApiException>().having((e) => e.message, 'mensagem', contains('código já é usado'))),
    );
    expect(chamadas.last.method, 'DELETE');
    expect(chamadas.last.url.path, '/api/requisitos/31');
  });

  test('atualizar: mantém a aprovação ao salvar o vínculo', () async {
    await comHttpFalso(backend(), () => RequisitosProjetoService().atualizar(
          _req,
          codigo: 'RF-03',
          descricao: 'Agendar e remarcar consulta',
          tipo: 'Funcional',
          prioridade: 'critica',
        ));
    expect(chamadas.map((c) => '${c.method} ${c.url.path}'),
        ['PUT /api/requisitos/30', 'PUT /api/requisitos-projeto/7/30']);
    final vinculo = corpoDaRequisicao(chamadas[1]);
    expect(vinculo['prioridade'], 'critica');
    expect(vinculo['data_aprovacao'], '2026-11-20T10:00:00.000Z');
    expect(vinculo['aprovado_por_id'], 2);
  });

  test('remover: tira do projeto e apaga o requisito (409 não quebra)', () async {
    await comHttpFalso(
        backend({'DELETE /api/requisitos/30': respostaJson(409, {'message': 'em uso'})}),
        () => RequisitosProjetoService().remover(_req));
    expect(chamadas.map((c) => '${c.method} ${c.url.path}'),
        ['DELETE /api/requisitos-projeto/7/30', 'DELETE /api/requisitos/30']);
  });

  test('casos de uso: gera com os requisitos, salva e só depois apaga o antigo', () async {
    final respostas = {
      'POST /api/ai/gerar-diagrama-caso-uso':
          respostaJson(200, {'titulo': 'Casos de Uso', 'mermaid': 'flowchart LR\nA-->B', 'atores': ['Tutor']}),
      'POST /api/documentos/diagrama-mermaid': respostaJson(201, {'id': 50}),
    };
    await comHttpFalso(backend(respostas), () => CasosUsoService().atualizar(
          projetoId: 7,
          nomeProjeto: 'Clínica',
          requisitos: const [_req],
          documentoAntigoId: 12,
        ));
    expect(chamadas.map((c) => '${c.method} ${c.url.path}'), [
      'POST /api/ai/gerar-diagrama-caso-uso',
      'POST /api/documentos/diagrama-mermaid',
      'DELETE /api/documentos/12',
    ]);
    final ia = corpoDaRequisicao(chamadas[0]);
    expect((ia['requisitos'] as List).single['descricao'], 'Agendar consulta');
    expect(corpoDaRequisicao(chamadas[1])['projetoId'], 7);
  });

  test('aviso de requisitos alterados fica guardado por projeto', () async {
    expect(await AlteracaoRequisitos.pendente(7), isFalse);
    await AlteracaoRequisitos.marcar(7, true);
    expect(await AlteracaoRequisitos.pendente(7), isTrue);
    expect(await AlteracaoRequisitos.pendente(8), isFalse);
    await AlteracaoRequisitos.marcar(7, false);
    expect(await AlteracaoRequisitos.pendente(7), isFalse);
  });

  test('próximo código: RF/RNF pelo tipo, ignorando os REQ-<data> antigos', () {
    const codigos = ['RF-01', 'RF-07', 'RNF-02', 'REQ-1792196082116', null];
    expect(proximoCodigoRequisito('Funcional', codigos), 'RF-08');
    expect(proximoCodigoRequisito('Não Funcional', codigos), 'RNF-03');
    expect(proximoCodigoRequisito('Funcional', const ['REQ-1792196082116']), 'RF-01');
    expect(tiposRequisito, ['Funcional', 'Não Funcional']);
  });
}
