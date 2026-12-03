import 'dart:convert';
import 'dart:typed_data';

import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/screens/Documento/components/moldura_documento.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Documento de diagrama (Mermaid já renderizado em imagem): o diagrama
/// ocupa a tela toda e começa inteiro à vista. Zoom pela barra, pela roda do
/// mouse, pinça ou duplo clique; lupa que segue o mouse (ou o dedo); e o
/// código Mermaid vai para a área de transferência pelo botão do topo.
class DiagramaMermaidView extends StatefulWidget {
  const DiagramaMermaidView({
    super.key,
    required this.nomeArquivo,
    required this.conteudo,
  });

  final String nomeArquivo;
  final Map<String, dynamic> conteudo;

  @override
  State<DiagramaMermaidView> createState() => _DiagramaMermaidViewState();
}

class _DiagramaMermaidViewState extends State<DiagramaMermaidView> {
  static const _escalaMin = 0.5;
  static const _escalaMax = 6.0;
  static const _tamanhoLupa = 190.0;

  final _controle = TransformationController();
  Size _area = Size.zero;
  bool _lupa = false;
  Offset? _posLupa;
  Uint8List? _imagem;

  @override
  void initState() {
    super.initState();
    final b64 = widget.conteudo['imagem_base64'] as String?;
    if (b64 != null) {
      try {
        _imagem = base64Decode(b64);
      } catch (_) {
        _imagem = null; // base64 corrompido: mostra a mensagem
      }
    }
    _controle.addListener(_atualizar);
  }

  void _atualizar() => setState(() {});

  @override
  void dispose() {
    _controle.removeListener(_atualizar);
    _controle.dispose();
    super.dispose();
  }

  double get _escala => _controle.value.getMaxScaleOnAxis();

  /// Zoom mantendo [foco] (centro da área, por padrão) no mesmo lugar.
  void _zoomar(double fator, {Offset? foco}) {
    final atual = _escala;
    final alvo = (atual * fator).clamp(_escalaMin, _escalaMax);
    final f = alvo / atual;
    if (f == 1) return;
    final c = foco ?? Offset(_area.width / 2, _area.height / 2);
    _controle.value = Matrix4.identity()
      ..translate(c.dx, c.dy)
      ..scale(f, f)
      ..translate(-c.dx, -c.dy)
      ..multiply(_controle.value);
  }

  void _ajustar() => _controle.value = Matrix4.identity();

