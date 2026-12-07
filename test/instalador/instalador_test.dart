import 'package:fabrica_software_app/instalador/assistente.dart';
import 'package:fabrica_software_app/instalador/estado.dart';
import 'package:fabrica_software_app/instalador/telas_comuns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CredenciaisAws.doTexto', () {
    test('lê o bloco [default] do Learner Lab', () {
      final c = CredenciaisAws.doTexto('''
[default]
aws_access_key_id=ASIAEXEMPLO
aws_secret_access_key=segredo/exemplo
aws_session_token=token+longo==
''')!;
      expect(c.chave, 'ASIAEXEMPLO');
      expect(c.segredo, 'segredo/exemplo');
      expect(c.token, 'token+longo==');
      expect(c.ambiente()['AWS_SESSION_TOKEN'], 'token+longo==');
    });

    test('sem chave e segredo devolve null', () {
      expect(CredenciaisAws.doTexto('qualquer coisa'), isNull);
    });
  });

  group('ChavesServidor', () {
    test('extrai os campos do JSON do Firebase', () {
      final c = ChavesServidor()
        ..firebaseJson = '{"project_id":"p","private_key":"k",'
            '"client_email":"e@p.iam.gserviceaccount.com","client_id":"1"}'
        ..claudeApi = ' chave ';
      final v = c.variaveis();
      expect(v['FIREBASE_PROJECT_ID'], 'p');
      expect(v['FIREBASE_CLIENT_ID'], '1');
      expect(v['Claude_API'], 'chave');
      // Chave AES-256 gerada: 32 bytes em base64.
      expect(v['GITHUB_TOKEN_ENC_KEY']!.length, 44);
    });

    test('JSON inválido ou incompleto é recusado', () {
      expect(() => (ChavesServidor()..firebaseJson = '{').firebase(),
          throwsFormatException);
      expect(() => (ChavesServidor()..firebaseJson = '{"project_id":"p"}')
          .firebase(), throwsFormatException);
    });
  });

  test('senhaAleatoria tem o tamanho pedido e só letras/números', () {
    final s = senhaAleatoria(40);
    expect(s.length, 40);
    expect(RegExp(r'^[A-Za-z0-9]+$').hasMatch(s), isTrue);
  });

  testWidgets('assistente começa pela escolha de onde rodar', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: temaInstalador(),
      home: AssistenteInstalacao(aoConcluir: (_) {}),
    ));
    expect(find.text('Bem-vindo! Onde o sistema vai rodar?'), findsOneWidget);
    expect(find.text('Na nuvem AWS (recomendado)'), findsOneWidget);
    expect(find.text('Neste computador (Docker)'), findsOneWidget);

    // Servidor existente: vai direto para o endereço.
    await tester.tap(find.text('Conectar a um servidor que já existe'));
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Endereço do servidor'), findsOneWidget);
    expect(find.text('Conectar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
