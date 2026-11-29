import 'package:fabrica_software_app/Widgets/Efeitos/ondas_de_seda.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/screens/Login/Styles/style_login.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:google_fonts/google_fonts.dart';

// =====================================================================
// Componentes das telas de entrada (login, cadastro e recuperar senha), na
// IDV: ondas de seda laranja e azul ao fundo e um card dividido em
// dois — boas-vindas em azul-escuro à esquerda, formulário à direita.
// Em telas estreitas o painel da esquerda some e a marca vai para o topo
// do formulário. Alterar algo aqui muda as três telas ao mesmo tempo.
// =====================================================================

/// Largura a partir da qual o card mostra o painel de boas-vindas.
const _larguraDividida = 760.0;

bool _dividido(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= _larguraDividida;

/// Tela inteira: ondas de seda ao fundo e o card centralizado (rola em
/// telas baixas).
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.child,
    this.boasVindas = 'Bem-vindo!',
    this.textoBoasVindas =
        'Gerencie projetos, equipes, documentos e entregas da fábrica de '
            'software em um só lugar.',
  });

  final Widget child;
  final String boasVindas;
  final String textoBoasVindas;

  @override
  Widget build(BuildContext context) {
    final dividido = _dividido(context);
    final formulario = Padding(
      padding: StyleLogin.cardPadding,
      child: Theme(data: temaIdv(Theme.of(context)), child: child),
    );

    return Scaffold(
      backgroundColor: StyleLogin.fundo,
      body: Stack(
        children: [
          const Positioned.fill(child: OndasDeSeda(fundo: StyleLogin.fundo)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxWidth: dividido
                          ? StyleLogin.cardLargura
                          : StyleLogin.formLargura),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: StyleProjetos.superficie,
                      borderRadius: BorderRadius.circular(StyleLogin.cardRaio),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.35),
                          blurRadius: 48,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: dividido
                        // Altura fixa: login, cadastro e recuperar senha
                        // ficam do mesmo tamanho (o formulário centraliza).
                        ? SizedBox(
                            height: StyleLogin.cardAltura,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _PainelBoasVindas(
                                    titulo: boasVindas,
                                    texto: textoBoasVindas,
                                  ),
                                ),
                                Expanded(
                                  child: Center(
                                    child: SingleChildScrollView(
                                        child: formulario),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : formulario,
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

/// Topo do formulário: título e uma frase curta (alinhados à esquerda, como
/// na referência). Sem o painel da esquerda, a marca aparece em cima.
class CabecalhoAuth extends StatelessWidget {
  const CabecalhoAuth(
      {super.key, required this.titulo, required this.descricao});

  final String titulo;
  final String descricao;

  /// Espaço entre os campos, igual nas três telas.
  static const espacoCampos = 10.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_dividido(context)) ...[
            const LogoTegra(),
            const SizedBox(height: 24),
          ],
          Text(titulo, style: StyleLogin.titulo),
          const SizedBox(height: 4),
          Text(descricao, style: StyleLogin.descricao),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

/// Ícone laranja da Tegra + "tegra" (azul-escuro, ou branco no painel).
class LogoTegra extends StatelessWidget {
  const LogoTegra({super.key, this.claro = false, this.tamanho = 30});

  final bool claro;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/image/tegra_logo_icon.png',
            width: tamanho * 1.25, height: tamanho * 1.25, fit: BoxFit.contain),
        const SizedBox(width: 8),
        Text(
          'tegra',
          style: GoogleFonts.inter(
            fontSize: tamanho,
            fontWeight: FontWeight.w700,
            height: 1,
            color: claro ? Colors.white : StyleProjetos.azulEscuro,
          ),
        ),
      ],
    );
  }
}

/// Lado esquerdo do card: azul-escuro com um brilho laranja, a marca, as
/// boas-vindas e o nome do sistema embaixo.
class _PainelBoasVindas extends StatelessWidget {
  const _PainelBoasVindas({required this.titulo, required this.texto});

  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C1E52), StyleProjetos.azulEscuro],
        ),
      ),
      child: Stack(
        children: [
          // Brilho laranja no canto, como o realce claro da referência.
          Positioned(
            right: -120,
            top: -140,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  StyleProjetos.laranja.withOpacity(0.35),
                  StyleProjetos.laranja.withOpacity(0),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(40, 36, 40, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LogoTegra(claro: true, tamanho: 24),
                const Spacer(),
                Text(titulo,
                    style: GoogleFonts.inter(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: Colors.white)),
                const SizedBox(height: 12),
                Text(texto,
                    style: GoogleFonts.inter(
                        fontSize: 15,
                        height: 1.5,
                        color: Colors.white.withOpacity(0.78))),
                const Spacer(),
                Text('FÁBRICA DE SOFTWARE · TEGRA',
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.4,
                        color: Colors.white.withOpacity(0.55))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Campo no padrão dos formulários do app: rótulo em cima, fundo claro,
/// borda que fica laranja no foco. Senha com o olho para mostrar/ocultar.
class CampoVidro extends StatefulWidget {
  const CampoVidro({
    super.key,
    required this.controller,
    required this.hint,
    required this.icone,
    this.oculto = false,
    this.teclado,
    this.acao,
    this.aoEnviar,
    this.autofill,
  });

  final TextEditingController controller;

  /// Vira o rótulo do campo.
  final String hint;
  final IconData icone;
  final bool oculto;
  final TextInputType? teclado;
  final TextInputAction? acao;
  final ValueChanged<String>? aoEnviar;
  final Iterable<String>? autofill;

  @override
  State<CampoVidro> createState() => _CampoVidroState();
}

class _CampoVidroState extends State<CampoVidro> {
  late bool _escondido = widget.oculto;

  OutlineInputBorder _borda(Color cor, [double largura = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: cor, width: largura),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.hint,
            style: fonteIdv(tamanho: 13.5, peso: FontWeight.w600)),
        const SizedBox(height: 5),
        TextField(
          controller: widget.controller,
          obscureText: _escondido,
          keyboardType: widget.teclado,
          textInputAction: widget.acao,
          onSubmitted: widget.aoEnviar,
          autofillHints: widget.autofill,
          style: fonteIdv(tamanho: 14.5),
          cursorColor: StyleProjetos.laranja,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: CoresIdv.campo,
            hoverColor: Colors.transparent,
            hintText: widget.oculto ? '••••••' : _dica(widget.hint),
            hintStyle: fonteIdv(tamanho: 14.5, cor: StyleProjetos.dica),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            prefixIcon: Icon(widget.icone,
                size: 18, color: StyleProjetos.textoSecundario),
            suffixIcon: !widget.oculto
                ? null
                : IconButton(
                    tooltip: _escondido ? 'Mostrar senha' : 'Ocultar senha',
                    onPressed: () => setState(() => _escondido = !_escondido),
                    icon: Icon(
                      _escondido
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 19,
                      color: StyleProjetos.textoSecundario,
                    ),
                  ),
            border: _borda(CoresIdv.borda),
            enabledBorder: _borda(CoresIdv.borda),
            focusedBorder: _borda(StyleProjetos.laranja, 1.4),
          ),
        ),
      ],
    );
  }

  static String _dica(String rotulo) => switch (rotulo.toLowerCase()) {
        'email' || 'e-mail' => 'nome@empresa.com',
        'nome' => 'Seu nome completo',
        _ => '',
      };
}

