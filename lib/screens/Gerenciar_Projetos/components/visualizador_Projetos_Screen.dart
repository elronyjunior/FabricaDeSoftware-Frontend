import 'package:fabrica_software_app/config/tema_app.dart';
import 'package:fabrica_software_app/Widgets/Barra_lateral/Barra_Lateral.dart';
import 'package:fabrica_software_app/Widgets/Layout_principal/layout_principal.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/Modal_novo_projeto.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/documento.dart';
import 'package:fabrica_software_app/models/enums.dart';
import 'package:fabrica_software_app/models/projeto.dart';
import 'package:fabrica_software_app/models/recurso.dart';
import 'package:fabrica_software_app/models/recurso_projeto.dart';
import 'package:fabrica_software_app/models/teste.dart';
import 'package:fabrica_software_app/models/treinamento.dart';
import 'package:fabrica_software_app/providers/projetos_provider.dart';
import 'package:fabrica_software_app/screens/Documento/Criar_Doc_Modal.dart';
import 'package:fabrica_software_app/screens/Documento/Gerar_Codigo_Modal.dart';
import 'package:fabrica_software_app/screens/Documento/Refatorar_Codigo_Screen.dart';
import 'package:fabrica_software_app/screens/Documento/Visualizar_Documento_Screen.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/aba_codigo_projeto.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/escala_design.dart';
import 'package:fabrica_software_app/screens/Recursos/recursos_do_projeto.dart';
import 'package:fabrica_software_app/screens/Relatorio/components/pecas_relatorio.dart';
import 'package:fabrica_software_app/screens/Tests/Teste_modal.dart';
import 'package:fabrica_software_app/screens/Treinamentos/ControlePresencaScreen.dart';
import 'package:fabrica_software_app/screens/Treinamentos/ModalCriarTreinamento.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/casos_uso_service.dart';
import 'package:fabrica_software_app/services/requisitos_projeto_service.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/components/painel_requisito.dart';
import 'package:fabrica_software_app/services/documentos_service.dart';
import 'package:fabrica_software_app/services/projeto_service.dart';
import 'package:fabrica_software_app/services/recurso_projeto_service.dart';
import 'package:fabrica_software_app/services/recursos_service.dart';
import 'package:fabrica_software_app/services/teste_service.dart';
import 'package:fabrica_software_app/services/treinamento_service.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';

// =====================================================================
// Visualizar projeto: o mesmo modelo de Relatórios (abas sublinhadas,
// indicadores e painéis), só com dados reais do projeto.
// =====================================================================

enum _Aba {
  resumo('Resumo'),
  requisitos('Requisitos'),
  tecnologias('Tecnologias'),
  recursos('Recursos'),
  testes('Testes'),
  artefatos('Artefatos'),
  codigo('Código'),
  treinamentos('Treinamentos');

  const _Aba(this.rotulo);
  final String rotulo;
}

class VisualizarProjetoScreen extends StatefulWidget {
  final Projeto projeto;

  const VisualizarProjetoScreen({super.key, required this.projeto});

  @override
  State<VisualizarProjetoScreen> createState() =>
      _VisualizarProjetoScreenState();
}

class _VisualizarProjetoScreenState extends State<VisualizarProjetoScreen> {
  _Aba _aba = _Aba.resumo;
  bool _carregando = true;

  List<RecursoProjeto> _vinculos = [];
  Map<int, Recurso> _recursos = {};
  List<Teste> _testes = [];
  List<Documento> _documentos = [];
  // Versão aberta na aba "Código" (null = a mais recente).
  int? _codigoId;
  List<Treinamento> _treinamentos = [];
  // Linhas cruas das rotas /requisitos-projeto/projeto/:id e
  // /tecnologias-projeto/projeto/:id (só leitura, não há model para elas).
  List<Map<String, dynamic>> _requisitos = [];
  List<Map<String, dynamic>> _tecnologias = [];

  /// Os requisitos mudaram depois do diagrama de casos de uso (fica
  /// guardado no navegador até o diagrama ser atualizado).
  bool _requisitosAlterados = false;
  bool _atualizandoCasos = false;

  /// Listas que não carregaram (mostra o aviso na aba delas).
  final Set<_Aba> _falhas = {};

  // Cópia do projeto que é recarregada do back depois de editar (antes era
  // sempre o snapshot de widget.projeto e o cabeçalho/resumo ficavam velhos).
  late Projeto _projeto = widget.projeto;
  Projeto get p => _projeto;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final id = p.id;
    if (id == null) {
      setState(() => _carregando = false);
      return;
    }
    setState(() {
      _carregando = true;
      _falhas.clear();
    });

    Future<T?> pegar<T>(_Aba aba, Future<T> Function() f) async {
      try {
        return await f();
      } catch (_) {
        _falhas.add(aba);
        return null;
      }
    }

