import 'package:fabrica_software_app/config/api_config.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/codigo_service.dart';
import 'package:fabrica_software_app/utils/cancelamento_polling.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../helpers/http_falso.dart';

final _base = '${ApiConfig.baseUrl}/ai/gerar-codigo';

/// Serviço com polling acelerado (1 ms) para os testes não esperarem 2 s.
CodigoService _servico({
  Duration tempoLimite = const Duration(seconds: 5),
  int maxFalhasSeguidas = 5,
}) {
  return CodigoService(
    intervaloPolling: const Duration(milliseconds: 1),
    tempoLimite: tempoLimite,
    maxFalhasSeguidas: maxFalhasSeguidas,
  );
}

Map<String, dynamic> _statusProcessing(String stage, {Map<String, dynamic>? progress}) => {
      'id': 'job-1',
      'status': 'processing',
      'stage': stage,
      'progress': progress,
    };

Map<String, dynamic> _statusDone() => {
      'id': 'job-1',
      'status': 'done',
      'stage': 'salvando_documento',
      'result': {
        'message': 'Código gerado com sucesso',
        'documento': {
          'id': '42', // bigint do Postgres chega como String
          'projeto_id': 7,
          'tipo': 'Código-Fonte',
          'nome_do_arquivo': 'Código-Fonte - Loja',
          'descricao': 'Gerado por IA',
          'arquivo_url': 'codigo-fonte://pendente',
          'data_criacao': '2026-11-02T14:30:00.000Z',
        },
        'resumo': {'arquivos_total': 24, 'arquivos_ok': 23, 'arquivos_com_problema': 1, 'camadas': 4},
      },
    };

