// Refatoração com IA dentro do estúdio de código (o "Assistente IA").
//
//  * A conversa fica no painel do assistente ([ChatIAPanel]). Cada pedido é
//    independente: a IA vê o código já com o que foi aceito, mas não lembra
//    dos pedidos anteriores, e nada da conversa é salvo.
//  * A revisão fica no lugar do código ([PainelRevisaoRefatoracao]): o aviso
//    de regra de negócio ("Alterar regra e continuar" / "Cancelar") ou a
//    proposta em diff, com caixas por arquivo e por trecho, e "Aceitar tudo",
//    "Aceitar selecionados" ou "Recusar".
//  * O que foi aceito entra na cópia de trabalho: o estúdio mostra o código (e
//    a prévia) já com as mudanças. "Salvar versão" cria uma versão nova do
//    código e, se a base está no GitHub, envia um commit vX.Y.Z por mudança.
//
// A sessão no servidor só é aberta no primeiro pedido e é descartada ao sair
// do estúdio ou trocar de versão sem salvar.

import 'dart:async';

import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/Chat_IA_Panel.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/refatoracao.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/services/refatoracao_service.dart';
import 'package:fabrica_software_app/utils/cancelamento_polling.dart';
import 'package:fabrica_software_app/utils/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tamanho máximo do pedido (o backend recusa acima disso).
const maxCaracteresPedidoRefatoracao = 4000;

/// Linhas de um arquivo novo mostradas na proposta (o resto é resumido).
const _maxLinhasArquivoNovo = 400;

const _verdeDiff = Color(0xFF1F9D55);

/// Estado da refatoração de UMA versão do código no estúdio.
class ControleRefatoracao extends ChangeNotifier {
  ControleRefatoracao({required this.documentoId, RefatoracaoApi? api}) : _api = api ?? RefatoracaoService();

  final int documentoId;
  final RefatoracaoApi _api;
  final _cancelamento = CancelamentoPolling();

  SessaoRefatoracao? _sessao;
  EstadoRefatoracao? _estado;
  bool _encerrada = false;

  /// Conversa desta sessão (só na tela).
  final List<ChatMensagem> mensagens = [];

  /// A IA está trabalhando num pedido.
  bool pensando = false;

  /// Aceitando, recusando, confirmando regras ou salvando.
  bool ocupado = false;

  /// Pedido parado no aviso de regra de negócio.
  PedidoRefatoracao? conflito;

  /// Proposta aberta e o que está marcado nela: caminho -> trechos marcados
  /// (arquivos criados/removidos usam o índice 0 como "o arquivo todo").
  PropostaRefatoracao? proposta;
  final Map<String, Set<int>> marcados = {};
  int? _mensagemDaProposta;

  /// Cópia de trabalho: conteúdo atual dos arquivos que mudaram e os
  /// removidos. [versaoCopia] sobe a cada mudança aceita.
  final Map<String, String> conteudos = {};
  final Set<String> removidos = {};
  int versaoCopia = 0;

  /// A sessão expira no servidor após 2 h sem uso. Pouco antes disso, com
  /// mudança aceita e não enviada, isto é chamado (quem usa publica ou salva
  /// sozinho, para não perder nada).
  VoidCallback? aoPrazoAcabando;
  static const prazoSemUso = Duration(minutes: 110);
  Timer? _prazo;

  void _renovarPrazo() {
    _prazo?.cancel();
    if (mudancas.isEmpty || _encerrada) return;
    _prazo = Timer(prazoSemUso, () {
      if (!_encerrada && mudancas.isNotEmpty) aoPrazoAcabando?.call();
    });
  }

  SessaoRefatoracao? get sessao => _sessao;
  List<MudancaAceita> get mudancas => _estado?.mudancas ?? const [];

  /// Há aviso de regra ou proposta esperando resposta (a revisão aparece no
  /// lugar do código).
  bool get emRevisao => proposta != null || conflito != null;

  /// Sair agora perderia algo (mudança aceita não salva ou a IA trabalhando).
  bool get temPendencias => mudancas.isNotEmpty || pensando;

  void _avisarMudou() {
    if (!_encerrada) notifyListeners();
  }

  void _responder(String texto, {List<String> arquivos = const []}) {
    mensagens.add(ChatMensagem(texto: texto, deUsuario: false, arquivosAlterados: arquivos));
  }

  Future<SessaoRefatoracao> _abrirSessao() async {
    final sessao = _sessao ??= await _api.abrir(documentoId);
    _estado ??= sessao.estado;
    return sessao;
  }

