import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// =====================================================================
// Tema claro/escuro do app. As cores da IDV (StyleProjetos, CoresIdv) leem
// a paleta atual daqui; trocar o tema reconstrói a árvore inteira sem
// perder o estado (telas abertas, campos digitados).
// =====================================================================

class TemaApp {
  TemaApp._();

  static const _chave = 'tema_escuro';

  /// true = modo escuro.
  static final escuro = ValueNotifier<bool>(false);

  /// Lê a escolha salva (chamar antes do runApp).
  static Future<void> carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      escuro.value = prefs.getBool(_chave) ?? false;
    } catch (_) {}
  }

  static Future<void> alternar() async {
    escuro.value = !escuro.value;
    _reconstruirTudo();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_chave, escuro.value);
    } catch (_) {}
  }

  /// Marca todos os elementos para reconstruir: como as cores são lidas no
  /// build, tudo passa a usar a paleta nova (inclusive widgets const).
  static void _reconstruirTudo() {
    void marcar(Element e) {
      e.markNeedsBuild();
      e.visitChildren(marcar);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(marcar);
  }
}

/// Cores que mudam entre o claro e o escuro. O laranja da marca e as cores
/// de status (verde, vermelho, amarelo) são iguais nos dois.
class Paleta {
  const Paleta({
    required this.fundoInicio,
    required this.fundoFim,
    required this.cartao,
    required this.superficie,
    required this.campo,
    required this.tinta,
    required this.azulFundo,
    required this.texto,
    required this.textoSecundario,
    required this.textoDocumento,
    required this.tituloH3,
    required this.dica,
    required this.linhaHover,
    required this.cabecalhoTabela,
    required this.baseTinta,
    required this.sombra,
  });

  final Color fundoInicio;
  final Color fundoFim;

  /// Cards e painéis (listas, tabelas, gráficos).
  final Color cartao;

  /// Painéis laterais, pop-ups, folha do documento, card de login.
  final Color superficie;

  /// Fundo dos campos de formulário.
  final Color campo;

  /// "Azul-escuro" usado como tinta: ícones, textos fortes, bordas.
  final Color tinta;

  /// "Azul-escuro" usado como fundo: avatares, círculos de ícone, pílula
  /// selecionada (no escuro fica um azul um pouco mais claro que o fundo).
  final Color azulFundo;

  final Color texto;
  final Color textoSecundario;
  final Color textoDocumento;
  final Color tituloH3;
  final Color dica;
  final Color linhaHover;
  final Color cabecalhoTabela;

  /// Cor de base das bordas/divisórias translúcidas (com alfa por cima).
  final Color baseTinta;
  final Color sombra;

  static const claro = Paleta(
    fundoInicio: Color(0xFFE1E4EE),
    fundoFim: Color(0xFFF3F4FA),
    cartao: Color(0xFFF5F6FA),
    superficie: Color(0xFFFFFFFF),
    campo: Color(0xFFF4F5FA),
    tinta: Color(0xFF0F1030),
    azulFundo: Color(0xFF0F1030),
    texto: Color(0xFF14142B),
    textoSecundario: Color(0xFF6E7183),
    textoDocumento: Color(0xFF2A2B3D),
    tituloH3: Color(0xFF34365A),
    dica: Color(0xFFA6A8B8),
    linhaHover: Color(0xFFECEEF6),
    cabecalhoTabela: Color(0xFFECEEF5),
    baseTinta: Color(0xFF0F1030),
    sombra: Color(0xFF1C1F3A),
  );

  // Como a referência: fundo quase preto azulado, cards no mesmo tom com
  // borda clara fina, textos brancos e cinza-azulado.
  static const escuro = Paleta(
    fundoInicio: Color(0xFF05061A),
    fundoFim: Color(0xFF0A0B22),
    cartao: Color(0xFF0B0C24),
    superficie: Color(0xFF10112C),
    campo: Color(0xFF15173A),
    tinta: Color(0xFFE6E7F2),
    azulFundo: Color(0xFF23264F),
    texto: Color(0xFFF2F3F8),
    textoSecundario: Color(0xFF9A9DB8),
    textoDocumento: Color(0xFFDADCEA),
    tituloH3: Color(0xFFC9CBE0),
    dica: Color(0xFF6B6E8C),
    linhaHover: Color(0xFF14163A),
    cabecalhoTabela: Color(0xFF14163A),
    baseTinta: Color(0xFFFFFFFF),
    sombra: Color(0xFF000000),
  );

  static Paleta get atual => TemaApp.escuro.value ? escuro : claro;
}
