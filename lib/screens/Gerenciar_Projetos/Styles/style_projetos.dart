import 'package:fabrica_software_app/config/tema_app.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens visuais da tela "Gestão de Projetos" (medidas da referência 1280x832).
class StyleProjetos {
  StyleProjetos._();

  // ---------------- Cores ----------------
  // As que mudam no modo escuro vêm da paleta atual (config/tema_app.dart).
  static Color get fundoInicio => Paleta.atual.fundoInicio;
  static Color get fundoFim => Paleta.atual.fundoFim;

  /// "Azul-escuro" como tinta (ícones, textos fortes, bordas). Para fundos
  /// (avatar, círculo de ícone), use [azulFundo].
  static Color get azulEscuro => Paleta.atual.tinta;
  static Color get azulFundo => Paleta.atual.azulFundo;
  static Color get texto => Paleta.atual.texto;
  static Color get textoSecundario => Paleta.atual.textoSecundario;

  /// Painéis, pop-ups, folhas e card de login (branco no claro).
  static Color get superficie => Paleta.atual.superficie;
  static Color get campo => Paleta.atual.campo;
  static Color get dica => Paleta.atual.dica;
  static Color get textoDocumento => Paleta.atual.textoDocumento;
  static Color get tituloH3 => Paleta.atual.tituloH3;

  /// Azul-escuro translúcido (bordas, divisórias, véus); no escuro vira
  /// branco translúcido. [alfa] de 0 a 255.
  static Color tinta(int alfa) => Paleta.atual.baseTinta.withAlpha(alfa);

  /// Azul-escuro da marca, fixo (não muda com o tema).
  static const Color azulMarca = Color(0xFF0F1030);
  static const Color laranja = Color(0xFFFF5F00);
  static const Color laranjaClaro = Color(0xFFFF8A1F);

  static LinearGradient get gradienteFundo => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [fundoInicio, fundoFim],
  );

  static const LinearGradient gradienteLaranja = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [laranja, laranjaClaro],
  );

  /// Cor única dos cards: sólida, para todos ficarem iguais em qualquer
  /// ponto do degradê do fundo (translúcida, cada card pegava um tom).
  static Color get fundoCard => Paleta.atual.cartao;

  /// Superfície dos cards de projeto.
  static BoxDecoration superficieCard({double raio = cardRaio}) => BoxDecoration(
        color: fundoCard,
        borderRadius: BorderRadius.circular(raio),
        border: TemaApp.escuro.value
            ? Border.all(color: Colors.white.withOpacity(0.16))
            : null,
        boxShadow: [
          BoxShadow(
            color: Paleta.atual.sombra.withOpacity(0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      );

  /// Painel grande (tabelas, listas, gráficos): mesmo fundo dos cards, borda
  /// fina e uma sombra bem difusa. Sem a sombra marcada dos cards soltos,
  /// que entre blocos vizinhos formava faixas escuras.
  static BoxDecoration painel({double raio = 18}) => BoxDecoration(
        color: fundoCard,
        borderRadius: BorderRadius.circular(raio),
        border: Border.all(
            color: Paleta.atual.baseTinta
                .withOpacity(TemaApp.escuro.value ? 0.14 : 0.08)),
        boxShadow: [
          BoxShadow(
            color: Paleta.atual.sombra.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      );

  /// Fundo da linha com o mouse por cima, dentro de um painel.
  static Color get linhaHover => Paleta.atual.linhaHover;

  /// Fundo do cabeçalho das tabelas.
  static Color get cabecalhoTabela => Paleta.atual.cabecalhoTabela;

  /// Linha divisória dentro dos painéis.
  static Color get divisoria => Paleta.atual.baseTinta.withOpacity(0.08);

  // ---------------- Medidas ----------------
  static const double sidebarLargura = 70; // menu fechado (mais fino)
  static const double sidebarRaio = 35;
  static const double sidebarAbertaLargura = 400;
  static const double sidebarAbertaRaio = 28;

  /// Tom do vidro fumê do menu aberto (a opacidade é aplicada no menu).
  static const Color vidroEscuro = Color(0xFF2B2B36);
  static const double cardAltura = 214;

  /// No celular o card fica mais baixo (sobrava espaço vazio no meio).
  static double alturaCard(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 600 ? 186 : cardAltura;
  static const double cardRaio = 14;
  static const double controleAltura = 30; // filtro e pesquisa
  static const double botaoRaio = 14; // Novo Projeto
  static const double ferramentaIcone = 22; // ordenar e recarregar

  // ---------------- Tipografia (Inter) ----------------
  static TextStyle get titulo => GoogleFonts.inter(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        color: texto,
        letterSpacing: -0.3,
      );

  static TextStyle get subtitulo => GoogleFonts.inter(
      fontSize: 17, fontWeight: FontWeight.w600, color: texto);

  static TextStyle get botao => GoogleFonts.inter(
      fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white);

  static TextStyle get controle =>
      GoogleFonts.inter(fontSize: 15, color: texto);

  static TextStyle get contador =>
      GoogleFonts.inter(fontSize: 14, color: texto);

  static TextStyle get pesquisa =>
      GoogleFonts.inter(fontSize: 14, color: texto);

  static TextStyle get cardTitulo => GoogleFonts.inter(
      fontSize: 16, fontWeight: FontWeight.w600, color: texto);

  static TextStyle get cardCliente =>
      GoogleFonts.inter(fontSize: 14, color: textoSecundario);

  static TextStyle get cardDescricao =>
      GoogleFonts.inter(fontSize: 13, color: textoSecundario, height: 1.3);

  static TextStyle get cardRodape =>
      GoogleFonts.inter(fontSize: 13, color: textoSecundario);

  static TextStyle get pill =>
      GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600);

  static TextStyle get paginacao =>
      GoogleFonts.inter(fontSize: 18, color: texto);
}

/// Cor e gradiente da etiqueta de status de cada projeto.
class EstiloStatus {
  const EstiloStatus({required this.gradiente, required this.corTexto});

  final Gradient gradiente;
  final Color corTexto;

  static EstiloStatus de(String status) {
    switch (status) {
      case 'Concluído':
        return const EstiloStatus(
          gradiente: LinearGradient(
              colors: [Color(0xFFA9C3F5), StyleProjetos.azulMarca]),
          corTexto: Colors.white,
        );
      case 'Atrasado':
      case 'Cancelado':
        return const EstiloStatus(
          gradiente:
              LinearGradient(colors: [Color(0xFFD62A1E), Color(0xFFF4A09A)]),
          corTexto: Colors.white,
        );
      case 'Pausado':
        return const EstiloStatus(
          gradiente:
              LinearGradient(colors: [Color(0xFFFFF7A1), Color(0xFFFFE600)]),
          corTexto: StyleProjetos.azulMarca,
        );
      default: // Em processo
        return const EstiloStatus(
          gradiente:
              LinearGradient(colors: [Color(0xFFA6EBB8), Color(0xFF2EBD5F)]),
          corTexto: StyleProjetos.azulMarca,
        );
    }
  }
}
