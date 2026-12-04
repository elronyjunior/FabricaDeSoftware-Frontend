// Modelos da funcionalidade "Gerar Código com IA + publicar no GitHub".
//
// Três grupos, todos com fromJson TOLERANTE (campos ausentes/nulos nunca
// lançam; ids podem vir como int ou como String, porque o Postgres devolve
// bigint como texto em alguns endpoints antigos):
//
//  1. Documento "Código-Fonte" (conteudo_json com formato == 'codigo'):
//     CodigoFonte, ArquivoCodigo, CamadaCodigo, RepositorioGithub.
//  2. Geração (GET /ai/gerar-codigo/contexto e polling do job):
//     ContextoCodigo (+ itens), ProgressoGeracao, StatusGeracaoCodigo,
//     ResultadoGeracaoCodigo (+ DocumentoGerado, ResumoGeracao).
//  3. Helpers puros: árvore de arquivos por pasta, nome sugerido de
//     repositório, rótulos de progresso e regra de "arquivo_url abrível".

import 'package:fabrica_software_app/utils/json_tolerante.dart';

/// Valor de `documentos.tipo` dos documentos de código gerados pela IA.
const String tipoDocumentoCodigoFonte = 'Código-Fonte';

/// true se [tipo] é o tipo "Código-Fonte" (tolerante a acento e caixa).
bool ehTipoCodigoFonte(String? tipo) {
  if (tipo == null) return false;
  return _semAcentos(tipo.trim().toLowerCase()) == 'codigo-fonte';
}

const _tiposComTela = {'web', 'mobile', 'desktop', 'hibrido', 'web e mobile'};

/// true se o tipo do projeto (projetos.tipo) tem tela e por isso pode publicar
/// uma prévia no GitHub Pages: Web, Mobile, Desktop e Híbrido (um app Flutter
/// mobile também compila para a web). API não tem (mesma regra do backend).
bool projetoAceitaPages(String? tipo) {
  if (tipo == null) return false;
  return _tiposComTela.contains(_semAcentos(tipo.trim().toLowerCase()).replaceAll(RegExp(r'\s+'), ' '));
}

/// Regra de segurança para `arquivo_url`: antes de publicar, o backend grava
/// um marcador que NÃO é URL (`codigo-fonte://pendente`). Só dá para abrir
/// (url_launcher) o que for http/https com host.
bool arquivoUrlAbrivel(String? url) {
  final texto = url?.trim();
  if (texto == null || texto.isEmpty) return false;
  final uri = Uri.tryParse(texto);
  if (uri == null) return false;
  return (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
}

// ===========================================================================
// 1. Documento "Código-Fonte"
// ===========================================================================

enum StatusArquivoCodigo { ok, truncado, falhou }

StatusArquivoCodigo _lerStatusArquivo(dynamic valor, {required bool temErro}) {
  switch (lerTextoOpcional(valor)?.toLowerCase()) {
    case 'ok':
      return StatusArquivoCodigo.ok;
    case 'truncado':
      return StatusArquivoCodigo.truncado;
    case 'falhou':
      return StatusArquivoCodigo.falhou;
  }
  return temErro ? StatusArquivoCodigo.falhou : StatusArquivoCodigo.ok;
}

/// Quebra um caminho em segmentos ("src\\a/b.js" -> [src, a, b.js]),
/// descartando vazios e ".".
List<String> segmentosDoCaminho(String caminho) {
  return caminho
      .replaceAll('\\', '/')
      .split('/')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty && s != '.')
      .toList();
}

class ArquivoCodigo {
  final String caminho;
  final String? linguagem;
  final String? descricao;
  final String conteudo;
  final StatusArquivoCodigo status;
  final String? aviso;
  final String? erro;

  const ArquivoCodigo({
    required this.caminho,
    this.linguagem,
    this.descricao,
    this.conteudo = '',
    this.status = StatusArquivoCodigo.ok,
    this.aviso,
    this.erro,
  });

  factory ArquivoCodigo.fromJson(Map<String, dynamic> json) {
    final erro = lerTextoOpcional(json['erro']);
    return ArquivoCodigo(
      caminho: lerString(json['caminho'])?.trim() ?? '',
      linguagem: lerTextoOpcional(json['linguagem']),
      descricao: lerTextoOpcional(json['descricao']),
      conteudo: lerString(json['conteudo']) ?? '',
      status: _lerStatusArquivo(json['status'], temErro: erro != null),
      aviso: lerTextoOpcional(json['aviso']),
      erro: erro,
    );
  }

  bool get ok => status == StatusArquivoCodigo.ok;
  bool get truncado => status == StatusArquivoCodigo.truncado;
  bool get falhou => status == StatusArquivoCodigo.falhou;

  /// "Problema" = status diferente de ok (é o que conta em
  /// `arquivosComProblema`). Um arquivo `ok` pode ter [aviso] sem ser problema.
  bool get temProblema => status != StatusArquivoCodigo.ok;

  /// O backend pode mandar `aviso` preenchido mesmo com `status: 'ok'` (ex.:
  /// import que não existe no projeto, arquivo criado na verificação de
  /// consistência). Não conta como problema, mas deve ser mostrado.
  bool get temAviso => aviso != null;

  /// Nome do arquivo sem a pasta ("src/app.js" -> "app.js").
  String get nome {
    final segmentos = segmentosDoCaminho(caminho);
    return segmentos.isEmpty ? caminho : segmentos.last;
  }

  /// Pasta que contém o arquivo ("src/app.js" -> "src"; raiz -> "").
  String get pasta {
    final segmentos = segmentosDoCaminho(caminho);
    if (segmentos.length <= 1) return '';
    return segmentos.sublist(0, segmentos.length - 1).join('/');
  }

  /// Texto explicando o problema (aviso do truncamento ou erro da falha).
  String? get detalheProblema => falhou ? (erro ?? aviso) : (aviso ?? erro);
}

