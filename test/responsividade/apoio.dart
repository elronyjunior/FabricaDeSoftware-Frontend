import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fabrica_software_app/config/tema_app.dart';
import 'package:fabrica_software_app/main.dart';
import 'package:fabrica_software_app/providers/auth_provider.dart';
import 'package:fabrica_software_app/providers/clientes_provider.dart';
import 'package:fabrica_software_app/providers/projetos_provider.dart';
import 'package:fabrica_software_app/providers/recursos_provider.dart';
import 'package:fabrica_software_app/providers/tecnologias_provider.dart';
import 'package:fabrica_software_app/providers/usuarios_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// =====================================================================
// Apoio dos testes de responsividade: API simulada, a fonte Inter real
// (baixada para .dart_tool/fontes_teste; sem ela as medidas não batem) e
// o app completo, como no main.dart.
// =====================================================================

const _pastaFontes = '.dart_tool/fontes_teste';

bool get temFontes =>
    Directory(_pastaFontes).existsSync() &&
    Directory(_pastaFontes).listSync().isNotEmpty;

Map<String, dynamic> _projeto(
        int id, String nome, String cliente, int cid, String ini, String fim) =>
    {
      'id': '$id',
      'nome_projeto': nome,
      'descricao':
          'Desenvolvimento de plataforma completa com integração de pagamentos, '
              'painel administrativo, relatórios gerenciais e aplicativo móvel.',
      'tipo': 'Web',
      'modelo_projeto': 'SaaS',
      'metodologia': 'Scrum',
      'escopo': 'Área logada do cliente, pedidos, boletos e chamados.',
      'data_inicio': ini,
      'data_final_previsto': fim,
      'complexidade': 'MEDIA',
      'orcamento_estimado': '1850000.50',
      'cliente_id': '$cid',
      'cliente_nome': cliente,
      'criado_por_id': '7',
    };

