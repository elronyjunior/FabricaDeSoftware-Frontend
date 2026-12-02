import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:fabrica_software_app/models/documento_conteudo.dart';
import 'package:fabrica_software_app/models/revisao_documento.dart';
import 'package:fabrica_software_app/services/documento_service.dart';
import 'package:fabrica_software_app/providers/secao_hover_provider.dart';
import 'package:fabrica_software_app/screens/Documento/components/texto_documento.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/Chat_IA_Panel.dart';

// Dono do estado do editor de documento: a árvore em si, modo de edição,
// seleção atual e todas as mutações. Criado localmente na tela do editor
// (não registrado globalmente em main.dart), como o padrão já usado para
// ModalCriacaoProjetoProvider.
class DocumentoEditorProvider extends ChangeNotifier {
  final int documentoId;
  final DocumentoService _service;
  final SecaoHoverProvider hoverProvider;

  DocumentoEditorProvider({
    required this.documentoId,
    required this.hoverProvider,
    DocumentoService? service,
  }) : _service = service ?? DocumentoService();

  DocumentoConteudo? documento;
  bool carregando = true;
  bool isSaving = false;
  bool isDirty = false;
  // Abre editando, como no Google Docs. "Visualizando" só lê, e
  // "Ver alterações" mostra o que mudou desde que o documento foi aberto.
  bool editMode = true;
  bool modoRevisao = false;
  String? erro;
  int? selectedSecaoId;

  /// Salvamento automático: pouco depois da última alteração.
  static const esperaSalvar = Duration(milliseconds: 1500);
  Timer? _timerSalvar;
  DateTime? salvoEm;
  String? erroSalvar;

  // Âncoras para rolar até um ponto da folha (estrutura e busca):
  // 'sec:{localId}', 'tab:{id}', 'doc-topo', 'doc-conclusao'.
  final Map<String, GlobalKey> _ancoras = {};
  GlobalKey ancora(String chave) =>
      _ancoras.putIfAbsent(chave, () => GlobalKey(debugLabel: chave));
  GlobalKey ancoraDe(int localId) => ancora('sec:$localId');

  /// Busca no documento (Ctrl+F).
  final busca = BuscaDocumento();

  /// Campo com o cursor (onde "Referenciar tabela" insere o texto).
  ControladorDoc? campoAtivo;

  // Desempenho: digitar NÃO chama notifyListeners (senão a tela inteira,
  // com todos os campos, era reconstruída a cada tecla). Só avisam:
  // - [status]: salvando/salvo/erro (cabeçalho e saída da tela);
  // - [titulos]: título de seção mudou (a "Estrutura" à esquerda);
  // - notifyListeners: mudança de estrutura, modo ou seleção.
  final status = ValueNotifier<int>(0);
  final titulos = ValueNotifier<int>(0);

  /// Sobe a cada mudança de estrutura (a folha usa para se redesenhar).
  int versao = 0;

  void _avisarStatus() => status.value++;

  @override
  void dispose() {
    _timerSalvar?.cancel();
    status.dispose();
    titulos.dispose();
    busca.dispose();
    super.dispose();
  }

  // Retrabalho de seções com IA: seleção múltipla (independente da seleção
  // de edição inline) + estado do job em andamento.
  final Set<int> secoesSelecionadasParaRetrabalho = {};
  bool retrabalhandoComIA = false;
  String? estagioRetrabalho;

  // Chat com memória pra editar o documento inteiro em linguagem natural -
  // complementa o retrabalho por seleção acima. Sessão própria (sessionId),
  // independente das sessões de chat dos passos do wizard.
  String? _chatSessionId;
  bool isConversando = false;
  final List<ChatMensagem> mensagensChat = [];

  // Snapshot do documento no momento em que foi carregado nesta sessão, só
  // para a visão "Ver Alterações". Vive na memória, nunca é enviado ao
  // backend e some quando a tela fecha (não é a rastreabilidade permanente,
  // que fica pra uma etapa futura, combinada à parte).
  SnapshotDocumento? _snapshot;