  /// Pedido escrito no assistente.
  Future<void> enviar(String texto) async {
    final pedidoTexto = texto.trim();
    if (pedidoTexto.isEmpty || pensando || ocupado || _encerrada) return;
    mensagens.add(ChatMensagem(texto: pedidoTexto, deUsuario: true));
    if (emRevisao) {
      _responder(proposta != null
          ? 'Antes de pedir outra mudança, aceite ou recuse a proposta acima.'
          : 'Antes de pedir outra mudança, responda ao aviso de regra de negócio acima.');
      _avisarMudou();
      return;
    }
    if (pedidoTexto.length > maxCaracteresPedidoRefatoracao) {
      _responder('O pedido passou de $maxCaracteresPedidoRefatoracao caracteres. Resuma e envie de novo.');
      _avisarMudou();
      return;
    }
    pensando = true;
    _avisarMudou();
    try {
      final sessao = await _abrirSessao();
      final pedido = await _api.pedir(sessao.id, pedidoTexto);
      await _acompanhar(sessao, pedido);
    } catch (erro) {
      if (_encerrada) return;
      pensando = false;
      _responder(mensagemDeErro(erro));
      _avisarMudou();
    }
  }

  Future<void> _acompanhar(SessaoRefatoracao sessao, PedidoRefatoracao pedido) async {
    pensando = true;
    _avisarMudou();
    final fim = pedido.status.emAndamento
        ? await _api.acompanharPedido(sessao.id, pedido, cancelamento: _cancelamento)
        : pedido;
    if (_encerrada || _cancelamento.cancelado) return;
    pensando = false;
    _tratar(fim);
    _avisarMudou();
  }

  /// Resposta da IA na conversa conforme o pedido terminou.
  void _tratar(PedidoRefatoracao pedido) {
    final entendimento = pedido.entendimento?.trim();
    final extras = [
      if (pedido.regrasAplicadas.isNotEmpty)
        'Regras de negócio alteradas: ${pedido.regrasAplicadas.map((r) => r.codigo ?? 'requisito').join(', ')}.',
      ...pedido.avisos,
    ];
    String comExtras(String texto) => [texto, ...extras].join('\n\n');

    switch (pedido.status) {
      case StatusPedido.pronto:
        final nova = pedido.proposta;
        if (nova == null || !nova.aberta) {
          _responder(comExtras(entendimento ?? 'Pronto.'));
          return;
        }
        proposta = nova;
        marcados
          ..clear()
          ..addAll({
            for (final a in nova.arquivos) a.caminho: a.alterar ? {for (final t in a.trechos) t.indice} : {0},
          });
        _responder(
          comExtras('${entendimento ?? nova.titulo}\n\nVeja o código ao lado (ou a prévia web) e aceite ou recuse aqui.'),
          arquivos: [for (final a in nova.arquivos) a.caminho],
        );
        _mensagemDaProposta = mensagens.length - 1;
      case StatusPedido.semMudancas:
        _responder(comExtras(entendimento ?? 'Nada a mudar no código para este pedido.'));
      case StatusPedido.conflito:
        conflito = pedido;
        final n = pedido.regras.length;
        _responder([
          if (entendimento != null) entendimento,
          n == 1
              ? 'Este pedido muda uma regra de negócio do projeto. Veja ao lado e confirme aqui antes de eu mexer no código.'
              : 'Este pedido muda $n regras de negócio do projeto. Veja ao lado e confirme aqui antes de eu mexer no código.',
        ].join('\n\n'));
      case StatusPedido.recusado:
        _responder(pedido.erro ?? 'Não consegui atender a este pedido.');
      case StatusPedido.erro:
        _responder(pedido.erro ?? 'Falha ao processar o pedido.');
      case StatusPedido.cancelado:
        _responder('Pedido cancelado. Nenhuma regra nem arquivo mudou.');
      case StatusPedido.analisando:
      case StatusPedido.aplicandoRegras:
      case StatusPedido.reescrevendo:
        break;
    }
  }

  // ------------------------------------------------------------ Regras

  /// "Alterar regra e continuar": o backend altera os requisitos e a IA
  /// segue para o código.
  Future<void> confirmarRegras() async {
    final sessao = _sessao;
    final pedido = conflito;
    if (sessao == null || pedido == null || ocupado) return;
    ocupado = true;
    _avisarMudou();
    try {
      final atualizado = await _api.confirmarRegras(sessao.id, pedido.id);
      conflito = null;
      ocupado = false;
      await _acompanhar(sessao, atualizado);
    } catch (erro) {
      if (_encerrada) return;
      ocupado = false;
      pensando = false;
      _responder(mensagemDeErro(erro));
      _avisarMudou();
    }
  }

  Future<void> cancelarConflito() async {
    final sessao = _sessao;
    final pedido = conflito;
    if (sessao == null || pedido == null || ocupado) return;
    ocupado = true;
    _avisarMudou();
    try {
      final atualizado = await _api.cancelarPedido(sessao.id, pedido.id);
      conflito = null;
      _tratar(atualizado);
    } catch (erro) {
      _responder(mensagemDeErro(erro));
    }
    ocupado = false;
    _avisarMudou();
  }

  // ------------------------------------------------------------ Proposta

  bool arquivoMarcado(ArquivoProposta a) => (marcados[a.caminho] ?? const {}).isNotEmpty;

  /// Arquivo com só parte dos trechos marcada (caixa em "-").
  bool? estadoCaixaArquivo(ArquivoProposta a) {
    final marcadosArquivo = marcados[a.caminho] ?? const <int>{};
    if (marcadosArquivo.isEmpty) return false;
    if (!a.alterar || marcadosArquivo.length == a.trechos.length) return true;
    return null;
  }

