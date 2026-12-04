// Modelos da refatoração de código com IA (backend: /codigo/:id/refatoracao e
// /refatoracao/:sessaoId/...). A sessão é uma conversa sem histórico salvo
// sobre UMA versão do código: cada pedido vira uma proposta (diff em trechos)
// que a pessoa aceita toda, em parte ou recusa; o que é aceito vira uma
// "mudança" (um commit vX.Y.Z ao concluir).

import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';

/// Arquivo da cópia de trabalho (sem o conteúdo, que vem sob demanda).
class ArquivoSessao {
  final String caminho;
  final String? linguagem;

  /// Mexido nesta refatoração.
  final bool tocado;

  const ArquivoSessao({required this.caminho, this.linguagem, this.tocado = false});

  factory ArquivoSessao.fromJson(Map<String, dynamic> json) => ArquivoSessao(
        caminho: lerTextoOpcional(json['caminho']) ?? '',
        linguagem: lerTextoOpcional(json['linguagem']),
        tocado: lerBool(json['tocado']) ?? false,
      );
}

/// Arquivo mexido numa mudança: 'alterar' | 'criar' | 'remover'.
class ArquivoMudanca {
  final String caminho;
  final String acao;

  const ArquivoMudanca({required this.caminho, required this.acao});

  factory ArquivoMudanca.fromJson(Map<String, dynamic> json) => ArquivoMudanca(
        caminho: lerTextoOpcional(json['caminho']) ?? '',
        acao: lerTextoOpcional(json['acao']) ?? 'alterar',
      );
}

/// Mudança aceita (da IA ou à mão): vira um commit ao concluir.
class MudancaAceita {
  final String id;

  /// 'ia' | 'manual'.
  final String origem;
  final String titulo;
  final String descricao;
  final List<ArquivoMudanca> arquivos;

  const MudancaAceita({
    required this.id,
    required this.origem,
    required this.titulo,
    this.descricao = '',
    this.arquivos = const [],
  });

  bool get manual => origem == 'manual';

  factory MudancaAceita.fromJson(Map<String, dynamic> json) => MudancaAceita(
        id: lerTextoOpcional(json['id']) ?? '',
        origem: lerTextoOpcional(json['origem']) ?? 'ia',
        titulo: lerTextoOpcional(json['titulo']) ?? 'Mudança',
        descricao: lerTextoOpcional(json['descricao']) ?? '',
        arquivos: [
          for (final a in lerLista(json['arquivos']))
            if (lerMapa(a) != null) ArquivoMudanca.fromJson(lerMapa(a)!),
        ],
      );
}

/// Estado da sessão depois de cada ação: arquivos e mudanças aceitas.
class EstadoRefatoracao {
  final String sessaoId;
  final List<ArquivoSessao> arquivos;
  final List<MudancaAceita> mudancas;

  /// Pedido rodando ou esperando confirmação de regra (null = livre).
  final String? pedidoAtivo;

  const EstadoRefatoracao({
    required this.sessaoId,
    this.arquivos = const [],
    this.mudancas = const [],
    this.pedidoAtivo,
  });

  factory EstadoRefatoracao.fromJson(Map<String, dynamic> json) => EstadoRefatoracao(
        sessaoId: lerTextoOpcional(json['sessao_id']) ?? '',
        arquivos: [
          for (final a in lerLista(json['arquivos']))
            if (lerMapa(a) != null) ArquivoSessao.fromJson(lerMapa(a)!),
        ],
        mudancas: [
          for (final m in lerLista(json['mudancas']))
            if (lerMapa(m) != null) MudancaAceita.fromJson(lerMapa(m)!),
        ],
        pedidoAtivo: lerTextoOpcional(json['pedido_ativo']),
      );
}

/// Resposta de abrir a sessão: o estado e o que dá para fazer no GitHub.
class SessaoRefatoracao {
  final EstadoRefatoracao estado;

  /// Repositório da versão base (null = nunca publicada).
  final String? repositorioUrl;
  final String? branch;

  /// Os commits só sobem se a versão base terminou de ser publicada.
  final bool podePublicar;

  const SessaoRefatoracao({
    required this.estado,
    this.repositorioUrl,
    this.branch,
    this.podePublicar = false,
  });

  String get id => estado.sessaoId;

  factory SessaoRefatoracao.fromJson(Map<String, dynamic> json) {
    final github = lerMapa(json['github']);
    final repo = lerMapa(github?['repositorio']);
    return SessaoRefatoracao(
      estado: EstadoRefatoracao.fromJson(json),
      repositorioUrl: lerTextoOpcional(repo?['url']),
      branch: lerTextoOpcional(repo?['branch']),
      podePublicar: lerBool(github?['pode_publicar']) ?? false,
    );
  }
}

/// Bloco contínuo de linhas removidas/adicionadas (com um pouco de contexto).
class TrechoDiff {
  final int indice;
  final int linhaAntiga;
  final int linhaNova;
  final List<String> removidas;
  final List<String> adicionadas;
  final List<String> contextoAntes;
  final List<String> contextoDepois;