  List<NoRevisao> get arvoreRevisao {
    final doc = documento;
    final snapshot = _snapshot;
    if (doc == null || snapshot == null) return const [];
    return snapshot.construirArvore(doc);
  }

  /// Usa o conteúdo já baixado pela tela (sem pedir de novo ao servidor).
  void carregarDe(Map<String, dynamic>? json) {
    try {
      documento = json != null ? DocumentoConteudo.fromJson(json) : null;
      _sincronizarProfundidades();
      if (documento != null) {
        _snapshot = SnapshotDocumento.capturar(documento!);
      }
      erro = null;
    } catch (_) {
      erro = 'Não foi possível carregar o documento.';
    }
    carregando = false;
    notifyListeners();
  }

  Future<void> carregar() async {
    carregando = true;
    erro = null;
    notifyListeners();

    try {
      final json = await _service.getConteudoDocumento(documentoId);
      documento = json != null ? DocumentoConteudo.fromJson(json) : null;
      _sincronizarProfundidades();
      if (documento != null) {
        _snapshot = SnapshotDocumento.capturar(documento!);
      }
    } catch (e) {
      erro = 'Não foi possível carregar o documento.';
    } finally {
      carregando = false;
      notifyListeners();
    }
  }

  Future<bool> salvar() async {
    _timerSalvar?.cancel();
    final doc = documento;
    if (doc == null) return false;
    if (isSaving) {
      // Já salvando: tenta de novo logo depois (o que mudou no meio também vai).
      _agendarSalvamento();
      return false;
    }

    isSaving = true;
    // Mudanças feitas durante o envio voltam a marcar isDirty.
    isDirty = false;
    _avisarStatus();

    try {
      await _service.salvarConteudoDocumento(documentoId, doc.toJson());
      erroSalvar = null;
      salvoEm = DateTime.now();
      return true;
    } catch (e) {
      isDirty = true;
      erroSalvar = 'Não foi possível salvar as alterações.';
      return false;
    } finally {
      isSaving = false;
      _avisarStatus();
    }
  }

  void _agendarSalvamento() {
    _timerSalvar?.cancel();
    _timerSalvar = Timer(esperaSalvar, () {
      if (isDirty) salvar();
    });
  }

  /// Troca o modo: 'editando', 'visualizando' ou 'alteracoes'.
  void definirModo(String modo) {
    modoRevisao = modo == 'alteracoes';
    editMode = modo == 'editando';
    if (!editMode) {
      selectedSecaoId = null;
      hoverProvider.limpar();
    }
    notifyListeners();
  }

  String get modo => modoRevisao
      ? 'alteracoes'
      : editMode
          ? 'editando'
          : 'visualizando';

  void alternarEdicao() {
    if (modoRevisao)
      return; // edição fica desabilitada enquanto "Ver Alterações" está ativo
    editMode = !editMode;
    if (!editMode) {
      selectedSecaoId = null;
      hoverProvider.limpar();
    }
    notifyListeners();
  }

  void alternarModoRevisao() {
    modoRevisao = !modoRevisao;
    if (modoRevisao) {
      editMode = false;
      selectedSecaoId = null;
      hoverProvider.limpar();
    }
    notifyListeners();
  }

  void selecionar(int? localId) {
    if (selectedSecaoId == localId) return;
    selectedSecaoId = localId;
    notifyListeners();
  }

  /// [estrutura]: falso para texto digitado (não redesenha nada além do
  /// próprio campo e do status).
  void _marcarAlterado({bool estrutura = true}) {
    isDirty = true;
    erroSalvar = null;
    _agendarSalvamento();
    _avisarStatus();
    if (busca.ativa) busca.recalcular(documento);
    if (estrutura) {
      versao++;
      notifyListeners();
    }
  }

  void atualizarTituloDocumento(String texto) {
    final doc = documento;
    if (doc == null) return;
    doc.titulo = texto;
    _marcarAlterado(estrutura: false);
  }

