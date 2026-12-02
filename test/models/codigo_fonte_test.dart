import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/github_publicacao.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _documentoCodigoCompleto() => {
      'formato': 'codigo',
      'titulo': 'Código-Fonte — Loja Virtual',
      'stack': ['Node.js', 'Express', 'PostgreSQL'],
      'resumo_arquitetura': 'API REST em camadas.',
      'convencoes': ['camelCase para variáveis', 'um arquivo por rota'],
      'camadas': [
        {
          'nome': 'Configuração',
          'arquivos': ['package.json', 'src/config/db.js'],
        },
        {
          'nome': 'Rotas',
          'arquivos': ['src/routes/produtos.js'],
        },
      ],
      'arquivos': [
        {
          'caminho': 'package.json',
          'linguagem': 'json',
          'descricao': 'Dependências',
          'conteudo': '{}',
          'status': 'ok',
        },
        {
          'caminho': 'src/config/db.js',
          'linguagem': 'javascript',
          'descricao': 'Conexão',
          'conteudo': 'module.exports = {};',
          'status': 'truncado',
          'aviso': 'O arquivo foi cortado no limite de tokens.',
        },
        {
          'caminho': 'src/routes/produtos.js',
          'linguagem': 'javascript',
          'descricao': 'Rotas de produtos',
          'conteudo': '',
          'status': 'falhou',
          'erro': 'Tempo esgotado na IA.',
        },
      ],
      'repositorio': null,
      'gerado_em': '2026-11-02T14:30:00.000Z',
    };

