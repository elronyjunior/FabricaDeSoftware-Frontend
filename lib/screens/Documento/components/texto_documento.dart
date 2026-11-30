import 'package:fabrica_software_app/models/documento_conteudo.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:flutter/material.dart';

// =====================================================================
// Texto da folha: busca no documento (como o Ctrl+F do Docs) e o campo que
// destaca os resultados e as referências "[Tabela N]".
// =====================================================================

/// Minúsculas e sem acento, letra a letra (o tamanho não muda, então as
/// posições achadas valem para o texto original).
String normalizarBusca(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ';
  const para = 'aaaaaeeeeiiiiooooouuuucnaaaaaeeeeiiiiooooouuuucn';
  final b = StringBuffer();
  for (final c in texto.split('')) {
    final i = de.indexOf(c);
    b.write(i >= 0 ? para[i] : c.toLowerCase());
  }
  return b.toString();
}

/// Uma ocorrência: em qual campo, em que posição e para onde rolar.
class Ocorrencia {
  const Ocorrencia(this.campo, this.inicio, this.ancora);
  final String campo;
  final int inicio;
  final String ancora;
}

/// Estado da busca. [campo] identifica cada campo da folha:
/// doc-titulo, doc-sumario, doc-conclusao, s{id}-t, s{id}-c, s{id}-i{n},
/// t{id}-titulo, t{id}-h{c}, t{id}-{l}-{c}.
class BuscaDocumento extends ChangeNotifier {
  String termo = '';
  int atual = 0;
  List<Ocorrencia> ocorrencias = const [];

  bool get ativa => termo.isNotEmpty;
  Ocorrencia? get ocorrenciaAtual => ocorrencias.isEmpty
      ? null
      : ocorrencias[atual.clamp(0, ocorrencias.length - 1)];

  void definir(String novo, DocumentoConteudo? doc) {
    termo = novo;
    atual = 0;
    recalcular(doc, avisar: false);
    notifyListeners();
  }

  /// Refaz a lista (depois de editar), mantendo a posição se der.
  void recalcular(DocumentoConteudo? doc, {bool avisar = true}) {
    if (!ativa || doc == null) {
      ocorrencias = const [];
    } else {
      ocorrencias = _procurar(doc, normalizarBusca(termo));
      if (atual >= ocorrencias.length) atual = 0;
    }
    if (avisar) notifyListeners();
  }

  void proxima() {
    if (ocorrencias.isEmpty) return;
    atual = (atual + 1) % ocorrencias.length;
    notifyListeners();
  }

  void anterior() {
    if (ocorrencias.isEmpty) return;
    atual = (atual - 1 + ocorrencias.length) % ocorrencias.length;
    notifyListeners();
  }

  void limpar() {
    if (!ativa) return;
    termo = '';
    ocorrencias = const [];
    atual = 0;
    notifyListeners();
  }

  /// Posições de [termo] (já normalizado) num texto.
  static List<int> posicoes(String texto, String termo) {
    if (termo.isEmpty) return const [];
    final t = normalizarBusca(texto);
    final saida = <int>[];
    var i = t.indexOf(termo);
    while (i >= 0) {
      saida.add(i);
      i = t.indexOf(termo, i + termo.length);
    }
    return saida;
  }

  static List<Ocorrencia> _procurar(DocumentoConteudo doc, String termo) {
    final saida = <Ocorrencia>[];
    void em(String campo, String? texto, String ancora) {
      if (texto == null || texto.isEmpty) return;
      for (final i in posicoes(doc.paraExibicao(texto), termo)) {
        saida.add(Ocorrencia(campo, i, ancora));
      }
    }

    em('doc-titulo', doc.titulo, 'doc-topo');
    em('doc-sumario', doc.sumarioExecutivo, 'doc-topo');
    void secao(SecaoDocumento s) {
      final a = 'sec:${s.localId}';
      em('s${s.localId}-t', s.titulo, a);
      em('s${s.localId}-c', s.conteudo, a);
      for (var i = 0; i < s.itens.length; i++) {
        em('s${s.localId}-i$i', s.itens[i], a);
      }
      s.subsecoes.forEach(secao);
    }

    doc.secoes.forEach(secao);
    for (final t in doc.tabelas) {
      final a = 'tab:${t.id}';
      em('t${t.id}-titulo', t.titulo, a);
      for (var c = 0; c < t.cabecalhos.length; c++) {
        em('t${t.id}-h$c', t.cabecalhos[c], a);
      }
      for (var l = 0; l < t.linhas.length; l++) {
        for (var c = 0; c < t.linhas[l].length; c++) {
          em('t${t.id}-$l-$c', t.linhas[l][c], a);
        }
      }
    }
    em('doc-conclusao', doc.conclusao, 'doc-conclusao');
    return saida;
  }
}

