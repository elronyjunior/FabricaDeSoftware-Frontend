import 'dart:typed_data';

import 'package:fabrica_software_app/models/documento_conteudo.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// =====================================================================
// PDF do documento com a mesma formatação da folha do app: fonte Inter
// (a padrão do pacote, Helvetica, nem tem acentos), azul-escuro e laranja
// da IDV, as etiquetas de tipo e versão, os rótulos em laranja, os
// marcadores laranja e as tabelas com cabeçalho azulado.
//
// Medidas: a folha do app tem 820 px com 72 de margem; a A4 tem 595 pt.
// Tudo é a medida da tela × 0,726, para o PDF sair com a mesma cara.
// =====================================================================

const double _k = 595 / 820;
double _m(double px) => px * _k;

final _azul = PdfColor.fromInt(0xFF0F1030);
final _texto = PdfColor.fromInt(0xFF2A2B3D);
final _textoSecundario = PdfColor.fromInt(0xFF6E7183);
final _laranja = PdfColor.fromInt(0xFFFF5F00);
final _laranjaSuave = PdfColor.fromInt(0xFFFFEFE5);
final _azulSuave = PdfColor.fromInt(0xFFE7E7EA);
final _cabecalhoTabela = PdfColor.fromInt(0xFFECEEF5);
final _borda = PdfColor.fromInt(0xFFDCDDE3);
final _h3 = PdfColor.fromInt(0xFF34365A);

class _Fontes {
  _Fontes(this.regular, this.semi, this.negrito);
  final pw.Font regular;
  final pw.Font semi;
  final pw.Font negrito;
}

Future<_Fontes> _carregarFontes() async {
  try {
    return _Fontes(
      await PdfGoogleFonts.interRegular(),
      await PdfGoogleFonts.interSemiBold(),
      await PdfGoogleFonts.interBold(),
    );
  } catch (_) {
    // Sem internet para baixar a Inter: Helvetica (sem alguns acentos).
    return _Fontes(
        pw.Font.helvetica(), pw.Font.helveticaBold(), pw.Font.helveticaBold());
  }
}

class _Estilos {
  _Estilos(this.f);
  final _Fontes f;

  pw.TextStyle get corpo => pw.TextStyle(
      font: f.regular,
      fontSize: _m(14.5),
      color: _texto,
      lineSpacing: _m(14.5) * 0.6);

  pw.TextStyle get tituloDocumento => pw.TextStyle(
      font: f.negrito,
      fontSize: _m(28),
      color: _azul,
      lineSpacing: _m(28) * 0.25);

  pw.TextStyle get rotulo => pw.TextStyle(
      font: f.negrito,
      fontSize: _m(11.5),
      color: _laranja,
      letterSpacing: _m(1.1));

  pw.TextStyle tituloSecao(int nivel) {
    switch (nivel < 1 ? 1 : (nivel > 3 ? 3 : nivel)) {
      case 1:
        return pw.TextStyle(
            font: f.negrito,
            fontSize: _m(22),
            color: _azul,
            lineSpacing: _m(22) * 0.35);
      case 2:
        return pw.TextStyle(
            font: f.semi,
            fontSize: _m(18),
            color: _azul,
            lineSpacing: _m(18) * 0.4);
      default:
        return pw.TextStyle(
            font: f.semi,
            fontSize: _m(15.5),
            color: _h3,
            lineSpacing: _m(15.5) * 0.45);
    }
  }
}

pw.Widget _etiqueta(String texto, PdfColor cor, PdfColor fundo, _Fontes f) =>
    pw.Container(
      padding: pw.EdgeInsets.symmetric(horizontal: _m(8), vertical: _m(3)),
      decoration: pw.BoxDecoration(
          color: fundo, borderRadius: pw.BorderRadius.circular(_m(6))),
      child: pw.Text(texto,
          style: pw.TextStyle(font: f.semi, fontSize: _m(11), color: cor)),
    );

pw.Widget _rotulo(String texto, _Estilos e) => pw.Padding(
      padding: pw.EdgeInsets.only(bottom: _m(6)),
      child: pw.Text(texto.toUpperCase(), style: e.rotulo),
    );

List<pw.Widget> _secao(SecaoDocumento secao, _Estilos e, DocumentoConteudo d) {
  final vazio = secao.titulo.trim().isEmpty;
  return [
    pw.Padding(
      padding: pw.EdgeInsets.only(
          left: _m(secao.depth * 18.0 + 14.5), top: _m(6), bottom: _m(4)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(vazio ? 'Sem título' : d.paraExibicao(secao.titulo),
              style: vazio
                  ? e.tituloSecao(secao.nivel).copyWith(color: _textoSecundario)
                  : e.tituloSecao(secao.nivel)),
          if (secao.conteudo.trim().isNotEmpty) ...[
            pw.SizedBox(height: _m(6)),
            _textoComRef(d.paraExibicao(secao.conteudo), e.corpo),
          ],
          if (secao.itens.isNotEmpty) ...[
            pw.SizedBox(height: _m(6)),
            for (final item in secao.itens)
              pw.Padding(
                padding: pw.EdgeInsets.only(left: _m(8), bottom: _m(2)),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Container(
                      width: _m(5),
                      height: _m(5),
                      margin: pw.EdgeInsets.only(top: _m(8), right: _m(10)),
                      decoration: pw.BoxDecoration(
                          color: _laranja, shape: pw.BoxShape.circle),
                    ),
                    pw.Expanded(
                        child: _textoComRef(d.paraExibicao(item), e.corpo)),
                  ],
                ),
              ),
          ],
        ],
      ),
    ),
    for (final sub in secao.subsecoes) ..._secao(sub, e, d),
  ];
}