class CamadaCodigo {
  final String nome;
  final List<String> arquivos;

  const CamadaCodigo({required this.nome, this.arquivos = const []});

  factory CamadaCodigo.fromJson(Map<String, dynamic> json) {
    return CamadaCodigo(
      nome: lerTextoOpcional(json['nome']) ?? 'Camada',
      arquivos: lerListaTexto(json['arquivos']),
    );
  }
}

class RepositorioGithub {
  final String url;
  final String? owner;
  final String nome;
  final bool privado;
  final String? branch;
  final String? commitSha;
  final DateTime? publicadoEm;

  /// Endereço do site no GitHub Pages, quando ele foi ligado.
  final String? pagesUrl;

  /// Mudanças salvas ("Salvar versão" sem enviar) que ainda não viraram
  /// commit no GitHub. Sobem depois, um commit por mudança.
  final List<String> commitsPendentes;

  const RepositorioGithub({
    required this.url,
    this.owner,
    required this.nome,
    this.privado = false,
    this.branch,
    this.commitSha,
    this.publicadoEm,
    this.pagesUrl,
    this.commitsPendentes = const [],
  });

  factory RepositorioGithub.fromJson(Map<String, dynamic> json) {
    final url = lerTextoOpcional(json['url']) ?? '';
    // Se o backend não mandar owner/nome, deduz de https://github.com/owner/nome.
    final segmentos = Uri.tryParse(url)?.pathSegments.where((s) => s.isNotEmpty).toList() ?? const <String>[];
    return RepositorioGithub(
      url: url,
      owner: lerTextoOpcional(json['owner']) ?? (segmentos.isNotEmpty ? segmentos[0] : null),
      nome: lerTextoOpcional(json['nome']) ?? (segmentos.length > 1 ? segmentos[1] : ''),
      privado: lerBool(json['privado']) ?? false,
      branch: lerTextoOpcional(json['branch']),
      commitSha: lerTextoOpcional(json['commit_sha']),
      publicadoEm: lerData(json['publicado_em']),
      pagesUrl: lerTextoOpcional(json['pages_url']),
      commitsPendentes: [
        for (final c in lerLista(json['commits_pendentes']))
          if (c is String) c else if (lerMapa(c) != null) lerTextoOpcional(lerMapa(c)!['titulo']) ?? 'Mudança',
      ],
    );
  }

  /// null quando [json] não é um mapa ou não tem URL (documento ainda não
  /// publicado: `repositorio: null`).
  static RepositorioGithub? tryParse(dynamic json) {
    final mapa = lerMapa(json);
    if (mapa == null) return null;
    final repo = RepositorioGithub.fromJson(mapa);
    return repo.url.isEmpty ? null : repo;
  }

  /// O envio dos arquivos foi CONCLUÍDO: há um commit nosso no repositório.
  ///
  /// O backend grava `repositorio` assim que cria o repo no GitHub, ainda
  /// com `commit_sha` e `publicado_em` nulos. Se o envio dos arquivos falhar,
  /// o repositório existe mas SEM o nosso commit: nesse caso `repositorio`
  /// não é nulo e [publicado] é false ("repositório criado, mas o envio não
  /// foi concluído").
  bool get publicado => (commitSha != null && commitSha!.isNotEmpty) || publicadoEm != null;

  /// Este mesmo repositório marcado como publicado. Usado quando o backend
  /// confirma a publicação (HTTP 200) mas omite commit_sha/publicado_em.
  RepositorioGithub comoPublicado() {
    if (publicado) return this;
    return RepositorioGithub(
      url: url,
      owner: owner,
      nome: nome,
      privado: privado,
      branch: branch,
      commitSha: commitSha,
      publicadoEm: DateTime.now().toUtc(),
      pagesUrl: pagesUrl,
      commitsPendentes: commitsPendentes,
    );
  }

  /// "owner/nome" (ou só o nome, se o owner não veio).
  String get nomeCompleto => (owner != null && owner!.isNotEmpty) ? '$owner/$nome' : nome;

  /// Primeiros 7 caracteres do SHA do commit (formato curto do Git).
  String? get commitCurto {
    final sha = commitSha;
    if (sha == null || sha.isEmpty) return null;
    return sha.length > 7 ? sha.substring(0, 7) : sha;
  }

  bool get urlAbrivel => arquivoUrlAbrivel(url);
}

class CodigoFonte {
  final String titulo;
  final List<String> stack;
  final String resumoArquitetura;
  final List<String> convencoes;
  final List<CamadaCodigo> camadas;
  final List<ArquivoCodigo> arquivos;
  final RepositorioGithub? repositorio;
  final DateTime? geradoEm;

  const CodigoFonte({
    this.titulo = 'Código-Fonte',
    this.stack = const [],
    this.resumoArquitetura = '',
    this.convencoes = const [],
    this.camadas = const [],
    this.arquivos = const [],
    this.repositorio,
    this.geradoEm,
  });

  factory CodigoFonte.fromJson(Map<String, dynamic> json) {
    final arquivos = <ArquivoCodigo>[];
    for (final item in lerLista(json['arquivos'])) {
      final mapa = lerMapa(item);
      if (mapa == null) continue;
      final arquivo = ArquivoCodigo.fromJson(mapa);
      if (arquivo.caminho.isNotEmpty) arquivos.add(arquivo);
    }

    final camadas = <CamadaCodigo>[];
    for (final item in lerLista(json['camadas'])) {
      final mapa = lerMapa(item);
      if (mapa != null) camadas.add(CamadaCodigo.fromJson(mapa));
    }

    return CodigoFonte(
      titulo: lerTextoOpcional(json['titulo']) ?? 'Código-Fonte',
      stack: lerListaTexto(json['stack']),
      resumoArquitetura: lerString(json['resumo_arquitetura']) ?? '',
      convencoes: lerListaTexto(json['convencoes']),
      camadas: camadas,
      arquivos: arquivos,
      repositorio: RepositorioGithub.tryParse(json['repositorio']),
      geradoEm: lerData(json['gerado_em']),
    );
  }

