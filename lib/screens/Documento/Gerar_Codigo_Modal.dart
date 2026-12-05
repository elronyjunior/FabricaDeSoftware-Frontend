// ignore_for_file: file_names

import 'dart:async';
import 'dart:math' as math;

import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/github_publicacao.dart';
import 'package:fabrica_software_app/services/base_api_service.dart';
import 'package:fabrica_software_app/services/github_service.dart';
import 'package:fabrica_software_app/utils/abrir_url.dart';
import 'package:fabrica_software_app/screens/Documento/components/Codigo_Fonte_Viewer.dart';
import 'package:fabrica_software_app/screens/Documento/components/Tag_Tipo_Documento.dart';
import 'package:fabrica_software_app/services/codigo_service.dart';
import 'package:fabrica_software_app/utils/cancelamento_polling.dart';
import 'package:fabrica_software_app/utils/json_tolerante.dart';
import 'package:fabrica_software_app/utils/mensagem_erro.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/services/requisitos_projeto_service.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
const int _limiteInstrucoes = 2000;

/// Largura do painel enquanto o código aparece em tempo real (lista de
/// arquivos + código lado a lado); limitada pela tela.
const double _larguraAoVivo = 1100;

enum _Fase { formulario, gerando, sucesso }

/// Onde o código vai ficar: só no sistema, num repositório novo ou num
/// repositório existente do GitHub do usuário (num branch novo).
enum _Destino { sistema, novo, existente }

const Map<_Destino, String> _rotulosDestino = {
  _Destino.sistema: 'Só no projeto',
  _Destino.novo: 'Repositório novo',
  _Destino.existente: 'Repositório existente',
};

/// Modal "Gerar Código com IA", no mesmo painel lateral da IDV do
/// "Novo documento com IA" ([PainelIdv]).
///
/// Fluxo: carrega o contexto do projeto (stack, requisitos, documentos fonte)
/// -> o usuário escolhe as fontes, ONDE o código vai ficar (só no sistema,
/// repositório novo ou existente no GitHub dele) e dá instruções extras ->
/// gera (job assíncrono de 5 a 15 min, com barra de progresso) -> resumo +
/// link do GitHub + "Abrir código".
///
/// O destino no GitHub é validado pelo backend ANTES de a IA começar
/// (conexão, nome livre, permissão), para não gastar e falhar só no fim.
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

  /// Integração com o GitHub (status, conexão, lista de repositórios).
  final GithubApi? github;

  /// Abre links no navegador (autorização do GitHub, repositório publicado).
  final AbrirUrlExterna? abrirUrl;

  /// Requisitos do projeto, para consultar ao lado (opcional: sem eles o
  /// painel mostra só a contagem).
  final List<RequisitoDoProjeto>? requisitos;

  /// Texto inicial das instruções extras (ex.: pedidos feitos no chat do
  /// estúdio de código).
  final String? instrucoesIniciais;

  /// Polling do status enquanto o usuário autoriza o GitHub no navegador.
  final Duration intervaloPollingGithub;
  final Duration tempoLimiteConexaoGithub;

  const ModalGerarCodigoIA({
    super.key,
    required this.projetoId,
    this.onSuccess,
    this.service,
    this.github,
    this.abrirUrl,
    this.requisitos,
    this.instrucoesIniciais,
    this.intervaloPollingGithub = const Duration(seconds: 2),
    this.tempoLimiteConexaoGithub = const Duration(minutes: 3),
  });

  @override
  State<ModalGerarCodigoIA> createState() => _ModalGerarCodigoIAState();
}

class _ModalGerarCodigoIAState extends State<ModalGerarCodigoIA> {
  late final CodigoApi _service = widget.service ?? CodigoService();
  late final GithubApi _github = widget.github ?? GithubService();
  late final AbrirUrlExterna _abrirUrl = widget.abrirUrl ?? abrirUrlExterna;
  final _instrucoesController = TextEditingController();
  final _nomeRepoController = TextEditingController();
  final _cancelamento = CancelamentoPolling();
  CancelamentoPolling _cancelamentoConexao = CancelamentoPolling();

  // Destino no GitHub
  _Destino _destino = _Destino.sistema;
  bool _privado = true;
  bool _pages = true; // Projeto com tela: a prévia no Pages já vem pedida.
  bool _nomeRepoEditado = false;
  bool _carregandoGithub = true;
  GithubStatus? _githubStatus;
  bool _conectando = false;
  bool _aguardandoAutorizacao = false;
  String? _erroGithub;
  bool _carregandoRepos = false;
  String? _erroRepos;
  List<RepositorioDisponivel>? _repositorios;
  RepositorioDisponivel? _repoSelecionado;

  // Contexto do projeto
  bool _carregandoContexto = true;
  String? _erroContexto;
  ContextoCodigo? _contexto;
  final Set<int> _documentosSelecionados = <int>{};

  bool _verDocumentos = false;

  // Requisitos ao lado
  bool _verRequisitos = false;

  // Geração
  _Fase _fase = _Fase.formulario;
  StatusGeracaoCodigo? _status;
  bool _reanexado = false;
  String? _erroGeracao;
  ResultadoGeracaoCodigo? _resultado;

  // Código em tempo real: o que já saiu da IA e o arquivo que a pessoa
  // escolheu ver (null = acompanha o último que chegou).
  CodigoAoVivo? _aoVivo;
  String? _arquivoEscolhido;

  bool get _mostrandoAoVivo => _gerando && (_aoVivo?.temPlano ?? false);

  bool get _gerando => _fase == _Fase.gerando;

  bool get _githubDisponivel => _githubStatus?.configurado == true;
  bool get _githubConectado => _githubStatus?.conectado == true;

