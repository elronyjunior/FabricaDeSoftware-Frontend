import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/requisitos_projeto_service.dart';
import 'package:flutter/material.dart';

enum ModoRequisito { ver, editar, criar }

/// Abre o painel do requisito. Devolve true quando algo foi salvo.
Future<bool> abrirPainelRequisito(
  BuildContext context, {
  required int projetoId,
  required ModoRequisito modo,
  RequisitoDoProjeto? requisito,
  List<String?> codigosExistentes = const [],
  RequisitosProjetoService? service,
}) async {
  final salvo = await mostrarDialogo<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PainelRequisito(
      projetoId: projetoId,
      modo: modo,
      requisito: requisito,
      codigosExistentes: codigosExistentes,
      service: service,
    ),
  );
  return salvo == true;
}

/// Ver, criar ou editar um requisito do projeto (painel lateral da IDV).
/// No modo "ver", o botão "Editar requisito" troca para a edição.
class PainelRequisito extends StatefulWidget {
  const PainelRequisito({
    super.key,
    required this.projetoId,
    required this.modo,
    this.requisito,
    this.codigosExistentes = const [],
    this.service,
  });

  final int projetoId;
  final ModoRequisito modo;
  final RequisitoDoProjeto? requisito;
  /// Códigos já usados no projeto (para sugerir o próximo RF/RNF).
  final List<String?> codigosExistentes;
  final RequisitosProjetoService? service;

  @override
  State<PainelRequisito> createState() => _PainelRequisitoState();
}

class _PainelRequisitoState extends State<PainelRequisito> {
  late final _service = widget.service ?? RequisitosProjetoService();
  late ModoRequisito _modo = widget.modo;
  final _form = GlobalKey<FormState>();
  late final _codigo = TextEditingController(
      text: widget.requisito?.codigo ??
          proximoCodigoRequisito(_tipo, widget.codigosExistentes));
  bool _codigoEditado = false;
  late final _descricao =
      TextEditingController(text: widget.requisito?.descricao ?? '');
  final _observacoes = TextEditingController();
  late String _tipo = _tipoInicial();
  late String _prioridade =
      prioridadesRequisito.containsKey(widget.requisito?.prioridade)
          ? widget.requisito!.prioridade!
          : 'media';
  bool _salvando = false;
  bool _carregandoObs = false;

  bool get _vendo => _modo == ModoRequisito.ver;

  String _tipoInicial() {
    final t = widget.requisito?.tipo?.trim();
    if (t == null || t.isEmpty) return tiposRequisito.first;
    return t;
  }

  List<String> get _tipos =>
      tiposRequisito.contains(_tipo) ? tiposRequisito : [...tiposRequisito, _tipo];

  @override
  void initState() {
    super.initState();
    final r = widget.requisito;
    if (r != null) {
      _observacoes.text = r.observacoes ?? '';
      if (r.observacoes == null) _carregarObservacoes(r.requisitoId);
    }
  }

  Future<void> _carregarObservacoes(int id) async {
    setState(() => _carregandoObs = true);
    try {
      final texto = await _service.observacoes(id);
      if (mounted && _observacoes.text.isEmpty) _observacoes.text = texto ?? '';
    } catch (_) {
      // Sem observações: o campo fica vazio.
    } finally {
      if (mounted) setState(() => _carregandoObs = false);
    }
  }

  @override
  void dispose() {
    _codigo.dispose();
    _descricao.dispose();
    _observacoes.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _salvando = true);
    final obs = _observacoes.text.trim();
    try {
      if (widget.requisito == null) {
        await _service.criar(
          projetoId: widget.projetoId,
          codigo: _codigo.text.trim(),
          descricao: _descricao.text.trim(),
          tipo: _tipo,
          prioridade: _prioridade,
          observacoes: obs.isEmpty ? null : obs,
        );
      } else {
        await _service.atualizar(
          widget.requisito!,
          codigo: _codigo.text.trim(),
          descricao: _descricao.text.trim(),
          tipo: _tipo,
          prioridade: _prioridade,
          observacoes: obs.isEmpty ? null : obs,
        );
      }
      if (!mounted) return;
      avisarApp(
          widget.requisito == null ? 'Requisito criado.' : 'Requisito salvo.',
          tipo: TipoAviso.sucesso);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      avisarApp(e is ApiException && e.message.trim().isNotEmpty
          ? e.message
          : 'Não foi possível salvar o requisito.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final titulo = switch (_modo) {
      ModoRequisito.ver => widget.requisito?.codigo ?? 'Requisito',
      ModoRequisito.editar => 'Editar requisito',
      ModoRequisito.criar => 'Novo requisito',
    };
    return PainelIdv(
      titulo: titulo,
      largura: 560,
      rotuloCancelar: _vendo ? 'Fechar' : null,
      rotuloAcao: _vendo
          ? 'Editar requisito'
          : (widget.requisito == null ? 'Criar requisito' : 'Salvar alterações'),
      carregando: _salvando,
      aoConfirmar: _salvando
          ? null
          : _vendo
              ? () => setState(() => _modo = ModoRequisito.editar)
              : _salvar,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinhaCamposIdv(children: [
              CampoIdv(
                rotulo: 'Código',
                controle: _codigo,
                obrigatorio: true,
                somenteLeitura: _vendo,
                dica: 'Ex.: RF-08',
                aoMudar: (_) => _codigoEditado = true,
                validar: (v) =>
                    v.length > 50 ? 'Use no máximo 50 caracteres' : null,
              ),
              _rotulado(
                'Prioridade',
                _vendo
                    ? _valorLido(prioridadesRequisito[_prioridade]!)
                    : SelecaoIdv<String>(
                        hint: 'Prioridade',
                        valor: _prioridade,
                        itens: prioridadesRequisito.keys.toList(),
                        rotulo: (k) => prioridadesRequisito[k]!,
                        aoMudar: (v) {
                          if (v != null) setState(() => _prioridade = v);
                        },
                      ),
              ),
            ]),
            _rotulado(
              'Tipo',
              _vendo
                  ? _valorLido(_tipo)
                  : OpcoesIdv<String>(
                      opcoes: _tipos,
                      valor: _tipo,
                      aoMudar: (v) => setState(() {
                        _tipo = v;
                        // Novo requisito: o código acompanha o tipo (RF/RNF)
                        // enquanto a pessoa não escrever outro.
                        if (widget.requisito == null && !_codigoEditado) {
                          _codigo.text =
                              proximoCodigoRequisito(v, widget.codigosExistentes);
                        }
                      }),
                    ),
            ),
            CampoIdv(
              rotulo: 'Descrição',
              controle: _descricao,
              obrigatorio: true,
              somenteLeitura: _vendo,
              linhas: 4,
              dica: 'O que o sistema deve fazer ou garantir',
            ),
            CampoIdv(
              rotulo: 'Observações',
              controle: _observacoes,
              somenteLeitura: _vendo,
              linhas: 3,
              dica: _carregandoObs ? 'Carregando…' : 'Opcional',
            ),
            if (widget.requisito?.dataAprovacao != null)
              Text('Aprovado — editar não muda a aprovação.',
                  style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario)),
          ],
        ),
      ),
    );
  }

  Widget _rotulado(String rotulo, Widget campo) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [RotuloIdv(rotulo), campo],
        ),
      );

  Widget _valorLido(String texto) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: CoresIdv.campo,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CoresIdv.borda),
        ),
        child: Text(texto, style: fonteIdv()),
      );
}