  int get totalArquivos => arquivos.length;
  int get arquivosComProblema => arquivos.where((a) => a.temProblema).length;

  /// Código enviado ao GitHub (repositório com o nosso commit).
  bool get publicado => repositorio?.publicado ?? false;

  /// O repositório foi criado, mas o envio dos arquivos não foi concluído
  /// (commit_sha e publicado_em nulos): falta "Publicar novamente".
  bool get publicacaoIncompleta => repositorio != null && !repositorio!.publicado;
}

// ---------------------------------------------------------------------------
// Árvore de arquivos agrupada por pasta
// ---------------------------------------------------------------------------

/// Nó da árvore: uma pasta (arquivo == null) ou um arquivo.
class NoArvoreCodigo {
  final String nome;

  /// Caminho completo normalizado ('' para a raiz).
  final String caminho;
  final ArquivoCodigo? arquivo;

  /// Pastas primeiro, depois arquivos; cada grupo em ordem alfabética.
  final List<NoArvoreCodigo> filhos;

  /// Quantidade de arquivos neste nó (1 para arquivo; recursivo para pasta).
  final int totalArquivos;
  final int arquivosComProblema;

  const NoArvoreCodigo({
    required this.nome,
    required this.caminho,
    this.arquivo,
    this.filhos = const [],
    this.totalArquivos = 0,
    this.arquivosComProblema = 0,
  });

  bool get ehPasta => arquivo == null;
}

/// Uma linha visível da árvore (já "achatada" conforme as pastas abertas).
class LinhaArvoreCodigo {
  final NoArvoreCodigo no;
  final int nivel;
  final bool aberta;

  const LinhaArvoreCodigo({required this.no, required this.nivel, this.aberta = false});
}

class _PastaBuilder {
  final String nome;
  final String caminho;
  final Map<String, _PastaBuilder> subpastas = {};
  final List<ArquivoCodigo> arquivos = [];

  _PastaBuilder(this.nome, this.caminho);

  _PastaBuilder subpasta(String nomeSubpasta) {
    return subpastas.putIfAbsent(
      nomeSubpasta,
      () => _PastaBuilder(nomeSubpasta, caminho.isEmpty ? nomeSubpasta : '$caminho/$nomeSubpasta'),
    );
  }

  NoArvoreCodigo construir() {
    final nosPastas = (subpastas.values.toList()..sort((a, b) => _compararNomes(a.nome, b.nome)))
        .map((p) => p.construir())
        .toList();

    final nosArquivos = (arquivos.toList()..sort((a, b) => _compararNomes(a.nome, b.nome)))
        .map(
          (a) => NoArvoreCodigo(
            nome: a.nome,
            caminho: segmentosDoCaminho(a.caminho).join('/'),
            arquivo: a,
            totalArquivos: 1,
            arquivosComProblema: a.temProblema ? 1 : 0,
          ),
        )
        .toList();

    final filhos = [...nosPastas, ...nosArquivos];
    return NoArvoreCodigo(
      nome: nome,
      caminho: caminho,
      filhos: filhos,
      totalArquivos: filhos.fold<int>(0, (soma, no) => soma + no.totalArquivos),
      arquivosComProblema: filhos.fold<int>(0, (soma, no) => soma + no.arquivosComProblema),
    );
  }
}

int _compararNomes(String a, String b) {
  final comparacao = a.toLowerCase().compareTo(b.toLowerCase());
  return comparacao != 0 ? comparacao : a.compareTo(b);
}

/// Agrupa [arquivos] por pasta. Devolve a RAIZ (nome e caminho vazios, nunca
/// exibida); os filhos dela são o primeiro nível. Caminhos repetidos mantêm
/// só o primeiro arquivo; arquivos sem caminho são ignorados.
NoArvoreCodigo construirArvoreArquivos(List<ArquivoCodigo> arquivos) {
  final raiz = _PastaBuilder('', '');
  final vistos = <String>{};

  for (final arquivo in arquivos) {
    final segmentos = segmentosDoCaminho(arquivo.caminho);
    if (segmentos.isEmpty) continue;
    if (!vistos.add(segmentos.join('/'))) continue;

    var pasta = raiz;
    for (var i = 0; i < segmentos.length - 1; i++) {
      pasta = pasta.subpasta(segmentos[i]);
    }
    pasta.arquivos.add(arquivo);
  }

  return raiz.construir();
}

/// Lista as linhas visíveis da árvore, respeitando as pastas abertas
/// ([pastasAbertas] guarda o `caminho` de cada pasta aberta). A raiz não
/// aparece.
List<LinhaArvoreCodigo> aplanarArvore(NoArvoreCodigo raiz, Set<String> pastasAbertas) {
  final linhas = <LinhaArvoreCodigo>[];

  void visitar(NoArvoreCodigo no, int nivel) {
    final aberta = no.ehPasta && pastasAbertas.contains(no.caminho);
    linhas.add(LinhaArvoreCodigo(no: no, nivel: nivel, aberta: aberta));
    if (aberta) {
      for (final filho in no.filhos) {
        visitar(filho, nivel + 1);
      }
    }
  }

  for (final filho in raiz.filhos) {
    visitar(filho, 0);
  }
  return linhas;
}

/// Pastas ancestrais de um caminho ("a/b/c.js" -> ["a", "a/b"]).
List<String> pastasAncestrais(String caminho) {
  final segmentos = segmentosDoCaminho(caminho);
  final resultado = <String>[];
  for (var i = 1; i < segmentos.length; i++) {
    resultado.add(segmentos.sublist(0, i).join('/'));
  }
  return resultado;
}