  /// O destino escolhido está completo (nome válido / repositório escolhido)?
  bool get _destinoValido => switch (_destino) {
        _Destino.sistema => true,
        _Destino.novo => _githubConectado && validarNomeRepo(_nomeRepoController.text) == null,
        _Destino.existente => _githubConectado && _repoSelecionado != null,
      };

  bool get _podeGerar =>
      _contexto != null && !_carregandoContexto && _erroContexto == null && !_gerando && _destinoValido;

  DestinoCodigo? get _destinoEscolhido => switch (_destino) {
        _Destino.sistema => null,
        _Destino.novo => DestinoCodigo.novo(
            nome: _nomeRepoController.text.trim(),
            privado: _privado,
            pages: _aceitaPages && _pages,
          ),
        _Destino.existente => DestinoCodigo.existente(nomeCompleto: _repoSelecionado!.nomeCompleto),
      };

  @override
  void initState() {
    super.initState();
    final iniciais = widget.instrucoesIniciais?.trim();
    if (iniciais != null && iniciais.isNotEmpty) {
      _instrucoesController.text = iniciais.length > _limiteInstrucoes
          ? iniciais.substring(0, _limiteInstrucoes)
          : iniciais;
    }
    _carregarContexto();
    _carregarGithub();
  }

  @override
  void dispose() {
    // Interrompe o polling e descarta o timer pendente. O job continua no
    // servidor; um novo "Gerar código" reanexa a ele (409).
    _cancelamento.cancelar();
    _cancelamentoConexao.cancelar();
    _instrucoesController.dispose();
    _nomeRepoController.dispose();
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
        // Sugestão de nome do repositório novo a partir do nome do projeto.
        if (!_nomeRepoEditado) _nomeRepoController.text = sugerirNomeRepo(contexto.projeto.nome);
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
      _aoVivo = null;
      _arquivoEscolhido = null;
    });

    try {
      final resultado = await _service.gerarCodigo(
        projetoId: widget.projetoId,
        instrucoesExtras: _instrucoesController.text,
        documentosIds: [
          for (final doc in contexto.documentos)
            if (_documentosSelecionados.contains(doc.id)) doc.id,
        ],
        repositorio: _destinoEscolhido,
        cancelamento: _cancelamento,
        onIniciado: (jobId, reanexado) {
          if (!mounted) return;
          setState(() => _reanexado = reanexado);
        },
        onProgress: (status) {
          if (!mounted) return;
          setState(() => _status = status);
        },
        onCodigoParcial: (codigo) {
          if (!mounted) return;
          setState(() => _aoVivo = codigo);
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
      // 412: a conexão com o GitHub caiu (revogada/expirada): atualiza o
      // estado para a tela oferecer "Conectar GitHub" de novo.
      if (erro is ApiException && erro.statusCode == 412) unawaited(_carregarGithub());
    }
  }

  // ------------------------------------------------------------------ GitHub

  Future<void> _carregarGithub() async {
    setState(() {
      _carregandoGithub = true;
      _erroGithub = null;
    });
    try {
      final status = await _github.status();
      if (!mounted) return;
      setState(() {
        _githubStatus = status;
        _carregandoGithub = false;
        if (!status.conectado) {
          _repositorios = null;
          _repoSelecionado = null;
        }
      });
      if (status.conectado && _destino == _Destino.existente && _repositorios == null) {
        unawaited(_carregarRepositorios());
      }
    } catch (_) {
      // Sem resposta do GitHub: a opção fica escondida e o código vai só
      // para o sistema (dá para publicar depois pelo "Publicar no GitHub").
      if (!mounted) return;
      setState(() {
        _githubStatus = null;
        _carregandoGithub = false;
        _destino = _Destino.sistema;
      });
    }
  }

  void _mudarDestino(_Destino destino) {
    setState(() {
      _destino = destino;
      _erroGithub = null;
    });
    if (destino == _Destino.existente && _githubConectado && _repositorios == null && !_carregandoRepos) {
      unawaited(_carregarRepositorios());
    }
  }

  Future<void> _carregarRepositorios() async {
    setState(() {
      _carregandoRepos = true;
      _erroRepos = null;
    });
    try {
      final lista = await _github.listarRepositorios();
      if (!mounted) return;
      setState(() {
        _repositorios = lista.repositorios;
        _carregandoRepos = false;
        final anterior = _repoSelecionado?.nomeCompleto;
        _repoSelecionado = lista.repositorios.where((r) => r.nomeCompleto == anterior).firstOrNull;
      });
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _carregandoRepos = false;
        _erroRepos = mensagemDeErro(erro, padrao: 'Não foi possível listar os seus repositórios do GitHub.');
      });
      if (erro is GithubApiException && erro.precisaConectar) unawaited(_carregarGithub());
    }
  }

  Future<void> _conectarGithub() async {
    if (_conectando || _aguardandoAutorizacao) return;
    setState(() {
      _conectando = true;
      _erroGithub = null;
    });

    try {
      final conexao = await _github.iniciarConexao();
      if (!mounted) return;
      if (!arquivoUrlAbrivel(conexao.url)) {
        setState(() {
          _conectando = false;
          _erroGithub = 'O servidor devolveu um link de autorização inválido. Tente novamente.';
        });
        return;
      }
      final aberto = await _abrirUrl(Uri.parse(conexao.url));
      if (!mounted) return;
      setState(() {
        _conectando = false;
        _aguardandoAutorizacao = true;
        if (!aberto) _erroGithub = 'Não foi possível abrir o navegador. Libere pop-ups e tente de novo.';
      });
      unawaited(_aguardarAutorizacao(conexao.expiraEmSegundos));
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _conectando = false;
        _erroGithub = mensagemDeErro(erro, padrao: 'Não foi possível iniciar a conexão com o GitHub.');
      });
    }
  }

  /// Consulta o status a cada [ModalGerarCodigoIA.intervaloPollingGithub]
  /// até a conta ficar conectada (ou o tempo acabar / o modal fechar).
  Future<void> _aguardarAutorizacao(int? expiraEmSegundos) async {
    _cancelamentoConexao.cancelar();
    final cancelamento = _cancelamentoConexao = CancelamentoPolling();

    var limite = widget.tempoLimiteConexaoGithub;
    if (expiraEmSegundos != null && expiraEmSegundos > 0) {
      final expiracao = Duration(seconds: expiraEmSegundos);
      if (expiracao < limite) limite = expiracao;
    }
    final intervalo = widget.intervaloPollingGithub;
    final tentativas = math.max(1, (limite.inMilliseconds / math.max(1, intervalo.inMilliseconds)).ceil());

    for (var i = 0; i < tentativas; i++) {
      await cancelamento.esperar(intervalo);
      if (cancelamento.cancelado || !mounted) return;
      try {
        final status = await _github.status();
        if (cancelamento.cancelado || !mounted) return;
        if (status.conectado) {
          setState(() {
            _githubStatus = status;
            _aguardandoAutorizacao = false;
            _erroGithub = null;
          });
          if (_destino == _Destino.existente) unawaited(_carregarRepositorios());
          return;
        }
      } catch (_) {
        if (cancelamento.cancelado || !mounted) return; // falha transitória: tenta de novo
      }
    }

    if (cancelamento.cancelado || !mounted) return;
    setState(() {
      _aguardandoAutorizacao = false;
      _erroGithub = 'Tempo esgotado aguardando a autorização no GitHub. Conecte novamente.';
    });
  }

  void _cancelarConexao() {
    _cancelamentoConexao.cancelar();
    setState(() => _aguardandoAutorizacao = false);
  }

  Future<void> _abrirNoGithub(String? url) async {
    final aberto = await abrirUrlSegura(url, abrir: _abrirUrl);
    if (!aberto && mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o link do GitHub.')),
      );
    }
  }

  void _fechar() => Navigator.of(context).pop();

  void _abrirCodigo() => Navigator.of(context).pop(_resultado?.documento);

  @override
  Widget build(BuildContext context) {
    final (cancelar, acao, aoConfirmar) = switch (_fase) {
      _Fase.sucesso => (
          'Fechar',
          'Abrir código',
          _resultado?.documento?.id != null ? _abrirCodigo : null,
        ),
      // Fechar a janela não cancela a geração (segue no servidor).
      _Fase.gerando => ('Fechar janela', 'Gerando...', null),
      _Fase.formulario => (
          'Cancelar',
          _erroGeracao != null ? 'Tentar de novo' : 'Gerar código',
          _podeGerar ? _gerar : null,
        ),
    };

    return PainelIdv(
      titulo: 'Gerar Código com IA',
      ajuda: 'A IA planeja a arquitetura e gera os arquivos do projeto a '
          'partir da stack, dos requisitos e dos documentos escolhidos.',
      largura: _mostrandoAoVivo ? _larguraAoVivo : 640,
      rotuloCancelar: cancelar,
      rotuloAcao: acao,
      aoConfirmar: aoConfirmar,
      aoFechar: _fechar,
      // Ao vivo, o código precisa da largura toda (e o formulário com os
      // botões que abrem os painéis está escondido).
      painelLateral: _mostrandoAoVivo
          ? null
          : _verRequisitos
              ? _buildPainelRequisitos()
              : _verDocumentos
                  ? _buildPainelDocumentos()
                  : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_gerando) ...[
            _buildProgresso(),
            SizedBox(height: _mostrandoAoVivo ? 14 : 24),
          ],
          // Assim que o plano existe, o formulário (travado) dá lugar ao
          // código, que vai aparecendo arquivo por arquivo.
          if (_mostrandoAoVivo) _buildAoVivo() else _buildCorpo(),
          const SizedBox(height: 20),
          _buildAvisoFixo(),
        ],
      ),
    );
  }

  // ------------------------------------------------------------- Ao vivo

  Widget _buildAoVivo() {
    final aoVivo = _aoVivo!;
    final caminhos = aoVivo.planejados;
    final selecionado = _arquivoEscolhido ?? aoVivo.ultimo;
    final arquivo = selecionado != null ? aoVivo.arquivo(selecionado) : null;
    final altura = (MediaQuery.sizeOf(context).height * 0.58).clamp(320.0, 680.0).toDouble();

    final codigo = arquivo == null
        ? Container(
            key: const Key('ao-vivo-aguardando'),
            decoration: StyleProjetos.painel(),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(20),
            child: Text(
              'O primeiro arquivo aparece aqui assim que a IA terminar de escrevê-lo.',
              textAlign: TextAlign.center,
              style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario),
            ),
          )
        // A key muda com o conteúdo: um arquivo refeito na verificação de
        // consistência é redesenhado.
        : PainelCodigoArquivo(
            key: ValueKey('ao-vivo-${arquivo.caminho}-${arquivo.status.name}-${arquivo.conteudo.length}'),
            arquivo: arquivo,
          );

    return Column(
      key: const Key('ao-vivo'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.circle, size: 9, color: CoresIdv.laranja),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Ao vivo · ${aoVivo.totalProntos} de ${caminhos.length} arquivos prontos',
                key: const Key('ao-vivo-contagem'),
                style: fonteIdv(tamanho: 13, peso: FontWeight.w600),
              ),
            ),
            if (_arquivoEscolhido != null)
              TextButton(
                key: const Key('ao-vivo-seguir'),
                onPressed: () => setState(() => _arquivoEscolhido = null),
                style: TextButton.styleFrom(
                  foregroundColor: CoresIdv.laranja,
                  textStyle: fonteIdv(tamanho: 12.5, peso: FontWeight.w600),
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Seguir o mais recente'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: altura,
          child: LayoutBuilder(
            builder: (context, restricoes) {
              final lista = _buildListaAoVivo(aoVivo, caminhos, selecionado);
              if (restricoes.maxWidth >= 720) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 280, child: lista),
                    const SizedBox(width: 12),
                    Expanded(child: codigo),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: altura * 0.34, child: lista),
                  const SizedBox(height: 10),
                  Expanded(child: codigo),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Os arquivos do plano na ordem das camadas: prontos (tocáveis), com
  /// problema e os que ainda faltam.
  Widget _buildListaAoVivo(CodigoAoVivo aoVivo, List<String> caminhos, String? selecionado) {
    return Container(
      decoration: StyleProjetos.painel(),
      clipBehavior: Clip.antiAlias,
      child: ListView.builder(
        key: const Key('ao-vivo-lista'),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        itemCount: caminhos.length,
        itemExtent: 32,
        itemBuilder: (context, indice) {
          final caminho = caminhos[indice];
          final arquivo = aoVivo.arquivo(caminho);
          final escolhido = caminho == selecionado;

          final (IconData icone, Color cor, String dica) = switch (arquivo) {
            null => (Icons.schedule, CoresIdv.textoSecundario, 'Ainda não ficou pronto'),
            final a when a.falhou => (Icons.error_outline, CoresIdv.vermelho, a.detalheProblema ?? 'Falhou'),
            final a when a.truncado => (Icons.warning_amber_rounded, StyleProjetos.laranja, a.detalheProblema ?? 'Truncado'),
            _ => (Icons.check_circle, CoresIdv.verde, 'Pronto'),
          };

          return Material(
            color: escolhido ? CoresIdv.laranjaSuave : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              key: Key('ao-vivo-$caminho'),
              borderRadius: BorderRadius.circular(8),
              onTap: arquivo == null ? null : () => setState(() => _arquivoEscolhido = caminho),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Tooltip(message: dica, child: Icon(icone, size: 15, color: cor)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        caminho,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: fonteIdv(
                          tamanho: 12.5,
                          peso: escolhido ? FontWeight.w600 : FontWeight.w400,
                          cor: arquivo == null
                              ? CoresIdv.textoSecundario
                              : (escolhido ? CoresIdv.laranja : CoresIdv.texto),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: CoresIdv.laranja),
            const SizedBox(height: 16),
            Text('Carregando dados do projeto…',
                style: fonteIdv(cor: CoresIdv.textoSecundario)),
          ],
        ),
      ),
    );
  }

  Widget _buildErroContexto() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Caixa(
          tipo: _TipoCaixa.erro,
          icone: FontAwesomeIcons.circleExclamation,
          texto: _erroContexto!,
        ),
        const SizedBox(height: 14),
        BotaoSecundarioIdv(
          rotulo: 'Tentar de novo',
          icone: FontAwesomeIcons.rotateRight,
          aoTocar: _carregarContexto,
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // O erro da geração vai NO TOPO: o formulário é longo e o corpo
            // rola, então um erro no fim ficaria escondido depois de minutos
            // de espera. O texto vem do backend (ex.: "O limite de uso da
            // API da Claude foi atingido (...)") e é mostrado como está.
            if (_erroGeracao != null) ...[
              _Caixa(
                key: const Key('erro-geracao'),
                tipo: _TipoCaixa.erro,
                icone: FontAwesomeIcons.circleExclamation,
                texto: _erroGeracao!,
              ),
              const SizedBox(height: 22),
            ],
            const RotuloIdv('Stack do projeto'),
            if (contexto.semTecnologias)
              const _Caixa(
                key: Key('aviso-sem-stack'),
                tipo: _TipoCaixa.aviso,
                icone: FontAwesomeIcons.triangleExclamation,
                texto: 'Nenhuma tecnologia cadastrada: a IA vai escolher a stack, mas o resultado costuma ser '
                    'melhor com a stack definida.',
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: contexto.tecnologias.map(_buildChipTecnologia).toList(),
              ),
            const SizedBox(height: 22),
            const RotuloIdv('Requisitos'),
            _buildRequisitos(contexto.requisitosTotal),
            const SizedBox(height: 22),
            const RotuloIdv('Documentos usados como fonte'),
            _buildDocumentosFonte(contexto.documentos),
            const SizedBox(height: 22),
            const RotuloIdv('Onde salvar o código'),
            _buildDestino(),
            const SizedBox(height: 22),
            const RotuloIdv('Instruções extras (opcional)'),
            TextField(
              key: const Key('instrucoes-extras'),
              controller: _instrucoesController,
              minLines: 3,
              maxLines: 4,
              maxLength: _limiteInstrucoes,
              style: fonteIdv(),
              decoration: decoracaoCampoIdv(
                dica: 'Ex.: usar TypeScript, incluir testes unitários, seguir arquitetura hexagonal…',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChipTecnologia(TecnologiaContexto tecnologia) {
    final chip = TagIdv(texto: tecnologia.nome, cor: CoresIdv.azul);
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
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(FontAwesomeIcons.listCheck, size: 14, color: CoresIdv.textoSecundario),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            texto,
            key: const Key('contagem-requisitos'),
            style: fonteIdv(tamanho: 13.5, cor: CoresIdv.textoSecundario),
          ),
        ),
        if ((widget.requisitos ?? const []).isNotEmpty) ...[
          const SizedBox(width: 8),
          TextButton.icon(
            key: const Key('ver-requisitos'),
            onPressed: () => setState(() {
              _verRequisitos = !_verRequisitos;
              if (_verRequisitos) _verDocumentos = false;
            }),
            style: TextButton.styleFrom(foregroundColor: CoresIdv.laranja),
            icon: Icon(_verRequisitos ? FontAwesomeIcons.eyeSlash : FontAwesomeIcons.eye, size: 13),
            label: Text(_verRequisitos ? 'Ocultar' : 'Ver requisitos',
                style: fonteIdv(tamanho: 13, peso: FontWeight.w600, cor: CoresIdv.laranja)),
          ),
        ],
      ],
    );
  }

  /// Lista dos requisitos ao lado do painel (só consulta).
  Widget _buildPainelRequisitos() {
    final requisitos = widget.requisitos ?? const <RequisitoDoProjeto>[];
    return PainelLateralIdv(
      key: const Key('painel-requisitos'),
      titulo: 'Requisitos',
      subtitulo: requisitos.length == 1
          ? '1 requisito vai para a IA'
          : '${requisitos.length} requisitos vão para a IA',
      aoFechar: () => setState(() => _verRequisitos = false),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        itemCount: requisitos.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final r = requisitos[i];
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CoresIdv.campo,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CoresIdv.borda),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(r.codigo ?? '—', style: fonteIdv(tamanho: 13, peso: FontWeight.w700)),
                    if ((r.tipo ?? '').isNotEmpty) TagIdv(texto: r.tipo!, cor: CoresIdv.azul),
                    if (prioridadesRequisito[r.prioridade] != null)
                      TagIdv(texto: prioridadesRequisito[r.prioridade]!, cor: StyleProjetos.laranja),
                  ],
                ),
                const SizedBox(height: 6),
                Text(r.descricao.isEmpty ? 'Sem descrição' : r.descricao,
                    style: fonteIdv(tamanho: 13, altura: 1.4)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDocumentosFonte(List<DocumentoFonteContexto> documentos) {
    if (documentos.isEmpty) {
      return Text(
        'Nenhum documento do projeto disponível como fonte (API, Modelagem, Arquitetura, Casos de Uso ou '
        'Código). A IA usará apenas os requisitos e a stack.',
        style: fonteIdv(tamanho: 13.5, cor: CoresIdv.textoSecundario, altura: 1.4),
      );
    }

    final selecionados = documentos.where((d) => _documentosSelecionados.contains(d.id)).length;
    // Select com pesquisa (nome ou tipo): abre com todos, agrupados por tipo.
    // Os escolhidos ficam no painel ao lado ("Ver selecionados").
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$selecionados de ${documentos.length} selecionados',
                key: const Key('contagem-documentos'),
                style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario),
              ),
            ),
            _LinkPequeno('Todos', () => setState(() {
                  _documentosSelecionados.addAll(documentos.map((d) => d.id));
                })),
            const SizedBox(width: 4),
            _LinkPequeno('Nenhum', () => setState(_documentosSelecionados.clear)),
          ],
        ),
        const SizedBox(height: 8),
        BuscaSelecaoIdv(
          key: const Key('selecao-documentos'),
          itens: documentos,
          rotulo: (d) => (d as DocumentoFonteContexto).titulo,
          detalhe: (d) => formatarData((d as DocumentoFonteContexto).dataCriacao),
          grupo: (d) => (d as DocumentoFonteContexto).tipo,
          listarSemBusca: true,
          mostrarSelecionados: false,
          hintBusca: 'Pesquisar por nome ou tipo',
          textoVazio: 'Nenhum documento.',
          chaveItem: (d) => Key('fonte-${(d as DocumentoFonteContexto).id}'),
          marcado: (d) => _documentosSelecionados.contains((d as DocumentoFonteContexto).id),
          aoAlternar: (d) => setState(() {
            final id = (d as DocumentoFonteContexto).id;
            if (!_documentosSelecionados.remove(id)) _documentosSelecionados.add(id);
          }),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('ver-documentos'),
            onPressed: () => setState(() {
              _verDocumentos = !_verDocumentos;
              if (_verDocumentos) _verRequisitos = false;
            }),
            style: TextButton.styleFrom(foregroundColor: CoresIdv.laranja),
            icon: Icon(_verDocumentos ? FontAwesomeIcons.eyeSlash : FontAwesomeIcons.eye, size: 13),
            label: Text(_verDocumentos ? 'Ocultar selecionados' : 'Ver selecionados',
                style: fonteIdv(tamanho: 13, peso: FontWeight.w600, cor: CoresIdv.laranja)),
          ),
        ),
      ],
    );
  }

  /// Documentos escolhidos, ao lado do painel (com o X para tirar).
  Widget _buildPainelDocumentos() {
    final escolhidos = [
      for (final d in _contexto?.documentos ?? const <DocumentoFonteContexto>[])
        if (_documentosSelecionados.contains(d.id)) d
    ];
    return PainelLateralIdv(
      key: const Key('painel-documentos'),
      titulo: 'Documentos selecionados',
      subtitulo: escolhidos.length == 1
          ? '1 documento vai para a IA'
          : '${escolhidos.length} documentos vão para a IA',
      aoFechar: () => setState(() => _verDocumentos = false),
      child: escolhidos.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Nenhum documento selecionado. A IA usa só os requisitos e a stack.',
                    textAlign: TextAlign.center,
                    style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario, altura: 1.4)),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              itemCount: escolhidos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final d = escolhidos[i];
                return Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                  decoration: BoxDecoration(
                    color: CoresIdv.campo,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: CoresIdv.borda),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.titulo,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: fonteIdv(tamanho: 13.5, peso: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                              TagTipoDocumento(tipo: d.tipo),
                              Text(formatarData(d.dataCriacao),
                                  style: fonteIdv(tamanho: 11.5, cor: CoresIdv.textoSecundario)),
                            ]),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tirar da seleção',
                        onPressed: () => setState(() => _documentosSelecionados.remove(d.id)),
                        icon: Icon(Icons.close_rounded, size: 18, color: CoresIdv.textoSecundario),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildSucesso() {
    final resumo = _resultado?.resumo ?? const ResumoGeracao();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 12),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: CoresIdv.verde.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(FontAwesomeIcons.circleCheck, color: CoresIdv.verde, size: 28),
        ),
        const SizedBox(height: 16),
        Text('Código gerado!', style: fonteIdv(tamanho: 20, peso: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          resumo.texto,
          key: const Key('resumo-geracao'),
          textAlign: TextAlign.center,
          style: fonteIdv(cor: CoresIdv.textoSecundario, altura: 1.45),
        ),
        if (resumo.arquivosComProblema > 0) ...[
          const SizedBox(height: 16),
          const _Caixa(
            tipo: _TipoCaixa.aviso,
            icone: FontAwesomeIcons.triangleExclamation,
            texto: 'Alguns arquivos foram gerados com problema (truncados ou com falha). '
                'Eles aparecem marcados na visualização do código.',
          ),
        ],
        if (_resultado?.github != null) ...[
          const SizedBox(height: 16),
          _buildResultadoGithub(_resultado!.github!),
        ],
      ],
    );
  }

  Widget _buildResultadoGithub(ResultadoGithubGeracao github) {
    final repo = github.repositorio;
    final url = github.urlParaAbrir;
    final String texto;
    if (github.ok && repo != null) {
      final branch = repo.branch;
      texto = github.branchUrl != null && branch != null
          ? 'Publicado em ${repo.nomeCompleto}, no branch novo "$branch" (o branch principal não foi alterado).'
          : 'Publicado no GitHub em ${repo.nomeCompleto}.';
    } else {
      texto = github.message ??
          'O código foi salvo, mas não foi enviado ao GitHub. Use "Publicar no GitHub" para tentar de novo.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Caixa(
          key: const Key('resultado-github'),
          tipo: github.ok ? _TipoCaixa.sucesso : _TipoCaixa.aviso,
          icone: github.ok ? FontAwesomeIcons.github : FontAwesomeIcons.triangleExclamation,
          texto: texto,
        ),
        // Só faz sentido quando o código chegou ao GitHub.
        if (github.ok && github.ci != null) ...[
          const SizedBox(height: 10),
          _Caixa(
            key: const Key('resultado-ci'),
            tipo: github.ci!.incluido ? _TipoCaixa.info : _TipoCaixa.aviso,
            icone: github.ci!.incluido ? FontAwesomeIcons.circleCheck : FontAwesomeIcons.circleInfo,
            texto: github.ci!.descricao,
          ),
        ],
        if (github.ok && github.pages != null) ...[
          const SizedBox(height: 10),
          _Caixa(
            key: const Key('resultado-pages'),
            tipo: github.pages!.ativado ? _TipoCaixa.info : _TipoCaixa.aviso,
            icone: github.pages!.ativado ? FontAwesomeIcons.globe : FontAwesomeIcons.circleInfo,
            texto: github.pages!.descricao,
          ),
        ],
        if (arquivoUrlAbrivel(url) || (github.pages?.ativado ?? false)) ...[
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              if (arquivoUrlAbrivel(url))
                BotaoSecundarioIdv(
                  rotulo: github.ok ? 'Abrir no GitHub' : 'Abrir repositório',
                  icone: FontAwesomeIcons.arrowUpRightFromSquare,
                  aoTocar: () => _abrirNoGithub(url),
                ),
              if (github.pages?.ativado ?? false)
                BotaoSecundarioIdv(
                  key: const Key('abrir-site'),
                  rotulo: 'Abrir site',
                  icone: FontAwesomeIcons.globe,
                  aoTocar: () => _abrirNoGithub(github.pages!.url),
                ),
            ],
          ),
        ],
      ],
    );
  }

  // ------------------------------------------------------------- Destino

  Widget _carregandoLinha(String texto) {
    return Row(
      children: [
        const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2, color: CoresIdv.laranja),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(texto, style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario))),
      ],
    );
  }

  Widget _buildDestino() {
    final noGithub = _destino != _Destino.sistema;
    final caixas = LayoutBuilder(builder: (context, c) {
      final projeto = _CaixaDestino(
        key: const Key('destino-projeto'),
        icone: FontAwesomeIcons.database,
        titulo: 'Só no projeto',
        texto: 'Fica salvo no sistema, na aba Código. Dá para publicar no GitHub depois.',
        selecionada: !noGithub,
        aoTocar: _gerando ? null : () => _mudarDestino(_Destino.sistema),
      );
      final github = _CaixaDestino(
        key: const Key('destino-github'),
        icone: FontAwesomeIcons.github,
        titulo: 'No GitHub',
        texto: _carregandoGithub
            ? 'Verificando a conexão…'
            : _githubDisponivel
                ? 'Também envia para um repositório seu (novo ou existente).'
                : 'Indisponível: o GitHub não está configurado neste servidor.',
        selecionada: noGithub,
        aoTocar: _gerando || _carregandoGithub || !_githubDisponivel
            ? null
            : () => _mudarDestino(noGithub ? _destino : _Destino.novo),
      );
      if (c.maxWidth < 420) {
        return Column(children: [projeto, const SizedBox(height: 10), github]);
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [Expanded(child: projeto), const SizedBox(width: 12), Expanded(child: github)],
        ),
      );
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_carregandoGithub && _githubDisponivel)
          KeyedSubtree(key: const Key('opcoes-destino'), child: caixas)
        else
          caixas,
        if (!_carregandoGithub && !_githubDisponivel) ...[
          const SizedBox(height: 8),
          Text(
            'O código fica salvo no projeto. (A integração com o GitHub não está disponível neste servidor.)',
            key: const Key('destino-sem-github'),
            style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario, altura: 1.4),
          ),
        ],
        if (noGithub && _githubDisponivel) ...[
          const SizedBox(height: 14),
          if (!_githubConectado)
            _buildConectarGithub()
          else ...[
            OpcoesIdv<_Destino>(
              opcoes: const [_Destino.novo, _Destino.existente],
              valor: _destino,
              aoMudar: _mudarDestino,
              rotulo: (d) => _rotulosDestino[d]!,
            ),
            const SizedBox(height: 12),
            if (_destino == _Destino.novo) _buildRepositorioNovo() else _buildRepositorioExistente(),
          ],
        ],
      ],
    );
  }

  Widget _buildConectarGithub() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Caixa(
          key: const Key('aviso-conectar-github'),
          tipo: _TipoCaixa.info,
          icone: FontAwesomeIcons.github,
          texto: _aguardandoAutorizacao
              ? 'Autorize o acesso na aba do GitHub que abriu no navegador. Esta janela atualiza sozinha.'
              : 'Conecte sua conta do GitHub para salvar o código lá.',
        ),
        if (_erroGithub != null) ...[
          const SizedBox(height: 10),
          _Caixa(tipo: _TipoCaixa.erro, icone: FontAwesomeIcons.circleExclamation, texto: _erroGithub!),
        ],
        const SizedBox(height: 12),
        if (_aguardandoAutorizacao)
          Row(
            children: [
              Expanded(child: _carregandoLinha('Aguardando a autorização…')),
              BotaoSecundarioIdv(rotulo: 'Cancelar conexão', aoTocar: _cancelarConexao),
            ],
          )
        else
          BotaoSecundarioIdv(
            rotulo: _conectando ? 'Abrindo o GitHub…' : 'Conectar GitHub',
            icone: FontAwesomeIcons.github,
            aoTocar: _conectando ? null : _conectarGithub,
          ),
      ],
    );
  }

  /// Projeto com tela (não API) pode publicar uma prévia no GitHub Pages.
  bool get _aceitaPages => projetoAceitaPages(_contexto?.projeto.tipo);

  Widget _buildRepositorioNovo() {
    final login = _githubStatus?.login;
    final erroNome = validarNomeRepo(_nomeRepoController.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('nome-repositorio'),
          controller: _nomeRepoController,
          maxLength: 100,
          style: fonteIdv(),
          onChanged: (_) => setState(() => _nomeRepoEditado = true),
          decoration: decoracaoCampoIdv(
            dica: 'nome-do-repositorio',
            prefixo: login == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: 14, right: 2),
                    child: Text('$login /', style: fonteIdv(cor: CoresIdv.textoSecundario)),
                  ),
          ).copyWith(
            errorText: erroNome,
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          ),
        ),
        Row(
          children: [
            Switch(
              key: const Key('repositorio-privado'),
              value: _privado,
              activeThumbColor: CoresIdv.azul,
              onChanged: (valor) => setState(() => _privado = valor),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _privado
                    ? 'Privado: só você (e quem você convidar) vê o código.'
                    : 'Público: qualquer pessoa pode ver o código.',
                style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario),
              ),
            ),
          ],
        ),
        if (_aceitaPages) ...[
          Row(
            children: [
              Switch(
                key: const Key('publicar-pages'),
                value: _pages,
                activeThumbColor: CoresIdv.azul,
                onChanged: (valor) => setState(() => _pages = valor),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Publicar prévia no GitHub Pages: site em HTML vai direto; apps React (Vite) e '
                  'Flutter são compilados pelo GitHub Actions.',
                  style: fonteIdv(tamanho: 13, cor: CoresIdv.textoSecundario),
                ),
              ),
            ],
          ),
          if (_pages && _privado) ...[
            const SizedBox(height: 4),
            const _Caixa(
              key: Key('aviso-pages-privado'),
              tipo: _TipoCaixa.aviso,
              icone: FontAwesomeIcons.triangleExclamation,
              texto: 'Repositório privado: no plano gratuito do GitHub, o Pages só funciona em repositório '
                  'público. O código é publicado mesmo assim, mas o site pode não ser ligado. Para garantir '
                  'o site, deixe o repositório público.',
            ),
            const SizedBox(height: 8),
          ],
        ],
        Text(
          'O repositório é criado na sua conta do GitHub assim que o código ficar pronto.',
          style: fonteIdv(tamanho: 12, cor: CoresIdv.textoSecundario, altura: 1.4),
        ),
      ],
    );
  }

  Widget _buildRepositorioExistente() {
    if (_carregandoRepos) return _carregandoLinha('Carregando seus repositórios…');
    if (_erroRepos != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Caixa(tipo: _TipoCaixa.erro, icone: FontAwesomeIcons.circleExclamation, texto: _erroRepos!),
          const SizedBox(height: 10),
          BotaoSecundarioIdv(rotulo: 'Tentar de novo', icone: FontAwesomeIcons.rotateRight, aoTocar: _carregarRepositorios),
        ],
      );
    }
    final repositorios = _repositorios ?? const <RepositorioDisponivel>[];
    if (repositorios.isEmpty) {
      return Text(
        'Nenhum repositório com permissão de escrita na sua conta. Use "Repositório novo".',
        key: const Key('sem-repositorios'),
        style: fonteIdv(tamanho: 13.5, cor: CoresIdv.textoSecundario, altura: 1.4),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SelecaoIdv<RepositorioDisponivel>(
          key: const Key('selecao-repositorio'),
          hint: 'Escolha o repositório',
          valor: _repoSelecionado,
          itens: repositorios,
          rotulo: (r) => r.nomeCompleto,
          icone: (r) => r.privado ? FontAwesomeIcons.lock : FontAwesomeIcons.bookOpen,
          aoMudar: (r) => setState(() => _repoSelecionado = r),
        ),
        const SizedBox(height: 8),
        Text(
          'O código vai num branch novo (fabrica-de-software/codigo-…), sem mexer no branch principal. '
          'Depois é só abrir um pull request no GitHub, se quiser juntar.',
          style: fonteIdv(tamanho: 12, cor: CoresIdv.textoSecundario, altura: 1.4),
        ),
      ],
    );
  }

  // Lembrete discreto de que o código é gerado por IA.
  Widget _buildAvisoFixo() {
    final texto = _fase == _Fase.sucesso
        ? 'Código gerado por IA: revise antes de usar.'
        : 'Código gerado por IA: revise antes de usar. Pode levar de 5 a 15 minutos.';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(FontAwesomeIcons.circleInfo, size: 13, color: CoresIdv.textoSecundario),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            key: const Key('aviso-ia'),
            style: fonteIdv(tamanho: 12, cor: CoresIdv.textoSecundario, altura: 1.4),
          ),
        ),
      ],
    );
  }

  /// Etapa atual da geração e a barra de progresso, no mesmo bloco laranja
  /// do "Novo documento com IA".
  Widget _buildProgresso() {
    final status = _status;
    final fracao = status?.fracao;
    final rotulo = status != null ? status.rotulo : rotuloEtapaGeracao(null);

    Widget barra(double? valor) => LinearProgressIndicator(
          key: const Key('barra-progresso'),
          value: valor,
          minHeight: 8,
          backgroundColor: StyleProjetos.tinta(0x14),
          valueColor: const AlwaysStoppedAnimation<Color>(CoresIdv.laranja),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_reanexado) ...[
          const _Caixa(
            key: Key('aviso-reanexado'),
            tipo: _TipoCaixa.info,
            icone: FontAwesomeIcons.arrowsRotate,
            texto: 'Já havia uma geração em andamento para este projeto: acompanhando o progresso dela. '
                'As opções desta janela não foram aplicadas a ela.',
          ),
          const SizedBox(height: 12),
        ],
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CoresIdv.laranjaSuave,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      rotulo,
                      key: const Key('rotulo-progresso'),
                      style: fonteIdv(tamanho: 13, peso: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (fracao != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '${(fracao * 100).round()}%',
                      style: fonteIdv(tamanho: 13, peso: FontWeight.w700, cor: CoresIdv.laranja),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                // Determinada (arquivos concluídos / total) quando o plano já
                // existe; indeterminada antes disso.
                child: fracao == null
                    ? barra(null)
                    : TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: fracao),
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOut,
                        builder: (context, valor, _) => barra(valor),
                      ),
              ),
              const SizedBox(height: 10),
              if (_destinoEscolhido != null && !_reanexado) ...[
                Text(
                  _destino == _Destino.novo
                      ? 'Ao terminar, o código será publicado no repositório novo "${_nomeRepoController.text.trim()}".'
                      : 'Ao terminar, o código será publicado em ${_repoSelecionado?.nomeCompleto}, num branch novo.',
                  key: const Key('destino-durante-geracao'),
                  style: fonteIdv(tamanho: 12, cor: CoresIdv.textoSecundario, altura: 1.4),
                ),
                const SizedBox(height: 6),
              ],
              Text(
                'Você pode fechar esta janela: a geração continua no servidor. Para voltar a acompanhá-la, '
                'abra “Gerar Código com IA” e clique em “Gerar código”.',
                style: fonteIdv(tamanho: 12, cor: CoresIdv.textoSecundario, altura: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _TipoCaixa { aviso, erro, info, sucesso }

/// Aviso em bloco (erro, atenção, informação) no estilo dos avisos da IDV:
/// fundo suave da cor, ícone colorido e o texto no tom do tema (funciona no
/// modo escuro).
class _Caixa extends StatelessWidget {
  const _Caixa({super.key, required this.tipo, required this.icone, required this.texto});

  final _TipoCaixa tipo;
  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final cor = switch (tipo) {
      _TipoCaixa.erro => CoresIdv.vermelho,
      _TipoCaixa.aviso => const Color(0xFFE0A100),
      _TipoCaixa.info => CoresIdv.laranja,
      _TipoCaixa.sucesso => CoresIdv.verde,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icone, size: 16, color: cor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto, style: fonteIdv(tamanho: 13, altura: 1.4)),
          ),
        ],
      ),
    );
  }
}