  const TrechoDiff({
    required this.indice,
    this.linhaAntiga = 1,
    this.linhaNova = 1,
    this.removidas = const [],
    this.adicionadas = const [],
    this.contextoAntes = const [],
    this.contextoDepois = const [],
  });

  static List<String> _linhas(dynamic valor) => [for (final l in lerLista(valor)) if (l is String) l];

  factory TrechoDiff.fromJson(Map<String, dynamic> json) => TrechoDiff(
        indice: lerInt(json['indice']) ?? 0,
        linhaAntiga: lerInt(json['linha_antiga']) ?? 1,
        linhaNova: lerInt(json['linha_nova']) ?? 1,
        removidas: _linhas(json['removidas']),
        adicionadas: _linhas(json['adicionadas']),
        contextoAntes: _linhas(json['contexto_antes']),
        contextoDepois: _linhas(json['contexto_depois']),
      );
}

/// Arquivo de uma proposta da IA.
class ArquivoProposta {
  final String caminho;

  /// 'alterar' | 'criar' | 'remover'.
  final String acao;
  final String? linguagem;
  final int adicionadas;
  final int removidas;

  /// Só em 'alterar'.
  final List<TrechoDiff> trechos;

  /// Só em 'criar'.
  final String? conteudoNovo;

  const ArquivoProposta({
    required this.caminho,
    required this.acao,
    this.linguagem,
    this.adicionadas = 0,
    this.removidas = 0,
    this.trechos = const [],
    this.conteudoNovo,
  });

  bool get alterar => acao == 'alterar';
  bool get criar => acao == 'criar';
  bool get remover => acao == 'remover';

  factory ArquivoProposta.fromJson(Map<String, dynamic> json) {
    final linhas = lerMapa(json['linhas']);
    return ArquivoProposta(
      caminho: lerTextoOpcional(json['caminho']) ?? '',
      acao: lerTextoOpcional(json['acao']) ?? 'alterar',
      linguagem: lerTextoOpcional(json['linguagem']),
      adicionadas: lerInt(linhas?['adicionadas']) ?? 0,
      removidas: lerInt(linhas?['removidas']) ?? 0,
      trechos: [
        for (final t in lerLista(json['trechos']))
          if (lerMapa(t) != null) TrechoDiff.fromJson(lerMapa(t)!),
      ],
      conteudoNovo: json['conteudo_novo'] is String ? json['conteudo_novo'] as String : null,
    );
  }
}

class PropostaRefatoracao {
  final String id;
  final String titulo;
  final String descricao;

  /// 'aberta' | 'aplicada' | 'recusada'.
  final String status;
  final List<String> avisos;
  final List<ArquivoProposta> arquivos;

  const PropostaRefatoracao({
    required this.id,
    required this.titulo,
    this.descricao = '',
    this.status = 'aberta',
    this.avisos = const [],
    this.arquivos = const [],
  });

  bool get aberta => status == 'aberta';

  factory PropostaRefatoracao.fromJson(Map<String, dynamic> json) => PropostaRefatoracao(
        id: lerTextoOpcional(json['id']) ?? '',
        titulo: lerTextoOpcional(json['titulo']) ?? 'Refatoração',
        descricao: lerTextoOpcional(json['descricao']) ?? '',
        status: lerTextoOpcional(json['status']) ?? 'aberta',
        avisos: lerListaTexto(json['avisos']),
        arquivos: [
          for (final a in lerLista(json['arquivos']))
            if (lerMapa(a) != null) ArquivoProposta.fromJson(lerMapa(a)!),
        ],
      );
}

/// Regra de negócio (requisito) que o pedido muda: alterar uma existente ou
/// criar uma nova.
class MudancaRegra {
  /// 'alterar' | 'novo'.
  final String tipo;
  final int? requisitoId;
  final String? codigo;
  final String? textoAtual;
  final String textoProposto;
  final String motivo;
  final String? tipoRequisito;

  const MudancaRegra({
    required this.tipo,
    required this.textoProposto,
    this.requisitoId,
    this.codigo,
    this.textoAtual,
    this.motivo = '',
    this.tipoRequisito,
  });

  bool get nova => tipo == 'novo';

  factory MudancaRegra.fromJson(Map<String, dynamic> json) => MudancaRegra(
        tipo: lerTextoOpcional(json['tipo']) ?? 'alterar',
        requisitoId: lerInt(json['requisito_id']),
        codigo: lerTextoOpcional(json['codigo']),
        textoAtual: lerTextoOpcional(json['texto_atual']),
        textoProposto: lerTextoOpcional(json['texto_proposto']) ?? '',
        motivo: lerTextoOpcional(json['motivo']) ?? '',
        tipoRequisito: lerTextoOpcional(json['tipo_requisito']),
      );
}

/// Regra que de fato mudou depois da confirmação.
class RegraAplicada {
  /// 'alterado' | 'separado' (o requisito era de outros projetos também) |
  /// 'criado'.
  final String tipo;
  final String? codigo;
  final String descricao;