  void alternarArquivo(ArquivoProposta a) {
    marcados[a.caminho] = arquivoMarcado(a) ? <int>{} : (a.alterar ? {for (final t in a.trechos) t.indice} : {0});
    _avisarMudou();
  }

  void alternarTrecho(ArquivoProposta a, int indice) {
    final marcadosArquivo = marcados.putIfAbsent(a.caminho, () => <int>{});
    if (!marcadosArquivo.remove(indice)) marcadosArquivo.add(indice);
    _avisarMudou();
  }

  int get totalMarcados => proposta?.arquivos.where(arquivoMarcado).length ?? 0;

  /// Aceita a proposta (tudo ou o que está marcado). Devolve a mensagem de
  /// erro, se houver.
  Future<String?> aplicar({required bool tudo}) async {
    final sessao = _sessao;
    final aberta = proposta;
    if (sessao == null || aberta == null || ocupado) return null;

    final SelecaoProposta selecao;
    final aceitos = <ArquivoProposta>[];
    if (tudo) {
      selecao = const SelecaoProposta.tudo();
      aceitos.addAll(aberta.arquivos);
    } else {
      final porArquivo = <String, List<int>?>{};
      for (final a in aberta.arquivos) {
        final marcadosArquivo = marcados[a.caminho] ?? const <int>{};
        if (marcadosArquivo.isEmpty) continue;
        aceitos.add(a);
        porArquivo[a.caminho] =
            !a.alterar || marcadosArquivo.length == a.trechos.length ? null : (marcadosArquivo.toList()..sort());
      }
      if (porArquivo.isEmpty) return 'Marque ao menos um arquivo ou trecho (ou recuse).';
      selecao = SelecaoProposta.arquivos(porArquivo);
    }

    ocupado = true;
    _avisarMudou();
    try {
      _estado = await _api.aplicarProposta(sessao.id, aberta.id, selecao);
      await _atualizarCopia(sessao, aceitos);
      _fecharProposta(arquivosAceitos: [for (final a in aceitos) a.caminho]);
      _responder('Pronto, apliquei. ' 'Toque em "Publicar novamente" para enviar ao GitHub (um commit por mudança) '
          'ou em "Salvar versão" para salvar sem enviar.');
      _renovarPrazo();
      return null;
    } catch (erro) {
      // Desatualizada: o arquivo mudou depois da proposta; não dá mais.
      if (erro is RefatoracaoException && erro.codigo == 'proposta_desatualizada') {
        _fecharProposta(recusada: true);
      }
      return mensagemDeErro(erro);
    } finally {
      ocupado = false;
      _avisarMudou();
    }
  }

  /// Lê da sessão o conteúdo novo dos arquivos aceitos (aceite parcial muda
  /// só parte do arquivo, então o servidor é quem sabe o resultado).
  Future<void> _atualizarCopia(SessaoRefatoracao sessao, List<ArquivoProposta> aceitos) async {
    for (final a in aceitos) {
      if (a.remover) {
        conteudos.remove(a.caminho);
        removidos.add(a.caminho);
        continue;
      }
      try {
        final arquivo = await _api.lerArquivo(sessao.id, a.caminho);
        conteudos[a.caminho] = arquivo.conteudo;
        removidos.remove(a.caminho);
      } catch (_) {
        // Sem a leitura, o arquivo novo vem inteiro da proposta; o alterado
        // aparece como estava (o salvar usa o que está no servidor).
        if (a.criar && a.conteudoNovo != null) conteudos[a.caminho] = a.conteudoNovo!;
      }
    }
    versaoCopia++;
  }

  Future<void> recusar() async {
    final sessao = _sessao;
    final aberta = proposta;
    if (sessao == null || aberta == null || ocupado) return;
    ocupado = true;
    _avisarMudou();
    try {
      await _api.recusarProposta(sessao.id, aberta.id);
    } catch (_) {
      // Recusar só descarta a proposta: mesmo sem resposta, ela sai da tela.
    }
    _fecharProposta(recusada: true);
    ocupado = false;
    _avisarMudou();
  }

  /// Tira a proposta da tela e atualiza o registro "Editou ..." da resposta
  /// (só os aceitos ficam; recusada, o registro fica riscado).
  void _fecharProposta({List<String>? arquivosAceitos, bool recusada = false}) {
    final i = _mensagemDaProposta;
    if (i != null && i < mensagens.length) {
      final msg = mensagens[i];
      mensagens[i] = ChatMensagem(
        texto: msg.texto,
        deUsuario: false,
        arquivosAlterados: arquivosAceitos ?? msg.arquivosAlterados,
        desfeita: recusada,
      );
    }
    proposta = null;
    marcados.clear();
    _mensagemDaProposta = null;
  }

  // ------------------------------------------------------------ Edição manual

