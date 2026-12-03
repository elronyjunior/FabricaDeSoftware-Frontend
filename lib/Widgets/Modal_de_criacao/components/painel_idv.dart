import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

// =====================================================================
// Painel de criação/edição no mesmo formato do "Novo projeto": entra pela
// direita, cabeçalho com título e X, campos claros de borda fina e rodapé
// com Cancelar + botão laranja. Usado por todos os modais de criar,
// adicionar, editar e ver (Clientes, Recursos, Tecnologias...).
// =====================================================================

Color get _borda => StyleProjetos.tinta(0x1F);

/// Tema da IDV para o conteúdo dos painéis: Inter, azul-escuro e nada com
/// sombra.
ThemeData temaIdv(ThemeData base) {
  final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(base.textTheme),
    colorScheme: base.colorScheme.copyWith(
      primary: StyleProjetos.azulEscuro,
      surfaceTint: Colors.transparent,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: forma,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: forma,
        side: BorderSide(color: StyleProjetos.tinta(0x33)),
      ),
    ),
    cardTheme:
        const CardThemeData(elevation: 0, shadowColor: Colors.transparent),
    chipTheme: base.chipTheme.copyWith(
      elevation: 0,
      pressElevation: 0,
      shadowColor: Colors.transparent,
      side: BorderSide(color: StyleProjetos.tinta(0x24)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      elevation: 0,
      hoverElevation: 0,
      focusElevation: 0,
      highlightElevation: 0,
    ),
  );
}

/// Painel lateral da IDV. Abra com `mostrarDialogo` (como qualquer modal):
/// ele mesmo se encaixa à direita e entra deslizando.
///
/// Sem [rotuloAcao] o rodapé mostra só "Fechar" (modo de visualização).
class PainelIdv extends StatelessWidget {
  const PainelIdv({
    super.key,
    required this.titulo,
    required this.child,
    this.ajuda,
    this.rotuloAcao,
    this.rotuloCancelar,
    this.aoConfirmar,
    this.carregando = false,
    this.largura = 600,
    this.aoFechar,
    this.acoesExtras = const [],
    this.abas,
    this.abaAtual = 0,
    this.aoTrocarAba,
    this.painelLateral,
  });

  final String titulo;

  /// Conteúdo do corpo (já rola sozinho).
  final Widget child;

  /// Texto do "?" ao lado do título.
  final String? ajuda;

  /// Texto do botão laranja ("Criar cliente", "Salvar alterações").
  final String? rotuloAcao;

  /// Texto do botão de fechar quando há [rotuloAcao] (padrão: "Cancelar";
  /// sem [rotuloAcao] é sempre "Fechar").
  final String? rotuloCancelar;
  final VoidCallback? aoConfirmar;

  /// Salvando: botões travados e o laranja mostra o carregamento.
  final bool carregando;

  final double largura;

  /// Padrão: fecha o painel.
  final VoidCallback? aoFechar;

  /// Botões à esquerda do rodapé (ex.: "Editar endereço").
  final List<Widget> acoesExtras;

  /// Abas abaixo do cabeçalho, como no Novo projeto (o [child] é o conteúdo
  /// da aba [abaAtual]).
  final List<String>? abas;

  /// Painel de consulta que abre à esquerda do painel principal (ex.: a
  /// lista de requisitos no "Gerar código"), como o assistente do Novo
  /// projeto. Em tela estreita ele cobre o painel principal. Use
  /// [PainelLateralIdv].
  final Widget? painelLateral;
  final int abaAtual;
  final ValueChanged<int>? aoTrocarAba;