    final r = await Future.wait([
      // A rota /recursos-projeto/projeto/:id devolve só os dados do recurso
      // (sem os do vínculo); a lista geral traz tudo e é filtrada aqui, como
      // no painel "Recursos do projeto".
      pegar(_Aba.recursos, () => RecursoProjetoService().getRecursosProjeto()),
      pegar(_Aba.recursos, () => RecursosService.instance.listarRecursos()),
      pegar(_Aba.testes, () => TesteService().getTestesByProjeto(id)),
      pegar(_Aba.artefatos,
          () => DocumentosService.instance.listarPorProjeto(id)),
      pegar(_Aba.treinamentos, () => TreinamentoService().getTreinamentos()),
      pegar(_Aba.requisitos,
          () => _VinculosDoProjeto('/requisitos-projeto').doProjeto(id)),
      pegar(_Aba.tecnologias,
          () => _VinculosDoProjeto('/tecnologias-projeto').doProjeto(id)),
      _recarregarProjeto(id),
      AlteracaoRequisitos.pendente(id),
    ]);
    if (!mounted) return;
    setState(() {
      final atualizado = r[7] as Projeto?;
      _requisitosAlterados = r[8] as bool? ?? false;
      if (atualizado != null) _projeto = atualizado;
      _requisitos = (r[5] as List<Map<String, dynamic>>?) ?? [];
      _requisitos.sort((a, b) => '${a['codigo_requisito'] ?? ''}'
          .compareTo('${b['codigo_requisito'] ?? ''}'));
      _tecnologias = (r[6] as List<Map<String, dynamic>>?) ?? [];
      _tecnologias.sort((a, b) => '${a['tecnologia_nome'] ?? ''}'
          .toLowerCase()
          .compareTo('${b['tecnologia_nome'] ?? ''}'.toLowerCase()));
      _vinculos = [
        for (final v in (r[0] as List<RecursoProjeto>?) ?? <RecursoProjeto>[])
          if (v.projetoId == id) v
      ];
      _recursos = {
        for (final x in (r[1] as List<Recurso>?) ?? <Recurso>[])
          if (x.id != null) x.id!: x
      };
      _testes = (r[2] as List<Teste>?) ?? [];
      _documentos = (r[3] as List<Documento>?) ?? [];
      // A aba "Código" vem da mesma lista de documentos.
      if (_falhas.contains(_Aba.artefatos)) _falhas.add(_Aba.codigo);
      _treinamentos = [
        for (final t in (r[4] as List<Treinamento>?) ?? <Treinamento>[])
          if (t.projetoId == id) t
      ];
      _carregando = false;
    });
  }

  /// Busca o projeto atualizado. Usa a lista (GET /projetos) porque só ela
  /// traz o cliente_nome; o GET /projetos/:id devolve só a tabela projetos.
  /// Se falhar, fica o que já está na tela (null = não muda nada).
  Future<Projeto?> _recarregarProjeto(int id) async {
    try {
      final todos = await ProjetoService().getProjetos();
      for (final x in todos) {
        if (x.id == id) return x;
      }
      return await ProjetoService().getProjeto(id);
    } catch (_) {
      return null;
    }
  }

  /// Mesmo fluxo de edição do card do projeto (painel lateral).
  Future<void> _editarProjeto() async {
    await abrirModalNovoProjeto(context, projeto: p);
    if (mounted) _carregar();
  }

  Future<void> _excluirProjeto() async {
    final id = p.id;
    if (id == null) return;
    // Lido antes dos awaits (o context pode não valer mais depois).
    final provider = context.read<ProjetosProvider>();
    final confirmou = await mostrarDialogo<bool>(
      context: context,
      builder: (ctx) => ConfirmacaoIdv(
        titulo: 'Excluir projeto',
        mensagem:
            '${p.nomeProjeto} será excluído. Essa ação não pode ser desfeita.',
        rotuloAcao: 'Excluir projeto',
        aoConfirmar: () => Navigator.pop(ctx, true),
      ),
    );
    if (confirmou != true) return;
    try {
      await provider.excluirProjeto(id);
    } catch (e) {
      avisarApp(e is ApiException && e.message.trim().isNotEmpty
          ? e.message
          : 'Não foi possível excluir o projeto.');
      return;
    }
    avisarApp('Projeto excluído.', tipo: TipoAviso.sucesso);
    // O projeto não existe mais: volta para a lista.
    if (mounted) Navigator.pop(context);
  }

  Future<void> _abrirPagina(Widget pagina) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => pagina));
    if (mounted) _carregar();
  }

  Future<void> _gerenciarRecursos() async {
    await abrirRecursosDoProjeto(context, p);
    if (mounted) _carregar();
  }

  Future<void> _novoTeste() async {
    await mostrarDialogo(
      context: context,
      barrierDismissible: false,
      builder: (_) => TesteModal(
        projetoId: p.id ?? 0,
        onSave: (t) async {
          await TesteService().createTeste(t);
          avisarApp('Teste criado.', tipo: TipoAviso.sucesso);
        },
      ),
    );
    if (mounted) _carregar();
  }

  Future<void> _editarTeste(Teste teste) async {
    await mostrarDialogo(
      context: context,
      barrierDismissible: false,
      builder: (_) => TesteModal(
        projetoId: p.id ?? 0,
        testeExistente: teste,
        onSave: (t) async {
          await TesteService().updateTeste(t);
          avisarApp('Teste atualizado.', tipo: TipoAviso.sucesso);
        },
      ),
    );
    if (mounted) _carregar();
  }

  Future<void> _excluirTeste(Teste teste) => _confirmarExclusao(
        titulo: 'Excluir teste',
        nome: teste.nome,
        acao: () => TesteService().deleteTeste(teste.id!),
        sucesso: 'Teste excluído.',
      );

  Future<void> _editarTreinamento(Treinamento treinamento) async {
    await mostrarDialogo(
      context: context,
      builder: (_) => ModalCriarTreinamento(
        projetoId: p.id ?? 0,
        treinamentoEdicao: treinamento.toJson(),
        onSuccess: () {},
      ),
    );
    if (mounted) _carregar();
  }

  Future<void> _excluirTreinamento(Treinamento treinamento) =>
      _confirmarExclusao(
        titulo: 'Excluir treinamento',
        nome: treinamento.nome,
        acao: () => TreinamentoService().deleteTreinamento(treinamento.id!),
        sucesso: 'Treinamento excluído.',
      );

  /// Controle de presença (planilha do treinamento).
  void _presenca(Treinamento treinamento) =>
      _abrirPagina(ControlePresencaScreen(
        treinamentoId: treinamento.id ?? 0,
        tituloTreinamento: treinamento.nome,
      ));

  Future<void> _confirmarExclusao({
    required String titulo,
    required String nome,
    required Future<void> Function() acao,
    required String sucesso,
    String? mensagem,
  }) async {
    final confirmou = await mostrarDialogo<bool>(
      context: context,
      builder: (ctx) => ConfirmacaoIdv(
        titulo: titulo,
        mensagem: mensagem ?? '$nome será excluído. Essa ação não pode ser desfeita.',
        rotuloAcao: titulo,
        aoConfirmar: () => Navigator.pop(ctx, true),
      ),
    );
    if (confirmou != true) return;
    try {
      await acao();
      avisarApp(sucesso, tipo: TipoAviso.sucesso);
    } catch (_) {
      avisarApp('Não foi possível excluir. Tente novamente.');
    }
    if (mounted) _carregar();
  }

  Future<void> _novoDocumento() async {
    await mostrarDialogo(
      context: context,
      builder: (_) => ModalCriarDocIA(projetoId: p.id ?? 0, onSuccess: () {}),
    );
    if (mounted) _carregar();
  }

  Future<void> _novoTreinamento() async {
    await mostrarDialogo(
      context: context,
      builder: (_) =>
          ModalCriarTreinamento(projetoId: p.id ?? 0, onSuccess: () {}),
    );
    if (mounted) _carregar();
  }

  /// "Gerar Código com IA": o modal devolve o documento criado quando a
  /// pessoa toca em "Abrir código" (e a lista já é recarregada assim que a
  /// geração termina).
  Future<void> _gerarCodigo() async {
    final gerado = await mostrarDialogo<DocumentoGerado>(
      context: context,
      builder: (_) => ModalGerarCodigoIA(
        projetoId: p.id ?? 0,
        onSuccess: _carregar,
        requisitos: _listaRequisitos,
      ),
    );
    if (!mounted) return;
    final id = gerado?.id;
    // "Abrir código": a aba Código já mostra a versão nova. Sem isso, a
    // geração pode ter terminado com o modal fechado: só atualiza a lista
    // (e a aba mostra a mais recente).
    if (id != null) {
      setState(() {
        _codigoId = id;
        _aba = _Aba.codigo;
      });
    } else {
      _codigoId = null;
    }
    _carregar();
  }

  /// "Refatorar com IA" numa versão do código: ao concluir, a aba Código
  /// abre a versão nova.
  Future<void> _refatorarCodigo(Documento d) async {
    if (d.id == null) return;
    final novaVersao = await mostrarDialogo<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ModalRefatorarCodigo(documentoId: d.id!, nomeArquivo: d.nomeDoArquivo),
    );
    if (!mounted || novaVersao == null) return;
    _mostrarVersaoNova(novaVersao);
  }

  void _mostrarVersaoNova(int id) {
    setState(() {
      _codigoId = id;
      _aba = _Aba.codigo;
    });
    _carregar();
  }

  /// Abre o documento: no editor do app (com conteúdo salvo) ou o arquivo
  /// do Google Docs (documentos antigos).
  ///
  /// "Código-Fonte" SEMPRE abre o visualizador do app: o arquivo_url dele só
  /// é um link depois de publicado no GitHub; antes disso é um marcador
  /// (codigo-fonte://pendente) que nunca pode ir ao url_launcher.
  Future<void> _abrirDocumento(Documento d) async {
    if (d.id != null && (d.temConteudoEditavel || ehTipoCodigoFonte(d.tipo))) {
      // O estúdio do código volta com o id da versão nova se a pessoa
      // refatorou lá dentro.
      final novaVersao = await Navigator.push<int>(
        context,
        MaterialPageRoute(
          builder: (_) => VisualizarDocumentoScreen(
            documentoId: d.id!,
            nomeArquivo: d.nomeDoArquivo,
            arquivoUrl: d.arquivoUrl,
            nomeProjeto: p.nomeProjeto,
            aceitaPages: projetoAceitaPages(p.tipo),
          ),
        ),
      );
      if (!mounted) return;
      if (novaVersao != null) {
        _mostrarVersaoNova(novaVersao);
      } else {
        _carregar();
      }
      return;
    }
    await _abrirLinkExterno(d.arquivoUrl, 'Não foi possível abrir o documento.');
  }

  /// Só abre links http(s) de verdade.
  Future<void> _abrirLinkExterno(String url, String erro) async {
    final uri = Uri.tryParse(url);
    final abriu = uri != null &&
        arquivoUrlAbrivel(url) &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abriu) avisarApp(erro);
  }

  Future<void> _excluirDocumento(Documento d) => _confirmarExclusao(
        titulo: 'Excluir documento',
        nome: d.nomeDoArquivo,
        // Código gerado não tem arquivo no Drive; o repositório no GitHub
        // (se publicado) continua existindo.
        mensagem: ehTipoCodigoFonte(d.tipo)
            ? 'O registro do código gerado será apagado. O repositório no GitHub '
                '(se já foi publicado) não será apagado. Essa ação não pode ser desfeita.'
            : null,
        acao: () => DocumentosService.instance.excluirDocumento(d.id!),
        sucesso: 'Documento excluído.',
      );

  // ------------------------------------------------------------ Requisitos

  List<RequisitoDoProjeto> get _listaRequisitos =>
      [for (final r in _requisitos) RequisitoDoProjeto.daLinha(r)];

  Future<void> _depoisDeMudarRequisitos() async {
    final id = p.id;
    if (id != null) await AlteracaoRequisitos.marcar(id, true);
    if (mounted) _carregar();
  }

  Future<void> _novoRequisito() async {
    final salvo = await abrirPainelRequisito(context,
        projetoId: p.id ?? 0,
        modo: ModoRequisito.criar,
        codigosExistentes: [for (final r in _listaRequisitos) r.codigo]);
    if (salvo) await _depoisDeMudarRequisitos();
  }

  Future<void> _abrirRequisito(RequisitoDoProjeto r, ModoRequisito modo) async {
    final salvo = await abrirPainelRequisito(context,
        projetoId: p.id ?? 0, modo: modo, requisito: r);
    if (salvo) await _depoisDeMudarRequisitos();
  }

  Future<void> _removerRequisito(RequisitoDoProjeto r) async {
    final confirmou = await mostrarDialogo<bool>(
      context: context,
      builder: (ctx) => ConfirmacaoIdv(
        titulo: 'Remover requisito',
        mensagem: '${r.codigo ?? 'O requisito'} sai do projeto. '
            'Essa ação não pode ser desfeita.',
        rotuloAcao: 'Remover requisito',
        aoConfirmar: () => Navigator.pop(ctx, true),
      ),
    );
    if (confirmou != true) return;
    try {
      await RequisitosProjetoService().remover(r);
      avisarApp('Requisito removido.', tipo: TipoAviso.sucesso);
    } catch (e) {
      avisarApp(e is ApiException && e.message.trim().isNotEmpty
          ? e.message
          : 'Não foi possível remover o requisito.');
    }
    await _depoisDeMudarRequisitos();
  }

  /// Diagrama de casos de uso mais recente do projeto (fica em Artefatos).
  Documento? get _diagramaCasosDeUso {
    final lista = _documentos.where((d) => ehDocumentoCasosDeUso(d.tipo)).toList()
      ..sort((a, b) => (b.dataCriacao ?? DateTime(0))
          .compareTo(a.dataCriacao ?? DateTime(0)));
    return lista.isEmpty ? null : lista.first;
  }

  Future<void> _atualizarCasosDeUso() async {
    final id = p.id;
    if (id == null || _atualizandoCasos) return;
    setState(() => _atualizandoCasos = true);
    try {
      await CasosUsoService().atualizar(
        projetoId: id,
        nomeProjeto: p.nomeProjeto,
        escopo: p.descricao,
        requisitos: _listaRequisitos,
        documentoAntigoId: _diagramaCasosDeUso?.id,
      );
      await AlteracaoRequisitos.marcar(id, false);
      avisarApp('Diagrama de casos de uso atualizado. Ele está em Artefatos.',
          tipo: TipoAviso.sucesso);
    } catch (e) {
      avisarApp(e is ApiException && e.message.trim().isNotEmpty
          ? e.message
          : 'Não foi possível atualizar o diagrama. Tente de novo.');
    } finally {
      if (mounted) setState(() => _atualizandoCasos = false);
    }
    if (mounted) _carregar();
  }

  Future<void> _ignorarMudancaRequisitos() async {
    final id = p.id;
    if (id != null) await AlteracaoRequisitos.marcar(id, false);
    if (mounted) setState(() => _requisitosAlterados = false);
  }

  /// Aviso no topo de Requisitos: sem diagrama, oferece gerar; com
  /// requisitos alterados depois dele, oferece aplicar as mudanças.
  Widget? _avisoCasosDeUso() {
    if (_requisitos.isEmpty) return null;
    final diagrama = _diagramaCasosDeUso;
    if (diagrama != null && !_requisitosAlterados) return null;
    return _AvisoCasosDeUso(
      texto: diagrama == null
          ? 'Este projeto ainda não tem o diagrama de casos de uso em Artefatos. '
              'Gere agora a partir dos requisitos.'
          : 'Os requisitos mudaram depois do diagrama de casos de uso. '
              'Quer aplicar as mudanças no diagrama?',
      rotulo: diagrama == null ? 'Gerar diagrama' : 'Aplicar mudanças',
      carregando: _atualizandoCasos,
      aoConfirmar: _atualizarCasosDeUso,
      aoIgnorar: diagrama == null ? null : _ignorarMudancaRequisitos,
    );
  }

  double get _custoRecursos =>
      _vinculos.fold(0.0, (soma, v) => soma + v.custoEstimado());

  @override
  Widget build(BuildContext context) {
    final desktop = LayoutPrincipal.menuFixo(context);
    return Scaffold(
      drawer: BarraLateral.drawer(context),
      backgroundColor: desktop ? Colors.transparent : null,
      body: SizedBox.expand(
        // A tela toda: com pouco conteúdo o degradê parava no meio.
        child: DecoratedBox(
        decoration: desktop
            ? const BoxDecoration()
            : BoxDecoration(gradient: StyleProjetos.gradienteFundo),
        child: SafeArea(
          child: desktop
              ? EscalaDesign(
                  larguraBase: LayoutPrincipal.larguraBase -
                      LayoutPrincipal.recuoConteudo,
                  child: _conteudo(true),
                )
              : _conteudo(false),
        ),
      )),
    );
  }

  Widget _conteudo(bool desktop) {
    // Com código gerado, a aba Código abre o código direto, na altura toda.
    if (_aba == _Aba.codigo && !_carregando && !_falhas.contains(_Aba.codigo)) {
      final versoes = _codigos;
      if (versoes.isNotEmpty) return _conteudoCodigo(desktop, versoes);
    }
    return SingleChildScrollView(
      padding: desktop
          ? const EdgeInsets.fromLTRB(25, 48, 36, 32)
          : const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Cabecalho(
            projeto: p,
            desktop: desktop,
            aoEditar: _editarProjeto,
            aoExcluir: _excluirProjeto,
          ),
          SizedBox(height: desktop ? 36 : 20),
          _abas(),
          const SizedBox(height: 22),
          if (_carregando)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(
                  child: CircularProgressIndicator(color: CoresIdv.laranja)),
            )
          else ...[
            if (_falhas.contains(_aba))
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: _AvisoFalha(),
              ),
            switch (_aba) {
              _Aba.resumo => _resumo(desktop),
              _Aba.requisitos => _abaRequisitos(),
              _Aba.tecnologias => _abaTecnologias(),
              _Aba.recursos => _abaRecursos(),
              _Aba.testes => _abaTestes(desktop),
              _Aba.artefatos => _abaArtefatos(),
              _Aba.codigo => _abaCodigo(),
              _Aba.treinamentos => _abaTreinamentos(),
            },
          ],
        ],
      ),
    );
  }

  Widget _abas() => AbasSublinhadas(
        rotulos: [for (final a in _Aba.values) a.rotulo],
        atual: _aba.index,
        aoMudar: (i) => setState(() => _aba = _Aba.values[i]),
      );

  /// Aba "Código" com código gerado: sem a rolagem da página, para o
  /// visualizador ganhar toda a altura que sobra abaixo das abas (em tela
  /// muito baixa, rola com uma altura mínima).
  Widget _conteudoCodigo(bool desktop, List<Documento> versoes) {
    const alturaMinimaCodigo = 520.0;
    final padding = desktop
        ? const EdgeInsets.fromLTRB(25, 48, 36, 24)
        : const EdgeInsets.fromLTRB(16, 16, 16, 12);
    final topo = [
      _Cabecalho(
        projeto: p,
        desktop: desktop,
        aoEditar: _editarProjeto,
        aoExcluir: _excluirProjeto,
      ),
      SizedBox(height: desktop ? 36 : 20),
      _abas(),
      const SizedBox(height: 18),
    ];
    final aba = AbaCodigoProjeto(
      versoes: versoes,
      selecionado: _codigoAberto(versoes),
      nomeProjeto: p.nomeProjeto,
      aoSelecionar: (d) => setState(() => _codigoId = d.id),
      aoGerar: _gerarCodigo,
      aoRefatorar: _refatorarCodigo,
      aoTelaCheia: _abrirDocumento,
      aoExcluir: _excluirDocumento,
      aceitaPages: projetoAceitaPages(p.tipo),
    );
    return LayoutBuilder(builder: (context, restricoes) {
      // Cabeçalho + abas ocupam ~200; abaixo disso o código ficaria apertado.
      if (restricoes.maxHeight - 200 >= alturaMinimaCodigo) {
        return Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [...topo, Expanded(child: aba)],
          ),
        );
      }
      return SingleChildScrollView(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [...topo, SizedBox(height: alturaMinimaCodigo, child: aba)],
        ),
      );
    });
  }

  /// A versão escolhida (se ainda existir) ou a mais recente.
  Documento? _codigoAberto(List<Documento> versoes) {
    for (final d in versoes) {
      if (d.id == _codigoId) return d;
    }
    return versoes.isEmpty ? null : versoes.first;
  }

  // ---------------------------------------------------------------- Resumo

  Widget _resumo(bool desktop) {
    final membros = context.watch<ProjetosProvider>().membrosDoProjeto(p.id);
    final prazo = _prazo();

    final indicadores = [
      IndicadorRelatorio(
        icone: FontAwesomeIcons.sackDollar,
        titulo: 'Orçamento estimado',
        valor: p.orcamentoEstimado == null
            ? 'Não estimado'
            : moeda.format(p.orcamentoEstimado),
        detalhe: 'Definido na criação do projeto',
        destaque: true,
      ),
      IndicadorRelatorio(
        icone: FontAwesomeIcons.boxesStacked,
        titulo: 'Custo dos recursos',
        valor: dinheiroCurto(_custoRecursos),
        detalhe: _vinculos.length == 1
            ? '1 recurso vinculado'
            : '${_vinculos.length} recursos vinculados',
      ),
      IndicadorRelatorio(
        icone: FontAwesomeIcons.hourglassHalf,
        titulo: 'Prazo',
        valor: prazo.valor,
        complemento: prazo.complemento,
        detalhe: prazo.detalhe,
      ),
      IndicadorRelatorio(
        icone: FontAwesomeIcons.peopleGroup,
        titulo: 'Equipe',
        valor: '${membros.length}',
        complemento: membros.length == 1 ? ' pessoa' : ' pessoas',
        detalhe: membros.isEmpty
            ? 'Ninguém vinculado ainda'
            : membros.take(2).map((m) => m.nome.split(' ').first).join(', ') +
                (membros.length > 2 ? ' e mais ${membros.length - 2}' : ''),
      ),
    ];

    final sobre = CartaoRelatorio(
      titulo: 'Sobre o projeto',
      subtitulo: p.clienteNome == null ? null : 'Cliente: ${p.clienteNome}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _ou(p.descricao, 'Sem descrição.'),
            style: fonteIdv(tamanho: 14, altura: 1.5),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 28,
            runSpacing: 16,
            children: [
              _Info('Tipo', _ou(p.tipo, 'Não informado')),
              _Info('Modelo', _ou(p.modeloProjeto, 'Não informado')),
              _Info('Metodologia', _ou(p.metodologia, 'Não informada')),
              _InfoWidget('Complexidade', _Complexidade(p.complexidade)),
            ],
          ),
          if ((p.escopo ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 18),
            _Info('Escopo', p.escopo!.trim(), largo: true),
          ],
        ],
      ),
    );

    final planejamento = CartaoRelatorio(
      titulo: 'Planejamento',
      child: Column(
        children: [
          _LinhaData('Início', p.dataInicio),
          _LinhaData('Previsão de término', p.dataFinalPrevisto),
          _LinhaData('Término real', p.dataFinal, vazio: 'Em andamento'),
          _LinhaTexto('Duração prevista', _duracao(), ultima: true),
        ],
      ),
    );

    final equipe = CartaoRelatorio(
      titulo: 'Equipe',
      subtitulo: 'Pessoas vinculadas em Gestão de Equipes',
      child: membros.isEmpty
          ? const SemDados(texto: 'Ninguém vinculado ao projeto.')
          : Column(
              children: [
                for (var i = 0; i < membros.length; i++)
                  _Pessoa(
                      nome: membros[i].nome, ultima: i == membros.length - 1),
              ],
            ),
    );

    if (!desktop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GradeIndicadores(indicadores),
          const SizedBox(height: 16),
          sobre,
          const SizedBox(height: 16),
          planejamento,
          const SizedBox(height: 16),
          equipe,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < indicadores.length; i++) ...[
              if (i > 0) const SizedBox(width: 18),
              Expanded(child: indicadores[i]),
            ],
          ],
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: sobre),
            const SizedBox(width: 18),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [planejamento, const SizedBox(height: 18), equipe],
              ),
            ),
          ],
        ),
      ],
    );
  }

  ({String valor, String? complemento, String detalhe}) _prazo() {
    String data(DateTime d) => dataCurta.format(d);
    if (p.dataFinal != null) {
      return (
        valor: 'Concluído',
        complemento: null,
        detalhe: 'em ${data(p.dataFinal!)}'
      );
    }
    final previsto = p.dataFinalPrevisto;
    if (previsto == null) {
      return (
        valor: 'Sem prazo',
        complemento: null,
        detalhe: 'Previsão não definida'
      );
    }
    final hoje = DateUtils.dateOnly(DateTime.now());
    final dias = DateUtils.dateOnly(previsto).difference(hoje).inDays;
    if (dias >= 0) {
      return (
        valor: '$dias',
        complemento: dias == 1 ? ' dia' : ' dias',
        detalhe: 'restantes · até ${data(previsto)}'
      );
    }
    return (
      valor: '${-dias}',
      complemento: -dias == 1 ? ' dia' : ' dias',
      detalhe: 'de atraso · previsto ${data(previsto)}'
    );
  }

  String _duracao() {
    final ini = p.dataInicio;
    final fim = p.dataFinal ?? p.dataFinalPrevisto;
    if (ini == null || fim == null) return 'Não definida';
    final dias = fim.difference(ini).inDays;
    if (dias < 0) return 'Não definida';
    if (dias < 60) return dias == 1 ? '1 dia' : '$dias dias';
    final meses = (dias / 30).round();
    return '$meses meses ($dias dias)';
  }

  // ------------------------------------------------------------ Requisitos

  static String _prioridade(dynamic v) => switch ('$v'.toLowerCase()) {
        'baixa' => 'Baixa',
        'media' => 'Média',
        'alta' => 'Alta',
        'critica' => 'Crítica',
        _ => '—',
      };

  static String _aprovacao(dynamic v) {
    final data = v == null ? null : DateTime.tryParse('$v');
    return data == null ? 'Pendente' : dataCurta.format(data.toLocal());
  }

  Widget _abaRequisitos() {
    final aviso = _avisoCasosDeUso();
    final lista = _listaRequisitos;
    final cartao = CartaoRelatorio(
      titulo: 'Requisitos do projeto',
      subtitulo: lista.length == 1 ? '1 requisito' : '${lista.length} requisitos',
      acao: BotaoSecundarioIdv(
          rotulo: 'Novo requisito',
          icone: FontAwesomeIcons.plus,
          aoTocar: _novoRequisito),
      child: TabelaRelatorio(
        colunas: const ['Código', 'Requisito', 'Tipo', 'Prioridade', 'Aprovação', ''],
        pesos: const [1, 5, 2, 1, 2, 2],
        vazio: 'Nenhum requisito vinculado. Use "Novo requisito".',
        linhas: [
          for (final r in lista)
            [
              CelulaRelatorio(_ou(r.codigo, '—'), forte: true),
              CelulaRelatorio(_ou(r.descricao, 'Sem descrição')),
              CelulaRelatorio(_ou(r.tipo, '—')),
              CelulaRelatorio(_prioridade(r.prioridade)),
              CelulaRelatorio(_aprovacao(r.dataAprovacao)),
              _AcoesLinha([
                (FontAwesomeIcons.eye, 'Ver requisito',
                    () => _abrirRequisito(r, ModoRequisito.ver), false),
                (FontAwesomeIcons.penToSquare, 'Editar requisito',
                    () => _abrirRequisito(r, ModoRequisito.editar), false),
                (FontAwesomeIcons.trashCan, 'Remover requisito',
                    () => _removerRequisito(r), true),
              ]),
            ],
        ],
      ),
    );
    if (aviso == null) return cartao;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [aviso, const SizedBox(height: 16), cartao],
    );
  }

  // ----------------------------------------------------------- Tecnologias

  Widget _abaTecnologias() {
    return CartaoRelatorio(
      titulo: 'Tecnologias do projeto',
      subtitulo: _tecnologias.length == 1
          ? '1 tecnologia'
          : '${_tecnologias.length} tecnologias',
      child: TabelaRelatorio(
        colunas: const ['Tecnologia', 'Categoria', 'Aprovação'],
        pesos: const [4, 3, 2],
        vazio: 'Nenhuma tecnologia vinculada a este projeto.',
        linhas: [
          for (final t in _tecnologias)
            [
              CelulaRelatorio(
                  _ou(t['tecnologia_nome']?.toString(),
                      'Tecnologia #${t['tecnologia_id']}'),
                  forte: true),
              CelulaRelatorio(_ou(t['categoria']?.toString(), '—')),
              CelulaRelatorio(_aprovacao(t['data_aprovacao'])),
            ],
        ],
      ),
    );
  }

  // -------------------------------------------------------------- Recursos

  Widget _abaRecursos() {
    return CartaoRelatorio(
      titulo: 'Recursos do projeto',
      subtitulo: 'Custo estimado: ${moeda.format(_custoRecursos)}',
      acao: BotaoSecundarioIdv(
        rotulo: 'Gerenciar recursos',
        icone: FontAwesomeIcons.sliders,
        aoTocar: _gerenciarRecursos,
      ),
      child: TabelaRelatorio(
        colunas: const [
          'Recurso',
          'Quantidade',
          'Cobrança',
          'Período',
          'Custo estimado'
        ],
        pesos: const [3, 1, 2, 2, 2],
        vazio: 'Nenhum recurso vinculado. Use "Gerenciar recursos".',
        linhas: [
          for (final v in _vinculos)
            [
              CelulaRelatorio(
                _recursos[v.recursoId]?.nome ?? 'Recurso #${v.recursoId}',
                abaixo: _recursos[v.recursoId]?.tipo,
                forte: true,
              ),
              CelulaRelatorio('${v.quantidade}'),
              CelulaRelatorio(
                v.cobranca.rotulo,
                abaixo: v.custoHora == null
                    ? null
                    : '${moeda.format(v.custoHora)}${v.cobranca.sufixo}',
              ),
              CelulaRelatorio(
                dataCurta.format(v.dataAlocacao),
                abaixo: v.dataDesalocacao == null
                    ? 'em uso'
                    : 'até ${dataCurta.format(v.dataDesalocacao!)}',
              ),
              CelulaRelatorio(moeda.format(v.custoEstimado()), forte: true),
            ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- Testes

  Widget _abaTestes(bool desktop) {
    int contar(bool Function(String) teste) =>
        _testes.where((t) => teste(_EtiquetaSituacao.chave(t.situacao))).length;
    final concluidos = contar((c) => c == 'concluido');
    final emExecucao = contar((c) => c.startsWith('em_'));
    final pendentes = _testes.length - concluidos;
    final taxa =
        _testes.isEmpty ? 0 : (concluidos * 100 / _testes.length).round();

    final indicadores = [
      IndicadorRelatorio(
          icone: FontAwesomeIcons.clipboardCheck,
          titulo: 'Testes',
          valor: '${_testes.length}',
          detalhe: 'cadastrados no projeto'),
      IndicadorRelatorio(
          icone: FontAwesomeIcons.circleCheck,
          titulo: 'Concluídos',
          valor: '$concluidos',
          complemento: '/${_testes.length}',
          detalhe: 'executados com sucesso'),
      IndicadorRelatorio(
          icone: FontAwesomeIcons.clock,
          titulo: 'Pendentes',
          valor: '$pendentes',
          detalhe: emExecucao == 0
              ? 'ainda não concluídos'
              : '$emExecucao em execução'),
      IndicadorRelatorio(
          icone: FontAwesomeIcons.percent,
          titulo: 'Progresso',
          valor: '$taxa',
          complemento: '%',
          detalhe: 'dos testes concluídos'),
    ];

    final lista = CartaoRelatorio(
      titulo: 'Testes do projeto',
      acao: BotaoSecundarioIdv(
          rotulo: 'Novo teste',
          icone: FontAwesomeIcons.plus,
          aoTocar: _novoTeste),
      child: TabelaRelatorio(
        colunas: const ['Teste', 'Situação', ''],
        pesos: const [6, 2, 1],
        vazio: 'Nenhum teste cadastrado. Use "Novo teste".',
        linhas: [
          for (final t in _testes)
            [
              CelulaRelatorio(t.nome, abaixo: t.descricao, forte: true),
              _EtiquetaSituacao(t.situacao),
              _AcoesLinha([
                (
                  FontAwesomeIcons.penToSquare,
                  'Editar teste',
                  () => _editarTeste(t),
                  false
                ),
                (
                  FontAwesomeIcons.trashCan,
                  'Excluir teste',
                  () => _excluirTeste(t),
                  true
                ),
              ]),
            ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GradeIndicadores(indicadores),
        const SizedBox(height: 20),
        lista,
      ],
    );
  }

  // ------------------------------------------------------------- Artefatos

  Widget _abaArtefatos() {
    return CartaoRelatorio(
      titulo: 'Documentação e artefatos',
      subtitulo: _artefatos.length == 1
          ? '1 documento'
          : '${_artefatos.length} documentos',
      // Em tela estreita os dois botões quebram um embaixo do outro.
      acao: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.55),
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: 10,
          runSpacing: 8,
          children: [
            BotaoSecundarioIdv(
                rotulo: 'Novo documento',
                icone: FontAwesomeIcons.wandMagicSparkles,
                aoTocar: _novoDocumento),
          ],
        ),
      ),
      child: TabelaRelatorio(
        colunas: const ['Documento', 'Tipo', 'Criado em', 'Aprovação', ''],
        pesos: const [4, 2, 2, 2, 1],
        vazio: 'Nenhum documento. Use "Novo documento" para gerar com a IA.',
        linhas: [
          for (final d in _documentos)
            if (!ehTipoCodigoFonte(d.tipo))
            [
              CelulaRelatorio(d.nomeDoArquivo,
                  abaixo: d.descricao, forte: true),
              // Código gerado: diz se já foi publicado no GitHub.
              CelulaRelatorio(_ou(d.tipo, '—'),
                  abaixo: !ehTipoCodigoFonte(d.tipo)
                      ? null
                      : arquivoUrlAbrivel(d.arquivoUrl)
                          ? 'Publicado no GitHub'
                          : 'Não publicado'),
              CelulaRelatorio(d.dataCriacao == null
                  ? '—'
                  : dataCurta.format(d.dataCriacao!)),
              d.dataAprovacao == null
                  ? const _Etiqueta.aprovacao('Em revisão', aprovado: false)
                  : const _Etiqueta.aprovacao('Aprovado', aprovado: true),
              _AcoesLinha([
                (
                  FontAwesomeIcons.eye,
                  'Abrir documento',
                  () => _abrirDocumento(d),
                  false
                ),
                // Repositório no GitHub (só código já publicado).
                if (ehTipoCodigoFonte(d.tipo) && arquivoUrlAbrivel(d.arquivoUrl))
                  (
                    FontAwesomeIcons.github,
                    'Abrir repositório no GitHub',
                    () => _abrirLinkExterno(d.arquivoUrl,
                        'Não foi possível abrir o repositório.'),
                    false
                  ),
                (
                  FontAwesomeIcons.trashCan,
                  'Excluir documento',
                  () => _excluirDocumento(d),
                  true
                ),
              ]),
            ],
        ],
      ),
    );
  }

  List<Documento> get _artefatos =>
      [for (final d in _documentos) if (!ehTipoCodigoFonte(d.tipo)) d];

  List<Documento> get _codigos {
    final lista = [for (final d in _documentos) if (ehTipoCodigoFonte(d.tipo)) d]
      ..sort((a, b) => (b.dataCriacao ?? DateTime(0))
          .compareTo(a.dataCriacao ?? DateTime(0)));
    return lista;
  }

  // ---------------------------------------------------------------- Código

  /// Sem código gerado ainda (com código, [_conteudoCodigo] abre o
  /// visualizador direto).
  Widget _abaCodigo() {
    final codigos = _codigos;
    return CartaoRelatorio(
      titulo: 'Código do projeto',
      subtitulo: codigos.isEmpty
          ? 'A IA gera o código a partir da stack, dos requisitos e dos documentos.'
          : codigos.length == 1
              ? '1 versão gerada'
              : '${codigos.length} versões geradas',
      acao: BotaoSecundarioIdv(
          rotulo: codigos.isEmpty ? 'Gerar Código com IA' : 'Gerar nova versão',
          icone: FontAwesomeIcons.code,
          aoTocar: _gerarCodigo),
      child: codigos.isEmpty
          ? const _CodigoVazio()
          : TabelaRelatorio(
              colunas: const ['Versão', 'Gerado em', 'GitHub', ''],
              pesos: const [4, 2, 2, 2],
              vazio: '',
              linhas: [
                for (var i = 0; i < codigos.length; i++)
                  [
                    CelulaRelatorio(codigos[i].nomeDoArquivo,
                        abaixo: i == 0 ? 'Mais recente' : null, forte: true),
                    CelulaRelatorio(codigos[i].dataCriacao == null
                        ? '—'
                        : dataCurta.format(codigos[i].dataCriacao!)),
                    arquivoUrlAbrivel(codigos[i].arquivoUrl)
                        ? const _Etiqueta.aprovacao('Publicado', aprovado: true)
                        : const _Etiqueta.aprovacao('Só no projeto', aprovado: false),
                    _AcoesLinha([
                      (FontAwesomeIcons.code, 'Abrir no estúdio',
                          () => _abrirDocumento(codigos[i]), false),
                      if (arquivoUrlAbrivel(codigos[i].arquivoUrl))
                        (
                          FontAwesomeIcons.github,
                          'Abrir repositório no GitHub',
                          () => _abrirLinkExterno(codigos[i].arquivoUrl,
                              'Não foi possível abrir o repositório.'),
                          false
                        ),
                      (FontAwesomeIcons.trashCan, 'Excluir versão',
                          () => _excluirDocumento(codigos[i]), true),
                    ]),
                  ],
              ],
            ),
    );
  }

  // ---------------------------------------------------------- Treinamentos

  Widget _abaTreinamentos() {
    final horas =
        _treinamentos.fold<int>(0, (s, t) => s + (t.duracaoHoras ?? 0));
    return CartaoRelatorio(
      titulo: 'Treinamentos do projeto',
      subtitulo: '${_treinamentos.length} '
          '${_treinamentos.length == 1 ? 'treinamento' : 'treinamentos'}'
          ' · $horas h no total',
      acao: BotaoSecundarioIdv(
          rotulo: 'Novo treinamento',
          icone: FontAwesomeIcons.plus,
          aoTocar: _novoTreinamento),
      child: TabelaRelatorio(
        colunas: const [
          'Treinamento',
          'Tipo',
          'Período',
          'Carga',
          'Instrutor',
          ''
        ],
        pesos: const [3, 2, 2, 1, 2, 2],
        vazio: 'Nenhum treinamento. Use "Novo treinamento".',
        linhas: [
          for (final t in _treinamentos)
            [
              CelulaRelatorio(t.nome, abaixo: t.descricao, forte: true),
              CelulaRelatorio(_ou(t.tipoTreinamento, '—')),
              CelulaRelatorio(
                t.dataInicio == null ? '—' : dataCurta.format(t.dataInicio!),
                abaixo: t.dataTermino == null
                    ? null
                    : 'até ${dataCurta.format(t.dataTermino!)}',
              ),
              CelulaRelatorio(
                  t.duracaoHoras == null ? '—' : '${t.duracaoHoras} h'),
              CelulaRelatorio(_ou(t.instrutor, '—')),
              _AcoesLinha([
                (
                  FontAwesomeIcons.calendarCheck,
                  'Controle de presença',
                  () => _presenca(t),
                  false
                ),
                (
                  FontAwesomeIcons.penToSquare,
                  'Editar treinamento',
                  () => _editarTreinamento(t),
                  false
                ),
                (
                  FontAwesomeIcons.trashCan,
                  'Excluir treinamento',
                  () => _excluirTreinamento(t),
                  true
                ),
              ]),
            ],
        ],
      ),
    );
  }
}

String _ou(String? v, String vazio) =>
    (v == null || v.trim().isEmpty) ? vazio : v.trim();

/// Leitura das rotas "por projeto" de requisitos e tecnologias. Fica aqui
/// porque só esta tela usa e não há model para as linhas (vêm com JOIN).
class _VinculosDoProjeto extends BaseApiService {
  _VinculosDoProjeto(super.endpoint);

  Future<List<Map<String, dynamic>>> doProjeto(int projetoId) =>
      getAll<Map<String, dynamic>>((json) => json, path: '/projeto/$projetoId');
}

// =====================================================================
// Peças da tela
// =====================================================================

/// Voltar, nome do projeto, cliente, status e as ações (editar/excluir).
class _Cabecalho extends StatelessWidget {
  const _Cabecalho({
    required this.projeto,
    required this.desktop,
    required this.aoEditar,
    required this.aoExcluir,
  });

  final Projeto projeto;
  final bool desktop;
  final VoidCallback aoEditar;
  final VoidCallback aoExcluir;

  @override
  Widget build(BuildContext context) {
    final status = projeto.statusCalculado;
    final estilo = EstiloStatus.de(status);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: desktop ? 6 : 0, right: 10),
          child: IconButton(
            tooltip: 'Voltar',
            onPressed: () => Navigator.maybePop(context),
            icon: Icon(FontAwesomeIcons.arrowLeft,
                color: StyleProjetos.azulEscuro),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                projeto.nomeProjeto,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: desktop
                    ? StyleProjetos.titulo
                    : StyleProjetos.titulo.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Pílula do tamanho do texto (sem alignment, que esticava).
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: estilo.gradiente,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(status,
                        style: StyleProjetos.pill
                            .copyWith(color: estilo.corTexto)),
                  ),
                  Text(
                    _ou(projeto.clienteNome, 'Cliente não informado'),
                    style: StyleProjetos.cardCliente,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Ações do projeto: no desktop o editar vai com rótulo; no celular,
        // só ícones (com dica) para não apertar o título.
        Padding(
          padding: EdgeInsets.only(top: desktop ? 6 : 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (desktop)
                BotaoSecundarioIdv(
                  rotulo: 'Editar projeto',
                  icone: FontAwesomeIcons.penToSquare,
                  aoTocar: aoEditar,
                )
              else
                IconButton(
                  tooltip: 'Editar projeto',
                  onPressed: aoEditar,
                  icon: FaIcon(FontAwesomeIcons.penToSquare,
                      size: 18, color: StyleProjetos.azulEscuro),
                ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Excluir projeto',
                onPressed: aoExcluir,
                icon: const FaIcon(FontAwesomeIcons.trashCan,
                    size: 18, color: Color(0xFFD62A1E)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Rótulo" pequeno em cima do valor.
class _Info extends StatelessWidget {
  const _Info(this.rotulo, this.valor, {this.largo = false});
  final String rotulo;
  final String valor;
  final bool largo;

  @override
  Widget build(BuildContext context) {
    return _InfoWidget(
      rotulo,
      Text(valor,
          style: fonteIdv(tamanho: 14, peso: FontWeight.w500, altura: 1.45)),
      largo: largo,
    );
  }
}

class _InfoWidget extends StatelessWidget {
  const _InfoWidget(this.rotulo, this.valor, {this.largo = false});
  final String rotulo;
  final Widget valor;
  final bool largo;

  @override
  Widget build(BuildContext context) {
    final coluna = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(rotulo,
            style: fonteIdv(
                tamanho: 12,
                peso: FontWeight.w500,
                cor: CoresIdv.textoSecundario)),
        const SizedBox(height: 4),
        valor,
      ],
    );
    return largo
        ? coluna
        : ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 120), child: coluna);
  }
}

class _Complexidade extends StatelessWidget {
  const _Complexidade(this.valor);
  final ComplexidadeProjeto? valor;

  @override
  Widget build(BuildContext context) {
    final (texto, fundo, cor) = switch (valor) {
      ComplexidadeProjeto.alta => (
          'Alta',
          const Color(0xFFFDECEA),
          const Color(0xFFB42318)
        ),
      ComplexidadeProjeto.media => (
          'Média',
          const Color(0xFFFFF4EC),
          const Color(0xFFC24A00)
        ),
      ComplexidadeProjeto.baixa => (
          'Baixa',
          const Color(0xFFE7F6EC),
          const Color(0xFF1E6B41)
        ),
      _ => ('Não definida', CoresIdv.azulSuave, StyleProjetos.textoSecundario),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration:
          BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(999)),
      child: Text(texto,
          style: fonteIdv(tamanho: 12, peso: FontWeight.w600, cor: cor)),
    );
  }
}

class _LinhaData extends StatelessWidget {
  const _LinhaData(this.rotulo, this.data, {this.vazio = 'Não definida'});
  final String rotulo;
  final DateTime? data;
  final String vazio;

  @override
  Widget build(BuildContext context) =>
      _LinhaTexto(rotulo, data == null ? vazio : dataCurta.format(data!),
          apagado: data == null);
}

class _LinhaTexto extends StatelessWidget {
  const _LinhaTexto(this.rotulo, this.valor,
      {this.ultima = false, this.apagado = false});
  final String rotulo;
  final String valor;
  final bool ultima;
  final bool apagado;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: ultima
            ? null
            : Border(bottom: BorderSide(color: StyleProjetos.divisoria)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(rotulo,
                style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario)),
          ),
          Text(valor,
              style: fonteIdv(
                  tamanho: 14,
                  peso: FontWeight.w500,
                  cor: apagado ? CoresIdv.textoSecundario : CoresIdv.texto)),
        ],
      ),
    );
  }
}