/// Botão principal: gradiente laranja da IDV, largura toda do formulário.
class BotaoLaranja extends StatelessWidget {
  const BotaoLaranja({
    super.key,
    required this.texto,
    required this.carregando,
    required this.onPressed,
  });

  final String texto;
  final bool carregando;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: StyleProjetos.gradienteLaranja,
          borderRadius: BorderRadius.circular(StyleProjetos.botaoRaio),
          boxShadow: [
            BoxShadow(
              color: StyleProjetos.laranja.withOpacity(0.28),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white70,
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(StyleProjetos.botaoRaio)),
            textStyle:
                GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          child: carregando
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
              : Text(texto),
        ),
      ),
    );
  }
}

/// "Entrar com o Google": contornado, como os botões secundários do app.
class BotaoGoogle extends StatelessWidget {
  const BotaoGoogle({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 42,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: StyleProjetos.texto,
          side: BorderSide(color: StyleProjetos.tinta(0x33)),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(StyleProjetos.botaoRaio)),
          textStyle:
              GoogleFonts.inter(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        icon: SvgPicture.asset('assets/SVG/Google_logo.svg', width: 19),
        label: const Text('Entrar com o Google'),
      ),
    );
  }
}

/// Linha – "ou" – linha.
class DivisorOu extends StatelessWidget {
  const DivisorOu({super.key});

  @override
  Widget build(BuildContext context) {
    final linha = Expanded(
      child: Divider(thickness: 1, height: 1, color: StyleProjetos.tinta(0x1F)),
    );
    return Row(
      children: [
        linha,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('ou',
              style:
                  fonteIdv(tamanho: 12.5, cor: StyleProjetos.textoSecundario)),
        ),
        linha,
      ],
    );
  }
}

/// Link em laranja (sem sublinhado, como os links do app).
class LinkSublinhado extends StatelessWidget {
  const LinkSublinhado({super.key, required this.texto, required this.onTap});

  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(texto, style: StyleLogin.link),
      ),
    );
  }
}
