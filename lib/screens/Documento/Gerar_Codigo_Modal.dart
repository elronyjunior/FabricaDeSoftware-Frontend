// ignore_for_file: file_names

import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/screens/Documento/components/Tag_Tipo_Documento.dart';
import 'package:fabrica_software_app/services/codigo_service.dart';
import 'package:fabrica_software_app/utils/cancelamento_polling.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';
import 'package:fabrica_software_app/utils/mensagem_erro.dart';
import 'package:flutter/material.dart';

const _corPrimaria = Color(0xFF8B5CF6);
const int _limiteInstrucoes = 2000;

enum _Fase { formulario, gerando, sucesso }

/// Modal "Gerar Código com IA".
///
/// Fluxo: carrega o contexto do projeto (stack, requisitos, documentos fonte)
/// -> o usuário escolhe as fontes e dá instruções extras -> gera (job
/// assíncrono de 5 a 15 min, com barra de progresso) -> resumo + "Abrir
/// código".
///
/// Fechar o modal NÃO cancela o job no servidor: ao reabrir e clicar em
/// "Gerar código", o backend responde 409 com o jobId da geração ativa e o
/// modal se reanexa a ela (sem mostrar erro).
///
/// Resultado do pop: o [DocumentoGerado] quando o usuário toca em "Abrir
/// código"; null nos demais casos. [onSuccess] é chamado assim que o código
/// é gerado (para recarregar a lista de documentos).
class ModalGerarCodigoIA extends StatefulWidget {
  final int projetoId;
  final VoidCallback? onSuccess;

  /// Injetável para testes; o padrão é o serviço HTTP.
  final CodigoApi? service;

  const ModalGerarCodigoIA({
    super.key,
    required this.projetoId,
    this.onSuccess,
    this.service,
  });

  @override
  State<ModalGerarCodigoIA> createState() => _ModalGerarCodigoIAState();
}

class _ModalGerarCodigoIAState extends State<ModalGerarCodigoIA> {
  late final CodigoApi _service = widget.service ?? CodigoService();
  final _instrucoesController = TextEditingController();
  final _cancelamento = CancelamentoPolling();

  // Contexto do projeto
  bool _carregandoContexto = true;
  String? _erroContexto;
  ContextoCodigo? _contexto;
  final Set<int> _documentosSelecionados = <int>{};

  // Geração
  _Fase _fase = _Fase.formulario;
  StatusGeracaoCodigo? _status;
  bool _reanexado = false;
  String? _erroGeracao;
  ResultadoGeracaoCodigo? _resultado;

  bool get _gerando => _fase == _Fase.gerando;

  bool get _podeGerar => _contexto != null && !_carregandoContexto && _erroContexto == null && !_gerando;

  @override
  void initState() {
    super.initState();
    _carregarContexto();
  }

  @override
  void dispose() {
    // Interrompe o polling e descarta o timer pendente. O job continua no
    // servidor; um novo "Gerar código" reanexa a ele (409).
    _cancelamento.cancelar();
    _instrucoesController.dispose();
    super.dispose();
  }

