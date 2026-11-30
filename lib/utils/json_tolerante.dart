// Leitores tolerantes para o JSON devolvido pelo backend.
//
// O Postgres devolve colunas bigint como String em vários endpoints antigos
// (ex.: documento.id = "12"), enquanto os endpoints novos mandam inteiros.
// Estes helpers aceitam as duas formas e NUNCA lançam: valor ausente, nulo ou
// de tipo inesperado vira null (ou uma lista vazia).

/// Lê um inteiro aceitando `int`, `num` (12.0 -> 12) ou `String` ("12").
int? lerInt(dynamic valor) {
  if (valor == null) return null;
  if (valor is int) return valor;
  if (valor is num) return valor.isFinite ? valor.toInt() : null;
  return int.tryParse(valor.toString().trim());
}

/// Lê um booleano aceitando `bool`, `num` (0/1) e textos como "true"/"t"/"1".
bool? lerBool(dynamic valor) {
  if (valor == null) return null;
  if (valor is bool) return valor;
  if (valor is num) return valor != 0;
  final texto = valor.toString().trim().toLowerCase();
  if (texto == 'true' || texto == 't' || texto == '1' || texto == 'sim') return true;
  if (texto == 'false' || texto == 'f' || texto == '0' || texto == 'nao' || texto == 'não') return false;
  return null;
}

/// Lê um texto "cru" (preserva espaços e string vazia). Qualquer valor que
/// não seja String é convertido com toString().
String? lerString(dynamic valor) {
  if (valor == null) return null;
  return valor is String ? valor : valor.toString();
}

/// Como [lerString], mas devolve null para texto vazio/só espaços.
String? lerTextoOpcional(dynamic valor) {
  final texto = lerString(valor)?.trim();
  if (texto == null || texto.isEmpty) return null;
  return texto;
}

/// Lê uma data ISO-8601; formatos inválidos viram null.
DateTime? lerData(dynamic valor) {
  if (valor == null) return null;
  if (valor is DateTime) return valor;
  return DateTime.tryParse(valor.toString());
}

/// Devolve o valor como mapa `String -> dynamic`, ou null se não for um mapa.
Map<String, dynamic>? lerMapa(dynamic valor) {
  if (valor is Map<String, dynamic>) return valor;
  if (valor is Map) return valor.map((chave, v) => MapEntry(chave.toString(), v));
  return null;
}

/// Devolve o valor como lista, ou uma lista vazia se não for uma lista.
List<dynamic> lerLista(dynamic valor) => valor is List ? valor : const [];

/// Lê uma lista de textos. Itens nulos/vazios são descartados; um item que
/// seja um mapa usa o campo `nome` (ou `name`).
List<String> lerListaTexto(dynamic valor) {
  final resultado = <String>[];
  for (final item in lerLista(valor)) {
    String? texto;
    if (item is Map) {
      texto = lerTextoOpcional(item['nome'] ?? item['name']);
    } else {
      texto = lerTextoOpcional(item);
    }
    if (texto != null) resultado.add(texto);
  }
  return resultado;
}

/// Formata "dd/MM/yyyy" (data local). Null vira "-".
String formatarData(DateTime? data) {
  if (data == null) return '-';
  final local = data.toLocal();
  return '${_dois(local.day)}/${_dois(local.month)}/${local.year}';
}

/// Formata "dd/MM/yyyy HH:mm" (data/hora local). Null vira "-".
String formatarDataHora(DateTime? data) {
  if (data == null) return '-';
  final local = data.toLocal();
  return '${formatarData(local)} ${_dois(local.hour)}:${_dois(local.minute)}';
}

String _dois(int valor) => valor.toString().padLeft(2, '0');