  void atualizarSumario(String texto) {
    final doc = documento;
    if (doc == null) return;
    doc.sumarioExecutivo = texto;
    _marcarAlterado(estrutura: false);
  }

  void atualizarConclusao(String texto) {
    final doc = documento;
    if (doc == null) return;
    doc.conclusao = texto;
    _marcarAlterado(estrutura: false);
  }

  /// Insere um item vazio na posição [indice] (Enter numa lista).
  void inserirItem(int localId, int indice) {
    final secao = documento?.buscarPorLocalId(localId);
    if (secao == null) return;
    secao.itens.insert(indice.clamp(0, secao.itens.length).toInt(), '');
    _marcarAlterado(estrutura: false);
  }

  // ------------------------------------------------------------- Tabelas

  void adicionarTabela() {
    final doc = documento;
    if (doc == null) return;
    doc.tabelas.add(TabelaDocumento(
      titulo: 'Nova tabela',
      cabecalhos: ['Coluna 1', 'Coluna 2'],
      linhas: [
        ['', ''],
        ['', ''],
      ],
    ));
    _marcarAlterado();
  }

  void removerTabela(int t) {
    final doc = documento;
    if (doc == null || t < 0 || t >= doc.tabelas.length) return;
    doc.tabelas.removeAt(t);
    _marcarAlterado();
  }

  TabelaDocumento? _tabela(int t) {
    final doc = documento;
    if (doc == null || t < 0 || t >= doc.tabelas.length) return null;
    return doc.tabelas[t];
  }

  void atualizarTituloTabela(int t, String texto) {
    final tabela = _tabela(t);
    if (tabela == null) return;
    tabela.titulo = texto;
    _marcarAlterado(estrutura: false);
  }

  /// [linha] -1 = cabeçalho.
  void atualizarCelula(int t, int linha, int coluna, String texto) {
    final tabela = _tabela(t);
    if (tabela == null) return;
    if (linha < 0) {
      if (coluna < tabela.cabecalhos.length) tabela.cabecalhos[coluna] = texto;
    } else if (linha < tabela.linhas.length) {
      final l = tabela.linhas[linha];
      while (l.length <= coluna) {
        l.add('');
      }
      l[coluna] = texto;
    }
    _marcarAlterado(estrutura: false);
  }

  void adicionarLinha(int t) {
    final tabela = _tabela(t);
    if (tabela == null) return;
    tabela.linhas
        .add(List.filled(tabela.cabecalhos.length, '', growable: true));
    _marcarAlterado();
  }

  void removerLinha(int t, int linha) {
    final tabela = _tabela(t);
    if (tabela == null || linha < 0 || linha >= tabela.linhas.length) return;
    tabela.linhas.removeAt(linha);
    _marcarAlterado();
  }

  void adicionarColuna(int t) {
    final tabela = _tabela(t);
    if (tabela == null) return;
    tabela.cabecalhos.add('Coluna ${tabela.cabecalhos.length + 1}');
    for (final l in tabela.linhas) {
      while (l.length < tabela.cabecalhos.length) {
        l.add('');
      }
    }
    _marcarAlterado();
  }

  void removerColuna(int t, int coluna) {
    final tabela = _tabela(t);
    if (tabela == null ||
        tabela.cabecalhos.length <= 1 ||
        coluna < 0 ||
        coluna >= tabela.cabecalhos.length) {
      return;
    }
    tabela.cabecalhos.removeAt(coluna);
    for (final l in tabela.linhas) {
      if (coluna < l.length) l.removeAt(coluna);
    }
    _marcarAlterado();
  }

  void _sincronizarProfundidades() {
    final doc = documento;
    if (doc != null) {
      hoverProvider.atualizarProfundidades(doc.profundidadePorId);
    }
  }

  void atualizarTitulo(int localId, String texto) {
    final secao = documento?.buscarPorLocalId(localId);
    if (secao == null) return;
    secao.titulo = texto;
    _marcarAlterado(estrutura: false);
    titulos.value++;
  }