  @override
  Widget build(BuildContext context) {
    final tela = MediaQuery.of(context).size;
    final larguraPainel = largura.clamp(0.0, tela.width - 32).toDouble();
    final fechar = aoFechar ?? () => Navigator.pop(context);

    final painel = SizedBox(
      width: larguraPainel,
      height: double.infinity,
      child: Material(
        color: StyleProjetos.superficie,
        borderRadius: BorderRadius.circular(StyleProjetos.sidebarAbertaRaio),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: temaIdv(Theme.of(context)),
          child: AvisosIdv(
            child: Column(
              children: [
                _CabecalhoPainel(
                  titulo: titulo,
                  ajuda: ajuda,
                  aoFechar: carregando ? null : fechar,
                ),
                Divider(height: 1, color: _borda),
                if (abas != null)
                  Padding(
                    // Faixa branca embaixo das abas (fora da rolagem), como no
                    // Novo projeto: o conteúdo some antes de encostar nelas.
                    padding: const EdgeInsets.fromLTRB(28, 24, 28, 8),
                    child: AbasIdv(
                      rotulos: abas!,
                      atual: abaAtual,
                      aoTocar: carregando ? null : aoTrocarAba,
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding:
                        EdgeInsets.fromLTRB(28, abas != null ? 16 : 24, 28, 28),
                    child: child,
                  ),
                ),
                Divider(height: 1, color: _borda),
                Padding(
                  // Celular: margem menor e botões que encolhem juntos.
                  padding: EdgeInsets.fromLTRB(larguraPainel < 480 ? 16 : 28,
                      16, larguraPainel < 480 ? 16 : 28, 18),
                  child: _rodape(fechar, larguraPainel),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Entra pela direita, como o painel do Novo projeto.
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          builder: (context, t, filho) => Transform.translate(
            offset: Offset(larguraPainel * 0.08 * (1 - t), 0),
            child: Opacity(opacity: t, child: filho),
          ),
          child: _comLateral(painel, larguraPainel, tela.width),
        ),
      ),
    );
  }

  Widget _comLateral(Widget painel, double larguraPainel, double larguraTela) {
    final lateral = painelLateral;
    if (lateral == null) return painel;
    const larguraLateral = 380.0;
    if (larguraTela >= larguraPainel + larguraLateral + 48) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
              width: larguraLateral, height: double.infinity, child: lateral),
          const SizedBox(width: 16),
          painel,
        ],
      );
    }
    return Stack(children: [
      painel,
      Positioned.fill(child: lateral),
    ]);
  }

  /// Botões do rodapé. Em painel estreito (celular) as ações extras
  /// (ex.: "Cadastrar novo recurso") ficam numa linha própria e Cancelar e
  /// a ação principal dividem a largura (antes encolhiam até ficar ilegíveis).
  Widget _rodape(VoidCallback fechar, double larguraPainel) {
    Widget caber(Widget w) =>
        FittedBox(fit: BoxFit.scaleDown, child: w);
    final cancelar = BotaoSecundarioIdv(
      rotulo: rotuloAcao == null ? 'Fechar' : (rotuloCancelar ?? 'Cancelar'),
      aoTocar: carregando ? null : fechar,
    );
    final principal = rotuloAcao == null
        ? null
        : BotaoPrincipalIdv(
            rotulo: rotuloAcao!,
            aoTocar: aoConfirmar,
            carregando: carregando,
          );

    if (larguraPainel < 560) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (acoesExtras.isNotEmpty) ...[
            Wrap(spacing: 8, runSpacing: 4, children: acoesExtras),
            const SizedBox(height: 10),
          ],
          Row(children: [
            Expanded(child: caber(cancelar)),
            if (principal != null) ...[
              const SizedBox(width: 12),
              Expanded(child: caber(principal)),
            ],
          ]),
        ],
      );
    }
    return Row(
      children: [
        ...acoesExtras,
        // Botões encostados à direita e encolhendo juntos se faltar espaço.
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(child: caber(cancelar)),
              if (principal != null) ...[
                const SizedBox(width: 12),
                Flexible(child: caber(principal)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CabecalhoPainel extends StatelessWidget {
  const _CabecalhoPainel(
      {required this.titulo, required this.ajuda, required this.aoFechar});

  final String titulo;
  final String? ajuda;
  final VoidCallback? aoFechar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 22, 16, 18),
      child: Row(
        children: [
          // Título e "?" ocupam o resto da linha: o X fica no canto direito.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: StyleProjetos.texto,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                if (ajuda != null) ...[
                  const SizedBox(width: 10),
                  AjudaIdv(texto: ajuda!),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Fechar',
            onPressed: aoFechar,
            icon: Icon(Icons.close, color: StyleProjetos.textoSecundario),
          ),
        ],
      ),
    );
  }
}

/// Painel de consulta ao lado do [PainelIdv] (mesmo cartão, título e X).
class PainelLateralIdv extends StatelessWidget {
  const PainelLateralIdv({
    super.key,
    required this.titulo,
    required this.aoFechar,
    required this.child,
    this.subtitulo,
  });

  final String titulo;
  final String? subtitulo;
  final VoidCallback aoFechar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, t, filho) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(24 * (1 - t), 0), child: filho),
      ),
      child: Material(
        color: StyleProjetos.superficie,
        borderRadius: BorderRadius.circular(StyleProjetos.sidebarAbertaRaio),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 12, 14),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: StyleProjetos.texto)),
                      if (subtitulo != null)
                        Text(subtitulo!,
                            style: fonteIdv(
                                tamanho: 12.5,
                                cor: StyleProjetos.textoSecundario)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Fechar',
                  onPressed: aoFechar,
                  icon: Icon(Icons.close, color: StyleProjetos.textoSecundario),
                ),
              ]),
            ),
            Divider(height: 1, color: _borda),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

