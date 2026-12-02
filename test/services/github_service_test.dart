import 'package:fabrica_software_app/config/api_config.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/github_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../helpers/http_falso.dart';

const _base = ApiConfig.baseUrl;

Map<String, dynamic> _repositorioPublicado() => {
      'url': 'https://github.com/maria/loja-virtual',
      'owner': 'maria',
      'nome': 'loja-virtual',
      'privado': true,
      'branch': 'main',
      'commit_sha': 'a1b2c3d4e5f6',
      'publicado_em': '2026-11-02T15:00:00.000Z',
    };

/// Executa publicar() e devolve o erro tipado que ele lançou.
Future<GithubApiException> _erroAoPublicar(int status, Object? corpo) async {
  try {
    await comHttpFalso(
      (_) async => respostaJson(status, corpo),
      () => GithubService().publicar(5, nomeRepo: 'loja-virtual', privado: true),
    );
  } on GithubApiException catch (erro) {
    return erro;
  }
  fail('publicar() deveria ter lançado GithubApiException (status $status)');
}

void main() {
  setUp(() => simularUsuarioLogado(token: 'tok-github'));

  group('status', () {
    test('GET /github/status com Bearer e parse dos três campos', () async {
      late http.Request capturada;

      final status = await comHttpFalso(
        (requisicao) async {
          capturada = requisicao;
          return respostaJson(200, {'configurado': true, 'conectado': true, 'login': 'maria'});
        },
        () => GithubService().status(),
      );

      expect(capturada.method, 'GET');
      expect(capturada.url.toString(), '$_base/github/status');
      expect(capturada.headers['Authorization'], 'Bearer tok-github');
      expect(status.configurado, isTrue);
      expect(status.conectado, isTrue);
      expect(status.login, 'maria');
    });

    test('servidor sem GitHub configurado e conta não conectada', () async {
      final status = await comHttpFalso(
        (_) async => respostaJson(200, {'configurado': false, 'conectado': false, 'login': null}),
        () => GithubService().status(),
      );

      expect(status.configurado, isFalse);
      expect(status.conectado, isFalse);
      expect(status.login, isNull);
    });

    test('5xx vira GithubApiException', () async {
      final chamada = comHttpFalso((_) async => respostaJson(500, {'message': 'falhou'}), () => GithubService().status());
      await expectLater(chamada, throwsA(isA<GithubApiException>().having((e) => e.message, 'message', 'falhou')));
    });
  });

  group('iniciarConexao', () {
    test('POST /github/oauth/iniciar devolve a URL de autorização', () async {
      late http.Request capturada;

      final conexao = await comHttpFalso(
        (requisicao) async {
          capturada = requisicao;
          return respostaJson(200, {'url': 'https://github.com/login/oauth/authorize?client_id=x&state=y', 'expiraEmSegundos': 600});
        },
        () => GithubService().iniciarConexao(),
      );

      expect(capturada.method, 'POST');
      expect(capturada.url.toString(), '$_base/github/oauth/iniciar');
      expect(conexao.url, startsWith('https://github.com/login/oauth/authorize'));
      expect(conexao.expiraEmSegundos, 600);
    });

    test('503 github_nao_configurado vira erro tipado com a mensagem do servidor', () async {
      final chamada = comHttpFalso(
        (_) async => respostaJson(503, {'codigo': 'github_nao_configurado', 'message': 'GitHub não configurado neste servidor'}),
        () => GithubService().iniciarConexao(),
      );

      await expectLater(
        chamada,
        throwsA(
          isA<GithubApiException>()
              .having((e) => e.naoConfigurado, 'naoConfigurado', isTrue)
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.message, 'message', 'GitHub não configurado neste servidor'),
        ),
      );
    });

    test('503 sem o campo codigo ainda é reconhecido como não configurado', () async {
      final chamada = comHttpFalso((_) async => http.Response('', 503), () => GithubService().iniciarConexao());
      await expectLater(
        chamada,
        throwsA(isA<GithubApiException>().having((e) => e.codigo, 'codigo', 'github_nao_configurado').having((e) => e.naoConfigurado, 'naoConfigurado', isTrue)),
      );
    });

    test('resposta 200 sem url é inválida', () async {
      final chamada = comHttpFalso((_) async => respostaJson(200, {'expiraEmSegundos': 60}), () => GithubService().iniciarConexao());
      await expectLater(chamada, throwsA(isA<ApiException>()));
    });
  });

  group('desconectar', () {
    test('DELETE /github/conexao', () async {
      late http.Request capturada;

      await comHttpFalso(
        (requisicao) async {
          capturada = requisicao;
          return respostaJson(200, {'message': 'Conta do GitHub desconectada'});
        },
        () => GithubService().desconectar(),
      );

      expect(capturada.method, 'DELETE');
      expect(capturada.url.toString(), '$_base/github/conexao');
      expect(capturada.headers['Authorization'], 'Bearer tok-github');
    });

    test('falha vira GithubApiException', () async {
      final chamada = comHttpFalso((_) async => respostaJson(500, {'message': 'não deu'}), () => GithubService().desconectar());
      await expectLater(chamada, throwsA(isA<GithubApiException>()));
    });
  });

  group('publicar: sucesso', () {
    test('POST /documentos/:id/publicar-github com o corpo do contrato e parse do resultado', () async {
      late http.Request capturada;

      final resultado = await comHttpFalso(
        (requisicao) async {
          capturada = requisicao;
          return respostaJson(200, {
            'repositorio': _repositorioPublicado(),
            'publicados': 23,
            'ignorados': [
              {'caminho': 'assets/video.mp4', 'motivo': 'arquivo muito grande'},
            ],
          });
        },
        () => GithubService().publicar(5, nomeRepo: 'loja-virtual', privado: true, descricao: '  Loja online  '),
      );

      expect(capturada.method, 'POST');
      expect(capturada.url.toString(), '$_base/documentos/5/publicar-github');
      expect(corpoDaRequisicao(capturada), {'nomeRepo': 'loja-virtual', 'privado': true, 'descricao': 'Loja online'});
      expect(resultado.repositorio.url, 'https://github.com/maria/loja-virtual');
      expect(resultado.repositorio.publicado, isTrue);
      expect(resultado.repositorio.commitCurto, 'a1b2c3d');
      expect(resultado.publicados, 23);
      expect(resultado.ignorados.single.caminho, 'assets/video.mp4');
    });

    test('descrição em branco ou nula não vai no corpo; nomeRepo vai sempre (também ao republicar)', () async {
      final corpos = <Map<String, dynamic>>[];

      await comHttpFalso(
        (requisicao) async {
          corpos.add(corpoDaRequisicao(requisicao));
          return respostaJson(200, {'repositorio': _repositorioPublicado(), 'publicados': 1, 'ignorados': <Object>[]});
        },
        () async {
          await GithubService().publicar(5, nomeRepo: 'a', privado: false, descricao: '   ');
          await GithubService().publicar(5, nomeRepo: 'loja-virtual', privado: true);
        },
      );

      expect(corpos[0], {'nomeRepo': 'a', 'privado': false});
      expect(corpos[1], {'nomeRepo': 'loja-virtual', 'privado': true});
    });

    test('pages: true vai no corpo e o resultado do Pages volta lido', () async {
      late http.Request capturada;

      final resultado = await comHttpFalso(
        (requisicao) async {
          capturada = requisicao;
          return respostaJson(200, {
            'repositorio': {..._repositorioPublicado(), 'pages_url': 'https://maria.github.io/loja-virtual/'},
            'publicados': 3,
            'ignorados': <Object>[],
            'pages': {'ativado': true, 'url': 'https://maria.github.io/loja-virtual/', 'pasta': '/'},
          });
        },
        () => GithubService().publicar(5, nomeRepo: 'loja-virtual', privado: false, pages: true),
      );

      expect(corpoDaRequisicao(capturada), {'nomeRepo': 'loja-virtual', 'privado': false, 'pages': true});
      expect(resultado.pages!.ativado, isTrue);
      expect(resultado.repositorio.pagesUrl, 'https://maria.github.io/loja-virtual/');
    });

    test('resposta 200 sem repositório é inválida', () async {
      final chamada = comHttpFalso(
        (_) async => respostaJson(200, {'publicados': 3}),
        () => GithubService().publicar(5, nomeRepo: 'x', privado: true),
      );
      await expectLater(chamada, throwsA(isA<ApiException>()));
    });
  });

  group('publicar: erros tipados com `codigo`', () {
    test('412 github_nao_conectado -> precisa conectar', () async {
      final erro = await _erroAoPublicar(412, {'codigo': 'github_nao_conectado', 'message': 'Conecte sua conta do GitHub'});

      expect(erro.statusCode, 412);
      expect(erro.codigo, 'github_nao_conectado');
      expect(erro.precisaConectar, isTrue);
      expect(erro.tokenInvalido, isFalse);
      expect(erro.message, 'Conecte sua conta do GitHub');
    });

    test('412 github_token_invalido -> precisa conectar (token inválido)', () async {
      final erro = await _erroAoPublicar(412, {'codigo': 'github_token_invalido', 'message': 'Token revogado'});

      expect(erro.precisaConectar, isTrue);
      expect(erro.tokenInvalido, isTrue);
    });

    test('412 sem codigo ainda leva a conectar', () async {
      final erro = await _erroAoPublicar(412, <String, dynamic>{});

      expect(erro.precisaConectar, isTrue);
      expect(erro.codigo, 'github_nao_conectado');
    });

    test('409 nome_em_uso -> erro inline no campo do nome', () async {
      final erro = await _erroAoPublicar(409, {'codigo': 'nome_em_uso', 'message': 'Já existe um repositório com esse nome'});

      expect(erro.nomeEmUso, isTrue);
      expect(erro.publicacaoEmAndamento, isFalse);
      expect(erro.precisaConectar, isFalse);
      expect(erro.erroDeServidor, isFalse);
    });

    test('409 publicacao_em_andamento', () async {
      final erro = await _erroAoPublicar(409, {'codigo': 'publicacao_em_andamento', 'message': 'Publicação em andamento'});

      expect(erro.publicacaoEmAndamento, isTrue);
      expect(erro.nomeEmUso, isFalse);
    });

    test('400 de validação traz só a mensagem (codigo nulo) e não é falha de servidor', () async {
      final erro = await _erroAoPublicar(400, {'message': 'nomeRepo inválido'});

      expect(erro.statusCode, 400);
      expect(erro.codigo, isNull);
      expect(erro.message, 'nomeRepo inválido');
      expect(erro.precisaConectar, isFalse);
      expect(erro.erroDeServidor, isFalse);
    });

    test('502 github_erro com repositorio_url: mostra a mensagem, oferece abrir o repo e tentar de novo', () async {
      final erro = await _erroAoPublicar(502, {
        'codigo': 'github_erro',
        'message': 'O GitHub recusou o envio dos arquivos',
        'repositorio_url': 'https://github.com/maria/loja-virtual',
      });

      expect(erro.statusCode, 502);
      expect(erro.erroGithub, isTrue);
      expect(erro.semPermissao, isFalse);
      expect(erro.erroDeServidor, isTrue);
      expect(erro.repositorioUrl, 'https://github.com/maria/loja-virtual');
      expect(erro.temRepositorioAbrivel, isTrue);
      expect(erro.message, 'O GitHub recusou o envio dos arquivos');
    });

    test('502 github_sem_permissao -> sugere reconectar, sem tratar como sessão expirada', () async {
      final erro = await _erroAoPublicar(502, {
        'codigo': 'github_sem_permissao',
        'message': 'O token não tem permissão para criar repositórios',
      });

      expect(erro.statusCode, 502); // nunca 401/403 para falhas do GitHub
      expect(erro.semPermissao, isTrue);
      expect(erro.precisaConectar, isFalse);
      expect(erro.message, 'O token não tem permissão para criar repositórios');
    });

    test('500 com repositorio_url (código enviado, mas não registrado): falha de servidor com repo', () async {
      final erro = await _erroAoPublicar(500, {
        'message': 'O código foi enviado, mas não foi possível registrar no sistema. Tente publicar novamente.',
        'repositorio_url': 'https://github.com/maria/loja-virtual',
      });

      expect(erro.statusCode, 500);
      expect(erro.erroDeServidor, isTrue);
      expect(erro.temRepositorioAbrivel, isTrue);
      expect(erro.message, contains('Tente publicar novamente'));
    });

    test('503 github_nao_configurado', () async {
      final erro = await _erroAoPublicar(503, {'codigo': 'github_nao_configurado', 'message': 'GitHub não configurado'});

      expect(erro.naoConfigurado, isTrue);
      expect(erro.erroDeServidor, isFalse);
    });

    test('repositorio_url que não é http(s) nunca é "abrível"', () async {
      final erro = await _erroAoPublicar(502, {'codigo': 'github_erro', 'message': 'x', 'repositorio_url': 'codigo-fonte://pendente'});

      expect(erro.repositorioUrl, 'codigo-fonte://pendente');
      expect(erro.temRepositorioAbrivel, isFalse);
    });

    test('502 sem corpo usa código e mensagem padrão', () async {
      try {
        await comHttpFalso((_) async => http.Response('', 502), () => GithubService().publicar(5, nomeRepo: 'x', privado: true));
        fail('deveria ter lançado');
      } on GithubApiException catch (erro) {
        expect(erro.codigo, 'github_erro');
        expect(erro.message, contains('GitHub'));
      }
    });

    test('404 (documento inexistente / id inválido)', () async {
      final erro = await _erroAoPublicar(404, {'message': 'Documento não encontrado'});

      expect(erro.statusCode, 404);
      expect(erro.message, 'Documento não encontrado');
      expect(erro.precisaConectar, isFalse);
    });

    test('um 502 é UMA chamada só: não aciona renovação de token (não é 401)', () async {
      var chamadas = 0;
      try {
        await comHttpFalso(
          (_) async {
            chamadas++;
            return respostaJson(502, {'codigo': 'github_erro', 'message': 'x'});
          },
          () => GithubService().publicar(5, nomeRepo: 'x', privado: true),
        );
      } on GithubApiException {
        // esperado
      }
      expect(chamadas, 1);
    });
  });
}