/// Respostas da API simulada (nomes e valores longos de propósito).
final Map<String, Object> rotasApi = {
  '/projetos': [
    _projeto(
        1,
        'Plataforma de E-commerce com Marketplace Integrado',
        'Supermercados Bom Preço Comércio de Alimentos LTDA',
        3,
        '2026-09-01',
        '2027-02-20'),
    _projeto(
        2, 'Mobile Banking App', 'Rápido Log', 4, '2026-03-01', '2026-08-20'),
    _projeto(3, 'AI Chatbot Site', 'Construtora Alfa', 5, '2026-10-01',
        '2027-01-10'),
    _projeto(4, 'CRM API Integration', 'Clínica Vida+', 6, '2026-07-01',
        '2026-11-01'),
    _projeto(
        5, 'Previsão de Demanda', 'Rápido Log', 4, '2026-01-01', '2026-12-31'),
  ],
  '/usuarios': [
    {
      'id': '7',
      'nome': 'Mike Willy Franguelli',
      'email': 'mike.willy@empresa.com.br',
      'nivel': 'ADMINISTRADOR'
    },
    {'id': '11', 'nome': 'Ana Souza', 'email': 'ana@x.com', 'nivel': 'USUARIO'},
    {
      'id': '12',
      'nome': 'Bruno Lima',
      'email': 'bruno@x.com',
      'nivel': 'MASTER'
    },
  ],
  '/contribuidores': [
    {'id': '21', 'nome': 'Ana Souza', 'email': 'ana@x.com'},
    {'id': '22', 'nome': 'Bruno Lima', 'email': 'bruno@x.com'},
  ],
  '/contribuidores-projeto': [
    {
      'projeto_id': '1',
      'contribuidor_id': '21',
      'contribuidor_nome': 'Ana Souza'
    },
    {
      'projeto_id': '1',
      'contribuidor_id': '22',
      'contribuidor_nome': 'Bruno Lima'
    },
  ],
  '/clientes': [
    {
      'id': '3',
      'razao_social': 'Supermercados Bom Preço Comércio de Alimentos LTDA',
      'cnpj': '12345678000190',
      'email': 'contato.financeiro@bompreco.com.br',
      'setor': 'Varejo',
      'telefone': '(11) 99999-0000'
    },
    {
      'id': '4',
      'razao_social': 'Rápido Log',
      'cnpj': '11222333000181',
      'email': 'r@log.com',
      'setor': 'Logística'
    },
  ],
  '/tecnologias': [
    {
      'id': '1',
      'nome': 'Flutter',
      'categoria': 'Front-end',
      'descricao': 'Framework multiplataforma do Google'
    },
    {
      'id': '2',
      'nome': 'PostgreSQL',
      'categoria': 'Banco de dados',
      'descricao': 'Banco relacional'
    },
  ],
  '/recursos': [
    {
      'id': '5',
      'nome': 'Servidor de homologação dedicado',
      'tipo': 'Infraestrutura',
      'disponivel': true,
      'descricao': 'Máquina virtual com 16 GB'
    },
    {
      'id': '6',
      'nome': 'Licença Figma',
      'tipo': 'Software',
      'disponivel': true
    },
  ],
  '/recursos-projeto': [
    {
      'recurso_id': '5',
      'projeto_id': '1',
      'custo_hora': '85',
      'data_alocacao': '2026-09-01',
      'quantidade': 2,
      'tipo_cobranca': 'mes'
    },
  ],
  '/testes/projeto/1': [
    {
      'id': '1',
      'nome': 'Login do cliente com e-mail e senha válidos',
      'descricao': 'Fluxo completo',
      'projeto_id': '1',
      'situacao': 'concluido'
    },
    {
      'id': '2',
      'nome': 'Emitir segunda via',
      'projeto_id': '1',
      'situacao': 'pendente'
    },
    {
      'id': '3',
      'nome': 'Pagamento com cartão de crédito parcelado',
      'descricao': 'Bandeiras Visa e Master',
      'projeto_id': '1',
      'situacao': 'em_progresso'
    },
  ],
  '/testes': [
    {
      'id': '1',
      'nome': 'Login do cliente',
      'projeto_id': '1',
      'situacao': 'concluido'
    },
  ],
  '/requisitos-projeto/projeto/1': [
    {
      'requisito_id': '30',
      'projeto_id': '1',
      'codigo_requisito': 'RF-01',
      'prioridade': 'alta',
      'descricao': 'Cadastro de tutores com validação de CPF e até três telefones de contato',
      'tipo': 'Funcional',
      'data_aprovacao': '2026-11-20T10:00:00.000Z'
    },
    {
      'requisito_id': '31',
      'projeto_id': '1',
      'codigo_requisito': 'RF-02',
      'prioridade': 'media',
      'descricao': 'Agenda de consultas com bloqueio de conflito de horário',
      'tipo': 'Funcional'
    },
    {
      'requisito_id': '32',
      'projeto_id': '1',
      'codigo_requisito': 'RNF-01',
      'prioridade': 'critica',
      'descricao': 'Tempo de resposta abaixo de 2 segundos',
      'tipo': 'Não Funcional'
    },
  ],
  '/ai/gerar-codigo/contexto/1': {
    'projeto': {'id': 1, 'nome': 'Sistema Veterinário', 'tipo': 'Web'},
    'tecnologias': [
      {'nome': 'Flutter', 'categoria': 'Front-end'},
      {'nome': 'Node.js', 'categoria': 'Back-end'},
      {'nome': 'PostgreSQL', 'categoria': 'Banco'},
    ],
    'documentos': [
      {'id': 21, 'tipo': 'API', 'titulo': 'Contrato da API v1', 'data_criacao': '2026-11-11', 'selecionado': true},
      {'id': 22, 'tipo': 'Modelagem', 'titulo': 'Modelo de dados v2', 'data_criacao': '2026-11-12', 'selecionado': true},
      {'id': 23, 'tipo': 'Casos de Uso', 'titulo': 'Diagrama de casos de uso v3', 'data_criacao': '2026-11-13', 'selecionado': false},
      {'id': 24, 'tipo': 'Arquitetura', 'titulo': 'Arquitetura de Software v4', 'data_criacao': '2026-11-14', 'selecionado': false},
      {'id': 25, 'tipo': 'API', 'titulo': 'Contrato da API v5', 'data_criacao': '2026-11-15', 'selecionado': false},
      {'id': 26, 'tipo': 'Modelagem', 'titulo': 'Modelo de dados v6', 'data_criacao': '2026-11-16', 'selecionado': false},
      {'id': 27, 'tipo': 'Casos de Uso', 'titulo': 'Diagrama de casos de uso v7', 'data_criacao': '2026-11-17', 'selecionado': false},
      {'id': 28, 'tipo': 'Arquitetura', 'titulo': 'Arquitetura de Software v8', 'data_criacao': '2026-11-18', 'selecionado': false},
    ],
    'requisitos_total': 3,
  },
  '/github/status': {'configurado': true, 'conectado': true, 'login': 'mkrosz'},
  '/documentos/projeto/1': [
    {
      'id': '10',
      'tipo': 'Código-Fonte',
      'arquivo_url': 'codigo-fonte://pendente',
      'nome_do_arquivo': 'Código-Fonte - Sistema Veterinário',
      'data_criacao': '2026-11-30',
      'projeto_id': '1',
      'tem_conteudo_editavel': true
    },
    {
      'id': '9',
      'tipo': 'Arquitetura',
      'arquivo_url': 'x',
      'nome_do_arquivo':
          'Arquitetura de Software - Sistema Veterinário Clínica Vida+',
      'descricao': 'Documento gerado automaticamente pela IA',
      'data_criacao': '2026-11-20',
      'projeto_id': '1',
      'tem_conteudo_editavel': true
    },
  ],
  '/treinamentos': [
    {
      'id': '1',
      'nome': 'Onboarding do portal para atendentes',
      'tipo_treinamento': 'Interno',
      'data_inicio': '2026-09-15',
      'data_termino': '2026-09-16',
      'duracao_horas': 8,
      'instrutor': 'Ana Souza',
      'projeto_id': '1'
    },
  ],
  '/treinamentos/1/presenca': {
    'sheetId': 's1',
    'headers': ['Dia 1 (24/11)', 'Dia 2 (25/11)', 'Dia 3 (26/11)'],
    'alunos': [
      {
        'rowIndex': 2,
        'nome': 'Ana Souza da Silva Pereira',
        'email': 'ana.souza.pereira@empresa.com.br',
        'presencas': {'Dia 1 (24/11)': 'P'}
      },
      {'rowIndex': 3, 'nome': 'Bruno', 'email': '', 'presencas': {}},
    ],
  },
  '/documentos/9/conteudo': {
    'conteudo_json': {
      'titulo': 'Arquitetura de Software - Sistema Veterinário',
      'tipo_documento': 'Arquitetura',
      'versao': '1.0',
      'metadata': {},
      'sumario_executivo': 'Arquitetura em camadas.',
      'secoes': [
        {
          'titulo': '1. Contexto e visão geral do sistema',
          'nivel': 1,
          'conteudo': 'Sistema interno.',
          'itens': ['Item A'],
          'subsecoes': []
        },
      ],
      'tabelas': [
        {
          'id': 'a',
          'titulo': 'Tecnologias',
          'cabecalhos': ['Camada', 'Tecnologia', 'Versão', 'Observação'],
          'linhas': [
            ['Front-end', 'Flutter', '3.35', 'Web e mobile']
          ]
        },
      ],
      'conclusao': 'Ok.',
    },
  },
};