/// Conjunto inicial de pastas abertas: todas as de profundidade menor que
/// [profundidade] (0 = primeiro nível) mais os ancestrais de
/// [caminhoArquivo], para que o arquivo selecionado fique visível.
Set<String> pastasIniciaisAbertas(NoArvoreCodigo raiz, {int profundidade = 2, String? caminhoArquivo}) {
  final abertas = <String>{};

  void visitar(NoArvoreCodigo no, int nivel) {
    if (!no.ehPasta) return;
    if (nivel < profundidade) abertas.add(no.caminho);
    for (final filho in no.filhos) {
      visitar(filho, nivel + 1);
    }
  }

  for (final filho in raiz.filhos) {
    visitar(filho, 0);
  }
  if (caminhoArquivo != null) abertas.addAll(pastasAncestrais(caminhoArquivo));
  return abertas;
}

// ---------------------------------------------------------------------------
// Nome sugerido para o repositório
// ---------------------------------------------------------------------------

/// Nome usado quando não dá para derivar nada do texto informado.
const String nomeRepoPadrao = 'projeto-fabrica';
const int tamanhoMaximoNomeRepo = 100;

/// Mesma regra do backend: só `[A-Za-z0-9._-]`, de 1 a 100 caracteres.
final RegExp regexNomeRepo = RegExp(r'^[A-Za-z0-9._-]{1,100}$');

/// Mensagem de erro (pt-BR) para um nome de repositório inválido, ou null
/// se ele é válido. Usada na validação em tempo real do formulário.
String? nomeRepoErro(String nome) {
  if (nome.isEmpty) return 'Informe o nome do repositório.';
  if (nome.length > tamanhoMaximoNomeRepo) return 'Use no máximo $tamanhoMaximoNomeRepo caracteres.';
  if (!regexNomeRepo.hasMatch(nome)) {
    return 'Use apenas letras, números, ponto (.), hífen (-) e sublinhado (_), sem espaços nem acentos.';
  }
  if (nome == '.' || nome == '..') return 'Este nome não é permitido pelo GitHub.';
  return null;
}

bool nomeRepoValido(String nome) => nomeRepoErro(nome) == null;

const Map<String, String> _mapaAcentos = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ā': 'a', 'ă': 'a', 'ą': 'a',
  'ç': 'c', 'ć': 'c', 'ĉ': 'c', 'ċ': 'c', 'č': 'c',
  'ď': 'd', 'đ': 'd', 'ð': 'd',
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e', 'ĕ': 'e', 'ė': 'e', 'ę': 'e', 'ě': 'e',
  'ĝ': 'g', 'ğ': 'g', 'ġ': 'g', 'ģ': 'g',
  'ĥ': 'h', 'ħ': 'h',
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ĩ': 'i', 'ī': 'i', 'ĭ': 'i', 'į': 'i', 'ı': 'i',
  'ĵ': 'j', 'ķ': 'k',
  'ĺ': 'l', 'ļ': 'l', 'ľ': 'l', 'ŀ': 'l', 'ł': 'l',
  'ñ': 'n', 'ń': 'n', 'ņ': 'n', 'ň': 'n',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', 'ō': 'o', 'ŏ': 'o', 'ő': 'o',
  'ŕ': 'r', 'ŗ': 'r', 'ř': 'r',
  'ś': 's', 'ŝ': 's', 'ş': 's', 'š': 's',
  'ţ': 't', 'ť': 't', 'ŧ': 't',
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ũ': 'u', 'ū': 'u', 'ŭ': 'u', 'ů': 'u', 'ű': 'u', 'ų': 'u',
  'ŵ': 'w',
  'ý': 'y', 'ÿ': 'y', 'ŷ': 'y',
  'ź': 'z', 'ż': 'z', 'ž': 'z',
  'ß': 'ss', 'æ': 'ae', 'œ': 'oe', 'þ': 'th',
};

/// Remove acentos de um texto JÁ em minúsculas (mapa de Latin-1/Latin
/// Extended-A + descarte de marcas combinantes de texto decomposto).
String _semAcentos(String textoMinusculo) {
  final saida = StringBuffer();
  for (final rune in textoMinusculo.runes) {
    if (rune >= 0x300 && rune <= 0x36F) continue; // marca combinante
    final caractere = String.fromCharCode(rune);
    saida.write(_mapaAcentos[caractere] ?? caractere);
  }
  return saida.toString();
}

final RegExp _bordasInvalidas = RegExp(r'^[-._]+|[-._]+$');
final RegExp _hifensRepetidos = RegExp(r'-{2,}');

String _aparar(String texto) => texto.replaceAll(_bordasInvalidas, '');

/// Transforma um nome livre (nome do projeto, título do documento...) em um
/// nome de repositório válido: sem acento, minúsculo, separado por "-", no
/// máximo 100 caracteres, aceitando só `[A-Za-z0-9._-]`. Se não sobrar nada,
/// devolve [nomeRepoPadrao].
String sugerirNomeRepo(String base) {
  final saida = StringBuffer();
  for (final rune in _semAcentos(base.toLowerCase()).runes) {
    final ehLetraOuNumero = (rune >= 0x61 && rune <= 0x7A) || (rune >= 0x30 && rune <= 0x39);
    final caractere = String.fromCharCode(rune);
    if (ehLetraOuNumero || caractere == '.' || caractere == '_' || caractere == '-') {
      saida.write(caractere);
    } else {
      saida.write('-'); // espaço, símbolo, emoji, letra de outro alfabeto...
    }
  }

  var slug = _aparar(saida.toString().replaceAll(_hifensRepetidos, '-'));
  while (slug.endsWith('.git')) {
    slug = _aparar(slug.substring(0, slug.length - 4));
  }
  if (slug.length > tamanhoMaximoNomeRepo) {
    slug = _aparar(slug.substring(0, tamanhoMaximoNomeRepo));
  }
  return slug.isEmpty ? nomeRepoPadrao : slug;
}