final _pilula = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(StyleProjetos.botaoRaio));
TextStyle get _textoBotao =>
    GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600);

/// Botão de contorno do rodapé (Cancelar, Fechar, ações extras).
class BotaoSecundarioIdv extends StatelessWidget {
  const BotaoSecundarioIdv(
      {super.key, required this.rotulo, required this.aoTocar, this.icone});

  final String rotulo;
  final VoidCallback? aoTocar;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    final estilo = OutlinedButton.styleFrom(
      foregroundColor: StyleProjetos.texto,
      side: BorderSide(color: StyleProjetos.tinta(0x33)),
      shape: _pilula,
      minimumSize: const Size(120, 46),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      textStyle: _textoBotao,
    );
    if (icone == null) {
      return OutlinedButton(
          onPressed: aoTocar, style: estilo, child: Text(rotulo));
    }
    return OutlinedButton.icon(
      onPressed: aoTocar,
      style: estilo,
      icon: Icon(icone, size: 18),
      label: Text(rotulo),
    );
  }
}

/// Botão laranja do rodapé. [perigo] deixa vermelho (excluir).
class BotaoPrincipalIdv extends StatelessWidget {
  const BotaoPrincipalIdv({
    super.key,
    required this.rotulo,
    required this.aoTocar,
    this.carregando = false,
    this.perigo = false,
    this.icone,
  });

  final String rotulo;
  final VoidCallback? aoTocar;
  final bool carregando;
  final bool perigo;

  /// Ícone antes do rótulo (opcional).
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    // Desabilitado (sem ação e sem carregar): apagado, senão parecia ativo.
    return Opacity(
      opacity: aoTocar == null && !carregando ? 0.45 : 1,
      child: _botao(),
    );
  }

  Widget _botao() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: perigo ? null : StyleProjetos.gradienteLaranja,
        color: perigo ? CoresIdv.vermelho : null,
        borderRadius: BorderRadius.circular(StyleProjetos.botaoRaio),
      ),
      child: ElevatedButton(
        onPressed: carregando ? null : aoTocar,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          shape: _pilula,
          minimumSize: const Size(160, 46),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          textStyle: _textoBotao,
        ),
        child: carregando
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : icone == null
                ? Text(rotulo)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icone, size: 16),
                      const SizedBox(width: 10),
                      Text(rotulo),
                    ],
                  ),
      ),
    );
  }
}

/// Botão só de ícone com a mesma borda e altura do [BotaoSecundarioIdv]
/// (a dica aparece ao passar o mouse).
class BotaoIconeIdv extends StatelessWidget {
  const BotaoIconeIdv({
    super.key,
    required this.dica,
    required this.icone,
    required this.aoTocar,
    this.cor,
  });

  final String dica;
  final IconData icone;
  final VoidCallback? aoTocar;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: dica,
      child: OutlinedButton(
        onPressed: aoTocar,
        style: OutlinedButton.styleFrom(
          foregroundColor: cor ?? StyleProjetos.texto,
          side: BorderSide(color: StyleProjetos.tinta(0x33)),
          shape: _pilula,
          minimumSize: const Size(46, 46),
          fixedSize: const Size(46, 46),
          padding: EdgeInsets.zero,
        ),
        child: Icon(icone, size: 17),
      ),
    );
  }
}

/// Confirmação curta (excluir) no mesmo visual: cartão branco no centro,
/// ícone, título, texto e os dois botões.
class ConfirmacaoIdv extends StatelessWidget {
  const ConfirmacaoIdv({
    super.key,
    required this.titulo,
    required this.mensagem,
    required this.rotuloAcao,
    required this.aoConfirmar,
    this.carregando = false,
    this.perigo = true,
  });

  final String titulo;
  final String mensagem;
  final String rotuloAcao;
  final VoidCallback? aoConfirmar;
  final bool carregando;
  final bool perigo;