  /// Edição feita à mão na aba Código: vira uma mudança aceita da sessão
  /// (abre a sessão se for a primeira coisa feita). Devolve o erro, se houver.
  Future<String?> editarArquivo(String caminho, String conteudo) async {
    if (pensando || ocupado || emRevisao || _encerrada) {
      return 'Espere a IA terminar (ou responda à proposta) antes de editar.';
    }
    ocupado = true;
    _avisarMudou();
    try {
      final sessao = await _abrirSessao();
      _estado = await _api.edicaoManual(sessao.id, caminho: caminho, conteudo: conteudo);
      conteudos[caminho] = conteudo;
      removidos.remove(caminho);
      versaoCopia++;
      _responder('Edição manual registrada. ' 'Toque em "Publicar novamente" para enviar ao GitHub (um commit por mudança) '
          'ou em "Salvar versão" para salvar sem enviar.', arquivos: [caminho]);
      _renovarPrazo();
      return null;
    } catch (erro) {
      return mensagemDeErro(erro);
    } finally {
      ocupado = false;
      _avisarMudou();
    }
  }

  // ------------------------------------------------------------ Salvar / sair

  Future<ResultadoRefatoracao> concluir({required bool publicar}) async {
    final sessao = _sessao;
    if (sessao == null) throw StateError('Nenhuma refatoração aberta.');
    ocupado = true;
    _avisarMudou();
    try {
      final resultado = await _api.concluir(sessao.id, publicar: publicar);
      _encerrada = true;
      _prazo?.cancel();
      return resultado;
    } finally {
      ocupado = false;
      if (!_encerrada) notifyListeners();
    }
  }

  /// Sai sem salvar: para o acompanhamento e libera a sessão no servidor
  /// (se falhar, ela expira sozinha).
  void descartar() {
    if (_encerrada) return;
    _encerrada = true;
    _prazo?.cancel();
    _cancelamento.cancelar();
    final sessao = _sessao;
    if (sessao != null) _api.descartar(sessao.id).catchError((_) {});
  }

  @override
  void dispose() {
    descartar();
    super.dispose();
  }
}

/// O código com a cópia de trabalho da refatoração por cima (arquivos
/// alterados, criados e removidos).
CodigoFonte codigoComCopiaDeTrabalho(CodigoFonte base, ControleRefatoracao? controle) {
  if (controle == null || controle.versaoCopia == 0) return base;
  final conteudos = controle.conteudos;
  final removidos = controle.removidos;
  final arquivos = <ArquivoCodigo>[];
  final vistos = <String>{};
  for (final a in base.arquivos) {
    vistos.add(a.caminho);
    if (removidos.contains(a.caminho)) continue;
    final novo = conteudos[a.caminho];
    arquivos.add(novo == null
        ? a
        : ArquivoCodigo(caminho: a.caminho, linguagem: a.linguagem, descricao: a.descricao, conteudo: novo));
  }
  for (final entrada in conteudos.entries) {
    if (vistos.contains(entrada.key) || removidos.contains(entrada.key)) continue;
    arquivos.add(ArquivoCodigo(caminho: entrada.key, conteudo: entrada.value));
  }
  return CodigoFonte(
    titulo: base.titulo,
    stack: base.stack,
    resumoArquitetura: base.resumoArquitetura,
    convencoes: base.convencoes,
    camadas: base.camadas,
    arquivos: arquivos,
    repositorio: base.repositorio,
    geradoEm: base.geradoEm,
  );
}

/// O código como ficaria aceitando o que está marcado na proposta aberta
/// (para a prévia web antes de aceitar). Sem proposta, é o [base].
CodigoFonte codigoComProposta(CodigoFonte base, ControleRefatoracao? controle) {
  final proposta = controle?.proposta;
  if (controle == null || proposta == null) return base;
  final porCaminho = {for (final a in base.arquivos) a.caminho: a};
  final arquivos = [...base.arquivos];
  for (final a in proposta.arquivos) {
    final marcadosArquivo = controle.marcados[a.caminho] ?? const <int>{};
    if (marcadosArquivo.isEmpty) continue;
    final atual = porCaminho[a.caminho];
    if (a.remover) {
      arquivos.removeWhere((x) => x.caminho == a.caminho);
    } else if (a.criar) {
      arquivos.removeWhere((x) => x.caminho == a.caminho);
      arquivos.add(ArquivoCodigo(caminho: a.caminho, linguagem: a.linguagem, conteudo: a.conteudoNovo ?? ''));
    } else if (atual != null) {
      final novo = aplicarTrechos(atual.conteudo, [
        for (final t in a.trechos)
          if (marcadosArquivo.contains(t.indice)) t,
      ]);
      final i = arquivos.indexWhere((x) => x.caminho == a.caminho);
      arquivos[i] = ArquivoCodigo(
        caminho: atual.caminho,
        linguagem: atual.linguagem,
        descricao: atual.descricao,
        conteudo: novo,
      );
    }
  }
  return CodigoFonte(
    titulo: base.titulo,
    stack: base.stack,
    resumoArquitetura: base.resumoArquitetura,
    convencoes: base.convencoes,
    camadas: base.camadas,
    arquivos: arquivos,
    repositorio: base.repositorio,
    geradoEm: base.geradoEm,
  );
}

