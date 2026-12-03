import 'package:fabrica_software_app/models/documento.dart';
import 'package:fabrica_software_app/screens/Documento/components/moldura_documento.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/aba_codigo_projeto.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Estúdio de código do projeto (botão "Entrar no estúdio" ao lado de
/// "Editar projeto"): o código gerado na tela toda, com as opções dentro
/// (versões, gerar nova versão, excluir, publicar, ver site, prévia web) e o
/// assistente de IA, que refatora o código a pedido.
///
/// As versões vêm da tela do projeto: depois de gerar ou excluir, ela
/// recarrega e o estúdio lê a lista de novo. Sem nenhuma versão (excluiu a
/// última), o estúdio fecha.
class EstudioCodigoScreen extends StatefulWidget {
  const EstudioCodigoScreen({
    super.key,
    required this.nomeProjeto,
    required this.versoes,
    required this.recarregar,
    required this.aoGerar,
    required this.aoExcluir,
    this.versaoInicial,
    this.tipoProjeto,
    this.aceitaPages = false,
  });

  final String nomeProjeto;

  /// Versões atuais (mais recente primeiro), lidas da tela do projeto.
  final List<Documento> Function() versoes;

  /// Recarrega os documentos do projeto.
  final Future<void> Function() recarregar;

  /// Abre o "Gerar código"; devolve o id da versão nova (ou null).
  final Future<int?> Function() aoGerar;

  /// Confirma e exclui a versão.
  final Future<void> Function(Documento) aoExcluir;

  final int? versaoInicial;
  final String? tipoProjeto;
  final bool aceitaPages;

  @override
  State<EstudioCodigoScreen> createState() => _EstudioCodigoScreenState();
}

class _EstudioCodigoScreenState extends State<EstudioCodigoScreen> {
  late List<Documento> _versoes;
  int? _aberta;

  @override
  void initState() {
    super.initState();
    _versoes = widget.versoes();
    _aberta = widget.versaoInicial;
  }

  Documento? get _selecionada {
    for (final d in _versoes) {
      if (d.id == _aberta) return d;
    }
    return _versoes.isEmpty ? null : _versoes.first;
  }

  Future<void> _atualizar({int? abrir}) async {
    await widget.recarregar();
    if (!mounted) return;
    setState(() {
      _versoes = widget.versoes();
      if (abrir != null) _aberta = abrir;
    });
    if (_versoes.isEmpty) Navigator.of(context).maybePop();
  }

  Future<void> _gerar() async {
    final id = await widget.aoGerar();
    if (mounted) await _atualizar(abrir: id);
  }

  Future<void> _excluir(Documento d) async {
    await widget.aoExcluir(d);
    if (mounted) await _atualizar();
  }

  @override
  Widget build(BuildContext context) {
    return MolduraDocumento(
      // O fim do estúdio fica na altura do fim do menu lateral.
      alinharComMenu: true,
      cabecalho: CabecalhoDocumento(
        nome: 'Estúdio · ${widget.nomeProjeto}',
        icone: FontAwesomeIcons.code,
      ),
      corpo: AbaCodigoProjeto(
        key: const Key('estudio-codigo'),
        versoes: _versoes,
        selecionado: _selecionada,
        nomeProjeto: widget.nomeProjeto,
        aoSelecionar: (d) => setState(() => _aberta = d.id),
        aoGerar: _gerar,
        aoExcluir: _excluir,
        aoPublicar: () => widget.recarregar(),
        aceitaPages: widget.aceitaPages,
        tipoProjeto: widget.tipoProjeto,
        // A refatoração salva uma versão nova: o estúdio passa a mostrá-la.
        aoNovaVersao: (id) => _atualizar(abrir: id),
      ),
    );
  }
}