/// Fonte de verdade das fontes: serve os .ttf baixados no lugar da internet.
http.Client clienteFontes() => MockClient((req) async {
      final nome = req.url.pathSegments.last;
      final f = File('$_pastaFontes/$nome');
      if (!f.existsSync()) return http.Response('', 404);
      return http.Response.bytes(f.readAsBytesSync(), 200);
    });

http.Client clienteApi() => MockClient((req) async {
      final caminho = req.url.path.replaceFirst('/api', '');
      if (req.method != 'GET') return http.Response('{}', 200);
      final corpo = rotasApi[caminho] ?? <Object>[];
      return http.Response.bytes(
        Uint8List.fromList(utf8.encode(jsonEncode(corpo))),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

Future<void> prepararAmbiente(
    {required bool logado, bool escuro = false}) async {
  GoogleFonts.config.httpClient = clienteFontes();
  SharedPreferences.setMockInitialValues({
    if (logado) ...{
      'auth_token': 't',
      'user_id': 7,
      'user_nivel': 'ADMINISTRADOR',
      'user_name': 'Mike Willy Franguelli',
      'user_email': 'mike.willy@empresa.com.br',
    },
    'tema_escuro': escuro,
  });
  TemaApp.escuro.value = escuro;
}

Widget appCompleto() => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => UsuariosProvider()),
        ChangeNotifierProvider(create: (_) => ProjetosProvider()),
        ChangeNotifierProvider(create: (_) => RecursosProvider()),
        ChangeNotifierProvider(create: (_) => ClientesProvider()),
        ChangeNotifierProvider(create: (_) => TecnologiasProvider()),
      ],
      child: const MyApp(),
    );