  @override
  Widget build(BuildContext context) {
    final cor = perigo ? CoresIdv.vermelho : StyleProjetos.laranja;
    // Celular: botões um embaixo do outro, na largura toda (lado a lado
    // estouravam a tela).
    final estreito = MediaQuery.sizeOf(context).width < 480;
    final cancelar = BotaoSecundarioIdv(
      rotulo: 'Cancelar',
      aoTocar: carregando ? null : () => Navigator.pop(context),
    );
    final confirmar = BotaoPrincipalIdv(
      rotulo: rotuloAcao,
      aoTocar: aoConfirmar,
      carregando: carregando,
      perigo: perigo,
    );
    return Dialog(
      insetPadding: estreito
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: StyleProjetos.superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StyleProjetos.sidebarAbertaRaio)),
      // Sem AvisosIdv aqui: o Stack dele se estica até a tela toda (o cartão
      // ficava do tamanho da janela). Os avisos vão para os do app.
      child: Theme(
        data: temaIdv(Theme.of(context)),
        child: SizedBox(
          width: 460,
          child: Padding(
            padding: estreito
                ? const EdgeInsets.fromLTRB(22, 24, 22, 20)
                : const EdgeInsets.fromLTRB(28, 28, 28, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: cor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                      perigo
                          ? FontAwesomeIcons.trashCan
                          : Icons.help_outline_rounded,
                      size: 19,
                      color: cor),
                ),
                const SizedBox(height: 16),
                Text(titulo,
                    style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: StyleProjetos.texto,
                        letterSpacing: -0.2)),
                const SizedBox(height: 8),
                Text(mensagem,
                    style: fonteIdv(
                        cor: StyleProjetos.textoSecundario, altura: 1.45)),
                const SizedBox(height: 26),
                if (estreito)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      confirmar,
                      const SizedBox(height: 10),
                      cancelar,
                    ],
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(child: cancelar),
                      const SizedBox(width: 12),
                      Flexible(child: confirmar),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rótulo dos campos (com * laranja nos obrigatórios).
class RotuloIdv extends StatelessWidget {
  const RotuloIdv(this.texto, {super.key, this.obrigatorio = false});
  final String texto;
  final bool obrigatorio;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text.rich(
        TextSpan(
          text: texto,
          style: GoogleFonts.inter(
              color: StyleProjetos.texto,
              fontWeight: FontWeight.w600,
              fontSize: 14),
          children: [
            if (obrigatorio)
              const TextSpan(
                  text: ' *', style: TextStyle(color: StyleProjetos.laranja)),
          ],
        ),
      ),
    );
  }
}

/// Decoração dos campos de texto da IDV (fundo claro, borda fina, laranja
/// no foco e o erro embaixo da caixa).
InputDecoration decoracaoCampoIdv(
    {String? dica, Widget? sufixo, Widget? prefixo}) {
  OutlineInputBorder borda(Color cor, [double largura = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: cor, width: largura),
      );
  return InputDecoration(
    hintText: dica,
    hintStyle: fonteIdv(cor: CoresIdv.textoSecundario),
    filled: true,
    fillColor: CoresIdv.campo,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    suffixIcon: sufixo,
    prefixIcon: prefixo,
    border: borda(CoresIdv.borda),
    enabledBorder: borda(CoresIdv.borda),
    disabledBorder: borda(CoresIdv.borda),
    focusedBorder: borda(CoresIdv.laranja, 1.5),
    errorBorder: borda(CoresIdv.vermelho),
    focusedErrorBorder: borda(CoresIdv.vermelho, 1.5),
    errorStyle: fonteIdv(tamanho: 12, cor: CoresIdv.vermelho),
  );
}

/// Campo de texto com rótulo em cima. Em [somenteLeitura] mostra o valor
/// sem editar (modo de visualização).
class CampoIdv extends StatelessWidget {
  const CampoIdv({
    super.key,
    required this.rotulo,
    this.controle,
    this.valorInicial,
    this.dica,
    this.obrigatorio = false,
    this.somenteLeitura = false,
    this.validar,
    this.teclado,
    this.linhas = 1,
    this.formatadores,
    this.sufixo,
    this.aoMudar,
    this.ocultar = false,
    this.espacoAbaixo = 18,
  });

  final String rotulo;
  final TextEditingController? controle;

  /// Valor quando não há [controle] (visualização).
  final String? valorInicial;
  final String? dica;
  final bool obrigatorio;
  final bool somenteLeitura;

