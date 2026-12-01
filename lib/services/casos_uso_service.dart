import 'package:fabrica_software_app/services/api_service.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/documentos_service.dart';
import 'package:fabrica_software_app/services/requisitos_projeto_service.dart';

/// Diagrama de casos de uso de um projeto já criado, com as rotas que já
/// existem: a IA gera o diagrama (`/ai/gerar-diagrama-caso-uso`) e ele é
/// salvo como documento do projeto (`/documentos/diagrama-mermaid`), igual
/// ao fim do Novo projeto.
class CasosUsoService {
  CasosUsoService();

  final _documentos = BaseApiService('/documentos');

  /// Gera de novo a partir dos requisitos atuais e salva. Se havia um
  /// diagrama antigo ([documentoAntigoId]), ele é apagado só depois que o
  /// novo foi salvo (se algo falhar, o antigo continua lá).
  Future<void> atualizar({
    required int projetoId,
    required String nomeProjeto,
    String? escopo,
    required List<RequisitoDoProjeto> requisitos,
    int? documentoAntigoId,
  }) async {
    if (requisitos.isEmpty) {
      throw ApiException('Cadastre ao menos um requisito antes de gerar.');
    }
    final r = await ApiService.gerarDiagramaCasoUso(
      nomeProjeto,
      escopo,
      [for (final x in requisitos) x.paraIa()],
    );
    final mermaid = (r['mermaid'] as String?)?.trim() ?? '';
    if (mermaid.isEmpty) {
      throw ApiException('A IA não devolveu o diagrama. Tente de novo.');
    }
    final resposta = await _documentos.post('/diagrama-mermaid', {
      'projetoId': projetoId,
      'titulo': (r['titulo'] as String?)?.trim().isNotEmpty == true
          ? r['titulo']
          : 'Diagrama de Casos de Uso - $nomeProjeto',
      'mermaid': mermaid,
      'imagemBase64': r['imagem_base64'],
      'atores': r['atores'],
    });
    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw ApiException(
          BaseApiService.mensagemDoCorpo(resposta) ??
              'Não foi possível salvar o diagrama.',
          resposta.statusCode);
    }
    if (documentoAntigoId != null) {
      try {
        await DocumentosService.instance.excluirDocumento(documentoAntigoId);
      } catch (_) {
        // O novo já está salvo; o antigo fica na lista para apagar à mão.
      }
    }
  }
}

/// "Casos de Uso" (tipo salvo pelo back) ou outro nome parecido.
bool ehDocumentoCasosDeUso(String? tipo) {
  final t = (tipo ?? '').toLowerCase();
  return t.contains('caso') && t.contains('uso');
}