/// Aplica os trechos do diff no texto: procura o bloco antigo (contexto +
/// linhas removidas) perto da linha indicada e troca pelo novo. Trecho que
/// não casa fica de fora (a prévia é só uma aproximação até aceitar).
String aplicarTrechos(String conteudo, List<TrechoDiff> trechos) {
  final linhas = conteudo.split('\n');
  final ordenados = [...trechos]..sort((a, b) => b.linhaAntiga.compareTo(a.linhaAntiga));
  for (final t in ordenados) {
    final antigo = [...t.contextoAntes, ...t.removidas, ...t.contextoDepois];
    final novo = [...t.contextoAntes, ...t.adicionadas, ...t.contextoDepois];
    final inicio = _acharBloco(linhas, antigo, t.linhaAntiga - 1 - t.contextoAntes.length);
    if (inicio < 0) continue;
    linhas.replaceRange(inicio, inicio + antigo.length, novo);
  }
  return linhas.join('\n');
}

int _acharBloco(List<String> linhas, List<String> bloco, int perto) {
  if (bloco.isEmpty) return perto.clamp(0, linhas.length);
  bool casa(int i) {
    if (i < 0 || i + bloco.length > linhas.length) return false;
    for (var j = 0; j < bloco.length; j++) {
      if (linhas[i + j] != bloco[j]) return false;
    }
    return true;
  }

  for (var d = 0; d <= linhas.length; d++) {
    if (casa(perto - d)) return perto - d;
    if (casa(perto + d)) return perto + d;
  }
  return -1;
}

/// Botões da proposta ou do aviso de regra, no fim da conversa do assistente.
/// Null quando não há nada esperando resposta.
Widget? acoesRefatoracaoNoChat(
  ControleRefatoracao? controle, {
  required Future<void> Function({required bool tudo}) aoAplicar,
}) {
  if (controle == null) return null;
  if (controle.conflito != null) {
    return Wrap(
      key: const Key('chat-acoes-regra'),
      spacing: 8,
      runSpacing: 8,
      children: [
        BotaoSecundarioIdv(
          key: const Key('chat-cancelar-regra'),
          rotulo: 'Cancelar',
          aoTocar: controle.ocupado ? null : controle.cancelarConflito,
        ),
        BotaoPrincipalIdv(
          key: const Key('chat-confirmar-regra'),
          rotulo: 'Alterar regra e continuar',
          carregando: controle.ocupado,
          aoTocar: controle.confirmarRegras,
        ),
      ],
    );
  }
  final proposta = controle.proposta;
  if (proposta == null) return null;
  final parcial = proposta.arquivos.any((a) => controle.estadoCaixaArquivo(a) != true);
  return Wrap(
    key: const Key('chat-acoes-proposta'),
    spacing: 8,
    runSpacing: 8,
    children: [
      BotaoSecundarioIdv(
        key: const Key('recusar-proposta'),
        rotulo: 'Recusar',
        aoTocar: controle.ocupado ? null : controle.recusar,
      ),
      if (parcial)
        BotaoSecundarioIdv(
          key: const Key('aceitar-selecionados'),
          rotulo: 'Aceitar marcados',
          aoTocar: controle.ocupado || controle.totalMarcados == 0 ? null : () => aoAplicar(tudo: false),
        ),
      BotaoPrincipalIdv(
        key: const Key('aceitar-tudo'),
        rotulo: parcial ? 'Aceitar tudo' : 'Aceitar',
        carregando: controle.ocupado,
        aoTocar: () => aoAplicar(tudo: true),
      ),
    ],
  );
}

// =====================================================================
// Revisão (no lugar do código)
// =====================================================================

/// Aviso de regra de negócio ou proposta em diff, no cartão do estúdio.
class PainelRevisaoRefatoracao extends StatelessWidget {
  const PainelRevisaoRefatoracao({super.key, required this.controle, required this.aoAplicar, this.chaves});

  final ControleRefatoracao controle;

  /// Aceitar ("tudo" ou os marcados); quem chama mostra o erro, se houver.
  final Future<void> Function({required bool tudo}) aoAplicar;

  /// Chave de cada cartão de arquivo (o registro "Editou ..." da conversa
  /// rola até ele).
  final Map<String, GlobalKey>? chaves;