/// Pessoa da equipe: avatar com as iniciais e o nome.
class _Pessoa extends StatelessWidget {
  const _Pessoa({required this.nome, required this.ultima});
  final String nome;
  final bool ultima;

  String get _iniciais {
    final partes =
        nome.trim().split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    final ultimaLetra = partes.length > 1 ? partes.last[0] : '';
    return (partes.first[0] + ultimaLetra).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: ultima
            ? null
            : Border(bottom: BorderSide(color: StyleProjetos.divisoria)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: StyleProjetos.azulFundo, shape: BoxShape.circle),
            child: Text(_iniciais,
                style: fonteIdv(
                    tamanho: 12, peso: FontWeight.w700, cor: Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: fonteIdv(tamanho: 14, peso: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

/// Situação do teste com a cor de cada estado (a chave vem do back:
/// pendente, em_progresso, concluido ou falha).
class _EtiquetaSituacao extends StatelessWidget {
  const _EtiquetaSituacao(this.situacao);
  final String situacao;

  static String chave(String bruto) => bruto
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\s-]+'), '_')
      .replaceAll('í', 'i')
      .replaceAll('ç', 'c')
      .replaceAll('ã', 'a')
      .replaceAll('ú', 'u');

  @override
  Widget build(BuildContext context) {
    final (texto, fundo, cor) = switch (chave(situacao)) {
      'concluido' => (
          'Concluído',
          const Color(0xFFE7F6EC),
          const Color(0xFF1E6B41)
        ),
      'em_progresso' || 'em_execucao' || 'em_andamento' => (
          'Em execução',
          const Color(0xFFE3ECFF),
          const Color(0xFF1D4ED8)
        ),
      'falha' || 'erro' || 'falha_erro' => (
          'Falha',
          const Color(0xFFFDECEA),
          const Color(0xFFB3261E)
        ),
      _ => ('Pendente', const Color(0xFFFFF7A1), const Color(0xFF0F1030)),
    };
    return _Etiqueta(texto, fundo: fundo, cor: cor);
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto, {required this.fundo, required this.cor});

  const _Etiqueta.aprovacao(this.texto, {required bool aprovado})
      : fundo = aprovado ? const Color(0xFFE7F6EC) : const Color(0xFFFFF7A1),
        cor = aprovado ? const Color(0xFF1E6B41) : const Color(0xFF0F1030);

  final String texto;
  final Color fundo;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    // Diminui para caber na coluna em vez de quebrar a palavra.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: _pilula(),
    );
  }

  Widget _pilula() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(texto,
          maxLines: 1,
          softWrap: false,
          style: fonteIdv(tamanho: 12, peso: FontWeight.w600, cor: cor)),
    );
  }
}