  void atualizarConteudo(int localId, String texto) {
    final secao = documento?.buscarPorLocalId(localId);
    if (secao == null) return;
    secao.conteudo = texto;
    _marcarAlterado(estrutura: false);
  }

  void atualizarNivel(int localId, int nivel) {
    final secao = documento?.buscarPorLocalId(localId);
    if (secao == null) return;
    secao.nivel = nivel.clamp(1, 3).toInt();
    _marcarAlterado();
  }

  void atualizarItem(int localId, int indice, String texto) {
    final secao = documento?.buscarPorLocalId(localId);
    if (secao == null || indice < 0 || indice >= secao.itens.length) return;
    secao.itens[indice] = texto;
    _marcarAlterado(estrutura: false);
  }

  void adicionarItem(int localId) {
    final secao = documento?.buscarPorLocalId(localId);
    if (secao == null) return;
    secao.itens.add('');
    _marcarAlterado();
  }

  void removerItem(int localId, int indice) {
    final secao = documento?.buscarPorLocalId(localId);
    if (secao == null || indice < 0 || indice >= secao.itens.length) return;
    secao.itens.removeAt(indice);
    _marcarAlterado(estrutura: false);
  }

  void adicionarSecaoIrma(int localId) {
    documento?.adicionarSecaoIrma(localId);
    _sincronizarProfundidades();
    _marcarAlterado();
  }

  void adicionarSubsecao(int localId) {
    documento?.adicionarSubsecao(localId);
    _sincronizarProfundidades();
    _marcarAlterado();
  }

  void removerSecao(int localId) {
    documento?.removerSecao(localId);
    if (selectedSecaoId == localId) selectedSecaoId = null;
    secoesSelecionadasParaRetrabalho.remove(localId);
    _sincronizarProfundidades();
    _marcarAlterado();
  }

  // Retorna false quando a seleção foi recusada (seção pai/filha de alguma
  // já selecionada — ver o comentário em DocumentoConteudo.relacionadas) pra
  // a UI poder avisar o usuário.
  bool alternarSelecaoParaRetrabalho(int localId) {
    if (retrabalhandoComIA) return false;

    if (secoesSelecionadasParaRetrabalho.remove(localId)) {
      notifyListeners();
      return true;
    }

    final doc = documento;
    if (doc != null &&
        secoesSelecionadasParaRetrabalho
            .any((id) => doc.relacionadas(id, localId))) {
      return false;
    }

    secoesSelecionadasParaRetrabalho.add(localId);
    notifyListeners();
    return true;
  }

  void limparSelecaoParaRetrabalho() {
    secoesSelecionadasParaRetrabalho.clear();
    notifyListeners();
  }

  // Pede pra IA reescrever as seções selecionadas. O documento inteiro
  // (inclusive edições ainda não salvas) vai como contexto, mas a IA
  // devolve só as seções selecionadas — o custo/tempo escala com o que foi
  // selecionado, não com o tamanho do documento todo. O resultado é
  // aplicado na árvore em memória, preservando o localId de cada seção
  // alvo; salvar continua sendo uma ação explícita separada.
  Future<bool> retrabalharSelecionadasComIA(String instrucao) async {
    final doc = documento;
    if (doc == null || secoesSelecionadasParaRetrabalho.isEmpty) return false;

    final caminhos = secoesSelecionadasParaRetrabalho
        .map((id) => doc.caminhoDoId(id))
        .whereType<List<int>>()
        .toList();

    if (caminhos.isEmpty) return false;

    retrabalhandoComIA = true;
    estagioRetrabalho = null;
    notifyListeners();

    try {
      final resultado = await _service.retrabalharSecoesComIA(
        documento: doc.toJson(),
        caminhos: caminhos,
        instrucao: instrucao,
        onStatusUpdate: (estagio) {
          estagioRetrabalho = estagio;
          notifyListeners();
        },
      );

      final secoesRetornadas = resultado['secoes'] as List<dynamic>? ?? [];
      for (final item in secoesRetornadas) {
        final caminho = (item['caminho'] as List<dynamic>)
            .map((e) => (e as num).toInt())
            .toList();
        final novaSecaoJson = item['secao'] as Map<String, dynamic>;
        _aplicarRetrabalho(caminho, novaSecaoJson);
      }

      secoesSelecionadasParaRetrabalho.clear();
      return true;
    } catch (e) {
      erro = 'Não foi possível retrabalhar as seções com a IA.';
      return false;
    } finally {
      retrabalhandoComIA = false;
      notifyListeners();
    }
  }

