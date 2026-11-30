import 'dart:async';

import 'package:fabrica_software_app/screens/Documento/components/cores_tipo_documento.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/github_service.dart';
import 'package:fabrica_software_app/utils/abrir_url.dart';
import 'package:fabrica_software_app/utils/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  group('mensagemDeErro', () {
    test('ApiException (e subclasses) usa a mensagem do backend', () {
      expect(mensagemDeErro(ApiException('Projeto não encontrado.', 404)), 'Projeto não encontrado.');
      expect(
        mensagemDeErro(GithubApiException('Sem permissão no GitHub', statusCode: 502, codigo: 'github_sem_permissao')),
        'Sem permissão no GitHub',
      );
    });

    test('ApiException com mensagem em branco cai no texto padrão', () {
      expect(mensagemDeErro(ApiException('   ')), 'Ocorreu um erro inesperado. Tente novamente.');
      expect(mensagemDeErro(ApiException(''), padrao: 'Falhou.'), 'Falhou.');
    });

    test('timeout e falha de rede têm texto próprio em português', () {
      expect(mensagemDeErro(TimeoutException('x')), contains('demorou mais do que o esperado'));
      expect(mensagemDeErro(http.ClientException('Connection refused')), contains('Não foi possível conectar ao servidor'));
      expect(mensagemDeErro(http.ClientException('Connection refused')), isNot(contains('refused')));
    });

    test('erros desconhecidos nunca vazam texto técnico', () {
      expect(mensagemDeErro(StateError('detalhe interno')), isNot(contains('detalhe interno')));
      expect(mensagemDeErro(Exception('boom'), padrao: 'Algo deu errado.'), 'Algo deu errado.');
      expect(mensagemDeErro(const FormatException('x')), 'Ocorreu um erro inesperado. Tente novamente.');
    });
  });

  group('abrirUrlSegura (regra do arquivo_url)', () {
    test('só chama o abridor para http/https', () async {
      final abertas = <Uri>[];
      Future<bool> abridor(Uri url) async {
        abertas.add(url);
        return true;
      }

      expect(await abrirUrlSegura('https://github.com/maria/loja', abrir: abridor), isTrue);
      expect(await abrirUrlSegura('  http://localhost:3000/x  ', abrir: abridor), isTrue);
      expect(abertas, [Uri.parse('https://github.com/maria/loja'), Uri.parse('http://localhost:3000/x')]);
    });

    test('nunca chama o abridor para o marcador de não publicado nem para URLs inválidas', () async {
      final abertas = <Uri>[];
      Future<bool> abridor(Uri url) async {
        abertas.add(url);
        return true;
      }

      for (final url in [
        'codigo-fonte://pendente',
        null,
        '',
        'github.com/maria/loja',
        'javascript:alert(1)',
        'file:///C:/segredo.txt',
      ]) {
        expect(await abrirUrlSegura(url, abrir: abridor), isFalse, reason: '$url');
      }
      expect(abertas, isEmpty);
    });

    test('repassa o resultado do abridor (false quando o navegador não abriu)', () async {
      expect(await abrirUrlSegura('https://github.com/a/b', abrir: (_) async => false), isFalse);
    });
  });

  group('corDoTipoDocumento (tag de cada tipo)', () {
    test('Código-Fonte usa o laranja da IDV; cada tipo conhecido tem a sua cor', () {
      expect(corDoTipoDocumento('Código-Fonte'), StyleProjetos.laranja);
      expect(corDoTipoDocumento('Codigo-fonte'), StyleProjetos.laranja); // sem acento
      expect(corDoTipoDocumento('Arquitetura'), const Color(0xFF2563EB));
      expect(corDoTipoDocumento('Requisitos'), const Color(0xFF7C3AED));
      expect(corDoTipoDocumento('API REST'), const Color(0xFFD97706));
      expect(corDoTipoDocumento('Casos de Uso'), const Color(0xFF2E8B57));
      expect(corDoTipoDocumento('Geral'), StyleProjetos.textoSecundario);
    });

    test('Código-Fonte não se confunde com Requisitos nem com o tipo "Código"', () {
      expect(corDoTipoDocumento('Código-Fonte'), isNot(corDoTipoDocumento('Requisitos')));
      expect(corDoTipoDocumento('Código'), StyleProjetos.textoSecundario);
    });
  });
}
