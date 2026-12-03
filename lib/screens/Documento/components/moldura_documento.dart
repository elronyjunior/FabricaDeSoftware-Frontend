import 'package:fabrica_software_app/Widgets/Barra_lateral/Barra_Lateral.dart';
import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// =====================================================================
// Moldura das telas de documento (editor, diagrama e código-fonte):
// fundo da IDV, cabeçalho, barra e corpo. Saiu de
// Visualizar_Documento_Screen.dart sem mudar o visual, para o
// visualizador de código usar a mesma moldura.
// =====================================================================

class MolduraDocumento extends StatelessWidget {
  const MolduraDocumento({
    super.key,
    required this.cabecalho,
    required this.corpo,
    this.barra,
    this.alinharComMenu = false,
  });

  /// O corpo termina na mesma altura do menu lateral (em vez de encostar no
  /// fim da tela). Para telas com painéis fixos, como o estúdio de código.
  final bool alinharComMenu;

  final Widget cabecalho;
  final Widget? barra;
  final Widget corpo;

  @override
  Widget build(BuildContext context) {
    final desktop = LayoutPrincipal.menuFixo(context);
    return Scaffold(
      drawer: BarraLateral.drawer(context),
      backgroundColor: desktop ? Colors.transparent : null,
      body: SizedBox.expand(
        // A tela toda: com pouco conteúdo o degradê parava no meio.
        child: DecoratedBox(
        decoration: desktop
            ? const BoxDecoration()
            : BoxDecoration(gradient: StyleProjetos.gradienteFundo),
        child: SafeArea(
          child: Padding(
            padding: desktop
                ? EdgeInsets.fromLTRB(
                    25,
                    28,
                    36,
                    // O menu fica a 23 (na escala da tela) do fim da janela.
                    alinharComMenu
                        ? 23 * LayoutPrincipal.escala(MediaQuery.sizeOf(context).width)
                        : 0)
                : EdgeInsets.fromLTRB(12, 12, 12, alinharComMenu ? 12 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cabecalho,
                if (barra != null) ...[const SizedBox(height: 14), barra!],
                const SizedBox(height: 14),
                Expanded(child: corpo),
              ],
            ),
          ),
        ),
      )),
    );
  }
}

/// Voltar, ícone do arquivo, nome e, embaixo, os menus e o status (como no
/// Docs). À direita, [acoes].
class CabecalhoDocumento extends StatelessWidget {
  const CabecalhoDocumento({
    super.key,
    required this.nome,
    this.icone = FontAwesomeIcons.fileLines,
    this.menus = const [],
    this.status,
    this.acoes = const [],
  });

  final String nome;

  /// Ícone do círculo laranja ao lado do nome.
  final IconData icone;
  final List<Widget> menus;
  final Widget? status;
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) {
    // Celular: sem o ícone do arquivo e com o nome menor, para o nome e
    // os menus terem espaço.
    final estreito = MediaQuery.sizeOf(context).width < 600;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Voltar',
          onPressed: () => Navigator.maybePop(context),
          icon: Icon(FontAwesomeIcons.arrowLeft,
              color: StyleProjetos.azulEscuro),
        ),
        SizedBox(width: estreito ? 0 : 6),
        if (!estreito) Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: StyleProjetos.gradienteLaranja,
          ),
          child: FaIcon(icone, size: 18, color: Colors.white),
        ),
        SizedBox(width: estreito ? 2 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: fonteIdv(
                      tamanho: estreito ? 16 : 19, peso: FontWeight.w700)),
              if (menus.isNotEmpty || status != null) ...[
                const SizedBox(height: 2),
                // Uma linha só (rola para o lado em tela estreita): ao
                // quebrar em várias, o cabeçalho empurrava a folha para fora.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ...menus,
                      if (status != null)
                        Padding(
                            padding: const EdgeInsets.only(left: 10),
                            // Largura máxima: o texto do status encurta
                            // com reticências em vez de esticar a linha.
                            child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 260),
                                child: status)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        for (final a in acoes) ...[SizedBox(width: estreito ? 6 : 10), a],
      ],
    );
  }
}