pw.Widget _tabela(TabelaDocumento tabela, int numero, _Estilos e) {
  final colunas = tabela.cabecalhos.length;
  pw.Widget celula(String texto, {bool cabecalho = false}) => pw.Padding(
        padding: pw.EdgeInsets.all(_m(10)),
        child: pw.Text(
          texto,
          style: cabecalho
              ? pw.TextStyle(font: e.f.semi, fontSize: _m(12.5), color: _texto)
              : e.corpo
                  .copyWith(fontSize: _m(12.5), lineSpacing: _m(12.5) * 0.5),
        ),
      );
  return pw.Padding(
    padding: pw.EdgeInsets.only(bottom: _m(22)),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Legenda numerada, como na folha ("Tabela 1 — Título").
        pw.RichText(
          text: pw.TextSpan(children: [
            pw.TextSpan(
                text: 'Tabela $numero',
                style: pw.TextStyle(
                    font: e.f.negrito, fontSize: _m(14), color: _laranja)),
            if ((tabela.titulo ?? '').trim().isNotEmpty)
              pw.TextSpan(
                  text: ' — ${tabela.titulo}',
                  style: pw.TextStyle(
                      font: e.f.semi, fontSize: _m(14), color: _texto)),
          ]),
        ),
        pw.SizedBox(height: _m(10)),
        pw.Table(
          border: pw.TableBorder.all(color: _borda, width: 0.6),
          defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: _cabecalhoTabela),
              repeat: true,
              children: [
                for (final h in tabela.cabecalhos) celula(h, cabecalho: true)
              ],
            ),
            for (final linha in tabela.linhas)
              pw.TableRow(children: [
                for (var c = 0; c < colunas; c++)
                  celula(c < linha.length ? linha[c] : ''),
              ]),
          ],
        ),
      ],
    ),
  );
}

final _referencia = RegExp(r'\[Tabela (\d+|removida)\]');

/// Texto com as referências "[Tabela N]" em laranja, como na folha.
pw.Widget _textoComRef(String texto, pw.TextStyle estilo) {
  if (!texto.contains('[Tabela ')) return pw.Text(texto, style: estilo);
  final partes = <pw.TextSpan>[];
  var inicio = 0;
  for (final m in _referencia.allMatches(texto)) {
    if (m.start > inicio) {
      partes.add(pw.TextSpan(text: texto.substring(inicio, m.start)));
    }
    partes.add(pw.TextSpan(
        text: m.group(0),
        style: pw.TextStyle(color: _laranja, font: estilo.font)));
    inicio = m.end;
  }
  if (inicio < texto.length)
    partes.add(pw.TextSpan(text: texto.substring(inicio)));
  return pw.RichText(text: pw.TextSpan(style: estilo, children: partes));
}

/// Gera o PDF a partir do JSON do documento, igual à folha do app.
Future<Uint8List> construirPdfDocumento(DocumentoConteudo documento) async {
  final fontes = await _carregarFontes();
  final e = _Estilos(fontes);
  final pdf = pw.Document(
    title: documento.titulo,
    theme: pw.ThemeData.withFont(
      base: fontes.regular,
      bold: fontes.negrito,
    ),
  );

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.fromLTRB(_m(72), _m(64), _m(72), _m(60)),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: pw.EdgeInsets.only(top: _m(16)),
        child: pw.Text('${context.pageNumber} de ${context.pagesCount}',
            style: pw.TextStyle(
                font: fontes.regular,
                fontSize: _m(10.5),
                color: _textoSecundario)),
      ),
      build: (context) => [
        if ((documento.tipoDocumento ?? '').isNotEmpty ||
            (documento.versao ?? '').isNotEmpty) ...[
          pw.Row(children: [
            if ((documento.tipoDocumento ?? '').isNotEmpty)
              _etiqueta(
                  documento.tipoDocumento!, _laranja, _laranjaSuave, fontes),
            if ((documento.tipoDocumento ?? '').isNotEmpty &&
                (documento.versao ?? '').isNotEmpty)
              pw.SizedBox(width: _m(8)),
            if ((documento.versao ?? '').isNotEmpty)
              _etiqueta(
                  'Versão ${documento.versao}', _azul, _azulSuave, fontes),
          ]),
          pw.SizedBox(height: _m(14)),
        ],
        pw.Text(documento.titulo, style: e.tituloDocumento),
        pw.SizedBox(height: _m(26)),
        if ((documento.sumarioExecutivo ?? '').trim().isNotEmpty) ...[
          _rotulo('Sumário executivo', e),
          _textoComRef(
              documento.paraExibicao(documento.sumarioExecutivo!), e.corpo),
          pw.SizedBox(height: _m(22)),
        ],
        for (final secao in documento.secoes) ..._secao(secao, e, documento),
        if (documento.tabelas.isNotEmpty) ...[
          pw.SizedBox(height: _m(18)),
          for (var i = 0; i < documento.tabelas.length; i++)
            _tabela(documento.tabelas[i], i + 1, e),
        ],
        if ((documento.conclusao ?? '').trim().isNotEmpty) ...[
          pw.SizedBox(height: _m(18)),
          _rotulo('Conclusão', e),
          _textoComRef(documento.paraExibicao(documento.conclusao!), e.corpo),
        ],
      ],
    ),
  );

  return pdf.save();
}