final _referencia = RegExp(r'\[Tabela (\d+|removida)\]');
const _fundoResultado = Color(0x40FFB27A);
const _fundoResultadoAtual = Color(0xFFFF9A52);

/// Campo da folha: destaca as referências "[Tabela N]" (laranja) e os
/// resultados da busca (o atual mais forte). Escuta a busca e se repinta
/// sozinho, sem redesenhar o resto da tela.
class ControladorDoc extends TextEditingController {
  ControladorDoc({
    required String text,
    required this.campo,
    required this.busca,
    this.aoMudar,
  }) : super(text: text) {
    busca.addListener(_repintar);
  }

  /// Função porque o campo de um item muda de número quando outro entra.
  final String Function() campo;
  final BuscaDocumento busca;

  /// Chamado quando o texto muda por código (ex.: inserir uma referência).
  ValueChanged<String>? aoMudar;

  void _repintar() => notifyListeners();

  /// Insere [texto] no cursor (ou no fim) e avisa [aoMudar].
  void inserir(String texto) {
    final sel = selection;
    final inicio = sel.isValid ? sel.start : this.text.length;
    final fim = sel.isValid ? sel.end : this.text.length;
    final novo = this.text.replaceRange(inicio, fim, texto);
    value = TextEditingValue(
      text: novo,
      selection: TextSelection.collapsed(offset: inicio + texto.length),
    );
    aoMudar?.call(novo);
  }

  @override
  void dispose() {
    busca.removeListener(_repintar);
    super.dispose();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final texto = text;
    final temRef = texto.contains('[Tabela ');
    if (!busca.ativa && !temRef) {
      return super.buildTextSpan(
          context: context, style: style, withComposing: withComposing);
    }
    return TextSpan(style: style, children: realcar(texto, style));
  }

  List<InlineSpan> realcar(String texto, TextStyle? base) {
    // Marca, para cada letra, se é referência e/ou resultado (atual ou não).
    final n = texto.length;
    final ref = List<bool>.filled(n, false);
    for (final m in _referencia.allMatches(texto)) {
      for (var i = m.start; i < m.end; i++) {
        ref[i] = true;
      }
    }
    final res = List<int>.filled(n, 0); // 0 nada, 1 resultado, 2 atual
    if (busca.ativa) {
      final termo = normalizarBusca(busca.termo);
      final meu = campo();
      final atual = busca.ocorrenciaAtual;
      for (final i in BuscaDocumento.posicoes(texto, termo)) {
        final marca =
            (atual != null && atual.campo == meu && atual.inicio == i) ? 2 : 1;
        for (var k = i; k < i + termo.length && k < n; k++) {
          res[k] = marca;
        }
      }
    }
    final spans = <InlineSpan>[];
    var inicio = 0;
    TextStyle estilo(int i) {
      var e = base ?? const TextStyle();
      if (ref[i]) {
        e = e.copyWith(
            color: StyleProjetos.laranja, fontWeight: FontWeight.w600);
      }
      if (res[i] == 1) e = e.copyWith(backgroundColor: _fundoResultado);
      if (res[i] == 2) e = e.copyWith(backgroundColor: _fundoResultadoAtual);
      return e;
    }

    for (var i = 1; i <= n; i++) {
      if (i == n || ref[i] != ref[i - 1] || res[i] != res[i - 1]) {
        spans.add(
            TextSpan(text: texto.substring(inicio, i), style: estilo(inicio)));
        inicio = i;
      }
    }
    return spans;
  }
}