/// Uma das duas caixas de "Onde salvar o código".
class _CaixaDestino extends StatelessWidget {
  const _CaixaDestino({
    super.key,
    required this.icone,
    required this.titulo,
    required this.texto,
    required this.selecionada,
    required this.aoTocar,
  });

  final IconData icone;
  final String titulo;
  final String texto;
  final bool selecionada;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final habilitada = aoTocar != null || selecionada;
    return Opacity(
      opacity: habilitada ? 1 : 0.55,
      child: Material(
        color: selecionada ? CoresIdv.laranjaSuave : CoresIdv.campo,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selecionada ? CoresIdv.laranja : CoresIdv.borda,
            width: selecionada ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icone, size: 18, color: selecionada ? CoresIdv.laranja : CoresIdv.azul),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: fonteIdv(tamanho: 14, peso: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(texto,
                          style: fonteIdv(tamanho: 12.5, cor: CoresIdv.textoSecundario, altura: 1.35)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selecionada ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  size: 18,
                  color: selecionada ? CoresIdv.laranja : CoresIdv.textoSecundario,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkPequeno extends StatelessWidget {
  const _LinkPequeno(this.texto, this.aoTocar);
  final String texto;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: aoTocar,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        foregroundColor: CoresIdv.laranja,
      ),
      child: Text(texto, style: fonteIdv(tamanho: 12.5, peso: FontWeight.w600, cor: CoresIdv.laranja)),
    );
  }
}
