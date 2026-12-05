import 'package:flutter/widgets.dart';

import 'quadro_html_stub.dart'
    if (dart.library.js_interop) 'quadro_html_web.dart' as impl;

/// Mostra uma página HTML (o index.html gerado) num iframe isolado. Só
/// existe na web; nas outras plataformas devolve null.
Widget? quadroHtml(String html, {Key? key}) => impl.quadroHtml(html, key: key);

/// Mostra um site publicado (GitHub Pages) num iframe. Usado quando o código
/// precisa ser compilado (React, Flutter...) e a prévia local não roda.
Widget? quadroSite(String url, {Key? key}) => impl.quadroSite(url, key: key);