/// Junta os erros de layout (estouro, restrição infinita...) de uma tela.
class ColetorErros {
  final List<String> erros = [];
  void Function(FlutterErrorDetails)? _anterior;

  void iniciar() {
    _anterior = FlutterError.onError;
    FlutterError.onError = (d) {
      final txt = d.exceptionAsString().split('\n').first;
      // Onde: o widget que causou ("relevant error-causing widget was").
      final tudo = d.toString();
      final m = RegExp(r'(lib[/\\][^\s:]+\.dart):(\d+)').firstMatch(tudo);
      erros.add('$txt  [${m == null ? '?' : '${m.group(1)}:${m.group(2)}'}]');
    };
  }

  void parar() {
    FlutterError.onError = _anterior;
  }
}

/// Família (como o google_fonts nomeia) -> arquivo baixado.
const _fontes = {
  'Inter_300':
      '8641cf8fd5e04d0f94062395a2d1ab1ba5467831af690069e8f3ea0efe640d70',
  'Inter_regular':
      '15b294b67f2f8bbc04d990023ef4aec66502b87dc9040d84abe5f896ccb693de',
  'Inter_500':
      '36a36ff7ac46dc2aeceac3a80a87a67e7b844b8fc936699259aac8fba9bcf734',
  'Inter_600':
      '334bb2c51aeba5f566abac8d03a7e75ab3234d6926b52e92a85dc704129258b5',
  'Inter_700':
      '76121a34a606cc8a0e1ef5a47d2b9ba9678c41f5c852d63eb28f62069373bfad',
  'Inter_800':
      '6af943899936fd3fd15a5889db4a384cec311c9bfe33d74bcfd3e0ae56f1b1d1',
  'Inter_900':
      'd892b18d080d1200aa41ea8851da84dd8c24c33843d491fa034ac57b16f22973',
  'RobotoMono_regular':
      'c75c21ddc0cad53a5651e0cbb4a0184d71f0b72d05405d2e4121f637479da64e',
  'RobotoMono_500':
      '54baeda3df34bf23cfdbdb1a5f162649b8c1ef120944956e9947df76748a384d',
};

/// Carrega a Inter com os mesmos nomes de família que o google_fonts usa
/// (chamar no setUpAll, fora do tempo falso dos testes de widget).
Future<void> carregarFontes() async {
  for (final e in _fontes.entries) {
    final bytes = File('$_pastaFontes/${e.value}.ttf').readAsBytesSync();
    await (FontLoader(e.key)
          ..addFont(Future.value(ByteData.sublistView(bytes))))
        .load();
  }
}