void main() {
  setUp(() => simularUsuarioLogado(token: 'abc123'));

  group('getContextoCodigo', () {
    test('GET no endpoint certo, com Bearer, e faz o parse do contexto', () async {
      late http.Request capturada;

      final contexto = await comHttpFalso(
        (requisicao) async {
          capturada = requisicao;
          return respostaJson(200, {
            'projeto': {'id': 7, 'nome': 'Loja', 'descricao': null, 'modelo': 'Scrum', 'tipo': 'Web'},
            'tecnologias': [
              {'nome': 'Node.js', 'categoria': 'Backend'},
            ],
            'documentos': [
              {'id': '11', 'tipo': 'API', 'titulo': 'API v1', 'data_criacao': '2026-10-01T10:00:00.000Z', 'selecionado': true},
            ],
            'requisitos_total': 14,
          });
        },
        () => _servico().getContextoCodigo(7),
      );

      expect(capturada.method, 'GET');
      expect(capturada.url.toString(), '$_base/contexto/7');
      expect(capturada.headers['Authorization'], 'Bearer abc123');
      expect(contexto.projeto.nome, 'Loja');
      expect(contexto.tecnologias.single.nome, 'Node.js');
      expect(contexto.documentos.single.id, 11);
      expect(contexto.idsSelecionadosPadrao, [11]);
      expect(contexto.requisitosTotal, 14);
    });

    test('404 vira ApiException com a mensagem do backend', () async {
      final chamada = comHttpFalso(
        (_) async => respostaJson(404, {'message': 'Projeto não encontrado'}),
        () => _servico().getContextoCodigo(999),
      );

      await expectLater(
        chamada,
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404).having((e) => e.message, 'message', 'Projeto não encontrado')),
      );
    });

    test('404 sem corpo usa a mensagem padrão em português', () async {
      final chamada = comHttpFalso((_) async => http.Response('', 404), () => _servico().getContextoCodigo(1));
      await expectLater(chamada, throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Projeto não encontrado.')));
    });

    test('resposta que não é um objeto JSON vira ApiException', () async {
      final chamada = comHttpFalso((_) async => http.Response('<html>oops</html>', 200), () => _servico().getContextoCodigo(1));
      await expectLater(chamada, throwsA(isA<ApiException>()));
    });
  });

  group('iniciarGeracaoCodigo', () {
    test('202 devolve o jobId e envia o corpo do contrato', () async {
      late http.Request capturada;

      final inicio = await comHttpFalso(
        (requisicao) async {
          capturada = requisicao;
          return respostaJson(202, {'jobId': 'job-1', 'status': 'processing'});
        },
        () => _servico().iniciarGeracaoCodigo(
          projetoId: 7,
          instrucoesExtras: '  Use TypeScript  ',
          documentosIds: [11, 12],
        ),
      );

      expect(inicio.jobId, 'job-1');
      expect(inicio.reanexado, isFalse);
      expect(capturada.method, 'POST');
      expect(capturada.url.toString(), _base);
      expect(capturada.headers['Authorization'], 'Bearer abc123');
      expect(corpoDaRequisicao(capturada), {
        'projetoId': 7,
        'instrucoesExtras': 'Use TypeScript',
        'documentosIds': [11, 12],
      });
    });

    test('omite instruções em branco e documentosIds nulo; envia lista vazia quando o usuário desmarcou tudo', () async {
      final corpos = <Map<String, dynamic>>[];

      await comHttpFalso(
        (requisicao) async {
          corpos.add(corpoDaRequisicao(requisicao));
          return respostaJson(202, {'jobId': 'j'});
        },
        () async {
          await _servico().iniciarGeracaoCodigo(projetoId: 1, instrucoesExtras: '   ');
          await _servico().iniciarGeracaoCodigo(projetoId: 2, documentosIds: []);
        },
      );

      expect(corpos[0], {'projetoId': 1});
      expect(corpos[1], {'projetoId': 2, 'documentosIds': <int>[]});
    });

    test('envia o destino no GitHub (repositório novo ou existente) em "repositorio"', () async {
      final corpos = <Map<String, dynamic>>[];

      await comHttpFalso(
        (requisicao) async {
          corpos.add(corpoDaRequisicao(requisicao));
          return respostaJson(202, {'jobId': 'j'});
        },
        () async {
          await _servico().iniciarGeracaoCodigo(
            projetoId: 1,
            repositorio: const DestinoCodigo.novo(nome: 'loja-virtual', privado: false),
          );
          await _servico().iniciarGeracaoCodigo(
            projetoId: 1,
            repositorio: const DestinoCodigo.existente(nomeCompleto: 'maria/site'),
          );
          await _servico().iniciarGeracaoCodigo(
            projetoId: 1,
            repositorio: const DestinoCodigo.novo(nome: 'site', privado: false, pages: true),
          );
        },
      );

      expect(corpos[0]['repositorio'], {'tipo': 'novo', 'nome': 'loja-virtual', 'privado': false});
      expect(corpos[1]['repositorio'], {'tipo': 'existente', 'nome_completo': 'maria/site'});
      expect(corpos[2]['repositorio'], {'tipo': 'novo', 'nome': 'site', 'privado': false, 'pages': true});
    });

    test('destino inválido (412 sem GitHub conectado) vira erro com a mensagem do backend', () async {
      final chamada = comHttpFalso(
        (_) async => respostaJson(412, {
          'codigo': 'github_nao_conectado',
          'message': 'Conecte sua conta do GitHub antes de escolher onde o código vai ficar.',
        }),
        () => _servico().iniciarGeracaoCodigo(
          projetoId: 1,
          repositorio: const DestinoCodigo.novo(nome: 'x'),
        ),
      );

      await expectLater(
        chamada,
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 412)
            .having((e) => e.message, 'message', contains('Conecte sua conta do GitHub'))),
      );
    });

    test('resultado do job traz o resultado da publicação no GitHub', () {
      final resultado = ResultadoGeracaoCodigo.fromJson({
        'documento': {'id': 9},
        'github': {
          'ok': true,
          'publicados': 3,
          'repositorio': {
            'url': 'https://github.com/maria/site',
            'owner': 'maria',
            'nome': 'site',
            'branch': 'fabrica-de-software/codigo-1',
            'branch_url': 'https://github.com/maria/site/tree/fabrica-de-software/codigo-1',
            'commit_sha': 'abc',
          },
        },
      });

      expect(resultado.github!.ok, isTrue);
      expect(resultado.github!.publicados, 3);
      expect(resultado.github!.repositorio!.nomeCompleto, 'maria/site');
      expect(resultado.github!.urlParaAbrir, 'https://github.com/maria/site/tree/fabrica-de-software/codigo-1');
      expect(ResultadoGeracaoCodigo.fromJson({}).github, isNull);
    });

    test('409 com jobId REANEXA ao job ativo (não é erro)', () async {
      final inicio = await comHttpFalso(
        (_) async => respostaJson(409, {'message': 'Já existe uma geração em andamento', 'jobId': 'job-ativo'}),
        () => _servico().iniciarGeracaoCodigo(projetoId: 7),
      );

      expect(inicio.jobId, 'job-ativo');
      expect(inicio.reanexado, isTrue);
    });

    test('409 sem jobId é erro com a mensagem do backend', () async {
      final chamada = comHttpFalso(
        (_) async => respostaJson(409, {'message': 'Conflito qualquer'}),
        () => _servico().iniciarGeracaoCodigo(projetoId: 7),
      );

      await expectLater(
        chamada,
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409).having((e) => e.message, 'message', 'Conflito qualquer')),
      );
    });

    test('404, 400 e 5xx viram ApiException com a mensagem do backend', () async {
      Future<void> esperarErro(int status, Object? corpo, String mensagem) {
        return expectLater(
          comHttpFalso((_) async => respostaJson(status, corpo), () => _servico().iniciarGeracaoCodigo(projetoId: 7)),
          throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', status).having((e) => e.message, 'message', mensagem)),
        );
      }

      await esperarErro(404, {'message': 'Projeto não encontrado'}, 'Projeto não encontrado');
      await esperarErro(400, {'message': 'instrucoesExtras deve ter no máximo 2000 caracteres'}, 'instrucoesExtras deve ter no máximo 2000 caracteres');
      await esperarErro(500, <String, dynamic>{}, 'Erro interno do servidor.');
    });

    test('202 sem jobId é resposta inválida', () async {
      final chamada = comHttpFalso((_) async => respostaJson(202, {'status': 'processing'}), () => _servico().iniciarGeracaoCodigo(projetoId: 7));
      await expectLater(chamada, throwsA(isA<ApiException>()));
    });

    test('falha de rede propaga ClientException, sem repetir o POST', () async {
      var tentativas = 0;
      final chamada = comHttpFalso(
        (_) async {
          tentativas++;
          throw http.ClientException('sem rede');
        },
        () => _servico().iniciarGeracaoCodigo(projetoId: 7),
      );

      await expectLater(chamada, throwsA(isA<http.ClientException>()));
      // O BaseApiService só repete GET em falha de rede: repetir o POST
      // poderia disparar duas gerações (caras) no servidor.
      expect(tentativas, 1);
    });
  });

  group('statusGeracaoCodigo', () {
    test('200 faz o parse de stage e progress', () async {
      late http.Request capturada;
      final status = await comHttpFalso(
        (requisicao) async {
          capturada = requisicao;
          return respostaJson(200, _statusProcessing('gerando_codigo', progress: {
            'camada': 2,
            'camadasTotal': 4,
            'camadaNome': 'Serviços',
            'arquivosConcluidos': 12,
            'arquivosTotal': 24,
          }));
        },
        () => _servico().statusGeracaoCodigo('job-1'),
      );

      expect(capturada.url.toString(), '$_base/status/job-1');
      expect(status.stage, 'gerando_codigo');
      expect(status.fracao, 0.5);
      expect(status.rotulo, 'Gerando código — camada 2/4 (Serviços) · 12/24 arquivos');
    });

    test('404 vira GeracaoExpiradaException', () async {
      final chamada = comHttpFalso((_) async => respostaJson(404, {'message': 'Job não encontrado'}), () => _servico().statusGeracaoCodigo('job-x'));

      await expectLater(
        chamada,
        throwsA(isA<GeracaoExpiradaException>().having((e) => e.statusCode, 'statusCode', 404).having((e) => e.message, 'message', contains('expirou'))),
      );
    });

    test('o jobId é codificado na URL', () async {
      late http.Request capturada;
      await comHttpFalso(
        (requisicao) async {
          capturada = requisicao;
          return respostaJson(200, _statusProcessing('montando_contexto'));
        },
        () => _servico().statusGeracaoCodigo('a/b c'),
      );
      expect(capturada.url.toString(), '$_base/status/a%2Fb%20c');
    });
  });

  group('gerarCodigo (polling)', () {
    test('acompanha o job até done, repassando cada progresso, e devolve o resultado', () async {
      final statuses = [
        _statusProcessing('montando_contexto'),
        _statusProcessing('planejando_arquitetura'),
        _statusProcessing('gerando_codigo', progress: {
          'camada': 1,
          'camadasTotal': 2,
          'camadaNome': 'Modelos',
          'arquivosConcluidos': 3,
          'arquivosTotal': 10,
        }),
        _statusDone(),
      ];
      var indice = 0;
      final caminhos = <String>[];

      final progressos = <StatusGeracaoCodigo>[];
      String? jobIniciado;
      bool? reanexado;

      final resultado = await comHttpFalso(
        (requisicao) async {
          caminhos.add('${requisicao.method} ${requisicao.url.path}');
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1', 'status': 'processing'});
          return respostaJson(200, statuses[indice++]);
        },
        () => _servico().gerarCodigo(
          projetoId: 7,
          onIniciado: (jobId, foiReanexado) {
            jobIniciado = jobId;
            reanexado = foiReanexado;
          },
          onProgress: progressos.add,
        ),
      );

      expect(jobIniciado, 'job-1');
      expect(reanexado, isFalse);
      expect(progressos.map((s) => s.stage), ['montando_contexto', 'planejando_arquitetura', 'gerando_codigo']);
      expect(progressos.map((s) => s.fracao), [null, null, 0.3]);
      expect(resultado.documento!.id, 42);
      expect(resultado.documento!.arquivoUrl, 'codigo-fonte://pendente');
      expect(resultado.resumo.texto, '24 arquivos gerados, 1 com problema');
      expect(caminhos, [
        'POST /api/ai/gerar-codigo',
        'GET /api/ai/gerar-codigo/status/job-1',
        'GET /api/ai/gerar-codigo/status/job-1',
        'GET /api/ai/gerar-codigo/status/job-1',
        'GET /api/ai/gerar-codigo/status/job-1',
      ]);
    });

    test('409 reanexa ao jobId existente e continua o polling nele', () async {
      final caminhos = <String>[];
      String? jobIniciado;
      bool? reanexado;
      var consultas = 0;

      final resultado = await comHttpFalso(
        (requisicao) async {
          caminhos.add('${requisicao.method} ${requisicao.url.path}');
          if (requisicao.method == 'POST') {
            return respostaJson(409, {'message': 'Já existe uma geração em andamento', 'jobId': 'job-ativo'});
          }
          consultas++;
          return respostaJson(200, consultas < 2 ? _statusProcessing('gerando_codigo') : _statusDone());
        },
        () => _servico().gerarCodigo(
          projetoId: 7,
          onIniciado: (jobId, foiReanexado) {
            jobIniciado = jobId;
            reanexado = foiReanexado;
          },
        ),
      );

      expect(jobIniciado, 'job-ativo');
      expect(reanexado, isTrue);
      expect(resultado.documento!.id, 42);
      expect(caminhos.where((c) => c.startsWith('GET')).every((c) => c.endsWith('/status/job-ativo')), isTrue);
    });

    test('status "error" termina com ApiException com a mensagem do job', () async {
      final chamada = comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1'});
          return respostaJson(200, {'id': 'job-1', 'status': 'error', 'stage': 'gerando_codigo', 'error': 'A IA devolveu um plano inválido'});
        },
        () => _servico().gerarCodigo(projetoId: 7),
      );

      await expectLater(chamada, throwsA(isA<ApiException>().having((e) => e.message, 'message', 'A IA devolveu um plano inválido')));
    });

    test('status "error" com texto em português do backend chega ao chamador sem alteração', () async {
      const mensagem =
          'O limite de uso da API da Claude foi atingido (limite de tokens por minuto). Aguarde alguns minutos e tente novamente.';
      final chamada = comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1'});
          return respostaJson(200, {'id': 'job-1', 'status': 'error', 'stage': 'gerando_codigo', 'error': mensagem});
        },
        () => _servico().gerarCodigo(projetoId: 7),
      );

      await expectLater(chamada, throwsA(isA<ApiException>().having((e) => e.message, 'message', mensagem)));
    });

    test('404 no meio do polling vira GeracaoExpiradaException', () async {
      var consultas = 0;
      final chamada = comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1'});
          consultas++;
          if (consultas == 1) return respostaJson(200, _statusProcessing('gerando_codigo'));
          return respostaJson(404, {'message': 'Job não encontrado'});
        },
        () => _servico().gerarCodigo(projetoId: 7),
      );

      await expectLater(chamada, throwsA(isA<GeracaoExpiradaException>()));
      expect(consultas, 2);
    });

    test('tolera falhas transitórias (5xx) no meio do polling', () async {
      final sequencia = <http.Response Function()>[
        () => respostaJson(500, {'message': 'boom'}),
        () => respostaJson(502, {'message': 'bad gateway'}),
        () => respostaJson(200, _statusProcessing('gerando_codigo')),
        () => respostaJson(500, {'message': 'boom'}),
        () => respostaJson(200, _statusDone()),
      ];
      var indice = 0;
      final progressos = <StatusGeracaoCodigo>[];

      final resultado = await comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1'});
          return sequencia[indice++]();
        },
        () => _servico(maxFalhasSeguidas: 3).gerarCodigo(projetoId: 7, onProgress: progressos.add),
      );

      expect(resultado.documento!.id, 42);
      expect(progressos, hasLength(1)); // só o "processing" válido gerou progresso
    });

    test('desiste depois de muitas falhas seguidas, sugerindo reanexar', () async {
      var consultas = 0;
      final chamada = comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1'});
          consultas++;
          return respostaJson(503, {'message': 'indisponível'});
        },
        () => _servico(maxFalhasSeguidas: 3).gerarCodigo(projetoId: 7),
      );

      await expectLater(
        chamada,
        throwsA(isA<ApiException>().having((e) => e.message, 'message', allOf(contains('Não foi possível acompanhar a geração'), contains('Gerar código')))),
      );
      expect(consultas, 3);
    });

    test('erro 4xx (não transitório) no polling interrompe na hora', () async {
      var consultas = 0;
      final chamada = comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1'});
          consultas++;
          return respostaJson(403, {'message': 'Sem permissão'});
        },
        () => _servico().gerarCodigo(projetoId: 7),
      );

      await expectLater(chamada, throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)));
      expect(consultas, 1);
    });

    test('estouro do tempo limite termina com mensagem orientando a reanexar', () async {
      final chamada = comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1'});
          return respostaJson(200, _statusProcessing('gerando_codigo'));
        },
        () => CodigoService(
          intervaloPolling: const Duration(milliseconds: 2),
          tempoLimite: const Duration(milliseconds: 10),
        ).gerarCodigo(projetoId: 7),
      );

      await expectLater(
        chamada,
        throwsA(isA<ApiException>().having((e) => e.message, 'message', allOf(contains('Tempo limite'), contains('Gerar código')))),
      );
    });

    test('"done" sem documento é tratado como erro explicativo', () async {
      final chamada = comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1'});
          return respostaJson(200, {'id': 'job-1', 'status': 'done', 'result': {'message': 'ok'}});
        },
        () => _servico().gerarCodigo(projetoId: 7),
      );

      await expectLater(chamada, throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('não informou o documento'))));
    });

    test('cancelar interrompe o polling (job segue no servidor) com GeracaoCanceladaException', () async {
      final cancelamento = CancelamentoPolling();
      var consultas = 0;

      final chamada = comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1'});
          consultas++;
          return respostaJson(200, _statusProcessing('gerando_codigo'));
        },
        () => _servico().gerarCodigo(
          projetoId: 7,
          cancelamento: cancelamento,
          onProgress: (_) => cancelamento.cancelar(), // usuário fecha o modal no 1º progresso
        ),
      );

      await expectLater(chamada, throwsA(isA<GeracaoCanceladaException>()));
      expect(consultas, 1);
    });

    test('cancelar durante a criação do job não chama onIniciado nem consulta o status', () async {
      final cancelamento = CancelamentoPolling();
      var consultas = 0;
      var avisouInicio = false;

      final chamada = comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') {
            cancelamento.cancelar(); // o modal foi fechado enquanto o POST estava em voo
            return respostaJson(202, {'jobId': 'job-1'});
          }
          consultas++;
          return respostaJson(200, _statusProcessing('gerando_codigo'));
        },
        () => _servico().gerarCodigo(projetoId: 7, cancelamento: cancelamento, onIniciado: (_, __) => avisouInicio = true),
      );

      await expectLater(chamada, throwsA(isA<GeracaoCanceladaException>()));
      expect(avisouInicio, isFalse);
      expect(consultas, 0);
    });
  });

  group('CancelamentoPolling', () {
    test('cancelar libera quem está esperando imediatamente', () async {
      final cancelamento = CancelamentoPolling();
      final espera = cancelamento.esperar(const Duration(hours: 1));

      cancelamento.cancelar();
      await espera; // não pode travar por 1 hora

      expect(cancelamento.cancelado, isTrue);
      await cancelamento.esperar(const Duration(hours: 1)); // depois de cancelado, não espera
    });

    test('sem cancelar, a espera termina no prazo', () async {
      final cancelamento = CancelamentoPolling();
      await cancelamento.esperar(const Duration(milliseconds: 5));
      expect(cancelamento.cancelado, isFalse);
    });
  });

  group('código em tempo real (parcial)', () {
    Map<String, dynamic> parcial(int desde, List<String> caminhos) => {
          'formato': 'codigo',
          'titulo': 'Código-Fonte - Loja',
          'stack': ['Node.js'],
          'camadas': [
            {
              'nome': 'Base',
              'arquivos': ['a.js', 'b.js', 'c.js'],
            },
          ],
          'arquivos': [
            for (final caminho in caminhos) {'caminho': caminho, 'conteudo': '// $caminho', 'status': 'ok'},
          ],
          'desde': desde,
          'total_arquivos': desde + caminhos.length,
        };

    test('pede só os arquivos novos (?desde=N) e entrega o código acumulado', () async {
      final statuses = [
        {..._statusProcessing('planejando_arquitetura')},
        {..._statusProcessing('gerando_codigo'), 'parcial': parcial(0, ['a.js'])},
        {..._statusProcessing('gerando_codigo'), 'parcial': parcial(1, ['b.js'])},
        {..._statusDone(), 'parcial': parcial(2, ['c.js'])},
      ];
      var indice = 0;
      final urls = <String>[];
      final entregues = <List<String>>[];

      await comHttpFalso(
        (requisicao) async {
          if (requisicao.method == 'POST') return respostaJson(202, {'jobId': 'job-1'});
          urls.add(requisicao.url.toString());
          return respostaJson(200, statuses[indice++]);
        },
        () => _servico().gerarCodigo(
          projetoId: 7,
          onCodigoParcial: (aoVivo) => entregues.add([for (final a in aoVivo.codigo.arquivos) a.caminho]),
        ),
      );

      expect(urls, [
        '$_base/status/job-1',
        '$_base/status/job-1',
        '$_base/status/job-1?desde=1',
        '$_base/status/job-1?desde=2',
      ]);
      expect(entregues, [
        ['a.js'],
        ['a.js', 'b.js'],
        ['a.js', 'b.js', 'c.js'],
      ]);
    });

    test('statusGeracaoCodigoDesde com 0 não manda a consulta', () async {
      late http.Request capturada;
      await comHttpFalso(
        (requisicao) async {
          capturada = requisicao;
          return respostaJson(200, _statusProcessing('gerando_codigo'));
        },
        () => _servico().statusGeracaoCodigoDesde('job-1', 0),
      );
      expect(capturada.url.toString(), '$_base/status/job-1');
    });
  });
}