  Future<void> _carregarContexto() async {
    setState(() {
      _carregandoContexto = true;
      _erroContexto = null;
    });

    try {
      final contexto = await _service.getContextoCodigo(widget.projetoId);
      if (!mounted) return;
      setState(() {
        _contexto = contexto;
        _documentosSelecionados
          ..clear()
          ..addAll(contexto.idsSelecionadosPadrao);
        _carregandoContexto = false;
      });
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _erroContexto = mensagemDeErro(erro, padrao: 'Não foi possível carregar os dados do projeto.');
        _carregandoContexto = false;
      });
    }
  }

  Future<void> _gerar() async {
    final contexto = _contexto;
    if (contexto == null || _gerando) return;

    setState(() {
      _fase = _Fase.gerando;
      _status = null;
      _reanexado = false;
      _erroGeracao = null;
    });

    try {
      final resultado = await _service.gerarCodigo(
        projetoId: widget.projetoId,
        instrucoesExtras: _instrucoesController.text,
        documentosIds: [
          for (final doc in contexto.documentos)
            if (_documentosSelecionados.contains(doc.id)) doc.id,
        ],
        cancelamento: _cancelamento,
        onIniciado: (jobId, reanexado) {
          if (!mounted) return;
          setState(() => _reanexado = reanexado);
        },
        onProgress: (status) {
          if (!mounted) return;
          setState(() => _status = status);
        },
      );

      if (!mounted) return;
      setState(() {
        _resultado = resultado;
        _fase = _Fase.sucesso;
      });
      widget.onSuccess?.call();
    } on GeracaoCanceladaException {
      return; // modal fechado: o job segue no servidor
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _erroGeracao = mensagemDeErro(erro, padrao: 'Não foi possível gerar o código. Tente novamente.');
        _fase = _Fase.formulario;
      });
    }
  }

  void _fechar() => Navigator.of(context).pop();

  void _abrirCodigo() => Navigator.of(context).pop(_resultado?.documento);

  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final estreito = tamanho.width < 600;
    final margemHorizontal = estreito ? 16.0 : 24.0;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: EdgeInsets.symmetric(horizontal: estreito ? 12 : 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 680, maxHeight: tamanho.height * 0.9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCabecalho(margemHorizontal),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(margemHorizontal, 20, margemHorizontal, 16),
                child: _buildCorpo(),
              ),
            ),
            _buildRodape(margemHorizontal),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- Cabeçalho

  Widget _buildCabecalho(double margemHorizontal) {
    return Container(
      padding: EdgeInsets.fromLTRB(margemHorizontal, 22, 12, 18),
      decoration: BoxDecoration(
        color: _corPrimaria.withValues(alpha: 0.06),
        border: Border(bottom: BorderSide(color: _corPrimaria.withValues(alpha: 0.12))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _corPrimaria.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.code, color: _corPrimaria, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gerar Código com IA', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 2),
                Text(
                  'A IA planeja a arquitetura e gera os arquivos do projeto',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Fechar',
            onPressed: _fechar,
            icon: const Icon(Icons.close),
            color: Colors.grey.shade600,
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------- Corpo

  Widget _buildCorpo() {
    if (_carregandoContexto) return _buildCarregandoContexto();
    if (_erroContexto != null) return _buildErroContexto();
    if (_fase == _Fase.sucesso) return _buildSucesso();
    return _buildFormulario();
  }

  Widget _buildCarregandoContexto() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: _corPrimaria),
            SizedBox(height: 16),
            Text('Carregando dados do projeto…', style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildErroContexto() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCaixa(
          tipo: _TipoCaixa.erro,
          icone: Icons.error_outline,
          texto: _erroContexto!,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _carregarContexto,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Tentar de novo'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _corPrimaria,
              side: const BorderSide(color: _corPrimaria),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFormulario() {
    final contexto = _contexto!;

    return AnimatedOpacity(
      opacity: _gerando ? 0.45 : 1,
      duration: const Duration(milliseconds: 200),
      child: IgnorePointer(
        ignoring: _gerando,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // O erro da geração vai NO TOPO: o formulário é longo e o corpo
            // rola, então um erro no fim ficaria escondido depois de minutos
            // de espera. O texto vem do backend (ex.: "O limite de uso da
            // API da Claude foi atingido (...)") e é mostrado como está.
            if (_erroGeracao != null) ...[
              _buildCaixa(
                key: const Key('erro-geracao'),
                tipo: _TipoCaixa.erro,
                icone: Icons.error_outline,
                texto: _erroGeracao!,
              ),
              const SizedBox(height: 20),
            ],
            _buildLabel('Stack do projeto'),
            const SizedBox(height: 8),
            if (contexto.semTecnologias)
              _buildCaixa(
                key: const Key('aviso-sem-stack'),
                tipo: _TipoCaixa.aviso,
                icone: Icons.warning_amber_rounded,
                texto: 'Nenhuma tecnologia cadastrada: a IA vai escolher a stack, mas o resultado costuma ser '
                    'melhor com a stack definida.',
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: contexto.tecnologias.map(_buildChipTecnologia).toList(),
              ),
            const SizedBox(height: 20),
            _buildLabel('Requisitos'),
            const SizedBox(height: 8),
            _buildRequisitos(contexto.requisitosTotal),
            const SizedBox(height: 20),
            _buildLabel('Documentos usados como fonte'),
            const SizedBox(height: 6),
            _buildDocumentosFonte(contexto.documentos),
            const SizedBox(height: 20),
            _buildLabel('Instruções extras (opcional)'),
            const SizedBox(height: 8),
            TextField(
              key: const Key('instrucoes-extras'),
              controller: _instrucoesController,
              minLines: 3,
              maxLines: 4,
              maxLength: _limiteInstrucoes,
              decoration: _inputDecoration(
                'Ex.: usar TypeScript, incluir testes unitários, seguir arquitetura hexagonal…',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String texto) {
    return Text(
      texto,
      style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey, fontSize: 13),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF7F7FB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _corPrimaria, width: 1.6),
      ),
    );
  }

  Widget _buildChipTecnologia(TecnologiaContexto tecnologia) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _corPrimaria.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _corPrimaria.withValues(alpha: 0.2)),
      ),
      child: Text(
        tecnologia.nome,
        style: const TextStyle(color: _corPrimaria, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
    final categoria = tecnologia.categoria;
    return categoria == null ? chip : Tooltip(message: categoria, child: chip);
  }

  Widget _buildRequisitos(int total) {
    final texto = switch (total) {
      0 => 'Nenhum requisito cadastrado: sem requisitos, o código gerado tende a ser mais genérico.',
      1 => '1 requisito cadastrado será enviado à IA.',
      _ => '$total requisitos cadastrados serão enviados à IA.',
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.checklist_rounded, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            key: const Key('contagem-requisitos'),
            style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentosFonte(List<DocumentoFonteContexto> documentos) {
    if (documentos.isEmpty) {
      return Text(
        'Nenhum documento do projeto disponível como fonte (API, Modelagem, Arquitetura, Casos de Uso ou '
        'Código). A IA usará apenas os requisitos e a stack.',
        style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
      );
    }

    return Column(
      children: [
        for (final doc in documentos)
          CheckboxListTile(
            key: Key('fonte-${doc.id}'),
            value: _documentosSelecionados.contains(doc.id),
            onChanged: (marcado) => setState(() {
              if (marcado == true) {
                _documentosSelecionados.add(doc.id);
              } else {
                _documentosSelecionados.remove(doc.id);
              }
            }),
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: _corPrimaria,
            title: Text(
              doc.titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TagTipoDocumento(tipo: doc.tipo),
                  Text(formatarData(doc.dataCriacao), style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSucesso() {
    final resumo = _resultado?.resumo ?? const ResumoGeracao();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
          child: Icon(Icons.check_circle_outline, color: Colors.green.shade600, size: 40),
        ),
        const SizedBox(height: 12),
        const Text('Código gerado!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text(
          resumo.texto,
          key: const Key('resumo-geracao'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14),
        ),
        if (resumo.arquivosComProblema > 0) ...[
          const SizedBox(height: 14),
          _buildCaixa(
            tipo: _TipoCaixa.aviso,
            icone: Icons.warning_amber_rounded,
            texto: 'Alguns arquivos foram gerados com problema (truncados ou com falha). '
                'Eles aparecem marcados na visualização do código.',
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }

  // ------------------------------------------------------------------- Rodapé

  Widget _buildRodape(double margemHorizontal) {
    return Container(
      padding: EdgeInsets.fromLTRB(margemHorizontal, 14, margemHorizontal, 18),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.grey.shade200))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_gerando) ...[
            _buildProgresso(),
            const SizedBox(height: 12),
          ],
          _buildAvisoFixo(),
          const SizedBox(height: 14),
          _buildBotoes(),
        ],
      ),
    );
  }

  Widget _buildAvisoFixo() {
    final texto = _fase == _Fase.sucesso
        ? 'Código gerado por IA: revise antes de usar.'
        : 'Código gerado por IA: revise antes de usar. Pode levar de 5 a 15 minutos.';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            key: const Key('aviso-ia'),
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ),
      ],
    );
  }

  Widget _buildBotoes() {
    final List<Widget> botoes;

    if (_fase == _Fase.sucesso) {
      botoes = [
        TextButton(
          onPressed: _fechar,
          child: const Text('Fechar', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton.icon(
          onPressed: _resultado?.documento?.id != null ? _abrirCodigo : null,
          icon: const Icon(Icons.code, size: 18),
          label: const Text('Abrir código'),
          style: _estiloBotaoPrimario(),
        ),
      ];
    } else if (_gerando) {
      botoes = [
        TextButton(
          onPressed: _fechar,
          child: const Text('Fechar janela', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton.icon(
          onPressed: null,
          icon: const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
          ),
          label: const Text('Gerando...'),
          style: _estiloBotaoPrimario(),
        ),
      ];
    } else {
      botoes = [
        TextButton(
          onPressed: _fechar,
          child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton.icon(
          onPressed: _podeGerar ? _gerar : null,
          icon: Icon(_erroGeracao != null ? Icons.refresh : Icons.code, size: 18),
          label: Text(_erroGeracao != null ? 'Tentar de novo' : 'Gerar código'),
          style: _estiloBotaoPrimario(),
        ),
      ];
    }

    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: botoes,
    );
  }

  ButtonStyle _estiloBotaoPrimario() {
    return ElevatedButton.styleFrom(
      backgroundColor: _corPrimaria,
      foregroundColor: Colors.white,
      disabledBackgroundColor: _corPrimaria.withValues(alpha: 0.6),
      disabledForegroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
  }

  Widget _buildProgresso() {
    final status = _status;
    final fracao = status?.fracao;
    final rotulo = status != null ? status.rotulo : rotuloEtapaGeracao(null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_reanexado) ...[
          _buildCaixa(
            key: const Key('aviso-reanexado'),
            tipo: _TipoCaixa.info,
            icone: Icons.sync,
            texto: 'Já havia uma geração em andamento para este projeto: acompanhando o progresso dela. '
                'As opções desta janela não foram aplicadas a ela.',
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                rotulo,
                key: const Key('rotulo-progresso'),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (fracao != null) ...[
              const SizedBox(width: 8),
              Text(
                '${(fracao * 100).round()}%',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _corPrimaria),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          // Determinada (arquivos concluídos / total) quando o plano já
          // existe; indeterminada antes disso.
          child: fracao == null
              ? LinearProgressIndicator(
                  key: const Key('barra-progresso'),
                  minHeight: 8,
                  backgroundColor: _corPrimaria.withValues(alpha: 0.12),
                  color: _corPrimaria,
                )
              : TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: fracao),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOut,
                  builder: (context, valor, _) => LinearProgressIndicator(
                    key: const Key('barra-progresso'),
                    value: valor,
                    minHeight: 8,
                    backgroundColor: _corPrimaria.withValues(alpha: 0.12),
                    color: _corPrimaria,
                  ),
                ),
        ),
        const SizedBox(height: 8),
        Text(
          'Você pode fechar esta janela: a geração continua no servidor. Para voltar a acompanhá-la, '
          'abra “Gerar Código com IA” e clique em “Gerar código”.',
          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------- Caixas

  Widget _buildCaixa({
    Key? key,
    required _TipoCaixa tipo,
    required IconData icone,
    required String texto,
  }) {
    final cores = switch (tipo) {
      _TipoCaixa.aviso => (fundo: const Color(0xFFFFFBEB), borda: const Color(0xFFFDE68A), texto: const Color(0xFF92400E)),
      _TipoCaixa.erro => (fundo: const Color(0xFFFEF2F2), borda: const Color(0xFFFECACA), texto: const Color(0xFF991B1B)),
      _TipoCaixa.info => (
          fundo: _corPrimaria.withValues(alpha: 0.06),
          borda: _corPrimaria.withValues(alpha: 0.2),
          texto: const Color(0xFF5B21B6),
        ),
    };

    return Container(
      key: key,
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cores.fundo,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cores.borda),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 18, color: cores.texto),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto, style: TextStyle(fontSize: 12.5, color: cores.texto, height: 1.35)),
          ),
        ],
      ),
    );
  }
}

enum _TipoCaixa { aviso, erro, info }