class _AvisoFalha extends StatelessWidget {
  const _AvisoFalha();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: TemaApp.escuro.value
            ? const Color(0x33D62A1E)
            : const Color(0xFFFDECEA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(FontAwesomeIcons.triangleExclamation,
              size: 20, color: CoresIdv.vermelho),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Não foi possível carregar esta parte. Confira se o back-end '
              'está rodando e tente de novo.',
              style: fonteIdv(tamanho: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ícones de ação no fim da linha (editar, excluir...), com dica.
class _AcoesLinha extends StatelessWidget {
  const _AcoesLinha(this.acoes);

  /// (ícone, dica, ao tocar, é de perigo)
  final List<(IconData, String, VoidCallback, bool)> acoes;

  @override
  Widget build(BuildContext context) {
    // Diminui para caber na coluna (tablet) em vez de estourar.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (icone, dica, aoTocar, perigo) in acoes)
            IconButton(
              tooltip: dica,
              onPressed: aoTocar,
              visualDensity: VisualDensity.compact,
              // Mesmos ícones e cores das ações do card de projeto.
              icon: FaIcon(icone,
                  size: 16,
                  color: perigo
                      ? const Color(0xFFD62A1E)
                      : StyleProjetos.azulEscuro),
            ),
        ],
      ),
    );
  }
}

