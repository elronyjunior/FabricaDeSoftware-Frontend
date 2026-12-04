import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Uma ação da barra do estúdio (vira item de menu ou o botão principal).
class OpcaoEstudio {
  const OpcaoEstudio({
    required this.chave,
    required this.rotulo,
    required this.icone,
    required this.aoTocar,
    this.descricao,
    this.perigosa = false,
  });

  /// Vira a `Key` do botão (e `menu-<chave>` no item do menu).
  final String chave;
  final String rotulo;
  final IconData icone;
  final VoidCallback? aoTocar;

  /// Linha menor embaixo do rótulo, no menu.
  final String? descricao;

  /// Vermelha (excluir).
  final bool perigosa;
}

PopupMenuItem<OpcaoEstudio> _item(OpcaoEstudio o, {bool destaque = false}) {
  final cor = o.perigosa ? CoresIdv.vermelho : StyleProjetos.texto;
  return PopupMenuItem<OpcaoEstudio>(
    key: Key('menu-${o.chave}'),
    value: o,
    enabled: o.aoTocar != null,
    height: 44,
    child: Row(
      children: [
        SizedBox(
          width: 22,
          child: Icon(o.icone, size: 14, color: o.perigosa ? cor : StyleProjetos.laranja),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(o.rotulo,
                  style: fonteIdv(tamanho: 13, peso: destaque ? FontWeight.w700 : FontWeight.w600, cor: cor)),
              if (o.descricao != null)
                Text(o.descricao!, style: fonteIdv(tamanho: 11.5, cor: CoresIdv.textoSecundario)),
            ],
          ),
        ),
      ],
    ),
  );
}

// Enquanto o menu está aberto, a prévia web não pega os cliques.
void _abriuMenu() => menusAbertos.value++;
void _fechouMenu() {
  if (menusAbertos.value > 0) menusAbertos.value--;
}

ShapeBorder get _formaMenu => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: StyleProjetos.tinta(0x1F)),
    );

/// Botão com seta: a parte grande faz a primeira opção; a seta abre a lista
/// com todas (a primeira sempre no topo). Uma opção só = botão comum.
/// [soIcone] mostra só o ícone (botão de borda, como os outros da barra).
class BotaoDivididoEstudio extends StatelessWidget {
  const BotaoDivididoEstudio({
    super.key,
    required this.opcoes,
    this.carregando = false,
    this.soIcone = false,
    this.dicaSeta = 'Mais opções',
  }) : assert(opcoes.length > 0);

  final List<OpcaoEstudio> opcoes;
  final bool carregando;
  final bool soIcone;
  final String dicaSeta;

  @override
  Widget build(BuildContext context) {
    final principal = opcoes.first;
    final temSeta = opcoes.length > 1;
    final corTexto = soIcone ? StyleProjetos.texto : Colors.white;
    final raio = BorderRadius.circular(StyleProjetos.botaoRaio);

    Widget parte({required Widget child, VoidCallback? aoTocar, Key? key, required BorderRadius r}) => InkWell(
          key: key,
          onTap: carregando ? null : aoTocar,
          borderRadius: r,
          child: child,
        );

    final rotulo = carregando
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: corTexto),
          )
        : soIcone
            ? Icon(principal.icone, size: 17, color: corTexto)
            : Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(principal.icone, size: 15, color: corTexto),
                const SizedBox(width: 9),
                Text(principal.rotulo, style: fonteIdv(tamanho: 14, peso: FontWeight.w600, cor: corTexto)),
              ]);

    final esquerda = BorderRadius.horizontal(left: raio.topLeft, right: temSeta ? Radius.zero : raio.topRight);
    final corpo = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: soIcone ? principal.rotulo : (principal.descricao ?? ''),
          child: parte(
            key: Key(principal.chave),
            aoTocar: principal.aoTocar,
            r: esquerda,
            child: Container(
              height: 46,
              constraints: BoxConstraints(minWidth: soIcone ? 46 : 120),
              padding: EdgeInsets.only(left: soIcone ? 14 : 20, right: temSeta ? 10 : (soIcone ? 14 : 20)),
              alignment: Alignment.center,
              child: rotulo,
            ),
          ),
        ),
        if (temSeta) ...[
          Container(width: 1, height: 22, color: soIcone ? StyleProjetos.tinta(0x26) : Colors.white54),
          PopupMenuButton<OpcaoEstudio>(
            key: Key('seta-${principal.chave}'),
            tooltip: dicaSeta,
            enabled: !carregando,
            onOpened: _abriuMenu,
            onCanceled: _fechouMenu,
            onSelected: (o) {
              _fechouMenu();
              o.aoTocar?.call();
            },
            color: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 6,
            position: PopupMenuPosition.under,
            shape: _formaMenu,
            itemBuilder: (_) => [
              for (var i = 0; i < opcoes.length; i++) _item(opcoes[i], destaque: i == 0),
            ],
            child: SizedBox(
              height: 46,
              width: 34,
              child: Icon(FontAwesomeIcons.chevronDown, size: 11, color: corTexto),
            ),
          ),
        ],
      ],
    );

    return Opacity(
      opacity: principal.aoTocar == null && !carregando ? 0.45 : 1,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: soIcone
              ? BoxDecoration(
                  borderRadius: raio,
                  border: Border.all(color: StyleProjetos.tinta(0x33)),
                )
              : BoxDecoration(gradient: StyleProjetos.gradienteLaranja, borderRadius: raio),
          child: corpo,
        ),
      ),
    );
  }
}

/// "⋯" da barra do estúdio: as ações pouco usadas.
class MenuMaisEstudio extends StatelessWidget {
  const MenuMaisEstudio({super.key, required this.opcoes});

  final List<OpcaoEstudio> opcoes;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<OpcaoEstudio>(
      key: const Key('menu-mais-estudio'),
      tooltip: 'Mais ações',
      onOpened: _abriuMenu,
      onCanceled: _fechouMenu,
      onSelected: (o) {
        _fechouMenu();
        o.aoTocar?.call();
      },
      color: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 6,
      position: PopupMenuPosition.under,
      shape: _formaMenu,
      itemBuilder: (_) => [for (final o in opcoes) _item(o)],
      child: IgnorePointer(
        child: BotaoIconeIdv(dica: '', icone: FontAwesomeIcons.ellipsis, aoTocar: () {}),
      ),
    );
  }
}