// ===========================================================================
// 2. Geração de código (contexto + job assíncrono)
// ===========================================================================

class ProjetoContexto {
  final int? id;
  final String nome;
  final String? descricao;
  final String? modelo;
  final String? tipo;

  const ProjetoContexto({this.id, this.nome = '', this.descricao, this.modelo, this.tipo});

  factory ProjetoContexto.fromJson(Map<String, dynamic> json) {
    return ProjetoContexto(
      id: lerInt(json['id']),
      nome: lerString(json['nome']) ?? '',
      descricao: lerTextoOpcional(json['descricao']),
      modelo: lerTextoOpcional(json['modelo']),
      tipo: lerTextoOpcional(json['tipo']),
    );
  }
}

class TecnologiaContexto {
  final String nome;
  final String? categoria;

  const TecnologiaContexto({required this.nome, this.categoria});

  factory TecnologiaContexto.fromJson(Map<String, dynamic> json) {
    return TecnologiaContexto(
      nome: lerTextoOpcional(json['nome']) ?? '',
      categoria: lerTextoOpcional(json['categoria']),
    );
  }
}

/// Documento candidato a fonte da geração (o último de cada tipo).
class DocumentoFonteContexto {
  final int id;
  final String tipo;
  final String titulo;
  final DateTime? dataCriacao;

  /// Padrão sugerido pelo backend para o checkbox.
  final bool selecionado;

  const DocumentoFonteContexto({
    required this.id,
    required this.tipo,
    required this.titulo,
    this.dataCriacao,
    this.selecionado = false,
  });

  /// null se o item não tem um id utilizável.
  static DocumentoFonteContexto? tryFromJson(Map<String, dynamic> json) {
    final id = lerInt(json['id']);
    if (id == null) return null;
    return DocumentoFonteContexto(
      id: id,
      tipo: lerString(json['tipo']) ?? '',
      titulo: lerTextoOpcional(json['titulo']) ?? 'Documento $id',
      dataCriacao: lerData(json['data_criacao']),
      selecionado: lerBool(json['selecionado']) ?? false,
    );
  }
}

class ContextoCodigo {
  final ProjetoContexto projeto;
  final List<TecnologiaContexto> tecnologias;
  final List<DocumentoFonteContexto> documentos;
  final int requisitosTotal;

  const ContextoCodigo({
    this.projeto = const ProjetoContexto(),
    this.tecnologias = const [],
    this.documentos = const [],
    this.requisitosTotal = 0,
  });

  factory ContextoCodigo.fromJson(Map<String, dynamic> json) {
    final tecnologias = <TecnologiaContexto>[];
    for (final item in lerLista(json['tecnologias'])) {
      final mapa = lerMapa(item);
      if (mapa == null) continue;
      final tecnologia = TecnologiaContexto.fromJson(mapa);
      if (tecnologia.nome.isNotEmpty) tecnologias.add(tecnologia);
    }

    final documentos = <DocumentoFonteContexto>[];
    for (final item in lerLista(json['documentos'])) {
      final mapa = lerMapa(item);
      if (mapa == null) continue;
      final documento = DocumentoFonteContexto.tryFromJson(mapa);
      if (documento != null) documentos.add(documento);
    }

    return ContextoCodigo(
      projeto: ProjetoContexto.fromJson(lerMapa(json['projeto']) ?? const {}),
      tecnologias: tecnologias,
      documentos: documentos,
      requisitosTotal: lerInt(json['requisitos_total']) ?? 0,
    );
  }

  bool get semTecnologias => tecnologias.isEmpty;

  /// Ids dos documentos que o backend marcou como padrão.
  List<int> get idsSelecionadosPadrao => [
        for (final doc in documentos)
          if (doc.selecionado) doc.id,
      ];
}

/// Progresso real da etapa "gerando_codigo".
class ProgressoGeracao {
  final int camada;
  final int camadasTotal;
  final String camadaNome;
  final int arquivosConcluidos;
  final int arquivosTotal;

  const ProgressoGeracao({
    this.camada = 0,
    this.camadasTotal = 0,
    this.camadaNome = '',
    this.arquivosConcluidos = 0,
    this.arquivosTotal = 0,
  });

  factory ProgressoGeracao.fromJson(Map<String, dynamic> json) {
    return ProgressoGeracao(
      camada: lerInt(json['camada']) ?? 0,
      camadasTotal: lerInt(json['camadasTotal']) ?? 0,
      camadaNome: lerTextoOpcional(json['camadaNome']) ?? '',
      arquivosConcluidos: lerInt(json['arquivosConcluidos']) ?? 0,
      arquivosTotal: lerInt(json['arquivosTotal']) ?? 0,
    );
  }

  /// O plano de arquivos já existe (há um total para dividir).
  bool get temPlano => arquivosTotal > 0;

  /// Fração concluída (0..1) para a barra DETERMINADA; null enquanto o plano
  /// não existe (barra indeterminada).
  double? get fracao {
    if (!temPlano) return null;
    return (arquivosConcluidos / arquivosTotal).clamp(0.0, 1.0).toDouble();
  }

  int get percentual => ((fracao ?? 0) * 100).round();
}

/// Etapas (`stage`) do job de geração, em ordem. A "verificando_consistencia"
/// só aparece quando há imports quebrados a consertar; nela o `progress`
/// continua com os valores finais da geração (ex.: 30/30).
const List<String> etapasGeracaoCodigo = [
  'montando_contexto',
  'planejando_arquitetura',
  'gerando_codigo',
  'verificando_consistencia',
  'salvando_documento',
];