  @override
  Widget build(BuildContext context) {
    final conflito = controle.conflito;
    final proposta = controle.proposta;
    return Container(
      key: const Key('revisao-refatoracao'),
      decoration: StyleProjetos.painel(raio: 14),
      clipBehavior: Clip.antiAlias,
      child: conflito != null
          ? SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: CartaoConflitoRegras(
                regras: conflito.regras,
                ocupado: controle.ocupado,
                aoConfirmar: controle.confirmarRegras,
                aoCancelar: controle.cancelarConflito,
              ),
            )
          : proposta == null
              ? const SizedBox.shrink()
              : _proposta(proposta),
    );
  }

  Widget _proposta(PropostaRefatoracao proposta) {
    final n = proposta.arquivos.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: StyleProjetos.azulFundo,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const FaIcon(FontAwesomeIcons.wandMagicSparkles, size: 14, color: StyleProjetos.laranjaClaro),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(proposta.titulo, style: fonteIdv(tamanho: 15, peso: FontWeight.w700)),
                    Text(
                      '$n ${n == 1 ? 'arquivo muda' : 'arquivos mudam'} · aceite ou recuse no assistente',
                      style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: CoresIdv.tinta(0x1F)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              for (final aviso in proposta.avisos) FaixaAviso(texto: aviso, cor: StyleProjetos.laranja),
              for (final a in proposta.arquivos)
                _CartaoArquivoProposta(
                  key: chaves?[a.caminho] ?? ValueKey('proposta-${a.caminho}'),
                  arquivo: a,
                  estadoCaixa: controle.estadoCaixaArquivo(a),
                  marcados: controle.marcados[a.caminho] ?? const {},
                  aoAlternarArquivo: controle.ocupado ? null : () => controle.alternarArquivo(a),
                  aoAlternarTrecho: controle.ocupado ? null : (i) => controle.alternarTrecho(a, i),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Este pedido muda regras de negócio": cada regra com o texto atual e o
/// proposto, e os botões de continuar ou cancelar.
class CartaoConflitoRegras extends StatelessWidget {
  const CartaoConflitoRegras({
    super.key,
    required this.regras,
    required this.ocupado,
    required this.aoConfirmar,
    required this.aoCancelar,
  });

  final List<MudancaRegra> regras;
  final bool ocupado;
  final VoidCallback aoConfirmar;
  final VoidCallback aoCancelar;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('cartao-conflito'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StyleProjetos.superficie,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: StyleProjetos.laranja.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const FaIcon(FontAwesomeIcons.scaleBalanced, size: 14, color: StyleProjetos.laranja),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                regras.length == 1
                    ? 'Este pedido muda uma regra de negócio do projeto'
                    : 'Este pedido muda ${regras.length} regras de negócio do projeto',
                style: fonteIdv(tamanho: 14, peso: FontWeight.w700),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          for (final regra in regras) _regra(regra),
          const SizedBox(height: 4),
          Text(
            'Se continuar, os requisitos são alterados primeiro e só depois o código é refatorado.',
            style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario, altura: 1.4),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              BotaoPrincipalIdv(
                key: const Key('confirmar-regras'),
                rotulo: 'Alterar regra e continuar',
                carregando: ocupado,
                aoTocar: aoConfirmar,
              ),
              BotaoSecundarioIdv(
                key: const Key('cancelar-conflito'),
                rotulo: 'Cancelar',
                aoTocar: ocupado ? null : aoCancelar,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _regra(MudancaRegra regra) {
    final pequeno = fonteIdv(tamanho: 12.5, altura: 1.4);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            regra.nova
                ? 'Novo requisito${regra.tipoRequisito != null ? ' (${regra.tipoRequisito})' : ''}'
                : (regra.codigo ?? 'Requisito'),
            style: fonteIdv(tamanho: 13, peso: FontWeight.w700),
          ),
          if (!regra.nova && regra.textoAtual != null)
            Text('Hoje: ${regra.textoAtual}',
                style: pequeno.copyWith(color: CoresIdv.vermelho, decoration: TextDecoration.lineThrough)),
          Text('${regra.nova ? 'Texto' : 'Passa a ser'}: ${regra.textoProposto}',
              style: pequeno.copyWith(color: _verdeDiff)),
          if (regra.motivo.isNotEmpty)
            Text('Motivo: ${regra.motivo}', style: pequeno.copyWith(color: CoresIdv.textoSecundario)),
        ],
      ),
    );
  }
}

/// Faixa de aviso (laranja) ou erro (vermelho).
class FaixaAviso extends StatelessWidget {
  const FaixaAviso({super.key, required this.texto, required this.cor});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cor.withValues(alpha: 0.35)),
      ),
      child: Text(texto, style: fonteIdv(tamanho: 12.5, altura: 1.4)),
    );
  }
}

class _CartaoArquivoProposta extends StatefulWidget {
  const _CartaoArquivoProposta({
    super.key,
    required this.arquivo,
    required this.estadoCaixa,
    required this.marcados,
    required this.aoAlternarArquivo,
    required this.aoAlternarTrecho,
  });

  final ArquivoProposta arquivo;
  final bool? estadoCaixa;
  final Set<int> marcados;
  final VoidCallback? aoAlternarArquivo;
  final ValueChanged<int>? aoAlternarTrecho;

  @override
  State<_CartaoArquivoProposta> createState() => _CartaoArquivoPropostaState();
}

class _CartaoArquivoPropostaState extends State<_CartaoArquivoProposta> {
  bool _aberto = true;

