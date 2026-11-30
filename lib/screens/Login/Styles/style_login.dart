import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Medidas e textos das telas de entrada (login, cadastro e recuperar
/// senha), na IDV: card dividido sobre as ondas de seda, azul-escuro e laranja.
class StyleLogin {
  StyleLogin._();

  /// Fundo atrás das ondas de seda (azul-escuro da marca).
  static const Color fundo = Color(0xFF07081C);

  /// Card dividido (boas-vindas + formulário) e só o formulário (estreito).
  static const double cardLargura = 780;
  static const double formLargura = 420;

  /// Altura do card dividido, igual nas três telas (cabe o cadastro).
  static const double cardAltura = 520;
  static const double cardRaio = 24;
  static const EdgeInsets cardPadding = EdgeInsets.fromLTRB(36, 18, 36, 18);

  /// Largura máxima do conteúdo dentro do card.
  static const double campoLargura = 380;

  static TextStyle get titulo => GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: StyleProjetos.texto,
        height: 1.2,
      );

  static TextStyle get descricao => GoogleFonts.inter(
        fontSize: 13.5,
        height: 1.45,
        color: StyleProjetos.textoSecundario,
      );

  static TextStyle get rodape =>
      GoogleFonts.inter(fontSize: 13.5, color: StyleProjetos.textoSecundario);

  static TextStyle get link => GoogleFonts.inter(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: StyleProjetos.laranja,
      );
}