/// Rótulo (pt-BR) da etapa atual do job. Em "gerando_codigo" usa [progresso]
/// para detalhar camada e arquivos.
String rotuloEtapaGeracao(String? stage, [ProgressoGeracao? progresso]) {
  switch (stage) {
    case 'montando_contexto':
      return 'Lendo requisitos e documentos do projeto…';
    case 'planejando_arquitetura':
      return 'Planejando a arquitetura e os arquivos…';
    case 'gerando_codigo':
      return _rotuloGerandoCodigo(progresso);
    case 'verificando_consistencia':
      return 'Verificando a consistência entre os arquivos…';
    case 'salvando_documento':
      return 'Salvando o código gerado…';
    case 'publicando_github':
      return 'Enviando o código para o GitHub…';
    case null:
    case '':
      return 'Iniciando a geração…';
  }
  return 'Processando…';
}

String _rotuloGerandoCodigo(ProgressoGeracao? progresso) {
  final buffer = StringBuffer('Gerando código');
  if (progresso == null) {
    buffer.write('…');
    return buffer.toString();
  }
  if (progresso.camadasTotal > 0) {
    buffer.write(' — camada ${progresso.camada}/${progresso.camadasTotal}');
    if (progresso.camadaNome.isNotEmpty) buffer.write(' (${progresso.camadaNome})');
  } else if (progresso.camadaNome.isNotEmpty) {
    buffer.write(' — ${progresso.camadaNome}');
  }
  if (progresso.arquivosTotal > 0) {
    buffer.write(' · ${progresso.arquivosConcluidos}/${progresso.arquivosTotal} arquivos');
  }
  return buffer.toString();
}

/// Documento criado ao final da geração (linha da tabela `documentos`).
class DocumentoGerado {
  final int? id;
  final int? projetoId;
  final String? tipo;
  final String? nomeDoArquivo;
  final String? descricao;
  final String? arquivoUrl;
  final DateTime? dataCriacao;

  const DocumentoGerado({
    this.id,
    this.projetoId,
    this.tipo,
    this.nomeDoArquivo,
    this.descricao,
    this.arquivoUrl,
    this.dataCriacao,
  });

  factory DocumentoGerado.fromJson(Map<String, dynamic> json) {
    return DocumentoGerado(
      id: lerInt(json['id']),
      projetoId: lerInt(json['projeto_id']),
      tipo: lerTextoOpcional(json['tipo']),
      nomeDoArquivo: lerTextoOpcional(json['nome_do_arquivo']),
      descricao: lerTextoOpcional(json['descricao']),
      arquivoUrl: lerTextoOpcional(json['arquivo_url']),
      dataCriacao: lerData(json['data_criacao']),
    );
  }
}

class ResumoGeracao {
  final int arquivosTotal;
  final int arquivosOk;
  final int arquivosComProblema;
  final int camadas;

  const ResumoGeracao({
    this.arquivosTotal = 0,
    this.arquivosOk = 0,
    this.arquivosComProblema = 0,
    this.camadas = 0,
  });

  factory ResumoGeracao.fromJson(Map<String, dynamic> json) {
    final total = lerInt(json['arquivos_total']) ?? 0;
    final comProblema = lerInt(json['arquivos_com_problema']) ?? 0;
    final camadas = json['camadas'];
    return ResumoGeracao(
      arquivosTotal: total,
      arquivosOk: lerInt(json['arquivos_ok']) ?? (total > comProblema ? total - comProblema : 0),
      arquivosComProblema: comProblema,
      camadas: camadas is List ? camadas.length : (lerInt(camadas) ?? 0),
    );
  }

  /// Ex.: "24 arquivos gerados, 1 com problema" / "1 arquivo gerado".
  String get texto {
    final base = arquivosTotal == 1 ? '1 arquivo gerado' : '$arquivosTotal arquivos gerados';
    return arquivosComProblema > 0 ? '$base, $arquivosComProblema com problema' : base;
  }
}

/// Onde o código gerado vai ficar no GitHub do usuário (campo `repositorio`
/// de POST /ai/gerar-codigo). Sem destino, o código fica só no sistema.
class DestinoCodigo {
  /// 'novo' | 'existente'
  final String tipo;

  /// Repositório novo: o nome (o dono é a conta conectada).
  final String? nome;
  final bool privado;

  /// Repositório novo: ligar o GitHub Pages depois do envio (só projeto Web;
  /// o backend recusa nos outros tipos e em repositório existente).
  final bool pages;

  /// Repositório existente: "dono/repositorio" (o código vai num branch novo).
  final String? nomeCompleto;

  const DestinoCodigo.novo({required String this.nome, this.privado = true, this.pages = false})
      : tipo = 'novo',
        nomeCompleto = null;

  const DestinoCodigo.existente({required String this.nomeCompleto})
      : tipo = 'existente',
        nome = null,
        privado = true,
        pages = false;

  Map<String, dynamic> toJson() => tipo == 'novo'
      ? {'tipo': 'novo', 'nome': nome, 'privado': privado, if (pages) 'pages': true}
      : {'tipo': 'existente', 'nome_completo': nomeCompleto};
}

/// `result.github` do job: como foi a publicação no GitHub ao final da
/// geração. Uma falha aqui NÃO desfaz a geração (o código fica salvo no
/// sistema e o botão "Publicar no GitHub" serve de nova tentativa).
class ResultadoGithubGeracao {
  final bool ok;
  final RepositorioGithub? repositorio;

  /// Repositório existente: link direto para o branch novo.
  final String? branchUrl;
  final String? message;

  /// Em falha parcial: o repositório que já existe no GitHub.
  final String? repositorioUrl;
  final int publicados;

  /// Se o workflow do GitHub Actions (CI) foi junto; null em backends antigos.
  final ResultadoCi? ci;

  /// GitHub Pages: null quando não foi pedido.
  final ResultadoPages? pages;

  const ResultadoGithubGeracao({
    required this.ok,
    this.repositorio,
    this.branchUrl,
    this.message,
    this.repositorioUrl,
    this.publicados = 0,
    this.ci,
    this.pages,
  });