  const RegraAplicada({required this.tipo, this.codigo, this.descricao = ''});

  factory RegraAplicada.fromJson(Map<String, dynamic> json) => RegraAplicada(
        tipo: lerTextoOpcional(json['tipo']) ?? 'alterado',
        codigo: lerTextoOpcional(json['codigo']),
        descricao: lerTextoOpcional(json['descricao']) ?? '',
      );
}

enum StatusPedido {
  analisando,
  conflito,
  aplicandoRegras,
  reescrevendo,
  pronto,
  semMudancas,
  recusado,
  erro,
  cancelado;

  static StatusPedido ler(String? valor) => switch (valor) {
        'conflito' => conflito,
        'aplicando_regras' => aplicandoRegras,
        'reescrevendo' => reescrevendo,
        'pronto' => pronto,
        'sem_mudancas' => semMudancas,
        'recusado' => recusado,
        'erro' => erro,
        'cancelado' => cancelado,
        _ => analisando,
      };

  /// A IA ainda está trabalhando (o app segue consultando).
  bool get emAndamento => this == analisando || this == aplicandoRegras || this == reescrevendo;
}

class PedidoRefatoracao {
  final String id;
  final String texto;
  final StatusPedido status;
  final String? entendimento;
  final List<MudancaRegra> regras;
  final List<RegraAplicada> regrasAplicadas;
  final PropostaRefatoracao? proposta;
  final List<String> avisos;
  final String? erro;

  const PedidoRefatoracao({
    required this.id,
    required this.texto,
    required this.status,
    this.entendimento,
    this.regras = const [],
    this.regrasAplicadas = const [],
    this.proposta,
    this.avisos = const [],
    this.erro,
  });

  factory PedidoRefatoracao.fromJson(Map<String, dynamic> json) {
    final proposta = lerMapa(json['proposta']);
    return PedidoRefatoracao(
      id: lerTextoOpcional(json['id']) ?? '',
      texto: lerTextoOpcional(json['texto']) ?? '',
      status: StatusPedido.ler(lerTextoOpcional(json['status'])),
      entendimento: lerTextoOpcional(json['entendimento']),
      regras: [
        for (final r in lerLista(json['regras']))
          if (lerMapa(r) != null) MudancaRegra.fromJson(lerMapa(r)!),
      ],
      regrasAplicadas: [
        for (final r in lerLista(json['regras_aplicadas']))
          if (lerMapa(r) != null) RegraAplicada.fromJson(lerMapa(r)!),
      ],
      proposta: proposta == null ? null : PropostaRefatoracao.fromJson(proposta),
      avisos: lerListaTexto(json['avisos']),
      erro: lerTextoOpcional(json['erro']),
    );
  }
}

/// Conteúdo atual de um arquivo da cópia de trabalho.
class ConteudoArquivoSessao {
  final String caminho;
  final String? linguagem;
  final String conteudo;

  const ConteudoArquivoSessao({required this.caminho, this.linguagem, this.conteudo = ''});

  factory ConteudoArquivoSessao.fromJson(Map<String, dynamic> json) => ConteudoArquivoSessao(
        caminho: lerTextoOpcional(json['caminho']) ?? '',
        linguagem: lerTextoOpcional(json['linguagem']),
        conteudo: json['conteudo'] is String ? json['conteudo'] as String : '',
      );
}

class CommitEnviado {
  final String versao;
  final String? sha;
  final String titulo;

  const CommitEnviado({required this.versao, this.sha, this.titulo = ''});

  factory CommitEnviado.fromJson(Map<String, dynamic> json) => CommitEnviado(
        versao: lerTextoOpcional(json['versao']) ?? '',
        sha: lerTextoOpcional(json['sha']),
        titulo: lerTextoOpcional(json['titulo']) ?? '',
      );
}

/// Resultado de concluir: a versão nova e o que aconteceu no GitHub.
class ResultadoRefatoracao {
  final int documentoId;
  final bool publicado;
  final List<CommitEnviado> commits;

  /// Falha no GitHub (a versão nova foi salva mesmo assim).
  final String? erroGithub;
  final String? repositorioUrl;
  final RepositorioGithub? repositorio;

  const ResultadoRefatoracao({
    required this.documentoId,
    this.publicado = false,
    this.commits = const [],
    this.erroGithub,
    this.repositorioUrl,
    this.repositorio,
  });

  factory ResultadoRefatoracao.fromJson(Map<String, dynamic> json) {
    final github = lerMapa(json['github']);
    final repo = lerMapa(github?['repositorio']);
    return ResultadoRefatoracao(
      documentoId: lerInt(lerMapa(json['documento'])?['id']) ?? 0,
      publicado: lerBool(github?['publicado']) ?? false,
      commits: [
        for (final c in lerLista(github?['commits']))
          if (lerMapa(c) != null) CommitEnviado.fromJson(lerMapa(c)!),
      ],
      erroGithub: lerTextoOpcional(github?['erro']),
      repositorioUrl: lerTextoOpcional(repo?['url']),
      repositorio: RepositorioGithub.tryParse(repo),
    );
  }
}