  @override
  Widget build(BuildContext context) {
    final a = widget.arquivo;
    final (rotuloAcao, corAcao) = switch (a.acao) {
      'criar' => ('novo', _verdeDiff),
      'remover' => ('removido', CoresIdv.vermelho),
      _ => ('alterado', CoresIdv.azul),
    };
    final linhasNovas = (a.conteudoNovo ?? '').split('\n');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: StyleProjetos.superficie,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CoresIdv.borda),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _aberto = !_aberto),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
              child: Row(
                children: [
                  Checkbox(
                    key: Key('marcar-arquivo-${a.caminho}'),
                    tristate: true,
                    value: widget.estadoCaixa,
                    activeColor: StyleProjetos.laranja,
                    onChanged: widget.aoAlternarArquivo == null ? null : (_) => widget.aoAlternarArquivo!(),
                  ),
                  Expanded(
                    child: Text(
                      a.caminho,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.robotoMono(fontSize: 13, fontWeight: FontWeight.w600, color: CoresIdv.texto),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Etiqueta(texto: rotuloAcao, cor: corAcao),
                  const SizedBox(width: 8),
                  Text('+${a.adicionadas}', style: fonteIdv(tamanho: 12.5, peso: FontWeight.w600, cor: _verdeDiff)),
                  const SizedBox(width: 6),
                  Text('−${a.removidas}',
                      style: fonteIdv(tamanho: 12.5, peso: FontWeight.w600, cor: CoresIdv.vermelho)),
                  Icon(_aberto ? Icons.expand_less : Icons.expand_more, color: CoresIdv.textoSecundario),
                ],
              ),
            ),
          ),
          if (_aberto) ...[
            Divider(height: 1, color: CoresIdv.tinta(0x1F)),
            if (a.remover)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text('O arquivo será removido.', style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario)),
              )
            else if (a.criar)
              _LinhasDiff(linhas: [
                for (final (i, linha) in linhasNovas.take(_maxLinhasArquivoNovo).indexed)
                  _LinhaDiff(tipo: '+', texto: linha, numero: i + 1),
                if (linhasNovas.length > _maxLinhasArquivoNovo) const _LinhaDiff(tipo: ' ', texto: '… (arquivo continua)'),
              ])
            else
              for (final trecho in a.trechos)
                _TrechoView(
                  trecho: trecho,
                  marcado: widget.marcados.contains(trecho.indice),
                  aoAlternar: widget.aoAlternarTrecho == null ? null : () => widget.aoAlternarTrecho!(trecho.indice),
                  caminho: a.caminho,
                ),
          ],
        ],
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.texto, required this.cor});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: cor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(texto, style: fonteIdv(tamanho: 11.5, peso: FontWeight.w600, cor: cor)),
    );
  }
}

class _TrechoView extends StatelessWidget {
  const _TrechoView({required this.trecho, required this.marcado, required this.aoAlternar, required this.caminho});

  final TrechoDiff trecho;
  final bool marcado;
  final VoidCallback? aoAlternar;
  final String caminho;

  @override
  Widget build(BuildContext context) {
    final inicioContexto = trecho.linhaAntiga - trecho.contextoAntes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: CoresIdv.campo,
          padding: const EdgeInsets.fromLTRB(4, 0, 12, 0),
          child: Row(
            children: [
              Checkbox(
                key: Key('marcar-trecho-$caminho-${trecho.indice}'),
                value: marcado,
                activeColor: StyleProjetos.laranja,
                onChanged: aoAlternar == null ? null : (_) => aoAlternar!(),
              ),
              Text(
                'Trecho ${trecho.indice + 1} · linha ${trecho.linhaAntiga}',
                style: fonteIdv(tamanho: 12, peso: FontWeight.w600, cor: CoresIdv.textoSecundario),
              ),
            ],
          ),
        ),
        Opacity(
          opacity: marcado ? 1 : 0.55,
          child: _LinhasDiff(linhas: [
            for (final (i, l) in trecho.contextoAntes.indexed) _LinhaDiff(tipo: ' ', texto: l, numero: inicioContexto + i),
            for (final (i, l) in trecho.removidas.indexed) _LinhaDiff(tipo: '-', texto: l, numero: trecho.linhaAntiga + i),
            for (final (i, l) in trecho.adicionadas.indexed) _LinhaDiff(tipo: '+', texto: l, numero: trecho.linhaNova + i),
            for (final l in trecho.contextoDepois) _LinhaDiff(tipo: ' ', texto: l),
          ]),
        ),
      ],
    );
  }
}

class _LinhaDiff {
  const _LinhaDiff({required this.tipo, required this.texto, this.numero});

  /// '+', '-' ou ' ' (contexto).
  final String tipo;
  final String texto;
  final int? numero;
}

/// Linhas monoespaçadas com fundo verde (+) / vermelho (−), rolagem lateral.
class _LinhasDiff extends StatelessWidget {
  const _LinhasDiff({required this.linhas});

  final List<_LinhaDiff> linhas;