  static ResultadoGithubGeracao? tryFromJson(dynamic json) {
    final mapa = lerMapa(json);
    if (mapa == null) return null;
    final repoMapa = lerMapa(mapa['repositorio']);
    return ResultadoGithubGeracao(
      ok: lerBool(mapa['ok']) ?? false,
      repositorio: RepositorioGithub.tryParse(mapa['repositorio']),
      branchUrl: repoMapa != null ? lerTextoOpcional(repoMapa['branch_url']) : null,
      message: lerTextoOpcional(mapa['message']),
      repositorioUrl: lerTextoOpcional(mapa['repositorio_url']),
      publicados: lerInt(mapa['publicados']) ?? 0,
      ci: ResultadoCi.tryFromJson(mapa['ci']),
      pages: ResultadoPages.tryFromJson(mapa['pages']),
    );
  }

  /// Melhor link para abrir: o branch (repositório existente), o repositório
  /// publicado ou o repositório parcial de uma falha.
  String? get urlParaAbrir => branchUrl ?? repositorio?.url ?? repositorioUrl;
}

/// `result` do job quando `status == 'done'`.
class ResultadoGeracaoCodigo {
  final String? message;
  final DocumentoGerado? documento;
  final ResumoGeracao resumo;

  /// null quando a geração não tinha destino no GitHub.
  final ResultadoGithubGeracao? github;

  const ResultadoGeracaoCodigo({this.message, this.documento, this.resumo = const ResumoGeracao(), this.github});

  factory ResultadoGeracaoCodigo.fromJson(Map<String, dynamic> json) {
    final documento = lerMapa(json['documento']);
    return ResultadoGeracaoCodigo(
      message: lerTextoOpcional(json['message']),
      documento: documento != null ? DocumentoGerado.fromJson(documento) : null,
      resumo: ResumoGeracao.fromJson(lerMapa(json['resumo']) ?? const {}),
      github: ResultadoGithubGeracao.tryFromJson(json['github']),
    );
  }
}

/// Mesma validação do backend para o nome de um repositório novo: letras,
/// números, ponto, hífen e sublinhado, até 100 caracteres, sem "." / ".." e
/// sem terminar em ".git". Devolve o motivo do erro ou null se está ok.
String? validarNomeRepo(String? nome) {
  final limpo = nome?.trim() ?? '';
  if (limpo.isEmpty) return 'Informe o nome do repositório.';
  if (!RegExp(r'^[A-Za-z0-9._-]{1,100}$').hasMatch(limpo)) {
    return 'Use apenas letras, números, ponto, hífen e sublinhado (até 100 caracteres).';
  }
  if (limpo == '.' || limpo == '..') return 'O nome não pode ser "." nem "..".';
  if (limpo.toLowerCase().endsWith('.git')) return 'O nome não pode terminar com ".git".';
  return null;
}

/// Resposta de GET /ai/gerar-codigo/status/:jobId.
class StatusGeracaoCodigo {
  final String id;

  /// 'processing' | 'done' | 'error'
  final String status;
  final String? stage;
  final ProgressoGeracao? progress;
  final String? error;
  final ResultadoGeracaoCodigo? result;

  /// O código que já saiu da IA (plano + arquivos a partir de `desde`); null
  /// antes do plano ou em backends antigos.
  final ParcialGeracao? parcial;

  const StatusGeracaoCodigo({
    this.id = '',
    this.status = 'processing',
    this.stage,
    this.progress,
    this.error,
    this.result,
    this.parcial,
  });

  factory StatusGeracaoCodigo.fromJson(Map<String, dynamic> json) {
    final progress = lerMapa(json['progress']);
    final result = lerMapa(json['result']);
    final parcial = lerMapa(json['parcial']);
    return StatusGeracaoCodigo(
      id: lerString(json['id']) ?? '',
      status: lerTextoOpcional(json['status'])?.toLowerCase() ?? 'processing',
      stage: lerTextoOpcional(json['stage']),
      progress: progress != null ? ProgressoGeracao.fromJson(progress) : null,
      error: lerTextoOpcional(json['error']),
      result: result != null ? ResultadoGeracaoCodigo.fromJson(result) : null,
      parcial: parcial != null ? ParcialGeracao.fromJson(parcial) : null,
    );
  }

  bool get concluido => status == 'done';
  bool get comErro => status == 'error';
  bool get emAndamento => !concluido && !comErro;

  /// Fração (0..1) da barra determinada; null = barra indeterminada.
  double? get fracao => progress?.fracao;

  String get rotulo => rotuloEtapaGeracao(stage, progress);
}

// ---------------------------------------------------------------------------
// Código em tempo real (enquanto a geração anda) e CI da publicação
// ---------------------------------------------------------------------------

/// `parcial` do status do job: o plano (título, stack, camadas) e os arquivos
/// que já ficaram prontos, a partir da posição [desde] da lista do servidor
/// (o app pede só os que ainda não tem, com `?desde=N`).
class ParcialGeracao {
  /// Plano + o trecho de arquivos desta resposta.
  final CodigoFonte codigo;
  final int desde;

  /// Quantos arquivos existem ao todo no servidor.
  final int totalArquivos;

  const ParcialGeracao({required this.codigo, this.desde = 0, this.totalArquivos = 0});

  factory ParcialGeracao.fromJson(Map<String, dynamic> json) {
    final codigo = CodigoFonte.fromJson(json);
    final lido = lerInt(json['desde']) ?? 0;
    final desde = lido < 0 ? 0 : lido;
    return ParcialGeracao(
      codigo: codigo,
      desde: desde,
      totalArquivos: lerInt(json['total_arquivos']) ?? desde + codigo.arquivos.length,
    );
  }
}