  void _aplicarRetrabalho(
      List<int> caminho, Map<String, dynamic> novaSecaoJson) {
    final doc = documento;
    if (doc == null) return;

    final existente = doc.buscarPorCaminho(caminho);
    if (existente == null) return;

    final nova = SecaoDocumento.fromJson(novaSecaoJson);
    existente.titulo = nova.titulo;
    existente.nivel = nova.nivel;
    existente.conteudo = nova.conteudo;
    existente.itens = nova.itens;
    existente.subsecoes = nova.subsecoes;

    doc.reanotar();
    _sincronizarProfundidades();
    _marcarAlterado();
  }

  // Chat com memória: a pessoa descreve em linguagem natural qualquer
  // mudança no documento (não precisa selecionar seções antes, ao contrário
  // de retrabalharSelecionadasComIA). Cada turno reenvia o documento ATUAL
  // inteiro (a pessoa pode ter editado manualmente entre uma mensagem e
  // outra) e recebe de volta o documento COMPLETO já atualizado - por isso a
  // árvore inteira é substituída (localIds novos), não mesclada seção por
  // seção. Isso também zera o snapshot da "Ver Alterações": cada turno de
  // chat vira o novo "antes" do diff, e a seleção de retrabalho é limpa (os
  // localIds antigos não existem mais).
  Future<void> enviarMensagemChat(String mensagem) async {
    final doc = documento;
    if (doc == null || isConversando) return;

    mensagensChat.add(ChatMensagem(texto: mensagem, deUsuario: true));
    isConversando = true;
    notifyListeners();

    try {
      final resultado = await _service.chatDocumento(
        sessionId: _chatSessionId,
        mensagem: mensagem,
        documento: doc.toJson(),
      );

      _chatSessionId = resultado['sessionId'] as String? ?? _chatSessionId;

      final novoDocumentoJson = resultado['documento'] as Map<String, dynamic>?;
      if (novoDocumentoJson != null) {
        documento = DocumentoConteudo.fromJson(novoDocumentoJson);
        _snapshot = SnapshotDocumento.capturar(documento!);
        selectedSecaoId = null;
        secoesSelecionadasParaRetrabalho.clear();
        _sincronizarProfundidades();
        isDirty = true;
        if (!editMode) editMode = true; // pra "Salvar" ficar visível imediatamente
      }

      final respostaChat = resultado['resposta_chat'] as String?;
      if (respostaChat != null && respostaChat.trim().isNotEmpty) {
        mensagensChat.add(ChatMensagem(texto: respostaChat, deUsuario: false));
      }
    } catch (e) {
      mensagensChat.add(ChatMensagem(texto: 'Erro ao processar sua mensagem: $e', deUsuario: false));
    } finally {
      isConversando = false;
      notifyListeners();
    }
  }

  // Adiciona uma nova seção de nível 1 direto na raiz do documento — usada
  // pelo botão "+ Seção" da toolbar (não depende de haver uma seção
  // selecionada, cobre o caso de um documento ainda vazio).
  void adicionarSecaoRaiz() {
    final doc = documento;
    if (doc == null) return;
    doc.secoes.add(SecaoDocumento(nivel: 1));
    doc.reanotar();
    _sincronizarProfundidades();
    _marcarAlterado();
  }
}
