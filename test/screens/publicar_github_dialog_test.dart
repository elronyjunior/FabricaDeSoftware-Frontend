import 'dart:async';

import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/github_publicacao.dart';
import 'package:fabrica_software_app/screens/Documento/components/Publicar_GitHub_Dialog.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/github_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../helpers/github_api_falsa.dart';

const _desconectado = GithubStatus(configurado: true, conectado: false);
const _conectado = GithubStatus(configurado: true, conectado: true, login: 'maria');

class _AbrirUrlFalso {
  _AbrirUrlFalso([List<bool>? respostas]) : respostas = respostas ?? [true];

  final List<Uri> abertas = [];

  /// Resultados de cada abertura, em ordem (o último se repete).
  final List<bool> respostas;

  Future<bool> call(Uri url) async {
    abertas.add(url);
    return respostas.length > 1 ? respostas.removeAt(0) : respostas.first;
  }
}

class _Host {
  Object? resultado = 'ainda-aberto';
  bool get fechou => resultado != 'ainda-aberto';
}

Future<_Host> _abrir(
  WidgetTester tester,
  GithubApiFalsa api, {
  RepositorioGithub? existente,
  _AbrirUrlFalso? abrir,
  Size tamanho = const Size(1000, 1100),
  String nomeBase = 'Loja Virtual',
  Duration tempoLimiteConexao = const Duration(minutes: 3),
  bool aceitaPages = false,
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final host = _Host();
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                host.resultado = await showDialog<RepositorioGithub>(
                  context: context,
                  builder: (_) => PublicarGithubDialog(
                    documentoId: 9,
                    nomeBase: nomeBase,
                    repositorioExistente: existente,
                    aceitaPages: aceitaPages,
                    service: api,
                    abrirUrl: abrir?.call,
                    tempoLimiteConexao: tempoLimiteConexao,
                  ),
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('abrir'));
  await _assentar(tester);
  return host;
}

/// Deixa as chamadas assíncronas (fakes) terminarem e a UI ser reconstruída.
Future<void> _assentar(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Avança o relógio (os timers do polling) e reconstrói a UI.
Future<void> _avancar(WidgetTester tester, [Duration duracao = const Duration(seconds: 2)]) async {
  await tester.pump(duracao);
  await tester.pump(const Duration(milliseconds: 50));
}

bool _habilitado(WidgetTester tester, String texto) {
  final botao = find.ancestor(of: find.text(texto), matching: find.bySubtype<ButtonStyleButton>());
  return tester.widget<ButtonStyleButton>(botao).enabled;
}

TextField _campoNome(WidgetTester tester) => tester.widget<TextField>(find.byKey(const Key('nome-repositorio')));

Future<void> _tocarPublicar(WidgetTester tester) async {
  await tester.tap(find.text('Publicar'));
  await tester.pump();
  await tester.pump();
}

void main() {
  group('passo 1: conexão com o GitHub', () {
    testWidgets('mostra "verificando" até o status chegar e então o formulário', (tester) async {
      final api = GithubApiFalsa()..statusPendente = Completer<GithubStatus>();
      await _abrir(tester, api);

      expect(find.text('Verificando conexão com o GitHub…'), findsOneWidget);
      expect(find.textContaining('Nome do repositório'), findsNothing);

      api.statusPendente!.complete(_conectado);
      await _assentar(tester);

      expect(find.text('Verificando conexão com o GitHub…'), findsNothing);
      expect(find.textContaining('Nome do repositório'), findsOneWidget);
    });

    testWidgets('servidor sem GitHub configurado: mensagem e só "Fechar"', (tester) async {
      final api = GithubApiFalsa(status: const GithubStatus(configurado: false));
      await _abrir(tester, api);

      expect(find.byKey(const Key('github-nao-configurado')), findsOneWidget);
      expect(find.text('A integração com o GitHub não está configurada neste servidor.'), findsOneWidget);
      expect(find.text('Fechar'), findsOneWidget);
      expect(find.text('Conectar ao GitHub'), findsNothing);
      expect(find.text('Publicar'), findsNothing);
    });

    testWidgets('erro ao consultar o status: mensagem e "Tentar de novo"', (tester) async {
      final api = GithubApiFalsa()
        ..statuses.clear()
          ..statuses.addAll([ApiException('Erro interno do servidor.', 500), _conectado]);
      await _abrir(tester, api);

      expect(find.text('Erro interno do servidor.'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await _assentar(tester);

      expect(find.text('Erro interno do servidor.'), findsNothing);
      expect(find.textContaining('Nome do repositório'), findsOneWidget);
    });

    testWidgets('não conectado: "Conectar ao GitHub" abre o navegador externo e aguarda a autorização', (tester) async {
      final abrir = _AbrirUrlFalso();
      final api = GithubApiFalsa(status: _desconectado);
      await _abrir(tester, api, abrir: abrir);

      expect(find.text('Conectar ao GitHub'), findsOneWidget);
      expect(find.text('Publicar'), findsNothing);

      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);

      expect(api.chamadasIniciarConexao, 1);
      expect(abrir.abertas, [Uri.parse('https://github.com/login/oauth/authorize?client_id=abc&state=xyz')]);
      expect(find.text('Aguardando autorização no navegador…'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Abrir novamente'), findsOneWidget);
    });

    testWidgets('faz polling a cada 2 s e, ao conectar, mostra o formulário com o @login', (tester) async {
      final api = GithubApiFalsa()
        ..statuses.clear()
          ..statuses.addAll([_desconectado, _desconectado, _desconectado, _conectado]);
      await _abrir(tester, api, abrir: _AbrirUrlFalso());

      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);
      expect(api.chamadasStatus, 1); // só a consulta inicial

      await _avancar(tester); // 2 s -> consulta #2 (ainda desconectado)
      expect(api.chamadasStatus, 2);
      expect(find.text('Aguardando autorização no navegador…'), findsOneWidget);

      await _avancar(tester); // consulta #3
      expect(api.chamadasStatus, 3);
      expect(find.text('Aguardando autorização no navegador…'), findsOneWidget);

      await _avancar(tester); // consulta #4 -> conectado
      expect(api.chamadasStatus, 4);
      expect(find.text('Aguardando autorização no navegador…'), findsNothing);
      expect(find.text('@maria'), findsOneWidget);
      expect(find.text('Publicar'), findsOneWidget);

      // O polling termina ao conectar.
      await _avancar(tester, const Duration(seconds: 20));
      expect(api.chamadasStatus, 4);
    });

    testWidgets('"Cancelar" interrompe o polling e volta ao passo de conectar', (tester) async {
      final api = GithubApiFalsa(status: _desconectado);
      await _abrir(tester, api, abrir: _AbrirUrlFalso());
      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);
      await _avancar(tester);
      final consultas = api.chamadasStatus;

      await tester.tap(find.text('Cancelar'));
      await tester.pump();

      expect(find.text('Aguardando autorização no navegador…'), findsNothing);
      expect(find.text('Conectar ao GitHub'), findsOneWidget);

      await _avancar(tester, const Duration(seconds: 30));
      expect(api.chamadasStatus, consultas); // nenhum polling depois de cancelar
      expect(tester.takeException(), isNull);
    });

    testWidgets('sem autorização dentro do limite (~3 min), volta ao passo de conectar com mensagem', (tester) async {
      final api = GithubApiFalsa(status: _desconectado);
      await _abrir(tester, api, abrir: _AbrirUrlFalso(), tempoLimiteConexao: const Duration(seconds: 6));
      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);

      await _avancar(tester);
      await _avancar(tester);
      expect(find.text('Aguardando autorização no navegador…'), findsOneWidget);
      await _avancar(tester);

      expect(find.text('Aguardando autorização no navegador…'), findsNothing);
      expect(find.byKey(const Key('erro-conexao')), findsOneWidget);
      expect(find.textContaining('Tempo esgotado aguardando a autorização'), findsOneWidget);
      expect(find.text('Conectar ao GitHub'), findsOneWidget);
    });

    testWidgets('o limite padrão é de ~3 minutos (90 consultas de 2 s)', (tester) async {
      final api = GithubApiFalsa(status: _desconectado);
      await _abrir(tester, api, abrir: _AbrirUrlFalso());
      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);

      await _avancar(tester, const Duration(minutes: 3));
      // A cada 2 s: 90 consultas de polling + a inicial.
      expect(api.chamadasStatus, 91);
      expect(find.textContaining('Tempo esgotado aguardando a autorização'), findsOneWidget);
    });

    testWidgets('respeita expiraEmSegundos quando ele é menor que o limite', (tester) async {
      final api = GithubApiFalsa(status: _desconectado)
        ..conexao = const ConexaoGithubIniciada(url: 'https://github.com/login/oauth/authorize?state=1', expiraEmSegundos: 4);
      await _abrir(tester, api, abrir: _AbrirUrlFalso());
      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);

      await _avancar(tester);
      await _avancar(tester);

      expect(find.textContaining('Tempo esgotado aguardando a autorização'), findsOneWidget);
      expect(api.chamadasStatus, 3);
    });

    testWidgets('polling tolera falhas transitórias de rede', (tester) async {
      final api = GithubApiFalsa()
        ..statuses.clear()
          ..statuses.addAll([_desconectado, http.ClientException('sem rede'), _conectado]);
      await _abrir(tester, api, abrir: _AbrirUrlFalso());
      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);

      await _avancar(tester); // falha
      expect(find.text('Aguardando autorização no navegador…'), findsOneWidget);

      await _avancar(tester); // conectado
      expect(find.text('@maria'), findsOneWidget);
    });

    testWidgets('navegador não abriu: avisa e "Abrir novamente" tenta de novo', (tester) async {
      final abrir = _AbrirUrlFalso([false, true]); // a 1ª abertura falha, a 2ª funciona
      final api = GithubApiFalsa(status: _desconectado);
      await _abrir(tester, api, abrir: abrir);

      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);
      expect(find.byKey(const Key('aviso-navegador')), findsOneWidget);
      expect(find.text('Aguardando autorização no navegador…'), findsOneWidget);

      await tester.tap(find.text('Abrir novamente'));
      await _assentar(tester);

      expect(abrir.abertas, hasLength(2));
      expect(abrir.abertas.first, abrir.abertas.last);
      expect(find.byKey(const Key('aviso-navegador')), findsNothing);
    });

    testWidgets('503 ao iniciar a conexão: mostra "não configurado"', (tester) async {
      final api = GithubApiFalsa(status: _desconectado)
        ..conexao = GithubApiException('GitHub não configurado', statusCode: 503, codigo: 'github_nao_configurado');
      final abrir = _AbrirUrlFalso();
      await _abrir(tester, api, abrir: abrir);

      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);

      expect(find.byKey(const Key('github-nao-configurado')), findsOneWidget);
      expect(abrir.abertas, isEmpty);
    });

    testWidgets('outro erro ao iniciar a conexão: mostra a mensagem e permite tentar de novo', (tester) async {
      final api = GithubApiFalsa(status: _desconectado)..conexao = ApiException('Erro interno do servidor.', 500);
      await _abrir(tester, api, abrir: _AbrirUrlFalso());

      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);

      expect(find.byKey(const Key('erro-conexao')), findsOneWidget);
      expect(find.text('Erro interno do servidor.'), findsOneWidget);
      expect(_habilitado(tester, 'Conectar ao GitHub'), isTrue);
    });

    testWidgets('link de autorização que não é http(s) nunca é aberto', (tester) async {
      final api = GithubApiFalsa(status: _desconectado)
        ..conexao = const ConexaoGithubIniciada(url: 'javascript:alert(1)', expiraEmSegundos: 600);
      final abrir = _AbrirUrlFalso();
      await _abrir(tester, api, abrir: abrir);

      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);

      expect(abrir.abertas, isEmpty);
      expect(find.textContaining('link de autorização inválido'), findsOneWidget);
    });

    testWidgets('fechar o diálogo durante a espera cancela o polling', (tester) async {
      final api = GithubApiFalsa(status: _desconectado);
      final host = await _abrir(tester, api, abrir: _AbrirUrlFalso());
      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);
      final consultas = api.chamadasStatus;

      await tester.tap(find.byTooltip('Fechar'));
      await _assentar(tester);
      expect(host.fechou, isTrue);
      expect(host.resultado, isNull);

      await _avancar(tester, const Duration(seconds: 60));
      expect(api.chamadasStatus, consultas);
      expect(tester.takeException(), isNull);
    });
  });

  group('passo 2: formulário', () {
    testWidgets('mostra @login, "Desconectar", nome sugerido, privado ligado e o aviso', (tester) async {
      await _abrir(tester, GithubApiFalsa());

      expect(find.byKey(const Key('login-github')), findsOneWidget);
      expect(find.text('@maria'), findsOneWidget);
      expect(find.text('Desconectar'), findsOneWidget);
      expect(_campoNome(tester).controller!.text, 'loja-virtual'); // sugerirNomeRepo('Loja Virtual')
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('switch-privado'))).value, isTrue);
      expect(find.text('Repositório privado'), findsOneWidget);
      expect(
        find.text('Isto cria um repositório novo na sua conta do GitHub e envia todos os arquivos num único commit.'),
        findsOneWidget,
      );
      expect(find.text('Descrição (opcional)'), findsOneWidget);
      expect(_habilitado(tester, 'Publicar'), isTrue);
    });

    testWidgets('o nome sugerido remove acentos e símbolos do nome do projeto', (tester) async {
      await _abrir(tester, GithubApiFalsa(), nomeBase: 'Sistema de Gestão & Vendas (v2)');

      expect(_campoNome(tester).controller!.text, 'sistema-de-gestao-vendas-v2');
    });

    testWidgets('validação em tempo real do nome (^[A-Za-z0-9._-]{1,100}\$)', (tester) async {
      await _abrir(tester, GithubApiFalsa());

      await tester.enterText(find.byKey(const Key('nome-repositorio')), 'nome inválido!');
      await tester.pump();
      expect(find.textContaining('Use apenas letras, números'), findsOneWidget);
      expect(_habilitado(tester, 'Publicar'), isFalse);

      await tester.enterText(find.byKey(const Key('nome-repositorio')), '');
      await tester.pump();
      expect(find.text('Informe o nome do repositório.'), findsOneWidget);
      expect(_habilitado(tester, 'Publicar'), isFalse);

      await tester.enterText(find.byKey(const Key('nome-repositorio')), 'a' * 101);
      await tester.pump();
      expect(find.text('Use no máximo 100 caracteres.'), findsOneWidget);
      expect(_habilitado(tester, 'Publicar'), isFalse);

      await tester.enterText(find.byKey(const Key('nome-repositorio')), '..');
      await tester.pump();
      expect(find.text('Este nome não é permitido pelo GitHub.'), findsOneWidget);
      expect(_habilitado(tester, 'Publicar'), isFalse);

      await tester.enterText(find.byKey(const Key('nome-repositorio')), 'meu-repo_v1.2');
      await tester.pump();
      expect(find.textContaining('Use apenas letras'), findsNothing);
      expect(find.text('Informe o nome do repositório.'), findsNothing);
      expect(_habilitado(tester, 'Publicar'), isTrue);
    });

    testWidgets('descrição aceita até 350 caracteres', (tester) async {
      await _abrir(tester, GithubApiFalsa());

      await tester.enterText(find.byKey(const Key('descricao-repositorio')), 'd' * 400);
      await tester.pump();

      expect(tester.widget<TextField>(find.byKey(const Key('descricao-repositorio'))).controller!.text.length, 350);
      expect(find.text('350/350'), findsOneWidget);
    });

    testWidgets('publicar envia nome, visibilidade e descrição', (tester) async {
      final api = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      await _abrir(tester, api);

      await tester.enterText(find.byKey(const Key('nome-repositorio')), 'minha-loja');
      await tester.enterText(find.byKey(const Key('descricao-repositorio')), '  Loja online  ');
      await tester.tap(find.byKey(const Key('switch-privado'))); // desliga -> público
      await tester.pump();
      expect(find.text('Qualquer pessoa na internet poderá ver o repositório.'), findsOneWidget);

      await _tocarPublicar(tester);

      expect(api.publicacoes, hasLength(1));
      expect(api.publicacoes.single['documentoId'], 9);
      expect(api.publicacoes.single['nomeRepo'], 'minha-loja');
      expect(api.publicacoes.single['privado'], isFalse);
      expect(api.publicacoes.single['descricao'], 'Loja online');
    });

    testWidgets('descrição vazia vai como nula e privado vai ligado por padrão', (tester) async {
      final api = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      await _abrir(tester, api);

      await _tocarPublicar(tester);

      expect(api.publicacoes.single['descricao'], isNull);
      expect(api.publicacoes.single['privado'], isTrue);
    });

    testWidgets('durante a chamada: botão desabilitado com indicador, campos travados e sem fechar', (tester) async {
      final pendente = Completer<ResultadoPublicacao>();
      final api = GithubApiFalsa()
        ..publicacaoPendente = pendente
        ..statuses.add(_conectado);
      final host = await _abrir(tester, api);

      await _tocarPublicar(tester);

      expect(find.text('Publicando…'), findsOneWidget);
      expect(_habilitado(tester, 'Publicando…'), isFalse);
      expect(_campoNome(tester).enabled, isFalse);
      expect(_habilitado(tester, 'Desconectar'), isFalse);
      expect(_habilitado(tester, 'Cancelar'), isFalse);

      // Nem o X nem o toque fora fecham enquanto publica.
      await tester.tap(find.byTooltip('Fechar'), warnIfMissed: false);
      await tester.tapAt(const Offset(5, 5));
      await _assentar(tester);
      expect(find.text('Publicando…'), findsOneWidget);
      expect(host.fechou, isFalse);

      // Tocar no botão desabilitado não dispara uma segunda publicação.
      await tester.tap(find.text('Publicando…'), warnIfMissed: false);
      await tester.pump();
      expect(api.publicacoes, hasLength(1));

      pendente.complete(publicacaoComSucessoDeTeste());
      await _assentar(tester);
      expect(find.text('Publicado!'), findsOneWidget);
    });

    testWidgets('"Desconectar" chama o backend e volta ao passo de conectar', (tester) async {
      final api = GithubApiFalsa();
      await _abrir(tester, api);

      await tester.tap(find.text('Desconectar'));
      await _assentar(tester);

      expect(api.chamadasDesconectar, 1);
      expect(find.text('Conectar ao GitHub'), findsOneWidget);
      expect(find.text('@maria'), findsNothing);
    });

    testWidgets('falha ao desconectar mostra o erro e continua no formulário', (tester) async {
      final api = GithubApiFalsa()..erroAoDesconectar = ApiException('Erro interno do servidor.', 500);
      await _abrir(tester, api);

      await tester.tap(find.text('Desconectar'));
      await _assentar(tester);

      expect(find.byKey(const Key('erro-publicacao')), findsOneWidget);
      expect(find.text('Erro interno do servidor.'), findsOneWidget);
      expect(find.text('@maria'), findsOneWidget);
    });
  });

  group('publicado com sucesso', () {
    testWidgets('mostra "Publicado!", o repositório, a contagem e os arquivos ignorados', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(
          publicacaoComSucessoDeTeste(
            publicados: 23,
            ignorados: const [
              ArquivoIgnorado(caminho: 'assets/video.mp4', motivo: 'arquivo muito grande'),
              ArquivoIgnorado(caminho: 'sobra.bin'),
            ],
          ),
        );
      await _abrir(tester, api);

      await _tocarPublicar(tester);

      expect(find.text('Publicado!'), findsOneWidget);
      expect(find.text('maria/loja-virtual · privado'), findsOneWidget);
      expect(find.text('23 arquivos enviados num único commit.'), findsOneWidget);
      expect(find.text('2 arquivos não foram enviados'), findsOneWidget);
      expect(find.text('assets/video.mp4 — arquivo muito grande'), findsNothing); // recolhido

      await tester.tap(find.text('2 arquivos não foram enviados'));
      await tester.pumpAndSettle();
      expect(find.text('assets/video.mp4 — arquivo muito grande'), findsOneWidget);
      expect(find.text('sobra.bin'), findsOneWidget);

      expect(find.text('Abrir no GitHub'), findsOneWidget);
      expect(find.text('Fechar'), findsOneWidget);
      // Backend sem informação de CI: nada sobre o workflow.
      expect(find.byKey(const Key('resultado-ci')), findsNothing);
    });

    testWidgets('diz se o workflow do GitHub Actions foi junto (ou por que não)', (tester) async {
      final base = publicacaoComSucessoDeTeste();
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(ResultadoPublicacao(
          repositorio: base.repositorio,
          publicados: base.publicados,
          ci: const ResultadoCi(incluido: false, motivo: 'Desconecte e conecte o GitHub de novo para incluir o CI.'),
        ));
      await _abrir(tester, api);

      await _tocarPublicar(tester);

      expect(find.byKey(const Key('resultado-ci')), findsOneWidget);
      expect(
        find.text('Sem workflow do GitHub Actions: Desconecte e conecte o GitHub de novo para incluir o CI.'),
        findsOneWidget,
      );
    });

    testWidgets('"Abrir no GitHub" abre a URL do repositório', (tester) async {
      final abrir = _AbrirUrlFalso();
      final api = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      await _abrir(tester, api, abrir: abrir);
      await _tocarPublicar(tester);

      await tester.tap(find.text('Abrir no GitHub'));
      await tester.pump();

      expect(abrir.abertas, [Uri.parse('https://github.com/maria/loja-virtual')]);
    });

    testWidgets('"Fechar" devolve o repositório ao chamador', (tester) async {
      final api = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      final host = await _abrir(tester, api);
      await _tocarPublicar(tester);

      await tester.tap(find.text('Fechar'));
      await _assentar(tester);

      final repositorio = host.resultado as RepositorioGithub;
      expect(repositorio.url, 'https://github.com/maria/loja-virtual');
      expect(repositorio.publicado, isTrue);
    });

    testWidgets('fechar tocando fora depois de publicar também devolve o repositório', (tester) async {
      final api = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      final host = await _abrir(tester, api);
      await _tocarPublicar(tester);

      await tester.tapAt(const Offset(5, 5)); // barreira do diálogo
      await _assentar(tester);

      expect(host.fechou, isTrue);
      expect((host.resultado as RepositorioGithub).nome, 'loja-virtual');
    });

    testWidgets('fechar sem publicar devolve null', (tester) async {
      final host = await _abrir(tester, GithubApiFalsa());

      await tester.tap(find.text('Cancelar'));
      await _assentar(tester);

      expect(host.resultado, isNull);
    });
  });

  group('erros da publicação', () {
    Future<_Host> abrirEPublicar(
      WidgetTester tester,
      GithubApiFalsa api, {
      _AbrirUrlFalso? abrir,
    }) async {
      final host = await _abrir(tester, api, abrir: abrir);
      await _tocarPublicar(tester);
      return host;
    }

    testWidgets('409 nome_em_uso: erro inline no campo; some ao editar o nome', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.addAll([
          GithubApiException('nome em uso', statusCode: 409, codigo: 'nome_em_uso'),
          publicacaoComSucessoDeTeste(),
        ]);
      await abrirEPublicar(tester, api);

      expect(
        find.text('Já existe um repositório com este nome na sua conta do GitHub. Escolha outro nome.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('erro-publicacao')), findsNothing); // erro é no campo, não em banner
      expect(find.textContaining('Nome do repositório'), findsOneWidget); // continua no formulário
      expect(_habilitado(tester, 'Publicar'), isTrue);

      await tester.enterText(find.byKey(const Key('nome-repositorio')), 'loja-virtual-2');
      await tester.pump();
      expect(find.textContaining('Já existe um repositório com este nome'), findsNothing);

      await _tocarPublicar(tester);
      expect(api.publicacoes.map((p) => p['nomeRepo']), ['loja-virtual', 'loja-virtual-2']);
      expect(find.text('Publicado!'), findsOneWidget);
    });

    testWidgets('409 publicacao_em_andamento: mensagem amigável', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(GithubApiException('em andamento', statusCode: 409, codigo: 'publicacao_em_andamento'));
      await abrirEPublicar(tester, api);

      expect(find.byKey(const Key('erro-publicacao')), findsOneWidget);
      expect(find.textContaining('Já existe uma publicação em andamento'), findsOneWidget);
      expect(find.byKey(const Key('tentar-de-novo-publicacao')), findsNothing);
    });

    testWidgets('412 github_nao_conectado: volta ao passo de conectar', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(GithubApiException('não conectado', statusCode: 412, codigo: 'github_nao_conectado'));
      await abrirEPublicar(tester, api);

      expect(find.text('Conectar ao GitHub'), findsOneWidget);
      expect(find.byKey(const Key('erro-conexao')), findsOneWidget);
      expect(find.textContaining('Sua conta do GitHub não está conectada'), findsOneWidget);
      expect(find.textContaining('Nome do repositório'), findsNothing);
      expect(api.chamadasDesconectar, 0);
    });

    testWidgets('412 github_token_invalido: limpa a conexão e volta ao passo de conectar', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(GithubApiException('token inválido', statusCode: 412, codigo: 'github_token_invalido'));
      await abrirEPublicar(tester, api);

      expect(api.chamadasDesconectar, 1); // evita o polling enxergar o token antigo como "conectado"
      expect(find.text('Conectar ao GitHub'), findsOneWidget);
      expect(find.textContaining('token inválido ou revogado'), findsOneWidget);
    });

    testWidgets('502 github_erro com repositorio_url: mensagem, abrir o repo e "Tentar de novo" (que republica)', (tester) async {
      final abrir = _AbrirUrlFalso();
      final api = GithubApiFalsa()
        ..publicacoesResposta.addAll([
          GithubApiException(
            'O GitHub recusou o envio dos arquivos',
            statusCode: 502,
            codigo: 'github_erro',
            repositorioUrl: 'https://github.com/maria/loja-virtual',
          ),
          publicacaoComSucessoDeTeste(),
        ]);
      await abrirEPublicar(tester, api, abrir: abrir);

      expect(find.text('O GitHub recusou o envio dos arquivos'), findsOneWidget);
      expect(find.text('Abrir repositório'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
      expect(find.byKey(const Key('reconectar-github')), findsNothing);

      await tester.tap(find.text('Abrir repositório'));
      await tester.pump();
      expect(abrir.abertas, [Uri.parse('https://github.com/maria/loja-virtual')]);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pump();
      await tester.pump();

      expect(api.publicacoes, hasLength(2));
      expect(find.text('Publicado!'), findsOneWidget);
    });

    testWidgets('502 sem repositorio_url: só "Tentar de novo"', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(GithubApiException('O GitHub fora do ar', statusCode: 502, codigo: 'github_erro'));
      await abrirEPublicar(tester, api);

      expect(find.text('O GitHub fora do ar'), findsOneWidget);
      expect(find.text('Abrir repositório'), findsNothing);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('502 github_sem_permissao: oferece "Reconectar GitHub" (limpa a conexão e refaz o OAuth)', (tester) async {
      final abrir = _AbrirUrlFalso();
      final api = GithubApiFalsa()
        ..statuses.clear()
          ..statuses.addAll([_conectado, _desconectado, _conectado])
        ..publicacoesResposta.add(
          GithubApiException(
            'O token não tem permissão para criar repositórios',
            statusCode: 502,
            codigo: 'github_sem_permissao',
          ),
        );
      await abrirEPublicar(tester, api, abrir: abrir);

      expect(find.text('O token não tem permissão para criar repositórios'), findsOneWidget);
      expect(find.text('Reconectar GitHub'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsNothing); // sem reconectar, falharia de novo
      // 502 não é "sessão expirada": continua no formulário, sem tela de login.
      expect(find.textContaining('Nome do repositório'), findsOneWidget);

      await tester.tap(find.text('Reconectar GitHub'));
      await _assentar(tester);

      expect(api.chamadasDesconectar, 1);
      expect(api.chamadasIniciarConexao, 1);
      expect(abrir.abertas, hasLength(1));
      expect(find.text('Aguardando autorização no navegador…'), findsOneWidget);

      await _avancar(tester); // ainda desconectado
      expect(find.text('Aguardando autorização no navegador…'), findsOneWidget);
      await _avancar(tester); // autorizou
      expect(find.text('@maria'), findsOneWidget);
      expect(find.text('Publicar'), findsOneWidget);
    });

    testWidgets('500 com repositorio_url ("tente publicar novamente"): mensagem, abrir o repo e tentar de novo', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(
          GithubApiException(
            'O código foi enviado, mas não foi possível registrar no sistema. Tente publicar novamente.',
            statusCode: 500,
            repositorioUrl: 'https://github.com/maria/loja-virtual',
          ),
        );
      await abrirEPublicar(tester, api);

      expect(find.textContaining('Tente publicar novamente'), findsOneWidget);
      expect(find.text('Abrir repositório'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('503 github_nao_configurado: mostra a tela de não configurado', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(GithubApiException('não configurado', statusCode: 503, codigo: 'github_nao_configurado'));
      await abrirEPublicar(tester, api);

      expect(find.byKey(const Key('github-nao-configurado')), findsOneWidget);
    });

    testWidgets('400 de validação: mostra a mensagem do backend, sem "Tentar de novo"', (tester) async {
      final api = GithubApiFalsa()..publicacoesResposta.add(GithubApiException('descricao muito longa', statusCode: 400));
      await abrirEPublicar(tester, api);

      expect(find.text('descricao muito longa'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsNothing);
      expect(find.textContaining('Nome do repositório'), findsOneWidget);
    });

    testWidgets('falha de rede: mensagem amigável (sem texto técnico) e "Tentar de novo"', (tester) async {
      final api = GithubApiFalsa()..publicacoesResposta.add(http.ClientException('Connection refused'));
      await abrirEPublicar(tester, api);

      expect(find.textContaining('Connection refused'), findsNothing);
      expect(find.textContaining('Não foi possível conectar ao servidor'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('um erro some ao tentar publicar de novo', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.addAll([
          GithubApiException('O GitHub fora do ar', statusCode: 502, codigo: 'github_erro'),
          publicacaoComSucessoDeTeste(),
        ]);
      await abrirEPublicar(tester, api);
      expect(find.text('O GitHub fora do ar'), findsOneWidget);

      await _tocarPublicar(tester);

      expect(find.text('O GitHub fora do ar'), findsNothing);
      expect(find.text('Publicado!'), findsOneWidget);
    });

    testWidgets('fechar o diálogo depois de um erro 502 com repositório criado devolve o repositório parcial', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(
          GithubApiException(
            'O GitHub recusou o envio dos arquivos',
            statusCode: 502,
            codigo: 'github_erro',
            repositorioUrl: 'https://github.com/maria/loja-virtual',
          ),
        );
      final host = await abrirEPublicar(tester, api);

      await tester.tap(find.text('Cancelar'));
      await _assentar(tester);

      final parcial = host.resultado as RepositorioGithub;
      expect(parcial.url, 'https://github.com/maria/loja-virtual');
      expect(parcial.owner, 'maria');
      expect(parcial.nome, 'loja-virtual');
      expect(parcial.publicado, isFalse); // existe, mas sem o nosso commit
    });
  });

  group('publicar novamente (repositório já existente)', () {
    testWidgets('nome somente leitura, sem descrição/visibilidade, e envia o nome e a visibilidade salvos', (tester) async {
      final api = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      await _abrir(tester, api, existente: repositorioPublicadoDeTeste(privado: false), nomeBase: 'Outro Nome Qualquer');

      final campo = _campoNome(tester);
      expect(campo.controller!.text, 'loja-virtual'); // o do repositório, não a sugestão
      expect(campo.enabled, isFalse);
      expect(find.text('O repositório já existe: o nome não pode ser alterado.'), findsOneWidget);
      expect(find.byKey(const Key('descricao-repositorio')), findsNothing);
      expect(find.byKey(const Key('switch-privado')), findsNothing);
      expect(find.textContaining('Este código já foi publicado em maria/loja-virtual'), findsOneWidget);
      expect(find.textContaining('Isto cria um repositório novo'), findsNothing);
      expect(_habilitado(tester, 'Publicar'), isTrue);

      await _tocarPublicar(tester);

      // nomeRepo é obrigatório mesmo ao republicar (o backend o ignora).
      expect(api.publicacoes.single['nomeRepo'], 'loja-virtual');
      expect(api.publicacoes.single['privado'], isFalse);
      expect(api.publicacoes.single['descricao'], isNull);
    });

    testWidgets('repositório criado mas sem commit: texto específico', (tester) async {
      final api = GithubApiFalsa();
      await _abrir(tester, api, existente: repositorioIncompletoDeTeste());

      expect(find.textContaining('foi criado, mas o envio dos arquivos não foi concluído'), findsOneWidget);
      expect(find.text('Envie o código de novo para o repositório existente'), findsOneWidget);
    });

    testWidgets('um erro 502 ao republicar mantém o repositório existente (devolve null ao fechar)', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(
          GithubApiException(
            'O GitHub recusou o envio',
            statusCode: 502,
            codigo: 'github_erro',
            repositorioUrl: 'https://github.com/maria/loja-virtual',
          ),
        );
      final host = await _abrir(tester, api, existente: repositorioIncompletoDeTeste());
      await _tocarPublicar(tester);
      expect(find.text('Abrir repositório'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await _assentar(tester);

      expect(host.resultado, isNull); // o visualizador continua com o repositório que já tinha
    });
  });

  group('GitHub Pages', () {
    ResultadoPublicacao comPages(ResultadoPages pages) {
      final base = publicacaoComSucessoDeTeste();
      return ResultadoPublicacao(repositorio: base.repositorio, publicados: base.publicados, pages: pages);
    }

    // O Pages já vem ligado: só toca se alguém tiver desligado.
    Future<void> ligarPages(WidgetTester tester) async {
      await tester.ensureVisible(find.byKey(const Key('switch-pages')));
      if (tester.widget<SwitchListTile>(find.byKey(const Key('switch-pages'))).value) return;
      await tester.tap(find.byKey(const Key('switch-pages')));
      await tester.pump();
    }

    testWidgets('projeto do tipo API: nem mostra a opção e não pede o Pages', (tester) async {
      final api = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      await _abrir(tester, api);

      expect(find.byKey(const Key('switch-pages')), findsNothing);
      expect(find.text('Publicar como site (GitHub Pages)'), findsNothing);

      await _tocarPublicar(tester);
      expect(api.publicacoes.single['pages'], isFalse);
    });

    testWidgets('projeto com tela: opção ligada por padrão e aviso só com repositório privado', (tester) async {
      final api = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      await _abrir(tester, api, aceitaPages: true);

      expect(find.text('Publicar como site (GitHub Pages)'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('switch-pages'))).value, isTrue);

      // Privado (padrão) + Pages (padrão): avisa.
      expect(find.byKey(const Key('aviso-pages-privado')), findsOneWidget);
      expect(find.textContaining('o Pages só funciona em repositório público'), findsOneWidget);
      expect(find.textContaining('desmarque "Repositório privado"'), findsOneWidget);

      // Público: o aviso some.
      await tester.tap(find.byKey(const Key('switch-privado')));
      await tester.pump();
      expect(find.byKey(const Key('aviso-pages-privado')), findsNothing);

      await _tocarPublicar(tester);
      expect(api.publicacoes.single['pages'], isTrue);
      expect(api.publicacoes.single['privado'], isFalse);
    });

    testWidgets('privado com Pages ainda pode publicar (o aviso não bloqueia)', (tester) async {
      final api = GithubApiFalsa()..publicacoesResposta.add(publicacaoComSucessoDeTeste());
      await _abrir(tester, api, aceitaPages: true);

      await ligarPages(tester);
      expect(_habilitado(tester, 'Publicar'), isTrue);
      await _tocarPublicar(tester);

      expect(api.publicacoes.single['pages'], isTrue);
      expect(api.publicacoes.single['privado'], isTrue);
    });

    testWidgets('site ligado: mostra o endereço e "Abrir site" abre o Pages', (tester) async {
      final abrir = _AbrirUrlFalso();
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(
          comPages(const ResultadoPages(ativado: true, url: 'https://maria.github.io/loja-virtual/')),
        );
      await _abrir(tester, api, aceitaPages: true, abrir: abrir);
      await ligarPages(tester);
      await _tocarPublicar(tester);

      expect(find.byKey(const Key('resultado-pages')), findsOneWidget);
      expect(find.textContaining('https://maria.github.io/loja-virtual/'), findsOneWidget);

      await tester.tap(find.byKey(const Key('abrir-site')));
      await tester.pump();
      expect(abrir.abertas, [Uri.parse('https://maria.github.io/loja-virtual/')]);
    });

    testWidgets('site não ligado: explica o motivo e não oferece "Abrir site"', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(
          comPages(const ResultadoPages(ativado: false, motivo: 'O GitHub não liberou o Pages para este repositório privado.')),
        );
      await _abrir(tester, api, aceitaPages: true);
      await ligarPages(tester);
      await _tocarPublicar(tester);

      expect(find.text('Publicado!'), findsOneWidget);
      expect(
        find.text('O GitHub Pages não foi ligado: O GitHub não liberou o Pages para este repositório privado.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('abrir-site')), findsNothing);
    });

    testWidgets('app compilado pelo Actions: explica a espera e oferece "Abrir site"', (tester) async {
      final api = GithubApiFalsa()
        ..publicacoesResposta.add(
          comPages(const ResultadoPages(
            ativado: true,
            url: 'https://maria.github.io/clinica/',
            modo: 'actions',
            stack: 'flutter',
          )),
        );
      await _abrir(tester, api, aceitaPages: true);
      expect(find.textContaining('Flutter são compilados pelo GitHub Actions'), findsOneWidget);
      await ligarPages(tester);
      await _tocarPublicar(tester);

      expect(find.textContaining('o GitHub Actions compila o app Flutter'), findsOneWidget);
      expect(find.byKey(const Key('abrir-site')), findsOneWidget);
    });

    testWidgets('republicar: repositório privado avisa sem sugerir o switch (que não existe aqui)', (tester) async {
      await _abrir(tester, GithubApiFalsa(), aceitaPages: true, existente: repositorioPublicadoDeTeste(privado: true));

      await ligarPages(tester);
      expect(find.textContaining('Este repositório é privado'), findsOneWidget);
      expect(find.textContaining('desmarque'), findsNothing);
    });

    testWidgets('republicar com o site já ligado: não oferece ligar de novo', (tester) async {
      final base = repositorioPublicadoDeTeste();
      final comSite = RepositorioGithub(
        url: base.url,
        owner: base.owner,
        nome: base.nome,
        privado: false,
        commitSha: 'abc1234',
        pagesUrl: 'https://maria.github.io/loja-virtual/',
      );
      await _abrir(tester, GithubApiFalsa(), aceitaPages: true, existente: comSite);

      expect(find.byKey(const Key('switch-pages')), findsNothing);
    });
  });

  group('responsividade', () {
    testWidgets('em 360 px não estoura o layout em nenhum dos passos', (tester) async {
      final api = GithubApiFalsa()
        ..statuses.clear()
          ..statuses.addAll([_desconectado, _desconectado, _conectado])
        ..publicacoesResposta.addAll([
          GithubApiException(
            'O GitHub recusou o envio dos arquivos por um motivo com uma mensagem bem comprida',
            statusCode: 502,
            codigo: 'github_erro',
            repositorioUrl: 'https://github.com/maria/loja-virtual',
          ),
          publicacaoComSucessoDeTeste(
            publicados: 12,
            ignorados: const [ArquivoIgnorado(caminho: 'assets/imagens/uma/pasta/muito/profunda/arquivo-enorme.png', motivo: 'arquivo muito grande')],
          ),
        ]);
      await _abrir(tester, api, abrir: _AbrirUrlFalso(), tamanho: const Size(360, 700));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Conectar ao GitHub'));
      await _assentar(tester);
      expect(tester.takeException(), isNull);

      await _avancar(tester);
      await _avancar(tester);
      expect(find.text('@maria'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _tocarPublicar(tester); // erro 502
      expect(find.text('Tentar de novo'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // O corpo do diálogo rola: traz o botão (abaixo da dobra neste tamanho) para a vista.
      await tester.ensureVisible(find.text('Tentar de novo'));
      await tester.pump();
      await tester.tap(find.text('Tentar de novo'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Publicado!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
