import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// iframe com `srcdoc` e `sandbox` (o código gerado roda isolado do app:
/// sem acesso ao token, aos cookies nem à página principal).
Widget? quadroHtml(String html, {Key? key}) => _QuadroHtml(key: key, html: html);

/// iframe com `src` para o site no GitHub Pages (outra origem: continua sem
/// acesso ao token, aos cookies nem à página do app).
Widget? quadroSite(String url, {Key? key}) => _QuadroHtml(key: key, url: url);

class _QuadroHtml extends StatefulWidget {
  const _QuadroHtml({super.key, this.html, this.url});
  final String? html;
  final String? url;

  @override
  State<_QuadroHtml> createState() => _QuadroHtmlState();
}

class _QuadroHtmlState extends State<_QuadroHtml> {
  web.HTMLIFrameElement? _quadro;

  @override
  void initState() {
    super.initState();
    menuLateralAberto.addListener(_mostrarOuEsconder);
    dialogosAbertos.addListener(_mostrarOuEsconder);
    menusAbertos.addListener(_mostrarOuEsconder);
  }

  @override
  void dispose() {
    menuLateralAberto.removeListener(_mostrarOuEsconder);
    dialogosAbertos.removeListener(_mostrarOuEsconder);
    menusAbertos.removeListener(_mostrarOuEsconder);
    super.dispose();
  }

  /// O vidro do menu lateral não desfoca o iframe (é HTML de verdade, fora
  /// do desenho do Flutter): enquanto o menu está aberto a prévia some. Só
  /// pelo CSS, para o iframe não recarregar nem perder o que foi digitado.
  void _mostrarOuEsconder() {
    _quadro?.style.visibility = menuLateralAberto.value || dialogosAbertos.value > 0 ? 'hidden' : 'visible';
    // Menu suspenso por cima: o clique vai para o menu, não para o site.
    _quadro?.style.pointerEvents = menusAbertos.value > 0 ? 'none' : 'auto';
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (elemento) {
        final quadro = elemento as web.HTMLIFrameElement;
        final url = widget.url;
        if (url != null) {
          // O site publicado é de outra origem (github.io): ele precisa da
          // própria origem para carregar os arquivos e o localStorage.
          quadro.setAttribute('sandbox', 'allow-scripts allow-forms allow-same-origin allow-popups');
          quadro.setAttribute('src', url);
        } else {
          quadro.setAttribute('sandbox', 'allow-scripts allow-forms');
          quadro.setAttribute('srcdoc', widget.html ?? '');
        }
        quadro.style
          ..border = '0'
          ..width = '100%'
          ..height = '100%'
          ..backgroundColor = '#ffffff';
        _quadro = quadro;
        _mostrarOuEsconder();
      },
    );
  }
}