/// Junta os pedaços de [ParcialGeracao] que chegam a cada consulta do status
/// num [CodigoFonte] que a tela mostra enquanto a geração anda.
///
/// O servidor manda os arquivos numa lista que só cresce; um arquivo refeito
/// na verificação de consistência aparece de novo (a versão mais recente
/// vale). [recebidos] é quantos itens dessa lista o app já tem: é o `desde`
/// da próxima consulta.
class CodigoAoVivo {
  CodigoFonte _plano = const CodigoFonte();
  final Map<String, ArquivoCodigo> _arquivos = <String, ArquivoCodigo>{};
  int _recebidos = 0;
  String? _ultimo;
  bool _temPlano = false;

  int get recebidos => _recebidos;

  /// Caminho do último arquivo que chegou (a tela o acompanha).
  String? get ultimo => _ultimo;

  /// O plano já chegou (antes dele não há nada para mostrar).
  bool get temPlano => _temPlano;

  /// Caminhos do plano, na ordem das camadas, mais os arquivos que chegaram
  /// sem estar nele (criados na verificação de consistência).
  List<String> get planejados {
    final caminhos = <String>[
      for (final camada in _plano.camadas) ...camada.arquivos,
    ];
    final conhecidos = caminhos.toSet();
    for (final caminho in _arquivos.keys) {
      if (conhecidos.add(caminho)) caminhos.add(caminho);
    }
    return caminhos;
  }

  bool estaPronto(String caminho) => _arquivos.containsKey(caminho);

  ArquivoCodigo? arquivo(String caminho) => _arquivos[caminho];

  int get totalProntos => _arquivos.length;

  /// O código até agora, com os arquivos prontos na ordem do plano.
  CodigoFonte get codigo => CodigoFonte(
        titulo: _plano.titulo,
        stack: _plano.stack,
        resumoArquitetura: _plano.resumoArquitetura,
        convencoes: _plano.convencoes,
        camadas: _plano.camadas,
        arquivos: [
          for (final caminho in planejados)
            if (_arquivos[caminho] != null) _arquivos[caminho]!,
        ],
      );

  /// Aplica um pedaço vindo do servidor. Devolve true se algo mudou.
  ///
  /// Se o pedaço não continua de onde o app parou (ex.: veio tudo de novo,
  /// com desde 0, porque o app se reanexou a outro job), recomeça a partir
  /// dele.
  bool aplicar(ParcialGeracao? parcial) {
    if (parcial == null) return false;
    var mudou = false;

    if (!_temPlano || parcial.codigo.camadas.length != _plano.camadas.length) {
      if (parcial.codigo.camadas.isNotEmpty || parcial.codigo.stack.isNotEmpty) {
        _plano = parcial.codigo;
        _temPlano = true;
        mudou = true;
      }
    }

    if (parcial.desde != _recebidos) {
      if (parcial.desde != 0) return mudou; // buraco: espera a próxima consulta
      _arquivos.clear();
      _recebidos = 0;
      _ultimo = null;
      mudou = true;
    }

    for (final arquivo in parcial.codigo.arquivos) {
      _arquivos[arquivo.caminho] = arquivo;
      _ultimo = arquivo.caminho;
      mudou = true;
    }
    _recebidos += parcial.codigo.arquivos.length;
    return mudou;
  }
}

/// `ci` da publicação: se o workflow do GitHub Actions (fabrica-ci.yml) foi
/// junto com o código e, se não foi, por quê.
class ResultadoCi {
  final bool incluido;
  final String? caminho;
  final String? motivo;

  const ResultadoCi({required this.incluido, this.caminho, this.motivo});

  static ResultadoCi? tryFromJson(dynamic json) {
    final mapa = lerMapa(json);
    if (mapa == null) return null;
    return ResultadoCi(
      incluido: lerBool(mapa['incluido']) ?? false,
      caminho: lerTextoOpcional(mapa['caminho']),
      motivo: lerTextoOpcional(mapa['motivo']),
    );
  }

  /// Frase curta para a tela.
  String get descricao => incluido
      ? 'Workflow do GitHub Actions incluído (${caminho ?? '.github/workflows'}): ele instala, compila e roda os testes a cada push.'
      : 'Sem workflow do GitHub Actions: ${motivo ?? 'não foi incluído.'}';
}

/// `pages` da publicação: se o GitHub Pages foi ligado (e o endereço do
/// site) ou, se não foi, por quê. Uma falha aqui não desfaz a publicação.
class ResultadoPages {
  final bool ativado;
  final String? url;
  final String? motivo;

  /// 'actions' quando o GitHub Actions compila o app (React/Vite, CRA,
  /// Flutter Web) antes de publicar; null no site estático servido do branch.
  final String? modo;

  /// Stack compilada no modo Actions: 'vite', 'cra' ou 'flutter'.
  final String? stack;

  const ResultadoPages({required this.ativado, this.url, this.motivo, this.modo, this.stack});

  bool get compilado => modo == 'actions';

  static ResultadoPages? tryFromJson(dynamic json) {
    final mapa = lerMapa(json);
    if (mapa == null) return null;
    final url = lerTextoOpcional(mapa['url']);
    return ResultadoPages(
      // Sem URL não há site para abrir: trata como não ligado.
      ativado: (lerBool(mapa['ativado']) ?? false) && url != null,
      url: url,
      motivo: lerTextoOpcional(mapa['motivo']),
      modo: lerTextoOpcional(mapa['modo']),
      stack: lerTextoOpcional(mapa['stack']),
    );
  }

  String get _nomeDaStack => switch (stack) {
        'flutter' => 'o app Flutter',
        'vite' || 'cra' => 'o app React',
        _ => 'o app',
      };

  /// Frase curta para a tela.
  String get descricao {
    if (!ativado) return 'O GitHub Pages não foi ligado: ${motivo ?? 'motivo não informado.'}';
    if (compilado) {
      return 'Prévia no GitHub Pages: o GitHub Actions compila $_nomeDaStack e publica o site a cada envio. '
          'Na primeira vez leva alguns minutos (acompanhe na aba Actions do repositório).';
    }
    return 'Site publicado no GitHub Pages (pode levar 1 ou 2 minutos para abrir).';
  }
}
