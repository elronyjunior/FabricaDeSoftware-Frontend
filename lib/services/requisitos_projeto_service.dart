import 'dart:convert';

import 'package:fabrica_software_app/services/auth_service.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Requisito de um projeto: junta a tabela `requisitos` (tipo, descrição,
/// observações) com o vínculo `requisitos_projeto` (código, prioridade,
/// aprovação).
class RequisitoDoProjeto {
  const RequisitoDoProjeto({
    required this.requisitoId,
    required this.projetoId,
    this.codigo,
    this.descricao = '',
    this.tipo,
    this.prioridade,
    this.observacoes,
    this.dataAprovacao,
    this.aprovadoPorId,
  });

  final int requisitoId;
  final int projetoId;
  final String? codigo;
  final String descricao;
  final String? tipo;

  /// Chave do banco: baixa, media, alta ou critica.
  final String? prioridade;
  final String? observacoes;
  final String? dataAprovacao;
  final int? aprovadoPorId;

  static int? _int(dynamic v) => v == null ? null : int.tryParse('$v');

  /// Linha de GET /requisitos-projeto/projeto/:id (vínculo + descrição e tipo).
  factory RequisitoDoProjeto.daLinha(Map<String, dynamic> j) =>
      RequisitoDoProjeto(
        requisitoId: _int(j['requisito_id']) ?? 0,
        projetoId: _int(j['projeto_id']) ?? 0,
        codigo: j['codigo_requisito']?.toString(),
        descricao: (j['descricao'] ?? '').toString(),
        tipo: j['tipo']?.toString(),
        prioridade: j['prioridade']?.toString(),
        observacoes: j['observacoes']?.toString(),
        dataAprovacao: j['data_aprovacao']?.toString(),
        aprovadoPorId: _int(j['aprovado_por_id']),
      );

  /// Formato que a IA de casos de uso recebe (o mesmo do Novo projeto).
  Map<String, dynamic> paraIa() => {
        'codigo': codigo,
        'titulo': codigo ?? '',
        'descricao': descricao,
        'tipo': tipo,
        'prioridade': prioridade,
      };
}

/// Prioridades do banco (enum prioridade_requisito) e o rótulo da tela.
const prioridadesRequisito = {
  'baixa': 'Baixa',
  'media': 'Média',
  'alta': 'Alta',
  'critica': 'Crítica',
};

/// Os mesmos tipos do Novo projeto e da IA (o campo do banco é texto livre).
const tiposRequisito = ['Funcional', 'Não Funcional'];

/// Próximo código livre do tipo: RF-01, RF-02... ou RNF-01... Ignora os
/// códigos antigos no formato REQ-<data> que o Novo projeto cria quando a IA
/// não devolve código.
String proximoCodigoRequisito(String tipo, Iterable<String?> existentes) {
  final prefixo = tipo == 'Não Funcional' ? 'RNF' : 'RF';
  final padrao = RegExp('^$prefixo-' r'(\d{1,4})$', caseSensitive: false);
  var maior = 0;
  for (final c in existentes) {
    final m = padrao.firstMatch((c ?? '').trim());
    if (m != null) maior = [maior, int.parse(m.group(1)!)].reduce((a, b) => a > b ? a : b);
  }
  return '$prefixo-${(maior + 1).toString().padLeft(2, '0')}';
}

/// Cadastro dos requisitos de um projeto com as rotas que já existem:
/// `/requisitos` (o requisito em si) e `/requisitos-projeto` (o vínculo).
class RequisitosProjetoService {
  RequisitosProjetoService();

  final _requisitos = BaseApiService('/requisitos');
  final _vinculos = BaseApiService('/requisitos-projeto');

  Future<List<RequisitoDoProjeto>> listar(int projetoId) async {
    final linhas = await _vinculos.getAll<Map<String, dynamic>>((j) => j,
        path: '/projeto/$projetoId');
    final lista = linhas.map(RequisitoDoProjeto.daLinha).toList()
      ..sort((a, b) => (a.codigo ?? '').compareTo(b.codigo ?? ''));
    return lista;
  }

