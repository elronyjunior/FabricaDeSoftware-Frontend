import 'package:fabrica_software_app/Widgets/Efeitos/ondas_de_seda.dart';
import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/providers/auth_provider.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

// =====================================================================
// 404: endereço que não existe no app. Fundo com as ondas de seda (o
// mesmo das telas de entrada); logado, leva ao painel de projetos; sem login, ao login.
// =====================================================================

class NaoEncontradaScreen extends StatelessWidget {
  const NaoEncontradaScreen({super.key, required this.rota});

  /// O endereço digitado (aparece no texto).
  final String rota;

  void _ir(String destino) =>
      navigatorKey.currentState?.pushNamedAndRemoveUntil(destino, (_) => false);

  @override
  Widget build(BuildContext context) {
    final logado =
        context.select<AuthProvider, bool?>((a) => a.isAuthenticated);
    final estreito = MediaQuery.of(context).size.width < 600;

    final acao = switch (logado) {
      true => _BotaoIr(
          rotulo: 'Ir para o painel de projetos',
          icone: FontAwesomeIcons.diagramProject,
          aoTocar: () => _ir(RotasApp.projetos),
        ),
      false => _BotaoIr(
          rotulo: 'Voltar para o login',
          icone: FontAwesomeIcons.arrowRightToBracket,
          aoTocar: () => _ir(RotasApp.login),
        ),
      // Ainda lendo a sessão.
      null => const SizedBox(
          height: 52,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: StyleProjetos.laranja),
            ),
          ),
        ),
    };

    return Scaffold(
      backgroundColor: const Color(0xFF07081C),
      body: Stack(
        children: [
          const Positioned.fill(child: OndasDeSeda()),
          // Escurece um pouco o centro para o texto ler bem por cima das ondas.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 0.75,
                  colors: [
                    const Color(0xFF07081C).withOpacity(0.85),
                    const Color(0xFF07081C).withOpacity(0.45),
                    const Color(0xFF07081C).withOpacity(0.0),
                  ],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset('assets/image/tegra_logo_icon.png',
                          width: 44, height: 44),
                      const SizedBox(height: 22),
                      ShaderMask(
                        shaderCallback: (r) => const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFB27A), StyleProjetos.laranja],
                        ).createShader(r),
                        child: Text(
                          '404',
                          style: GoogleFonts.inter(
                            fontSize: estreito ? 96 : 140,
                            fontWeight: FontWeight.w800,
                            height: 1,
                            letterSpacing: -4,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Página não encontrada',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                            fontSize: estreito ? 22 : 28,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      Text.rich(
                        TextSpan(children: [
                          const TextSpan(text: 'O endereço '),
                          TextSpan(
                            text: rota,
                            style: GoogleFonts.robotoMono(
                                color: const Color(0xFFFFB27A),
                                fontWeight: FontWeight.w500),
                          ),
                          const TextSpan(
                              text: ' não existe ou mudou de lugar. Confira o '
                                  'que foi digitado na barra de endereço.'),
                        ]),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                            fontSize: 15,
                            height: 1.55,
                            color: Colors.white.withOpacity(0.72)),
                      ),
                      const SizedBox(height: 32),
                      acao,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botão laranja da IDV com ícone (o BotaoPrincipalIdv não tem ícone).
class _BotaoIr extends StatelessWidget {
  const _BotaoIr({
    required this.rotulo,
    required this.icone,
    required this.aoTocar,
  });

  final String rotulo;
  final IconData icone;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: StyleProjetos.gradienteLaranja,
        borderRadius: BorderRadius.circular(StyleProjetos.botaoRaio),
        boxShadow: [
          BoxShadow(
            color: StyleProjetos.laranja.withOpacity(0.35),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: aoTocar,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(240, 52),
          padding: const EdgeInsets.symmetric(horizontal: 28),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(StyleProjetos.botaoRaio)),
          textStyle:
              GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        icon: FaIcon(icone, size: 15),
        label: Text(rotulo),
      ),
    );
  }
}
