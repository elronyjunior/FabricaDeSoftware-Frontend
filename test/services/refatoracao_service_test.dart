import 'package:fabrica_software_app/config/api_config.dart';
import 'package:fabrica_software_app/models/refatoracao.dart';
import 'package:fabrica_software_app/services/refatoracao_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../helpers/http_falso.dart';

const _base = ApiConfig.baseUrl;

RefatoracaoService _servico() => RefatoracaoService(intervaloPolling: const Duration(milliseconds: 1));

Map<String, dynamic> _pedido(String status, {Map<String, dynamic>? proposta}) => {
      'id': 'p1',
      'texto': 'Corrija o import',
      'status': status,
      'entendimento': 'Adicionar o import que falta',
      'proposta': proposta,
      'avisos': <String>[],
      'erro': null,
    };

void main() {
  setUp(() => simularUsuarioLogado(token: 'abc123'));

  test('abrir: POST no documento e parse da sessão com o GitHub', () async {
    late http.Request capturada;
    final sessao = await comHttpFalso(
      (requisicao) async {
        capturada = requisicao;
        return respostaJson(201, {
          'sessao_id': 's1',
          'documento_id': 42,
          'arquivos': [
            {'caminho': 'lib/main.dart', 'linguagem': 'dart', 'tocado': false},
          ],
          'mudancas': [],
          'pedido_ativo': null,
          'github': {
            'repositorio': {'url': 'https://github.com/octocat/loja', 'branch': 'main'},
            'pode_publicar': true,
          },
        });
      },
      () => _servico().abrir(42),
    );

    expect(capturada.method, 'POST');
    expect(capturada.url.toString(), '$_base/codigo/42/refatoracao');
    expect(capturada.headers['Authorization'], 'Bearer abc123');
    expect(sessao.id, 's1');
    expect(sessao.estado.arquivos.single.caminho, 'lib/main.dart');
    expect(sessao.repositorioUrl, 'https://github.com/octocat/loja');
    expect(sessao.podePublicar, isTrue);
  });

  test('pedir e acompanhar até a proposta, com os trechos do diff', () async {
    var consultas = 0;
    final servico = _servico();
    final fim = await comHttpFalso(
      (requisicao) async {
        if (requisicao.method == 'POST') {
          expect(requisicao.url.toString(), '$_base/refatoracao/s1/pedidos');
          expect(corpoDaRequisicao(requisicao), {'texto': 'Corrija o import'});
          return respostaJson(202, _pedido('analisando'));
        }
        expect(requisicao.url.toString(), '$_base/refatoracao/s1/pedidos/p1');
        consultas++;
        if (consultas == 1) return respostaJson(200, _pedido('reescrevendo'));
        return respostaJson(200, _pedido('pronto', proposta: {
          'id': 'pr1',
          'titulo': 'Corrige import',
          'descricao': 'Adiciona o import do pacote',
          'status': 'aberta',
          'avisos': [],
          'arquivos': [
            {
              'caminho': 'lib/main.dart',
              'acao': 'alterar',
              'linguagem': 'dart',
              'linhas': {'adicionadas': 1, 'removidas': 0},
              'trechos': [
                {
                  'indice': 0,
                  'linha_antiga': 1,
                  'linha_nova': 1,
                  'removidas': [],
                  'adicionadas': ["import 'package:http/http.dart';"],
                  'contexto_antes': [],
                  'contexto_depois': ['void main() {}'],
                },
              ],
            },
          ],
        }));
      },
      () async {
        final pedido = await servico.pedir('s1', 'Corrija o import');
        final status = <StatusPedido>[];
        return servico.acompanharPedido('s1', pedido, aoMudar: (p) => status.add(p.status)).then((fim) {
          expect(status, [StatusPedido.reescrevendo, StatusPedido.pronto]);
          return fim;
        });
      },
    );

    expect(fim.status, StatusPedido.pronto);
    final arquivo = fim.proposta!.arquivos.single;
    expect(arquivo.adicionadas, 1);
    expect(arquivo.trechos.single.adicionadas, ["import 'package:http/http.dart';"]);
  });

  test('conflito com regra de negócio traz as regras', () async {
    final pedido = await comHttpFalso(
      (_) async => respostaJson(200, {
        ..._pedido('conflito'),
        'regras': [
          {
            'tipo': 'alterar',
            'requisito_id': 7,
            'codigo': 'RF-001',
            'texto_atual': 'Limite de 10 itens',
            'texto_proposto': 'Limite de 20 itens',
            'motivo': 'Pedido',
          },
        ],
      }),
      () => _servico().statusPedido('s1', 'p1'),
    );

    expect(pedido.status, StatusPedido.conflito);
    expect(pedido.regras.single.codigo, 'RF-001');
    expect(pedido.regras.single.textoAtual, 'Limite de 10 itens');
  });

  test('aplicar envia a seleção por arquivo e por trecho', () async {
    late Map<String, dynamic> corpo;
    final estado = await comHttpFalso(
      (requisicao) async {
        expect(requisicao.url.toString(), '$_base/refatoracao/s1/propostas/pr1/aplicar');
        corpo = corpoDaRequisicao(requisicao);
        return respostaJson(200, {
          'mudanca': {'id': 'm1', 'origem': 'ia', 'titulo': 'Corrige import', 'arquivos': []},
          'sessao_id': 's1',
          'arquivos': [],
          'mudancas': [
            {'id': 'm1', 'origem': 'ia', 'titulo': 'Corrige import', 'arquivos': []},
          ],
        });
      },
      () => _servico().aplicarProposta(
        's1',
        'pr1',
        const SelecaoProposta.arquivos({'a.dart': [0, 2], 'b.dart': null}),
      ),
    );

    expect(corpo, {
      'selecao': {
        'a.dart': [0, 2],
        'b.dart': 'tudo',
      },
    });
    expect(estado.mudancas.single.titulo, 'Corrige import');
    expect(const SelecaoProposta.tudo().toJson(), 'tudo');
  });

  test('erro do backend vira RefatoracaoException com o código', () async {
    final chamada = comHttpFalso(
      (_) async => respostaJson(409, {'codigo': 'pedido_em_andamento', 'message': 'Aguarde a IA terminar.'}),
      () => _servico().pedir('s1', 'Outro'),
    );
    await expectLater(
      chamada,
      throwsA(isA<RefatoracaoException>()
          .having((e) => e.codigo, 'codigo', 'pedido_em_andamento')
          .having((e) => e.message, 'message', 'Aguarde a IA terminar.')
          .having((e) => e.statusCode, 'statusCode', 409)),
    );

    final perdida = comHttpFalso(
      (_) async => respostaJson(404, {'codigo': 'sessao_nao_encontrada', 'message': 'Expirou.'}),
      () => _servico().statusPedido('s1', 'p1'),
    );
    await expectLater(perdida, throwsA(isA<RefatoracaoException>().having((e) => e.sessaoPerdida, 'perdida', isTrue)));
  });

  test('edição manual: remover e criar mandam o corpo certo', () async {
    final corpos = <Map<String, dynamic>>[];
    await comHttpFalso(
      (requisicao) async {
        expect(requisicao.url.toString(), '$_base/refatoracao/s1/edicao-manual');
        corpos.add(corpoDaRequisicao(requisicao));
        return respostaJson(200, {'sessao_id': 's1', 'arquivos': [], 'mudancas': []});
      },
      () async {
        await _servico().edicaoManual('s1', caminho: 'velho.dart', remover: true);
        await _servico().edicaoManual('s1', caminho: 'lib/novo.dart', conteudo: 'void x() {}', titulo: ' Cria x ');
      },
    );

    expect(corpos, [
      {'caminho': 'velho.dart', 'remover': true},
      {'caminho': 'lib/novo.dart', 'conteudo': 'void x() {}', 'titulo': 'Cria x'},
    ]);
  });

  test('concluir devolve a versão nova e os commits', () async {
    final resultado = await comHttpFalso(
      (requisicao) async {
        expect(corpoDaRequisicao(requisicao), {'publicar': true});
        return respostaJson(201, {
          'documento': {'id': '99'},
          'github': {
            'publicado': true,
            'commits': [
              {'versao': 'v0.1.5', 'sha': 'abc', 'titulo': 'Corrige import'},
            ],
            'erro': null,
            'repositorio': {'url': 'https://github.com/octocat/loja'},
          },
        });
      },
      () => _servico().concluir('s1', publicar: true),
    );

    expect(resultado.documentoId, 99);
    expect(resultado.commits.single.versao, 'v0.1.5');
    expect(resultado.erroGithub, isNull);
  });

  test('descartar sessão já expirada não é erro', () async {
    await comHttpFalso(
      (requisicao) async {
        expect(requisicao.method, 'DELETE');
        return http.Response('', 404);
      },
      () => _servico().descartar('s1'),
    );
  });
}