  @override
  Widget build(BuildContext context) {
    final estilo = GoogleFonts.robotoMono(fontSize: 12.5, height: 1.5, color: CoresIdv.texto);
    // Linhas longas rolam para o lado; as curtas ocupam a largura do cartão
    // (o fundo verde/vermelho vai até a borda).
    return LayoutBuilder(
      builder: (context, restricoes) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: restricoes.maxWidth),
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final linha in linhas)
                  Container(
                    color: switch (linha.tipo) {
                      '+' => _verdeDiff.withValues(alpha: 0.12),
                      '-' => CoresIdv.vermelho.withValues(alpha: 0.12),
                      _ => null,
                    },
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '${(linha.numero?.toString() ?? '').padLeft(4)} ${linha.tipo == '-' ? '−' : linha.tipo} ${linha.texto.replaceAll('\t', '    ')}',
                      style: estilo.copyWith(
                        color: switch (linha.tipo) {
                          '+' => _verdeDiff,
                          '-' => CoresIdv.vermelho,
                          _ => CoresIdv.textoSecundario,
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Salvar versão
// =====================================================================

/// Confirma a versão nova: a lista dos commits e, se a base está no GitHub,
/// se eles vão para lá. Devolve `publicar` (ou null em "Voltar").
class DialogoSalvarRefatoracao extends StatefulWidget {
  const DialogoSalvarRefatoracao({
    super.key,
    required this.mudancas,
    required this.repositorioUrl,
    required this.branch,
    required this.podePublicar,
    required this.propostaAberta,
  });

  final List<MudancaAceita> mudancas;
  final String? repositorioUrl;
  final String? branch;
  final bool podePublicar;
  final bool propostaAberta;

  @override
  State<DialogoSalvarRefatoracao> createState() => _DialogoSalvarRefatoracaoState();
}

class _DialogoSalvarRefatoracaoState extends State<DialogoSalvarRefatoracao> {
  late bool _publicar = widget.podePublicar;

  @override
  Widget build(BuildContext context) {
    final n = widget.mudancas.length;
    final secundario = fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario, altura: 1.45);
    return _DialogoIdv(
      maxWidth: 560,
      children: [
        Text('Salvar versão nova', style: fonteIdv(tamanho: 20, peso: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          'Nasce uma versão nova do código com ${n == 1 ? 'a mudança aceita' : 'as $n mudanças aceitas'}. '
          'A versão atual não muda.',
          style: secundario,
        ),
        if (widget.propostaAberta)
          const FaixaAviso(texto: 'A proposta aberta (ainda não aceita) fica de fora.', cor: StyleProjetos.laranja),
        const SizedBox(height: 14),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (var i = 0; i < n; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('Commit ${i + 1}: ${widget.mudancas[i].titulo}',
                      style: fonteIdv(tamanho: 13.5, peso: FontWeight.w500)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (widget.repositorioUrl == null)
          Text('Esta versão não está no GitHub: a versão nova fica só no sistema.', style: secundario)
        else
          CheckboxListTile(
            key: const Key('publicar-commits'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: StyleProjetos.laranja,
            value: _publicar,
            onChanged: widget.podePublicar ? (v) => setState(() => _publicar = v ?? false) : null,
            title: Text('Enviar os commits ao GitHub', style: fonteIdv(tamanho: 14, peso: FontWeight.w600)),
            subtitle: Text(
              widget.podePublicar
                  ? 'Um commit por mudança em ${widget.repositorioUrl}${widget.branch != null ? ' (branch ${widget.branch})' : ''}, '
                      'com título vX.Y.Z continuando a numeração do branch.'
                  : 'A versão base não terminou de ser publicada. Depois de salvar, use "Publicar no GitHub" na versão nova.',
              style: secundario,
            ),
          ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            BotaoSecundarioIdv(rotulo: 'Voltar', aoTocar: () => Navigator.pop(context)),
            const SizedBox(width: 12),
            BotaoPrincipalIdv(
              key: const Key('confirmar-salvar-refatoracao'),
              rotulo: 'Salvar versão nova',
              aoTocar: () => Navigator.pop(context, _publicar && widget.podePublicar),
            ),
          ],
        ),
      ],
    );
  }
}

/// Resultado do salvar: commits enviados ou o erro do GitHub.
class DialogoResultadoRefatoracao extends StatelessWidget {
  const DialogoResultadoRefatoracao({super.key, required this.resultado, required this.publicou});

  final ResultadoRefatoracao resultado;
  final bool publicou;

  @override
  Widget build(BuildContext context) {
    final secundario = fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario, altura: 1.45);
    return _DialogoIdv(
      maxWidth: 520,
      children: [
        Text('Versão nova salva', style: fonteIdv(tamanho: 20, peso: FontWeight.w700)),
        const SizedBox(height: 8),
        if (resultado.commits.isNotEmpty) ...[
          Text('Commits enviados ao GitHub:', style: secundario),
          const SizedBox(height: 6),
          for (final c in resultado.commits)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('${c.versao} · ${c.titulo}', style: fonteIdv(tamanho: 13.5, peso: FontWeight.w600)),
            ),
        ] else if (!publicou || resultado.repositorioUrl == null)
          Text('O estúdio abre a versão nova, a mais recente do projeto.', style: secundario),
        if (resultado.erroGithub != null)
          FaixaAviso(texto: '${resultado.erroGithub} A versão nova ficou salva no sistema.', cor: CoresIdv.vermelho),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerRight,
          child: BotaoPrincipalIdv(
            key: const Key('abrir-versao-nova'),
            rotulo: 'Abrir versão nova',
            aoTocar: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }
}

class _DialogoIdv extends StatelessWidget {
  const _DialogoIdv({required this.maxWidth, required this.children});

  final double maxWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: StyleProjetos.superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(StyleProjetos.sidebarAbertaRaio)),
      child: Theme(
        data: temaIdv(Theme.of(context)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: 640),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