void main() {
  group('ArquivoCodigo.fromJson', () {
    test('tolera todos os campos ausentes', () {
      final arquivo = ArquivoCodigo.fromJson({});

      expect(arquivo.caminho, '');
      expect(arquivo.conteudo, '');
      expect(arquivo.linguagem, isNull);
      expect(arquivo.descricao, isNull);
      expect(arquivo.status, StatusArquivoCodigo.ok);
      expect(arquivo.temProblema, isFalse);
    });

    test('tolera valores nulos e de tipo inesperado', () {
      final arquivo = ArquivoCodigo.fromJson({
        'caminho': 'a.txt',
        'linguagem': null,
        'conteudo': 123,
        'status': null,
        'aviso': '   ',
      });

      expect(arquivo.conteudo, '123');
      expect(arquivo.linguagem, isNull);
      expect(arquivo.aviso, isNull); // texto em branco vira null
      expect(arquivo.status, StatusArquivoCodigo.ok);
    });

    test('interpreta os três status e o texto de problema de cada um', () {
      final truncado = ArquivoCodigo.fromJson({'caminho': 'a', 'status': 'truncado', 'aviso': 'cortado'});
      final falhou = ArquivoCodigo.fromJson({'caminho': 'b', 'status': 'falhou', 'erro': 'quebrou'});
      final ok = ArquivoCodigo.fromJson({'caminho': 'c', 'status': 'ok'});

      expect(truncado.truncado, isTrue);
      expect(truncado.detalheProblema, 'cortado');
      expect(falhou.falhou, isTrue);
      expect(falhou.detalheProblema, 'quebrou');
      expect(ok.ok, isTrue);
      expect(ok.detalheProblema, isNull);
    });

    test('status desconhecido: com erro vira falhou, sem erro vira ok', () {
      expect(ArquivoCodigo.fromJson({'caminho': 'a', 'status': 'xyz', 'erro': 'e'}).falhou, isTrue);
      expect(ArquivoCodigo.fromJson({'caminho': 'a', 'status': 'xyz'}).ok, isTrue);
      expect(ArquivoCodigo.fromJson({'caminho': 'a', 'status': 'TRUNCADO'}).truncado, isTrue);
    });

    test('aviso pode vir com status ok: tem aviso, mas não é problema', () {
      final arquivo = ArquivoCodigo.fromJson({
        'caminho': 'src/a.js',
        'status': 'ok',
        'aviso': 'Importa "./x", mas esse arquivo não existe no projeto.',
      });

      expect(arquivo.ok, isTrue);
      expect(arquivo.temProblema, isFalse);
      expect(arquivo.temAviso, isTrue);
      expect(arquivo.aviso, 'Importa "./x", mas esse arquivo não existe no projeto.');

      expect(ArquivoCodigo.fromJson({'caminho': 'b.js', 'status': 'ok'}).temAviso, isFalse);
      expect(ArquivoCodigo.fromJson({'caminho': 'c.js', 'status': 'ok', 'aviso': '  '}).temAviso, isFalse);
    });

    test('arquivosComProblema continua contando só status != ok (aviso em arquivo ok não conta)', () {
      final codigo = CodigoFonte.fromJson({
        'arquivos': [
          {'caminho': 'a.js', 'status': 'ok', 'aviso': 'Arquivo criado automaticamente na verificação de consistência.'},
          {'caminho': 'b.js', 'status': 'ok'},
          {'caminho': 'c.js', 'status': 'truncado', 'aviso': 'cortado'},
          {'caminho': 'd.js', 'status': 'falhou', 'erro': 'erro'},
        ],
      });

      expect(codigo.totalArquivos, 4);
      expect(codigo.arquivosComProblema, 2);
      expect(codigo.arquivos.where((a) => a.temAviso).length, 2); // a.js e c.js

      final raiz = construirArvoreArquivos(codigo.arquivos);
      expect(raiz.arquivosComProblema, 2);
    });

    test('camadas: não assume quantidade nem nomes (pode haver "Complementos")', () {
      final codigo = CodigoFonte.fromJson({
        'camadas': [
          {'nome': 'Configuração', 'arquivos': ['package.json']},
          {'nome': 'Rotas', 'arquivos': ['src/routes.js']},
          {'nome': 'Complementos (imports que faltavam)', 'arquivos': ['src/utils/format.js', 'src/utils/date.js']},
        ],
      });

      expect(codigo.camadas.map((c) => c.nome), [
        'Configuração',
        'Rotas',
        'Complementos (imports que faltavam)',
      ]);
      expect(codigo.camadas.last.arquivos, hasLength(2));
    });

    test('nome e pasta derivam do caminho', () {
      final arquivo = ArquivoCodigo.fromJson({'caminho': 'src/routes/produtos.js'});
      expect(arquivo.nome, 'produtos.js');
      expect(arquivo.pasta, 'src/routes');

      final raiz = ArquivoCodigo.fromJson({'caminho': 'README.md'});
      expect(raiz.nome, 'README.md');
      expect(raiz.pasta, '');
    });
  });

  group('CodigoFonte.fromJson', () {
    test('faz o parse de um documento completo', () {
      final codigo = CodigoFonte.fromJson(_documentoCodigoCompleto());

      expect(codigo.titulo, 'Código-Fonte — Loja Virtual');
      expect(codigo.stack, ['Node.js', 'Express', 'PostgreSQL']);
      expect(codigo.resumoArquitetura, 'API REST em camadas.');
      expect(codigo.convencoes, hasLength(2));
      expect(codigo.camadas, hasLength(2));
      expect(codigo.camadas[0].nome, 'Configuração');
      expect(codigo.camadas[0].arquivos, ['package.json', 'src/config/db.js']);
      expect(codigo.arquivos, hasLength(3));
      expect(codigo.totalArquivos, 3);
      expect(codigo.arquivosComProblema, 2);
      expect(codigo.repositorio, isNull);
      expect(codigo.publicado, isFalse);
      expect(codigo.geradoEm, DateTime.utc(2026, 11, 2, 14, 30));
    });

    test('tolera um JSON vazio', () {
      final codigo = CodigoFonte.fromJson({});

      expect(codigo.titulo, 'Código-Fonte');
      expect(codigo.stack, isEmpty);
      expect(codigo.resumoArquitetura, '');
      expect(codigo.convencoes, isEmpty);
      expect(codigo.camadas, isEmpty);
      expect(codigo.arquivos, isEmpty);
      expect(codigo.repositorio, isNull);
      expect(codigo.geradoEm, isNull);
    });

    test('tolera nulos, tipos errados e itens inválidos nas listas', () {
      final codigo = CodigoFonte.fromJson({
        'titulo': null,
        'stack': null,
        'convencoes': 'não é lista',
        'camadas': [1, null, 'x', {'nome': null, 'arquivos': null}],
        'arquivos': [
          null,
          'texto',
          {'caminho': ''}, // sem caminho: descartado
          {'caminho': 'ok.txt', 'conteudo': 'oi'},
        ],
        'repositorio': 'abc',
        'gerado_em': 'não é data',
      });

      expect(codigo.titulo, 'Código-Fonte');
      expect(codigo.stack, isEmpty);
      expect(codigo.convencoes, isEmpty);
      expect(codigo.camadas, hasLength(1)); // só o mapa vira camada
      expect(codigo.camadas.single.nome, 'Camada');
      expect(codigo.arquivos.map((a) => a.caminho), ['ok.txt']);
      expect(codigo.repositorio, isNull);
      expect(codigo.geradoEm, isNull);
    });

    test('stack aceita itens em formato de mapa {nome, categoria}', () {
      final codigo = CodigoFonte.fromJson({
        'stack': [
          'Dart',
          {'nome': 'Flutter', 'categoria': 'Frontend'},
          {'categoria': 'sem nome'},
          '',
        ],
      });
      expect(codigo.stack, ['Dart', 'Flutter']);
    });

    test('lê o repositório quando o documento já foi publicado', () {
      final json = _documentoCodigoCompleto()
        ..['repositorio'] = {
          'url': 'https://github.com/maria/loja-virtual',
          'owner': 'maria',
          'nome': 'loja-virtual',
          'privado': true,
          'branch': 'main',
          'commit_sha': 'a1b2c3d4e5f60718293a',
          'publicado_em': '2026-11-02T15:00:00.000Z',
        };

      final codigo = CodigoFonte.fromJson(json);
      final repo = codigo.repositorio!;

      expect(codigo.publicado, isTrue);
      expect(codigo.publicacaoIncompleta, isFalse);
      expect(repo.publicado, isTrue);
      expect(repo.url, 'https://github.com/maria/loja-virtual');
      expect(repo.owner, 'maria');
      expect(repo.nome, 'loja-virtual');
      expect(repo.privado, isTrue);
      expect(repo.branch, 'main');
      expect(repo.commitSha, 'a1b2c3d4e5f60718293a');
      expect(repo.commitCurto, 'a1b2c3d');
      expect(repo.publicadoEm, DateTime.utc(2026, 11, 2, 15));
      expect(repo.nomeCompleto, 'maria/loja-virtual');
      expect(repo.urlAbrivel, isTrue);
    });

    test('repositório criado mas SEM commit/publicado_em: publicação incompleta, não publicado', () {
      // O backend grava `repositorio` assim que cria o repo no GitHub; se o
      // envio dos arquivos falhar, commit_sha e publicado_em continuam nulos.
      final json = _documentoCodigoCompleto()
        ..['repositorio'] = {
          'url': 'https://github.com/maria/loja-virtual',
          'owner': 'maria',
          'nome': 'loja-virtual',
          'privado': true,
          'branch': 'main',
          'commit_sha': null,
          'publicado_em': null,
        };

      final codigo = CodigoFonte.fromJson(json);

      expect(codigo.repositorio, isNotNull);
      expect(codigo.repositorio!.publicado, isFalse);
      expect(codigo.publicado, isFalse);
      expect(codigo.publicacaoIncompleta, isTrue);
      expect(codigo.repositorio!.urlAbrivel, isTrue); // dá para abrir o repo criado
    });

    test('sem repositório não é publicado nem incompleto', () {
      final codigo = CodigoFonte.fromJson(_documentoCodigoCompleto());
      expect(codigo.publicado, isFalse);
      expect(codigo.publicacaoIncompleta, isFalse);
    });

    test('repositório vazio ou sem url conta como não publicado', () {
      expect(RepositorioGithub.tryParse(null), isNull);
      expect(RepositorioGithub.tryParse(<String, dynamic>{}), isNull);
      expect(RepositorioGithub.tryParse({'nome': 'sem-url'}), isNull);
      expect(RepositorioGithub.tryParse('texto'), isNull);
    });
  });

  group('RepositorioGithub.fromJson', () {
    test('tolera campos ausentes e deduz owner/nome da URL', () {
      final repo = RepositorioGithub.fromJson({'url': 'https://github.com/joao/meu-app'});

      expect(repo.owner, 'joao');
      expect(repo.nome, 'meu-app');
      expect(repo.privado, isFalse);
      expect(repo.branch, isNull);
      expect(repo.commitSha, isNull);
      expect(repo.commitCurto, isNull);
      expect(repo.publicadoEm, isNull);
    });

    test('aceita privado como texto e datas inválidas viram null', () {
      final repo = RepositorioGithub.fromJson({
        'url': 'https://github.com/a/b',
        'privado': 'true',
        'publicado_em': 'ontem',
        'commit_sha': 'abc',
      });

      expect(repo.privado, isTrue);
      expect(repo.publicadoEm, isNull);
      expect(repo.commitCurto, 'abc');
    });

    test('publicado = tem commit_sha OU publicado_em', () {
      const url = 'https://github.com/a/b';

      expect(RepositorioGithub.fromJson({'url': url}).publicado, isFalse);
      expect(RepositorioGithub.fromJson({'url': url, 'commit_sha': null, 'publicado_em': null}).publicado, isFalse);
      expect(RepositorioGithub.fromJson({'url': url, 'commit_sha': ''}).publicado, isFalse);
      expect(RepositorioGithub.fromJson({'url': url, 'commit_sha': 'abc123'}).publicado, isTrue);
      expect(RepositorioGithub.fromJson({'url': url, 'publicado_em': '2026-11-02T15:00:00.000Z'}).publicado, isTrue);
      // data inválida não conta como publicado
      expect(RepositorioGithub.fromJson({'url': url, 'publicado_em': 'ontem'}).publicado, isFalse);
    });

    test('comoPublicado marca como publicado sem alterar o resto', () {
      final criado = RepositorioGithub.fromJson({
        'url': 'https://github.com/a/b',
        'owner': 'a',
        'nome': 'b',
        'privado': true,
        'branch': 'main',
      });
      expect(criado.publicado, isFalse);

      final publicado = criado.comoPublicado();
      expect(publicado.publicado, isTrue);
      expect(publicado.publicadoEm, isNotNull);
      expect(publicado.url, criado.url);
      expect(publicado.owner, 'a');
      expect(publicado.nome, 'b');
      expect(publicado.privado, isTrue);
      expect(publicado.branch, 'main');

      // Já publicado: devolve a própria instância.
      expect(identical(publicado.comoPublicado(), publicado), isTrue);
    });
  });

  group('ContextoCodigo.fromJson', () {
    test('lê o contexto completo com ids inteiros', () {
      final contexto = ContextoCodigo.fromJson({
        'projeto': {'id': 7, 'nome': 'Loja', 'descricao': 'Venda online', 'modelo': 'Scrum', 'tipo': 'Web'},
        'tecnologias': [
          {'nome': 'Node.js', 'categoria': 'Backend'},
          {'nome': 'React', 'categoria': 'Frontend'},
        ],
        'documentos': [
          {'id': 11, 'tipo': 'Arquitetura', 'titulo': 'Arq v2', 'data_criacao': '2026-10-01T10:00:00.000Z', 'selecionado': true},
          {'id': 12, 'tipo': 'API', 'titulo': 'API v1', 'data_criacao': '2026-10-02T10:00:00.000Z', 'selecionado': false},
        ],
        'requisitos_total': 14,
      });

      expect(contexto.projeto.id, 7);
      expect(contexto.projeto.nome, 'Loja');
      expect(contexto.projeto.modelo, 'Scrum');
      expect(contexto.tecnologias.map((t) => t.nome), ['Node.js', 'React']);
      expect(contexto.tecnologias.first.categoria, 'Backend');
      expect(contexto.documentos, hasLength(2));
      expect(contexto.documentos.first.dataCriacao, DateTime.utc(2026, 10, 1, 10));
      expect(contexto.requisitosTotal, 14);
      expect(contexto.idsSelecionadosPadrao, [11]);
      expect(contexto.semTecnologias, isFalse);
    });

    test('aceita ids e contagens como String (bigint do Postgres)', () {
      final contexto = ContextoCodigo.fromJson({
        'projeto': {'id': '7', 'nome': 'Loja'},
        'documentos': [
          {'id': '11', 'tipo': 'API', 'titulo': 'API', 'selecionado': 'true'},
          {'id': '12.0', 'tipo': 'API', 'titulo': 'sem id válido'},
        ],
        'requisitos_total': '9',
      });

      expect(contexto.projeto.id, 7);
      expect(contexto.requisitosTotal, 9);
      expect(contexto.documentos, hasLength(1)); // '12.0' não é um id inteiro
      expect(contexto.documentos.single.id, 11);
      expect(contexto.documentos.single.selecionado, isTrue);
    });

    test('tolera JSON vazio, nulos e itens inválidos', () {
      final vazio = ContextoCodigo.fromJson({});
      expect(vazio.projeto.id, isNull);
      expect(vazio.projeto.nome, '');
      expect(vazio.tecnologias, isEmpty);
      expect(vazio.documentos, isEmpty);
      expect(vazio.requisitosTotal, 0);
      expect(vazio.semTecnologias, isTrue);

      final sujo = ContextoCodigo.fromJson({
        'projeto': 'x',
        'tecnologias': [null, 'texto', {'nome': ''}, {'nome': 'Dart'}],
        'documentos': [null, {'tipo': 'API'}, {'id': null}],
        'requisitos_total': null,
      });
      expect(sujo.tecnologias.map((t) => t.nome), ['Dart']);
      expect(sujo.documentos, isEmpty);
      expect(sujo.requisitosTotal, 0);
    });
  });

  group('ProgressoGeracao', () {
    test('fromJson aceita números como String e tolera ausências', () {
      final progresso = ProgressoGeracao.fromJson({
        'camada': '2',
        'camadasTotal': 4,
        'camadaNome': 'Serviços',
        'arquivosConcluidos': '12',
        'arquivosTotal': '24',
      });

      expect(progresso.camada, 2);
      expect(progresso.camadasTotal, 4);
      expect(progresso.camadaNome, 'Serviços');
      expect(progresso.arquivosConcluidos, 12);
      expect(progresso.arquivosTotal, 24);

      final vazio = ProgressoGeracao.fromJson({});
      expect(vazio.camada, 0);
      expect(vazio.camadaNome, '');
      expect(vazio.arquivosTotal, 0);
    });

    test('fração: indeterminada sem plano, proporcional com plano, limitada a 0..1', () {
      expect(const ProgressoGeracao().fracao, isNull);
      expect(const ProgressoGeracao().temPlano, isFalse);
      expect(const ProgressoGeracao(arquivosConcluidos: 0, arquivosTotal: 10).fracao, 0.0);
      expect(const ProgressoGeracao(arquivosConcluidos: 12, arquivosTotal: 24).fracao, 0.5);
      expect(const ProgressoGeracao(arquivosConcluidos: 24, arquivosTotal: 24).fracao, 1.0);
      expect(const ProgressoGeracao(arquivosConcluidos: 30, arquivosTotal: 24).fracao, 1.0);
      expect(const ProgressoGeracao(arquivosConcluidos: -3, arquivosTotal: 24).fracao, 0.0);
      expect(const ProgressoGeracao(arquivosConcluidos: 6, arquivosTotal: 24).percentual, 25);
    });
  });

  group('rotuloEtapaGeracao', () {
    test('rótulos fixos das etapas sem progresso', () {
      expect(rotuloEtapaGeracao('montando_contexto'), 'Lendo requisitos e documentos do projeto…');
      expect(rotuloEtapaGeracao('planejando_arquitetura'), 'Planejando a arquitetura e os arquivos…');
      expect(rotuloEtapaGeracao('verificando_consistencia'), 'Verificando a consistência entre os arquivos…');
      expect(rotuloEtapaGeracao('salvando_documento'), 'Salvando o código gerado…');
    });

    test('verificando_consistencia mantém o rótulo fixo mesmo com o progresso final da geração', () {
      const progressoFinal = ProgressoGeracao(
        camada: 4,
        camadasTotal: 4,
        camadaNome: 'Rotas',
        arquivosConcluidos: 30,
        arquivosTotal: 30,
      );
      expect(
        rotuloEtapaGeracao('verificando_consistencia', progressoFinal),
        'Verificando a consistência entre os arquivos…',
      );
    });

    test('a ordem das etapas do contrato inclui a verificação entre gerar e salvar', () {
      expect(etapasGeracaoCodigo, [
        'montando_contexto',
        'planejando_arquitetura',
        'gerando_codigo',
        'verificando_consistencia',
        'salvando_documento',
      ]);
    });

    test('gerando_codigo detalha camada e arquivos', () {
      const progresso = ProgressoGeracao(
        camada: 2,
        camadasTotal: 4,
        camadaNome: 'Serviços',
        arquivosConcluidos: 12,
        arquivosTotal: 24,
      );
      expect(
        rotuloEtapaGeracao('gerando_codigo', progresso),
        'Gerando código — camada 2/4 (Serviços) · 12/24 arquivos',
      );
    });

    test('gerando_codigo se adapta a progresso ausente ou parcial', () {
      expect(rotuloEtapaGeracao('gerando_codigo'), 'Gerando código…');
      expect(
        rotuloEtapaGeracao('gerando_codigo', const ProgressoGeracao(camada: 1, camadasTotal: 3, arquivosTotal: 8)),
        'Gerando código — camada 1/3 · 0/8 arquivos',
      );
      expect(
        rotuloEtapaGeracao('gerando_codigo', const ProgressoGeracao(arquivosConcluidos: 2, arquivosTotal: 8)),
        'Gerando código · 2/8 arquivos',
      );
    });

    test('etapa nula ou desconhecida tem rótulo genérico', () {
      expect(rotuloEtapaGeracao(null), 'Iniciando a geração…');
      expect(rotuloEtapaGeracao(''), 'Iniciando a geração…');
      expect(rotuloEtapaGeracao('etapa_nova'), 'Processando…');
    });

    test('cobre todas as etapas do contrato', () {
      for (final etapa in etapasGeracaoCodigo) {
        expect(rotuloEtapaGeracao(etapa), isNot('Processando…'), reason: etapa);
      }
    });
  });

  group('StatusGeracaoCodigo.fromJson', () {
    test('processing sem progress (primeiras etapas)', () {
      final status = StatusGeracaoCodigo.fromJson({
        'id': 'abc',
        'status': 'processing',
        'stage': 'montando_contexto',
      });

      expect(status.id, 'abc');
      expect(status.emAndamento, isTrue);
      expect(status.concluido, isFalse);
      expect(status.comErro, isFalse);
      expect(status.progress, isNull);
      expect(status.fracao, isNull);
      expect(status.rotulo, 'Lendo requisitos e documentos do projeto…');
    });

    test('processing com progress calcula a fração e o rótulo', () {
      final status = StatusGeracaoCodigo.fromJson({
        'id': 1,
        'status': 'processing',
        'stage': 'gerando_codigo',
        'progress': {
          'camada': 1,
          'camadasTotal': 3,
          'camadaNome': 'Modelos',
          'arquivosConcluidos': 3,
          'arquivosTotal': 12,
        },
      });

      expect(status.id, '1');
      expect(status.fracao, 0.25);
      expect(status.rotulo, 'Gerando código — camada 1/3 (Modelos) · 3/12 arquivos');
    });

    test('verificando_consistencia: barra segue DETERMINADA com os valores finais (30/30)', () {
      final status = StatusGeracaoCodigo.fromJson({
        'id': 'job-1',
        'status': 'processing',
        'stage': 'verificando_consistencia',
        'progress': {
          'camada': 4,
          'camadasTotal': 4,
          'camadaNome': 'Rotas',
          'arquivosConcluidos': 30,
          'arquivosTotal': 30,
        },
      });

      expect(status.emAndamento, isTrue);
      expect(status.fracao, 1.0);
      expect(status.rotulo, 'Verificando a consistência entre os arquivos…');
    });

    test('progress nulo (null explícito) conta como ausente', () {
      final status = StatusGeracaoCodigo.fromJson({'status': 'processing', 'stage': 'planejando_arquitetura', 'progress': null});
      expect(status.progress, isNull);
    });

    test('done traz o resultado com o documento (id como String) e o resumo', () {
      final status = StatusGeracaoCodigo.fromJson({
        'id': 'job-1',
        'status': 'done',
        'stage': 'salvando_documento',
        'result': {
          'message': 'Código gerado com sucesso',
          'documento': {
            'id': '42',
            'projeto_id': '7',
            'tipo': 'Código-Fonte',
            'nome_do_arquivo': 'Código-Fonte - Loja',
            'descricao': 'Código gerado por IA',
            'arquivo_url': 'codigo-fonte://pendente',
            'data_criacao': '2026-11-02T14:30:00.000Z',
          },
          'resumo': {'arquivos_total': 24, 'arquivos_ok': 23, 'arquivos_com_problema': 1, 'camadas': 4},
        },
      });

      expect(status.concluido, isTrue);
      final resultado = status.result!;
      expect(resultado.message, 'Código gerado com sucesso');
      expect(resultado.documento!.id, 42);
      expect(resultado.documento!.projetoId, 7);
      expect(resultado.documento!.tipo, 'Código-Fonte');
      expect(resultado.documento!.arquivoUrl, 'codigo-fonte://pendente');
      expect(resultado.resumo.arquivosTotal, 24);
      expect(resultado.resumo.arquivosOk, 23);
      expect(resultado.resumo.arquivosComProblema, 1);
      expect(resultado.resumo.camadas, 4);
      expect(resultado.resumo.texto, '24 arquivos gerados, 1 com problema');
    });

    test('error traz a mensagem; status ausente vira processing', () {
      final erro = StatusGeracaoCodigo.fromJson({'status': 'error', 'error': 'A IA falhou'});
      expect(erro.comErro, isTrue);
      expect(erro.error, 'A IA falhou');

      // Texto em português do backend (ex.: limite da API) é preservado sem alteração.
      const limite = 'O limite de uso da API da Claude foi atingido (tokens/min). Tente novamente em alguns minutos.';
      expect(StatusGeracaoCodigo.fromJson({'status': 'error', 'error': limite}).error, limite);

      expect(StatusGeracaoCodigo.fromJson({}).emAndamento, isTrue);
    });
  });

  group('ResumoGeracao', () {
    test('texto: singular, plural e sem problemas', () {
      expect(const ResumoGeracao(arquivosTotal: 1).texto, '1 arquivo gerado');
      expect(const ResumoGeracao(arquivosTotal: 24).texto, '24 arquivos gerados');
      expect(const ResumoGeracao(arquivosTotal: 24, arquivosComProblema: 1).texto, '24 arquivos gerados, 1 com problema');
      expect(const ResumoGeracao(arquivosTotal: 24, arquivosComProblema: 3).texto, '24 arquivos gerados, 3 com problema');
    });

    test('fromJson deduz arquivos_ok e aceita camadas como lista', () {
      final resumo = ResumoGeracao.fromJson({
        'arquivos_total': '10',
        'arquivos_com_problema': '2',
        'camadas': [
          {'nome': 'a'},
          {'nome': 'b'},
        ],
      });

      expect(resumo.arquivosTotal, 10);
      expect(resumo.arquivosOk, 8);
      expect(resumo.camadas, 2);
    });

    test('resultado sem documento nem resumo usa padrões', () {
      final resultado = ResultadoGeracaoCodigo.fromJson({});
      expect(resultado.documento, isNull);
      expect(resultado.message, isNull);
      expect(resultado.resumo.arquivosTotal, 0);
    });
  });

  group('GithubStatus / ResultadoPublicacao', () {
    test('GithubStatus tolera ausências', () {
      final vazio = GithubStatus.fromJson({});
      expect(vazio.configurado, isFalse);
      expect(vazio.conectado, isFalse);
      expect(vazio.login, isNull);

      final conectado = GithubStatus.fromJson({'configurado': true, 'conectado': true, 'login': 'maria'});
      expect(conectado.conectado, isTrue);
      expect(conectado.login, 'maria');
    });

    test('ResultadoPublicacao lê repositório, contagem e ignorados', () {
      final resultado = ResultadoPublicacao.tryFromJson({
        'repositorio': {'url': 'https://github.com/maria/loja', 'owner': 'maria', 'nome': 'loja', 'privado': false},
        'publicados': '23',
        'ignorados': [
          {'caminho': 'assets/video.mp4', 'motivo': 'arquivo muito grande'},
          'sobras.bin',
        ],
      })!;

      expect(resultado.repositorio.nomeCompleto, 'maria/loja');
      expect(resultado.publicados, 23);
      expect(resultado.ignorados, hasLength(2));
      expect(resultado.ignorados.first.motivo, 'arquivo muito grande');
      expect(resultado.ignorados.last.caminho, 'sobras.bin');
    });

    test('ResultadoPublicacao sem repositório é inválido (null)', () {
      expect(ResultadoPublicacao.tryFromJson({'publicados': 3}), isNull);
    });

    test('ResultadoPublicacao (sucesso) sempre devolve um repositório publicado', () {
      final semCommit = ResultadoPublicacao.tryFromJson({
        'repositorio': {'url': 'https://github.com/maria/loja', 'owner': 'maria', 'nome': 'loja'},
        'publicados': 5,
      })!;
      expect(semCommit.repositorio.publicado, isTrue);

      final comCommit = ResultadoPublicacao.tryFromJson({
        'repositorio': {'url': 'https://github.com/maria/loja', 'commit_sha': 'abc1234def', 'publicado_em': '2026-11-02T15:00:00.000Z'},
        'publicados': 5,
      })!;
      expect(comCommit.repositorio.commitCurto, 'abc1234');
      expect(comCommit.repositorio.publicadoEm, DateTime.utc(2026, 11, 2, 15));
    });
  });

  group('arquivoUrlAbrivel (regra do arquivo_url)', () {
    test('só abre http/https com host', () {
      expect(arquivoUrlAbrivel('https://github.com/maria/loja'), isTrue);
      expect(arquivoUrlAbrivel('http://localhost:3000/x'), isTrue);
      expect(arquivoUrlAbrivel('HTTPS://GITHUB.COM/a/b'), isTrue);
      expect(arquivoUrlAbrivel('  https://github.com/a/b  '), isTrue);
    });

    test('nunca abre o marcador de documento não publicado', () {
      expect(arquivoUrlAbrivel('codigo-fonte://pendente'), isFalse);
    });

    test('rejeita nulo, vazio, sem esquema, sem host e outros esquemas', () {
      expect(arquivoUrlAbrivel(null), isFalse);
      expect(arquivoUrlAbrivel(''), isFalse);
      expect(arquivoUrlAbrivel('   '), isFalse);
      expect(arquivoUrlAbrivel('github.com/maria/loja'), isFalse);
      expect(arquivoUrlAbrivel('https://'), isFalse);
      expect(arquivoUrlAbrivel('httpfoo'), isFalse);
      expect(arquivoUrlAbrivel('javascript:alert(1)'), isFalse);
      expect(arquivoUrlAbrivel('file:///C:/segredo.txt'), isFalse);
      expect(arquivoUrlAbrivel('ftp://servidor/arquivo'), isFalse);
    });

    test('ehTipoCodigoFonte reconhece o tipo com tolerância a acento e caixa', () {
      expect(ehTipoCodigoFonte('Código-Fonte'), isTrue);
      expect(ehTipoCodigoFonte('codigo-fonte'), isTrue);
      expect(ehTipoCodigoFonte(' CÓDIGO-FONTE '), isTrue);
      expect(ehTipoCodigoFonte('Código'), isFalse);
      expect(ehTipoCodigoFonte('Arquitetura'), isFalse);
      expect(ehTipoCodigoFonte(null), isFalse);
    });
  });

  group('árvore de arquivos agrupada por pasta', () {
    ArquivoCodigo arq(String caminho, {StatusArquivoCodigo status = StatusArquivoCodigo.ok}) =>
        ArquivoCodigo(caminho: caminho, conteudo: 'x', status: status);

    test('agrupa por pasta: pastas antes dos arquivos, ordem alfabética sem caixa', () {
      final raiz = construirArvoreArquivos([
        arq('package.json'),
        arq('src/routes/produtos.js'),
        arq('README.md'),
        arq('src/app.js'),
        arq('Src/Outra/b.js'),
        arq('src/routes/clientes.js'),
        arq('docs/guia.md'),
      ]);

      expect(raiz.ehPasta, isTrue);
      expect(raiz.totalArquivos, 7);
      // Primeiro nível: pastas (docs, Src, src) e depois arquivos (package.json, README.md).
      // A comparação ignora a caixa; só no empate ("Src" x "src") a maiúscula vem antes.
      expect(raiz.filhos.map((n) => n.nome), ['docs', 'Src', 'src', 'package.json', 'README.md']);
      expect(raiz.filhos.take(3).every((n) => n.ehPasta), isTrue);
      expect(raiz.filhos.skip(3).every((n) => !n.ehPasta), isTrue);

      final src = raiz.filhos.firstWhere((n) => n.caminho == 'src');
      expect(src.caminho, 'src');
      expect(src.totalArquivos, 3);
      expect(src.filhos.map((n) => n.nome), ['routes', 'app.js']);

      final routes = src.filhos.first;
      expect(routes.caminho, 'src/routes');
      expect(routes.filhos.map((n) => n.nome), ['clientes.js', 'produtos.js']);
      expect(routes.filhos.first.caminho, 'src/routes/clientes.js');
      expect(routes.filhos.first.arquivo!.caminho, 'src/routes/clientes.js');
    });

    test('conta arquivos com problema por pasta', () {
      final raiz = construirArvoreArquivos([
        arq('a/ok.js'),
        arq('a/quebrado.js', status: StatusArquivoCodigo.falhou),
        arq('a/b/cortado.js', status: StatusArquivoCodigo.truncado),
        arq('c.js'),
      ]);

      expect(raiz.arquivosComProblema, 2);
      final pastaA = raiz.filhos.first;
      expect(pastaA.nome, 'a');
      expect(pastaA.totalArquivos, 3);
      expect(pastaA.arquivosComProblema, 2);
    });

    test('normaliza barras invertidas, "./" e barras duplas; ignora duplicados e vazios', () {
      final raiz = construirArvoreArquivos([
        arq('src\\app.js'),
        arq('./src/app.js'), // duplicado do anterior
        arq('//src//util.js'),
        arq(''),
        arq('   '),
      ]);

      expect(raiz.totalArquivos, 2);
      final src = raiz.filhos.single;
      expect(src.nome, 'src');
      expect(src.filhos.map((n) => n.nome), ['app.js', 'util.js']);
    });

    test('permite um arquivo e uma pasta com o mesmo nome', () {
      final raiz = construirArvoreArquivos([arq('lib'), arq('lib/main.dart')]);
      expect(raiz.filhos.map((n) => n.ehPasta), [true, false]);
      expect(raiz.filhos.map((n) => n.nome), ['lib', 'lib']);
    });

    test('lista vazia gera raiz vazia', () {
      final raiz = construirArvoreArquivos([]);
      expect(raiz.filhos, isEmpty);
      expect(raiz.totalArquivos, 0);
      expect(aplanarArvore(raiz, {}), isEmpty);
    });

    test('aplanarArvore respeita as pastas abertas e os níveis', () {
      final raiz = construirArvoreArquivos([
        arq('src/app.js'),
        arq('src/routes/produtos.js'),
        arq('README.md'),
      ]);

      final fechada = aplanarArvore(raiz, {});
      expect(fechada.map((l) => l.no.nome), ['src', 'README.md']);
      expect(fechada.first.aberta, isFalse);

      final aberta = aplanarArvore(raiz, {'src'});
      expect(aberta.map((l) => l.no.nome), ['src', 'routes', 'app.js', 'README.md']);
      expect(aberta.map((l) => l.nivel), [0, 1, 1, 0]);
      expect(aberta.first.aberta, isTrue);
      expect(aberta[1].aberta, isFalse);

      final tudo = aplanarArvore(raiz, {'src', 'src/routes'});
      expect(tudo.map((l) => l.no.nome), ['src', 'routes', 'produtos.js', 'app.js', 'README.md']);
      expect(tudo.map((l) => l.nivel), [0, 1, 2, 1, 0]);
    });

    test('pastasIniciaisAbertas limita a profundidade e garante o arquivo selecionado visível', () {
      final raiz = construirArvoreArquivos([
        arq('a/b/c/d/arquivo.js'),
        arq('a/x.js'),
      ]);

      expect(pastasIniciaisAbertas(raiz, profundidade: 1), {'a'});
      expect(pastasIniciaisAbertas(raiz, profundidade: 2), {'a', 'a/b'});
      expect(
        pastasIniciaisAbertas(raiz, profundidade: 1, caminhoArquivo: 'a/b/c/d/arquivo.js'),
        {'a', 'a/b', 'a/b/c', 'a/b/c/d'},
      );
    });

    test('pastasAncestrais', () {
      expect(pastasAncestrais('a/b/c.js'), ['a', 'a/b']);
      expect(pastasAncestrais('c.js'), isEmpty);
      expect(pastasAncestrais(''), isEmpty);
    });
  });

  group('sugerirNomeRepo', () {
    test('slug em minúsculas, sem acento, separado por hífen', () {
      expect(sugerirNomeRepo('Sistema de Gestão de Vendas'), 'sistema-de-gestao-de-vendas');
      expect(sugerirNomeRepo('Ação & Reação!!!'), 'acao-reacao');
      expect(sugerirNomeRepo('Ñandú Ção Ünïcødé ÀÉÎÕÛ'), 'nandu-cao-unicode-aeiou');
      expect(sugerirNomeRepo('Straße Œuvre Æther'), 'strasse-oeuvre-aether');
    });

    test('remove acentos de texto decomposto (NFD)', () {
      expect(sugerirNomeRepo('Cafe\u0301 com Lei\u0302te'), 'cafe-com-leite');
    });

    test('preserva o que já é válido (letras, números, ponto, sublinhado, hífen)', () {
      expect(sugerirNomeRepo('my-repo_v1.2'), 'my-repo_v1.2');
      expect(sugerirNomeRepo('MyRepo'), 'myrepo');
    });

    test('colapsa e apara separadores nas pontas', () {
      expect(sugerirNomeRepo('  --Hello__World..  '), 'hello__world');
      expect(sugerirNomeRepo('a   b---c'), 'a-b-c');
      expect(sugerirNomeRepo('(Projeto) [Teste]'), 'projeto-teste');
    });

    test('nunca termina com .git', () {
      expect(sugerirNomeRepo('meu.git'), 'meu');
      expect(sugerirNomeRepo('meu.git.git'), 'meu');
      expect(sugerirNomeRepo('git'), 'git');
      expect(sugerirNomeRepo('.git'), 'git'); // o ponto inicial é aparado
    });

    test('limita a 100 caracteres sem deixar separador no fim', () {
      final longo = sugerirNomeRepo('${'a' * 99} ${'b' * 50}');
      expect(longo.length, lessThanOrEqualTo(100));
      expect(longo.endsWith('-'), isFalse);
      expect(nomeRepoValido(longo), isTrue);

      expect(sugerirNomeRepo('x' * 300), 'x' * 100);
    });

    test('usa o nome padrão quando não sobra nada', () {
      expect(sugerirNomeRepo(''), 'projeto-fabrica');
      expect(sugerirNomeRepo('   '), 'projeto-fabrica');
      expect(sugerirNomeRepo('!!!???'), 'projeto-fabrica');
      expect(sugerirNomeRepo('日本語のプロジェクト'), 'projeto-fabrica');
      expect(sugerirNomeRepo('🚀🔥'), 'projeto-fabrica');
      expect(sugerirNomeRepo('...'), 'projeto-fabrica');
      expect(sugerirNomeRepo('_-_'), 'projeto-fabrica');
    });

    test('o resultado sempre aceita só [A-Za-z0-9._-] (1 a 100) para qualquer entrada', () {
      final entradas = [
        '',
        ' ',
        'Olá, Mundo!',
        'a/b\\c',
        'nome com\ttab\ne quebra',
        '日本語 mixed ñ ü',
        '🚀 Foguete 🚀',
        '${'z' * 250}.git',
        '_._',
        '-',
        '.',
        '..',
        'A' * 101,
        'ÀÁÂÃÄÅ' * 30,
        'a.git/b',
        'Projeto: "Teste" <script>',
      ];

      for (final entrada in entradas) {
        final nome = sugerirNomeRepo(entrada);
        expect(regexNomeRepo.hasMatch(nome), isTrue, reason: 'entrada: "$entrada" -> "$nome"');
        expect(nomeRepoValido(nome), isTrue, reason: 'entrada: "$entrada" -> "$nome"');
        expect(nome, isNot(anyOf('.', '..')), reason: 'entrada: "$entrada"');
      }
    });
  });

  group('nomeRepoErro / nomeRepoValido', () {
    test('aceita nomes válidos', () {
      for (final nome in ['a', 'meu-projeto', 'Meu_Projeto.v2', 'x' * 100, '.github', '1']) {
        expect(nomeRepoErro(nome), isNull, reason: nome);
        expect(nomeRepoValido(nome), isTrue, reason: nome);
      }
    });

    test('rejeita vazio, longo demais, caracteres inválidos e nomes reservados', () {
      expect(nomeRepoErro(''), 'Informe o nome do repositório.');
      expect(nomeRepoErro('x' * 101), contains('100'));
      expect(nomeRepoErro('meu projeto'), contains('letras, números'));
      expect(nomeRepoErro('ação'), contains('letras, números'));
      expect(nomeRepoErro('a/b'), contains('letras, números'));
      expect(nomeRepoErro('.'), contains('não é permitido'));
      expect(nomeRepoErro('..'), contains('não é permitido'));
      expect(nomeRepoValido('meu projeto'), isFalse);
    });
  });

  group('código em tempo real', () {
    ParcialGeracao parcial(int desde, List<Map<String, dynamic>> arquivos, {List<String>? plano}) => ParcialGeracao.fromJson({
          'titulo': 'Código-Fonte - Loja',
          'stack': ['Node.js'],
          'camadas': [
            {'nome': 'Base', 'arquivos': plano ?? ['a.js', 'b.js', 'c.js']},
          ],
          'arquivos': arquivos,
          'desde': desde,
          'total_arquivos': desde + arquivos.length,
        });
    Map<String, dynamic> arq(String caminho, [String conteudo = 'x', String status = 'ok']) =>
        {'caminho': caminho, 'conteudo': conteudo, 'status': status};

    test('ParcialGeracao lê plano, arquivos, desde e total (tolerante)', () {
      final p = parcial(2, [arq('c.js')]);
      expect(p.codigo.titulo, 'Código-Fonte - Loja');
      expect(p.codigo.camadas.single.arquivos, ['a.js', 'b.js', 'c.js']);
      expect(p.codigo.arquivos.single.caminho, 'c.js');
      expect(p.desde, 2);
      expect(p.totalArquivos, 3);

      final vazio = ParcialGeracao.fromJson({'desde': '-4', 'arquivos': 'lixo'});
      expect(vazio.desde, 0);
      expect(vazio.codigo.arquivos, isEmpty);
      expect(vazio.totalArquivos, 0);
    });

    test('junta os pedaços na ordem do plano e acompanha o último', () {
      final aoVivo = CodigoAoVivo();
      expect(aoVivo.temPlano, isFalse);
      expect(aoVivo.aplicar(null), isFalse);

      expect(aoVivo.aplicar(parcial(0, [arq('c.js')])), isTrue);
      expect(aoVivo.temPlano, isTrue);
      expect(aoVivo.recebidos, 1);
      expect(aoVivo.ultimo, 'c.js');
      expect(aoVivo.planejados, ['a.js', 'b.js', 'c.js']);
      expect(aoVivo.estaPronto('a.js'), isFalse);

      aoVivo.aplicar(parcial(1, [arq('a.js')]));
      expect(aoVivo.codigo.arquivos.map((a) => a.caminho), ['a.js', 'c.js']); // ordem do plano
      expect(aoVivo.ultimo, 'a.js');
      expect(aoVivo.totalProntos, 2);

      // Nada novo: não muda.
      expect(aoVivo.aplicar(parcial(2, [])), isFalse);
    });

    test('arquivo refeito (mesmo caminho) substitui o anterior; extra fora do plano entra no fim', () {
      final aoVivo = CodigoAoVivo()
        ..aplicar(parcial(0, [arq('a.js', '', 'falhou')]))
        ..aplicar(parcial(1, [arq('a.js', 'ok agora'), arq('src/novo.js')]));

      expect(aoVivo.recebidos, 3);
      expect(aoVivo.arquivo('a.js')!.conteudo, 'ok agora');
      expect(aoVivo.arquivo('a.js')!.ok, isTrue);
      expect(aoVivo.planejados, ['a.js', 'b.js', 'c.js', 'src/novo.js']);
    });

    test('pedaço fora de sequência: com desde 0 recomeça; com buraco, espera', () {
      final aoVivo = CodigoAoVivo()..aplicar(parcial(0, [arq('a.js'), arq('b.js')]));

      // Buraco (o app tem 2, veio a partir de 5): ignora os arquivos.
      aoVivo.aplicar(parcial(5, [arq('c.js')]));
      expect(aoVivo.recebidos, 2);
      expect(aoVivo.estaPronto('c.js'), isFalse);

      // Veio tudo de novo (desde 0): recomeça a partir dele.
      aoVivo.aplicar(parcial(0, [arq('c.js')]));
      expect(aoVivo.recebidos, 1);
      expect(aoVivo.codigo.arquivos.map((a) => a.caminho), ['c.js']);
    });
  });

  group('GitHub Pages', () {
    test('projetoAceitaPages: tipos com tela (sem diferenciar caixa/acento); API não', () {
      for (final tipo in ['Web', ' WEB ', 'Wéb', 'Mobile', 'Desktop', 'Híbrido', 'hibrido', 'Web e  Mobile']) {
        expect(projetoAceitaPages(tipo), isTrue, reason: tipo);
      }
      for (final tipo in ['API', 'api', 'Outro', '', null]) {
        expect(projetoAceitaPages(tipo), isFalse, reason: '$tipo');
      }
    });

    test('ResultadoPages lê ativado/url/motivo e monta a frase', () {
      final ligado = ResultadoPages.tryFromJson({'ativado': true, 'url': 'https://maria.github.io/site/', 'pasta': '/'})!;
      expect(ligado.ativado, isTrue);
      expect(ligado.url, 'https://maria.github.io/site/');
      expect(ligado.descricao, contains('GitHub Pages'));

      final fora = ResultadoPages.tryFromJson({'ativado': false, 'motivo': 'Repositório privado.'})!;
      expect(fora.ativado, isFalse);
      expect(fora.descricao, 'O GitHub Pages não foi ligado: Repositório privado.');

      // "ativado" sem URL não tem site para abrir.
      expect(ResultadoPages.tryFromJson({'ativado': true})!.ativado, isFalse);
      expect(ResultadoPages.tryFromJson(null), isNull);
      expect(ligado.compilado, isFalse);
    });

    test('ResultadoPages no modo Actions: app compilado, a frase cita a stack e a aba Actions', () {
      final flutter = ResultadoPages.tryFromJson({
        'ativado': true,
        'url': 'https://maria.github.io/clinica/',
        'modo': 'actions',
        'stack': 'flutter',
        'workflow': '.github/workflows/fabrica-pages.yml',
      })!;
      expect(flutter.compilado, isTrue);
      expect(flutter.stack, 'flutter');
      expect(flutter.descricao, contains('compila o app Flutter'));
      expect(flutter.descricao, contains('Actions'));

      final react = ResultadoPages.tryFromJson({'ativado': true, 'url': 'https://x.github.io/y/', 'modo': 'actions', 'stack': 'vite'})!;
      expect(react.descricao, contains('o app React'));
    });

    test('pages vem na geração e na publicação; pages_url fica no repositório', () {
      final repo = {
        'url': 'https://github.com/maria/site',
        'commit_sha': 'abc',
        'pages_url': 'https://maria.github.io/site/',
      };
      final geracao = ResultadoGithubGeracao.tryFromJson({
        'ok': true,
        'repositorio': repo,
        'pages': {'ativado': true, 'url': 'https://maria.github.io/site/'},
      })!;
      expect(geracao.pages!.ativado, isTrue);
      expect(geracao.repositorio!.pagesUrl, 'https://maria.github.io/site/');

      final publicacao = ResultadoPublicacao.tryFromJson({
        'repositorio': repo,
        'pages': {'ativado': false, 'motivo': 'x'},
      })!;
      expect(publicacao.pages!.ativado, isFalse);
      expect(publicacao.repositorio.pagesUrl, 'https://maria.github.io/site/');

      // Sem Pages pedido: nada.
      expect(ResultadoGithubGeracao.tryFromJson({'ok': true})!.pages, isNull);
      expect(RepositorioGithub.fromJson({'url': 'https://github.com/maria/site'}).pagesUrl, isNull);
    });

    test('comoPublicado mantém o endereço do site', () {
      final repo = RepositorioGithub.fromJson({
        'url': 'https://github.com/maria/site',
        'pages_url': 'https://maria.github.io/site/',
      }).comoPublicado();
      expect(repo.pagesUrl, 'https://maria.github.io/site/');
    });

    test('DestinoCodigo: pages só vai no JSON quando pedido', () {
      expect(const DestinoCodigo.novo(nome: 'site', privado: false, pages: true).toJson(),
          {'tipo': 'novo', 'nome': 'site', 'privado': false, 'pages': true});
      expect(const DestinoCodigo.novo(nome: 'site').toJson(), {'tipo': 'novo', 'nome': 'site', 'privado': true});
    });
  });

  group('ResultadoCi', () {
    test('lê incluido/caminho/motivo e monta a frase', () {
      final incluido = ResultadoCi.tryFromJson({'incluido': true, 'caminho': '.github/workflows/fabrica-ci.yml'})!;
      expect(incluido.incluido, isTrue);
      expect(incluido.descricao, contains('(.github/workflows/fabrica-ci.yml)'));

      final fora = ResultadoCi.tryFromJson({'incluido': false, 'motivo': 'Reconecte o GitHub.'})!;
      expect(fora.descricao, 'Sem workflow do GitHub Actions: Reconecte o GitHub.');

      expect(ResultadoCi.tryFromJson(null), isNull);
      expect(ResultadoCi.tryFromJson('x'), isNull);
    });

    test('vem no resultado da geração e na publicação pelo botão', () {
      final geracao = ResultadoGithubGeracao.tryFromJson({
        'ok': true,
        'ci': {'incluido': true, 'caminho': '.github/workflows/fabrica-ci.yml'},
      })!;
      expect(geracao.ci!.incluido, isTrue);
      expect(ResultadoGithubGeracao.tryFromJson({'ok': true})!.ci, isNull);

      final publicacao = ResultadoPublicacao.tryFromJson({
        'repositorio': {'url': 'https://github.com/maria/loja', 'nome': 'loja'},
        'ci': {'incluido': false, 'motivo': 'sem permissão'},
      })!;
      expect(publicacao.ci!.motivo, 'sem permissão');
    });
  });
}