  /// Validação extra (o "obrigatório" já é feito aqui).
  final String? Function(String valor)? validar;
  final TextInputType? teclado;
  final int linhas;
  final List<TextInputFormatter>? formatadores;
  final Widget? sufixo;
  final ValueChanged<String>? aoMudar;
  final bool ocultar;
  final double espacoAbaixo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: espacoAbaixo),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RotuloIdv(rotulo, obrigatorio: obrigatorio && !somenteLeitura),
          TextFormField(
            controller: controle,
            initialValue: controle == null ? (valorInicial ?? '') : null,
            readOnly: somenteLeitura,
            keyboardType: linhas > 1 ? TextInputType.multiline : teclado,
            minLines: linhas > 1 ? linhas : null,
            maxLines: linhas > 1 ? null : 1,
            obscureText: ocultar,
            inputFormatters: formatadores,
            onChanged: aoMudar,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            style: fonteIdv(),
            cursorColor: CoresIdv.azul,
            decoration: decoracaoCampoIdv(
              dica: somenteLeitura &&
                      (valorInicial ?? controle?.text ?? '').isEmpty
                  ? 'Não informado'
                  : dica,
              sufixo: sufixo,
            ),
            validator: somenteLeitura
                ? null
                : (v) {
                    final valor = (v ?? '').trim();
                    if (obrigatorio && valor.isEmpty) {
                      return 'Preencha o campo ${rotulo.toLowerCase()}';
                    }
                    if (valor.isEmpty) return null;
                    return validar?.call(valor);
                  },
          ),
        ],
      ),
    );
  }
}

/// Dois (ou mais) campos lado a lado; em painel estreito, um embaixo do
/// outro.
class LinhaCamposIdv extends StatelessWidget {
  const LinhaCamposIdv({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 440) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 16),
            Expanded(child: children[i]),
          ],
        ],
      );
    });
  }
}

/// Título de grupo de campos dentro do painel ("Endereço", "Acesso").
class SecaoIdv extends StatelessWidget {
  const SecaoIdv(this.titulo, {super.key, this.descricao});
  final String titulo;
  final String? descricao;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo,
              style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: StyleProjetos.texto)),
          if (descricao != null) ...[
            const SizedBox(height: 4),
            Text(descricao!,
                style:
                    fonteIdv(tamanho: 13, cor: StyleProjetos.textoSecundario)),
          ],
        ],
      ),
    );
  }
}

/// Barra de abas da IDV (Novo projeto, Cliente): a aba escolhida em
/// azul-escuro. Cada aba ocupa a largura proporcional ao texto, então todas
/// usam o mesmo tamanho de letra (em telas estreitas, todas diminuem juntas).
class AbasIdv extends StatelessWidget {
  const AbasIdv({
    super.key,
    required this.rotulos,
    required this.atual,
    required this.aoTocar,
  });

  final List<String> rotulos;
  final int atual;
  final ValueChanged<int>? aoTocar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: StyleProjetos.linhaHover,
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(builder: (context, c) {
        // Largura que as abas precisam com a letra cheia; se não couber,
        // a escala vale para todas (nenhuma fica menor que as outras).
        final estilo =
            GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600);
        double medir(String t) {
          final tp = TextPainter(
            text: TextSpan(text: t, style: estilo),
            textDirection: TextDirection.ltr,
            maxLines: 1,
          )..layout();
          return tp.width + 32;
        }

        final larguras = [for (final r in rotulos) medir(r)];
        final total = larguras.fold<double>(0, (a, b) => a + b);
        final escala = total > c.maxWidth ? c.maxWidth / total : 1.0;
        // Celular: encolher todas deixava a letra minúscula. Abaixo de 85%
        // as abas ficam no tamanho de leitura e rolam para o lado (a
        // escolhida aparece sozinha).
        if (escala < 0.85) {
          final chave = GlobalKey();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final ctx = chave.currentContext;
            if (ctx != null) {
              Scrollable.ensureVisible(ctx,
                  alignment: 0.5, duration: const Duration(milliseconds: 200));
            }
          });
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < rotulos.length; i++)
                  SizedBox(
                    key: i == atual ? chave : null,
                    width: larguras[i] * 14 / 15,
                    child: _Aba(
                      rotulo: rotulos[i],
                      selecionada: i == atual,
                      tamanho: 14,
                      onTap: aoTocar == null ? null : () => aoTocar!(i),
                    ),
                  ),
              ],
            ),
          );
        }
        return Row(
          children: [
            for (var i = 0; i < rotulos.length; i++)
              Expanded(
                flex: (larguras[i] * 10).round(),
                child: _Aba(
                  rotulo: rotulos[i],
                  selecionada: i == atual,
                  tamanho: 15 * escala,
                  onTap: aoTocar == null ? null : () => aoTocar!(i),
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _Aba extends StatelessWidget {
  const _Aba({
    required this.rotulo,
    required this.selecionada,
    required this.tamanho,
    required this.onTap,
  });

  final String rotulo;
  final bool selecionada;
  final double tamanho;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selecionada ? StyleProjetos.azulFundo : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            rotulo,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.clip,
            style: GoogleFonts.inter(
              fontSize: tamanho,
              fontWeight: selecionada ? FontWeight.w600 : FontWeight.w500,
              color: selecionada ? Colors.white : StyleProjetos.textoSecundario,
            ),
          ),
        ),
      ),
    );
  }
}