  /// Observações só vêm no GET /requisitos/:id.
  Future<String?> observacoes(int requisitoId) async {
    final r = await _requisitos.getById<Map<String, dynamic>>(
        requisitoId, (j) => j);
    final texto = r['observacoes']?.toString().trim();
    return texto == null || texto.isEmpty ? null : texto;
  }

  Map<String, dynamic> _corpo(String? texto) {
    if (texto == null || texto.trim().isEmpty) return {};
    final j = jsonDecode(texto);
    return j is Map<String, dynamic> ? j : {};
  }

  Future<void> _ok(Future<dynamic> resposta, String erro) async {
    final r = await resposta;
    if (r.statusCode >= 200 && r.statusCode < 300) return;
    final msg = BaseApiService.mensagemDoCorpo(r);
    // 23505 (código repetido) chega como 500 com o texto do Postgres.
    if (msg != null && msg.contains('codigo_requisito')) {
      throw ApiException(
          'Esse código já é usado por outro requisito. Escolha outro.',
          r.statusCode);
    }
    throw ApiException(msg ?? erro, r.statusCode);
  }

  Future<void> criar({
    required int projetoId,
    required String codigo,
    required String descricao,
    required String tipo,
    required String prioridade,
    String? observacoes,
  }) async {
    final r = await _requisitos.post('', {
      'tipo': tipo,
      'descricao': descricao,
      'observacoes': observacoes,
    });
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw ApiException(
          BaseApiService.mensagemDoCorpo(r) ?? 'Não foi possível criar o requisito.',
          r.statusCode);
    }
    final id = RequisitoDoProjeto._int(_corpo(r.body)['id']);
    if (id == null) throw ApiException('Resposta inválida do servidor');
    final usuario = await AuthService.instance.userId;
    try {
      await _ok(
          _vinculos.post('', {
            'requisito_id': id,
            'projeto_id': projetoId,
            'codigo_requisito': codigo,
            'prioridade': prioridade,
            'criado_por_id': usuario,
          }),
          'Não foi possível vincular o requisito ao projeto.');
    } catch (_) {
      // Sem vínculo o requisito fica órfão: desfaz.
      await _semErro(() => _requisitos.deleteByPath('/$id'));
      rethrow;
    }
  }

  Future<void> atualizar(
    RequisitoDoProjeto atual, {
    required String codigo,
    required String descricao,
    required String tipo,
    required String prioridade,
    String? observacoes,
  }) async {
    await _ok(
        _requisitos.put('/${atual.requisitoId}', {
          'tipo': tipo,
          'descricao': descricao,
          'observacoes': observacoes,
        }),
        'Não foi possível salvar o requisito.');
    // O PUT do vínculo grava todos os campos: manda a aprovação atual junto
    // para não apagá-la.
    await _ok(
        _vinculos.put('/${atual.projetoId}/${atual.requisitoId}', {
          'codigo_requisito': codigo,
          'prioridade': prioridade,
          'data_aprovacao': atual.dataAprovacao,
          'aprovado_por_id': atual.aprovadoPorId,
        }),
        'Não foi possível salvar o requisito.');
  }

  /// Tira do projeto e apaga o requisito. Se ele também estiver em outro
  /// projeto (409), fica só desvinculado.
  Future<void> remover(RequisitoDoProjeto r) async {
    await _ok(_vinculos.deleteByPath('/${r.projetoId}/${r.requisitoId}'),
        'Não foi possível remover o requisito.');
    await _semErro(() => _requisitos.deleteByPath('/${r.requisitoId}'));
  }

  static Future<void> _semErro(Future<dynamic> Function() f) async {
    try {
      await f();
    } catch (_) {}
  }
}

/// Lembra, por projeto, que os requisitos mudaram depois do diagrama de
/// casos de uso (o banco não guarda quando um requisito foi alterado).
class AlteracaoRequisitos {
  static String _chave(int projetoId) => 'requisitos_alterados_$projetoId';

  static Future<bool> pendente(int projetoId) async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_chave(projetoId)) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> marcar(int projetoId, bool valor) async {
    try {
      final p = await SharedPreferences.getInstance();
      if (valor) {
        await p.setBool(_chave(projetoId), true);
      } else {
        await p.remove(_chave(projetoId));
      }
    } catch (_) {}
  }
}