  Future<void> _copiarMermaid(String mermaid) async {
    try {
      await Clipboard.setData(ClipboardData(text: mermaid));
      avisarApp('Código Mermaid copiado.', tipo: TipoAviso.sucesso);
    } catch (_) {
      avisarApp('Não foi possível copiar o código Mermaid.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final conteudo = widget.conteudo;
    final titulo = (conteudo['titulo'] as String?) ?? widget.nomeArquivo;
    final atores = (conteudo['atores'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    final mermaid = (conteudo['mermaid'] as String?)?.trim();
    final estreito = MediaQuery.sizeOf(context).width < 700;

    final copiar = mermaid == null || mermaid.isEmpty
        ? null
        : BotaoSecundarioIdv(
            key: const Key('copiar-mermaid'),
            rotulo: 'Copiar Mermaid',
            icone: FontAwesomeIcons.copy,
            aoTocar: () => _copiarMermaid(mermaid),
          );

    return MolduraDocumento(
      cabecalho: CabecalhoDocumento(
        nome: widget.nomeArquivo,
        status: Text('Diagrama · somente leitura',
            style: fonteIdv(tamanho: 12.5, cor: StyleProjetos.textoSecundario)),
      ),
      corpo: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Container(
          padding: EdgeInsets.all(estreito ? 16 : 24),
          decoration: BoxDecoration(
            color: StyleProjetos.superficie,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: StyleProjetos.azulEscuro.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: fonteIdv(tamanho: estreito ? 19 : 22, peso: FontWeight.w700)),
              const SizedBox(height: 12),
              // Elementos identificados e, ao lado, copiar o Mermaid.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (atores.isNotEmpty) ...[
                    Text('ELEMENTOS IDENTIFICADOS',
                        style: fonteIdv(
                            tamanho: 11.5, peso: FontWeight.w700, cor: StyleProjetos.laranja)),
                    for (final a in atores) TagIdv(texto: a, cor: StyleProjetos.laranja),
                  ],
                  if (copiar != null)
                    Padding(
                      padding: EdgeInsets.only(left: atores.isEmpty ? 0 : 8),
                      child: copiar,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(child: _imagem == null ? _semImagem() : _areaDiagrama(_imagem!)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _semImagem() => Center(
        child: Text('Não foi possível carregar a imagem do diagrama.',
            style: fonteIdv(tamanho: 13, cor: StyleProjetos.textoSecundario)),
      );

  Widget _areaDiagrama(Uint8List imagem) {
    return LayoutBuilder(builder: (context, c) {
      _area = Size(c.maxWidth, c.maxHeight);
      final diagrama = GestureDetector(
        onDoubleTapDown: (d) => _zoomar(2, foco: d.localPosition),
        onDoubleTap: () {},
        child: InteractiveViewer(
          transformationController: _controle,
          minScale: _escalaMin,
          maxScale: _escalaMax,
          boundaryMargin: const EdgeInsets.all(80),
          // A imagem ocupa a área (contain): o diagrama começa inteiro.
          child: SizedBox(
            width: c.maxWidth,
            height: c.maxHeight,
            child: Image.memory(
              imagem,
              key: const Key('imagem-diagrama'),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) => _semImagem(),
            ),
          ),
        ),
      );

      return Container(
        decoration: BoxDecoration(
          // Fundo claro fixo: a imagem do diagrama é desenhada sobre branco.
          color: Colors.white,
          border: Border.all(color: StyleProjetos.tinta(0x1F)),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: _lupa
                  ? MouseRegion(
                      cursor: SystemMouseCursors.none,
                      onHover: (e) => setState(() => _posLupa = e.localPosition),
                      onExit: (_) => setState(() => _posLupa = null),
                      child: Listener(
                        // No toque, a lupa segue o dedo.
                        onPointerDown: (e) => setState(() => _posLupa = e.localPosition),
                        onPointerMove: (e) => setState(() => _posLupa = e.localPosition),
                        child: diagrama,
                      ),
                    )
                  : diagrama,
            ),
            if (_lupa && _posLupa != null)
              Positioned(
                left: _posLupa!.dx - _tamanhoLupa / 2,
                top: _posLupa!.dy - _tamanhoLupa / 2,
                child: IgnorePointer(
                  child: RawMagnifier(
                    key: const Key('lupa-diagrama'),
                    size: const Size(_tamanhoLupa, _tamanhoLupa),
                    magnificationScale: 2.5,
                    decoration: const MagnifierDecoration(
                      shape: CircleBorder(
                        side: BorderSide(color: StyleProjetos.laranja, width: 3),
                      ),
                      shadows: [
                        BoxShadow(color: Color(0x40000000), blurRadius: 16, offset: Offset(0, 6)),
                      ],
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 12,
              bottom: 12,
              child: _BarraZoom(
                escala: _escala,
                lupa: _lupa,
                aoMenos: _escala > _escalaMin + 0.01 ? () => _zoomar(1 / 1.25) : null,
                aoMais: _escala < _escalaMax - 0.01 ? () => _zoomar(1.25) : null,
                aoAjustar: _ajustar,
                aoLupa: () => setState(() {
                  _lupa = !_lupa;
                  _posLupa = null;
                }),
              ),
            ),
            if (_escala <= 1.01 && !_lupa && c.maxWidth >= 560)
              Positioned(
                left: 12,
                bottom: 14,
                child: IgnorePointer(
                  child: Text('Role ou dê dois cliques para aproximar',
                      style: fonteIdv(tamanho: 11.5, cor: const Color(0xFF6B6D85))),
                ),
              ),
          ],
        ),
      );
    });
  }
}

/// Controles do diagrama: diminuir, %, aumentar, ajustar à tela e lupa.
class _BarraZoom extends StatelessWidget {
  const _BarraZoom({
    required this.escala,
    required this.lupa,
    required this.aoMenos,
    required this.aoMais,
    required this.aoAjustar,
    required this.aoLupa,
  });

  final double escala;
  final bool lupa;
  final VoidCallback? aoMenos;
  final VoidCallback? aoMais;
  final VoidCallback aoAjustar;
  final VoidCallback aoLupa;

  @override
  Widget build(BuildContext context) {
    // Cores fixas: a barra fica sobre o fundo branco do diagrama.
    const tinta = Color(0xFF0F1030);
    Widget botao(IconData icone, String dica, VoidCallback? aoTocar,
            {bool ativo = false, Key? key}) =>
        Tooltip(
          message: dica,
          child: Material(
            color: ativo ? CoresIdv.laranjaSuave : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              key: key,
              borderRadius: BorderRadius.circular(10),
              onTap: aoTocar,
              child: SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: FaIcon(icone,
                      size: 14,
                      color: aoTocar == null
                          ? tinta.withValues(alpha: 0.3)
                          : ativo
                              ? StyleProjetos.laranja
                              : tinta),
                ),
              ),
            ),
          ),
        );
    Widget divisoria() => Container(
        width: 1, height: 20, margin: const EdgeInsets.symmetric(horizontal: 4), color: const Color(0x1F0F1030));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x1F0F1030)),
        boxShadow: const [BoxShadow(color: Color(0x1F0F1030), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          botao(FontAwesomeIcons.minus, 'Diminuir', aoMenos, key: const Key('zoom-menos')),
          SizedBox(
            width: 48,
            child: Text('${(escala * 100).round()}%',
                key: const Key('zoom-porcentagem'),
                textAlign: TextAlign.center,
                style: fonteIdv(tamanho: 12.5, peso: FontWeight.w600, cor: tinta)),
          ),
          botao(FontAwesomeIcons.plus, 'Aumentar', aoMais, key: const Key('zoom-mais')),
          divisoria(),
          botao(FontAwesomeIcons.expand, 'Ajustar à tela', aoAjustar, key: const Key('zoom-ajustar')),
          botao(FontAwesomeIcons.magnifyingGlass, lupa ? 'Desligar lupa' : 'Lupa', aoLupa,
              ativo: lupa, key: const Key('zoom-lupa')),
        ],
      ),
    );
  }
}