/// Aviso do diagrama de casos de uso (na aba Requisitos).
class _AvisoCasosDeUso extends StatelessWidget {
  const _AvisoCasosDeUso({
    required this.texto,
    required this.rotulo,
    required this.carregando,
    required this.aoConfirmar,
    this.aoIgnorar,
  });

  final String texto;
  final String rotulo;
  final bool carregando;
  final VoidCallback aoConfirmar;
  final VoidCallback? aoIgnorar;

  @override
  Widget build(BuildContext context) {
    final estreito = MediaQuery.sizeOf(context).width < 600;
    final botoes = Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.end,
      children: [
        if (aoIgnorar != null)
          TextButton(
            onPressed: carregando ? null : aoIgnorar,
            child: Text('Agora não',
                style: fonteIdv(tamanho: 13.5, cor: CoresIdv.textoSecundario)),
          ),
        BotaoPrincipalIdv(
          rotulo: carregando ? 'Gerando…' : rotulo,
          carregando: carregando,
          aoTocar: carregando ? null : aoConfirmar,
        ),
      ],
    );
    final textoW = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: FaIcon(FontAwesomeIcons.diagramProject,
              size: 16, color: StyleProjetos.laranja),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(texto,
              style: fonteIdv(tamanho: 13.5, altura: 1.45)),
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      decoration: BoxDecoration(
        color: CoresIdv.laranjaSuave,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StyleProjetos.laranja.withOpacity(0.35)),
      ),
      child: estreito
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [textoW, const SizedBox(height: 10), botoes],
            )
          : Row(children: [
              Expanded(child: textoW),
              const SizedBox(width: 16),
              botoes,
            ]),
    );
  }
}

/// Aba Código sem nenhuma versão gerada.
class _CodigoVazio extends StatelessWidget {
  const _CodigoVazio();

  @override
  Widget build(BuildContext context) {
    Widget passo(IconData icone, String titulo, String texto) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: StyleProjetos.azulFundo,
                  shape: BoxShape.circle,
                ),
                child: FaIcon(icone, size: 14, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: fonteIdv(peso: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(texto,
                        style: fonteIdv(
                            tamanho: 13, cor: CoresIdv.textoSecundario)),
                  ],
                ),
              ),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          passo(FontAwesomeIcons.listCheck, 'Confira os requisitos',
              'Quanto mais completos, mais fiel fica o código.'),
          passo(FontAwesomeIcons.wandMagicSparkles, 'Gere com a IA',
              'Escolha os documentos de base e onde salvar. Leva de 5 a 15 minutos.'),
          passo(FontAwesomeIcons.comments, 'Ajuste no estúdio',
              'Veja a prévia, navegue pelos arquivos e peça mudanças para a IA.'),
        ],
      ),
    );
  }
}
