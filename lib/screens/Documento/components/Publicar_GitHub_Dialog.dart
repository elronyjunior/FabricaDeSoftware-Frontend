// ignore_for_file: file_names

import 'dart:async';
import 'dart:math' as math;

import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/painel_idv.dart';
import 'package:fabrica_software_app/models/codigo_fonte.dart';
import 'package:fabrica_software_app/models/github_publicacao.dart';
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:fabrica_software_app/services/github_service.dart';
import 'package:fabrica_software_app/utils/abrir_url.dart';
import 'package:fabrica_software_app/utils/cancelamento_polling.dart';
import 'package:fabrica_software_app/utils/mensagem_erro.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

const int _limiteDescricao = 350;

enum _Passo { verificando, erroStatus, naoConfigurado, desconectado, aguardando, formulario, publicado }

enum _TipoCaixa { aviso, erro, info }

/// Diálogo "Publicar no GitHub", no cartão das confirmações da IDV.
///
/// Passo 1 - conexão: consulta GET /github/status. Se o servidor não tem o
/// GitHub configurado, avisa; se o usuário ainda não conectou a própria
/// conta, abre o OAuth no navegador e faz polling do status (2 s, até ~3
/// min) até a conta ficar conectada.
///
/// Passo 2 - formulário: nome do repositório (validado em tempo real),
/// descrição opcional e visibilidade (privado por padrão). Publicar cria um
/// repositório novo na conta do usuário com todos os arquivos num único
/// commit.
///
/// Republicar ([repositorioExistente] != null): o backend reaproveita o
/// repositório salvo e ignora o nome informado (mas `nomeRepo` continua
/// obrigatório no POST). O formulário mostra o nome do repositório existente
/// (somente leitura) e envia esse nome.
///
/// GitHub Pages ([aceitaPages]): só em projeto com tela (não API) aparece a opção
/// "Publicar como site"; com o repositório privado, um aviso explica que no
/// plano gratuito o Pages só funciona em repositório público.
///
/// Resultado do pop: o [RepositorioGithub] publicado (mesmo se o usuário
/// fechar o diálogo tocando fora), ou null se nada foi publicado.
class PublicarGithubDialog extends StatefulWidget {
  final int documentoId;

  /// Texto base (nome do projeto ou título do documento) para sugerir o nome
  /// do repositório com [sugerirNomeRepo].
  final String nomeBase;

  /// Repositório já ligado ao documento ("Publicar novamente"): publicado
  /// ou criado mas com o envio dos arquivos incompleto.
  final RepositorioGithub? repositorioExistente;

  /// O projeto tem tela (não é API): só então dá para ligar o GitHub Pages.
  final bool aceitaPages;

  /// Injetáveis para testes.
  final GithubApi? service;
  final AbrirUrlExterna? abrirUrl;
  final Duration intervaloPolling;
  final Duration tempoLimiteConexao;

  const PublicarGithubDialog({
    super.key,
    required this.documentoId,
    required this.nomeBase,
    this.repositorioExistente,
    this.aceitaPages = false,
    this.service,
    this.abrirUrl,
    this.intervaloPolling = const Duration(seconds: 2),
    this.tempoLimiteConexao = const Duration(minutes: 3),
  });

  @override
  State<PublicarGithubDialog> createState() => _PublicarGithubDialogState();
}

class _PublicarGithubDialogState extends State<PublicarGithubDialog> {
  late final GithubApi _service = widget.service ?? GithubService();
  late final AbrirUrlExterna _abrirUrl = widget.abrirUrl ?? abrirUrlExterna;
  final _nomeController = TextEditingController();
  final _descricaoController = TextEditingController();
  CancelamentoPolling _cancelamentoConexao = CancelamentoPolling();

  _Passo _passo = _Passo.verificando;
  String? _erroPasso; // erro do passo de conexão
  String? _login;
  String? _urlAutorizacao;
  bool _navegadorNaoAbriu = false;
  bool _conectando = false;
  bool _desconectando = false;

  bool _privado = true;
  bool _pages = true; // Projeto com tela: a prévia no Pages já vem pedida.
  bool _publicando = false;
  String? _erroNome; // 409 nome_em_uso
  String? _erroPublicacao;
  String? _repositorioUrlComErro; // 502/500 com repositório já existente
  bool _podeTentarDeNovo = false;
  bool _semPermissao = false; // 502 github_sem_permissao -> "Reconectar GitHub"
  ResultadoPublicacao? _resultado;

  // Repositório que já foi criado numa tentativa que falhou no envio dos
  // arquivos (erro 502/500 com repositorio_url). Se o usuário fechar o
  // diálogo assim, o visualizador passa a mostrar "envio não concluído".
  RepositorioGithub? _repositorioParcial;

  bool get _republicando => widget.repositorioExistente != null;

  /// A opção do GitHub Pages aparece só em projeto Web e quando o site ainda
  /// não está ligado (republicar mantém o link que já existe).
  bool get _mostrarPages => widget.aceitaPages && widget.repositorioExistente?.pagesUrl == null;

  /// O que o diálogo devolve ao fechar: o repositório publicado, ou o criado
  /// pela metade, ou null.
  RepositorioGithub? get _repositorioParaDevolver => _resultado?.repositorio ?? _repositorioParcial;

  @override
  void initState() {
    super.initState();
    _nomeController.text = _nomeInicial();
    _privado = widget.repositorioExistente?.privado ?? true;
    _verificarStatus();
  }

  /// Republicar: o nome do repositório existente (o backend exige `nomeRepo`
  /// mesmo ao republicar). Primeira publicação: sugestão a partir do nome do
  /// projeto/documento.
  String _nomeInicial() {
    final existente = widget.repositorioExistente;
    if (existente != null && nomeRepoValido(existente.nome)) return existente.nome;
    return sugerirNomeRepo(widget.nomeBase);
  }

  @override
  void dispose() {
    _cancelamentoConexao.cancelar();
    _nomeController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ Passo 1: conexão

  Future<void> _verificarStatus() async {
    setState(() {
      _passo = _Passo.verificando;
      _erroPasso = null;
    });

    try {
      final status = await _service.status();
      if (!mounted) return;
      setState(() {
        _login = status.login;
        if (!status.configurado) {
          _passo = _Passo.naoConfigurado;
        } else if (!status.conectado) {
          _passo = _Passo.desconectado;
        } else {
          _passo = _Passo.formulario;
        }
      });
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _passo = _Passo.erroStatus;
        _erroPasso = mensagemDeErro(erro, padrao: 'Não foi possível verificar a conexão com o GitHub.');
      });
    }
  }

  Future<void> _conectar() async {
    if (_conectando) return;
    setState(() {
      _conectando = true;
      _erroPasso = null;
    });

    try {
      final conexao = await _service.iniciarConexao();
      if (!mounted) return;

      if (!arquivoUrlAbrivel(conexao.url)) {
        setState(() {
          _conectando = false;
          _erroPasso = 'O servidor devolveu um link de autorização inválido. Tente novamente.';
        });
        return;
      }

      _urlAutorizacao = conexao.url;
      final aberto = await _abrirUrl(Uri.parse(conexao.url));
      if (!mounted) return;

      setState(() {
        _conectando = false;
        _navegadorNaoAbriu = !aberto;
        _passo = _Passo.aguardando;
      });
      unawaited(_aguardarAutorizacao(conexao.expiraEmSegundos));
    } on GithubApiException catch (erro) {
      if (!mounted) return;
      setState(() {
        _conectando = false;
        if (erro.naoConfigurado) {
          _passo = _Passo.naoConfigurado;
        } else {
          _erroPasso = erro.message;
        }
      });
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _conectando = false;
        _erroPasso = mensagemDeErro(erro, padrao: 'Não foi possível iniciar a conexão com o GitHub.');
      });
    }
  }

  /// Polling do status (a cada 2 s, até ~3 min) até a conta ficar conectada.
  Future<void> _aguardarAutorizacao(int? expiraEmSegundos) async {
    _cancelamentoConexao.cancelar();
    final cancelamento = _cancelamentoConexao = CancelamentoPolling();

    var limite = widget.tempoLimiteConexao;
    if (expiraEmSegundos != null && expiraEmSegundos > 0) {
      final expiracao = Duration(seconds: expiraEmSegundos);
      if (expiracao < limite) limite = expiracao;
    }
    final intervalo = widget.intervaloPolling;
    final tentativas = math.max(1, (limite.inMilliseconds / math.max(1, intervalo.inMilliseconds)).ceil());

    for (var i = 0; i < tentativas; i++) {
      await cancelamento.esperar(intervalo);
      if (cancelamento.cancelado || !mounted) return;

      try {
        final status = await _service.status();
        if (cancelamento.cancelado || !mounted) return;
        if (status.conectado) {
          setState(() {
            _login = status.login;
            _passo = _Passo.formulario;
          });
          return;
        }
      } catch (_) {
        // Falha transitória: tenta de novo no próximo ciclo.
        if (cancelamento.cancelado || !mounted) return;
      }
    }

    if (cancelamento.cancelado || !mounted) return;
    setState(() {
      _passo = _Passo.desconectado;
      _erroPasso = 'Tempo esgotado aguardando a autorização no GitHub. Conecte novamente.';
    });
  }

  void _cancelarConexao() {
    _cancelamentoConexao.cancelar();
    setState(() {
      _passo = _Passo.desconectado;
      _erroPasso = null;
    });
  }

  Future<void> _reabrirNavegador() async {
    final url = _urlAutorizacao;
    if (url == null) return;
    final aberto = await _abrirUrl(Uri.parse(url));
    if (!mounted) return;
    setState(() => _navegadorNaoAbriu = !aberto);
  }

  Future<void> _desconectar() async {
    if (_desconectando) return;
    setState(() {
      _desconectando = true;
      _erroPublicacao = null;
      _semPermissao = false;
    });

    try {
      await _service.desconectar();
      if (!mounted) return;
      setState(() {
        _desconectando = false;
        _login = null;
        _erroPasso = null;
        _passo = _Passo.desconectado;
      });
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _desconectando = false;
        _erroPublicacao = mensagemDeErro(erro, padrao: 'Não foi possível desconectar a conta do GitHub.');
        _podeTentarDeNovo = false;
        _repositorioUrlComErro = null;
      });
    }
  }

  /// "Reconectar GitHub" (token sem permissão): limpa a conexão atual e
  /// refaz o OAuth. A limpeza vem ANTES porque o polling de /github/status
  /// só pode ver `conectado == true` depois da NOVA autorização; com o token
  /// antigo ainda salvo ele veria "conectado" na hora.
  Future<void> _reconectar() async {
    if (_desconectando || _conectando) return;
    setState(() {
      _desconectando = true;
      _erroPublicacao = null;
      _semPermissao = false;
    });

    try {
      await _service.desconectar();
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _desconectando = false;
        _erroPublicacao = mensagemDeErro(erro, padrao: 'Não foi possível desconectar a conta do GitHub.');
      });
      return;
    }
    if (!mounted) return;

    setState(() {
      _desconectando = false;
      _login = null;
      _erroPasso = null;
      _passo = _Passo.desconectado;
    });
    await _conectar();
  }

  // ----------------------------------------------------------- Passo 2: publicar

  String get _nome => _nomeController.text;

  String? get _erroDoNome => _erroNome ?? nomeRepoErro(_nome);

  Future<void> _publicar() async {
    if (_publicando || nomeRepoErro(_nome) != null) return;

    // Ao republicar o repositório já existe: nome e visibilidade não mudam e
    // a descrição não se aplica.
    final descricao = _republicando ? '' : _descricaoController.text.trim();
    setState(() {
      _publicando = true;
      _erroNome = null;
      _erroPublicacao = null;
      _repositorioUrlComErro = null;
      _podeTentarDeNovo = false;
      _semPermissao = false;
    });

    try {
      final resultado = await _service.publicar(
        widget.documentoId,
        nomeRepo: _nome,
        privado: _privado,
        descricao: descricao.isEmpty ? null : descricao,
        pages: _mostrarPages && _pages,
      );
      if (!mounted) return;
      setState(() {
        _publicando = false;
        _resultado = resultado;
        _passo = _Passo.publicado;
      });
    } on GithubApiException catch (erro) {
      await _tratarErroDePublicacao(erro);
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _publicando = false;
        _erroPublicacao = mensagemDeErro(erro, padrao: 'Não foi possível publicar no GitHub. Tente novamente.');
        _podeTentarDeNovo = true;
      });
    }
  }

  Future<void> _tratarErroDePublicacao(GithubApiException erro) async {
    if (erro.tokenInvalido) {
      // O token salvo não serve mais: limpa a conexão (idempotente) antes de
      // voltar ao passo de conectar, para o polling do OAuth não enxergar o
      // token antigo como "conectado".
      try {
        await _service.desconectar();
      } catch (_) {
        // Sem problema: o fluxo de conexão continua mesmo assim.
      }
    }
    if (!mounted) return;

    setState(() {
      _publicando = false;

      if (erro.precisaConectar) {
        // 412: volta ao passo de conexão.
        _passo = _Passo.desconectado;
        _erroPasso = erro.tokenInvalido
            ? 'O GitHub recusou o acesso salvo (token inválido ou revogado). Conecte sua conta novamente para continuar.'
            : 'Sua conta do GitHub não está conectada (ou a conexão expirou). Conecte para continuar.';
      } else if (erro.naoConfigurado) {
        _passo = _Passo.naoConfigurado;
      } else if (erro.nomeEmUso) {
        _erroNome = 'Já existe um repositório com este nome na sua conta do GitHub. Escolha outro nome.';
      } else if (erro.publicacaoEmAndamento) {
        _erroPublicacao =
            'Já existe uma publicação em andamento para este código. Aguarde alguns instantes e tente novamente.';
      } else if (erro.semPermissao) {
        // 502: token sem permissão -> refazer a autorização.
        _erroPublicacao = erro.message;
        _semPermissao = true;
        _guardarRepositorioParcial(erro);
      } else {
        // 502 (github_erro) e 500 (ex.: código enviado, mas não registrado no
        // sistema) podem trazer o repositório já criado.
        _erroPublicacao = erro.message;
        _podeTentarDeNovo = erro.erroDeServidor;
        _guardarRepositorioParcial(erro);
      }
    });
  }

  /// Guarda o repositório que o backend já criou (repositorio_url) para
  /// oferecer "Abrir repositório" e para o visualizador mostrar o estado
  /// "criado, mas o envio não foi concluído" se o diálogo for fechado.
  void _guardarRepositorioParcial(GithubApiException erro) {
    final url = erro.temRepositorioAbrivel ? erro.repositorioUrl : null;
    _repositorioUrlComErro = url;
    if (url != null && !_republicando) {
      _repositorioParcial = RepositorioGithub.fromJson({'url': url, 'privado': _privado});
    }
  }

  Future<void> _abrirRepositorio(String? url) async {
    final aberto = await abrirUrlSegura(url, abrir: _abrirUrl);
    if (!aberto && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o repositório.'), backgroundColor: Colors.red),
      );
    }
  }

  void _fechar() => Navigator.of(context).pop(_repositorioParaDevolver);

  // --------------------------------------------------------------------- Build

  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final estreito = tamanho.width < 600;
    final margemHorizontal = estreito ? 20.0 : 28.0;

    return PopScope(
      // Enquanto publica, o diálogo não fecha; depois de publicar (ou de
      // criar o repositório pela metade), qualquer forma de fechar (X,
      // Fechar, toque fora, voltar) devolve o repositório ao visualizador.
      canPop: !_publicando && _repositorioParaDevolver == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (!_publicando && _repositorioParaDevolver != null) _fechar();
      },
      // Mesmo cartão das confirmações da IDV (ConfirmacaoIdv): superfície do
      // tema, cantos grandes e o tema da IDV para os campos e botões.
      child: Dialog(
        backgroundColor: StyleProjetos.superficie,
        surfaceTintColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(horizontal: estreito ? 16 : 40, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(StyleProjetos.sidebarAbertaRaio)),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: temaIdv(Theme.of(context)),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 540, maxHeight: tamanho.height * 0.9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCabecalho(margemHorizontal),
                Divider(height: 1, color: StyleProjetos.tinta(0x1F)),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(margemHorizontal, 22, margemHorizontal, 18),
                    child: _buildCorpo(),
                  ),
                ),
                _buildRodape(margemHorizontal),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCabecalho(double margemHorizontal) {
    return Padding(
      padding: EdgeInsets.fromLTRB(margemHorizontal, 22, 14, 18),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: StyleProjetos.gradienteLaranja),
            child: const Icon(FontAwesomeIcons.github, color: Colors.white, size: 19),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Publicar no GitHub',
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: StyleProjetos.texto,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _republicando
                      ? 'Envie o código de novo para o repositório existente'
                      : 'Envie o código gerado para um repositório seu',
                  style: fonteIdv(tamanho: 12.5, cor: StyleProjetos.textoSecundario),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Fechar',
            onPressed: _publicando ? null : _fechar,
            icon: Icon(Icons.close, color: StyleProjetos.textoSecundario),
          ),
        ],
      ),
    );
  }

  Widget _buildCorpo() {
    switch (_passo) {
      case _Passo.verificando:
        return _buildCarregando('Verificando conexão com o GitHub…');
      case _Passo.erroStatus:
        return _buildCaixa(
          tipo: _TipoCaixa.erro,
          icone: FontAwesomeIcons.circleExclamation,
          texto: _erroPasso ?? 'Erro inesperado.',
        );
      case _Passo.naoConfigurado:
        return _buildCaixa(
          key: const Key('github-nao-configurado'),
          tipo: _TipoCaixa.aviso,
          icone: FontAwesomeIcons.gear,
          texto: 'A integração com o GitHub não está configurada neste servidor.',
        );
      case _Passo.desconectado:
        return _buildDesconectado();
      case _Passo.aguardando:
        return _buildAguardando();
      case _Passo.formulario:
        return _buildFormulario();
      case _Passo.publicado:
        return _buildPublicado();
    }
  }

  Widget _buildCarregando(String texto) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: CoresIdv.laranja),
            const SizedBox(height: 16),
            Text(texto, style: fonteIdv(cor: StyleProjetos.textoSecundario)),
          ],
        ),
      ),
    );
  }

  Widget _buildDesconectado() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_erroPasso != null) ...[
          _buildCaixa(
            key: const Key('erro-conexao'),
            tipo: _TipoCaixa.erro,
            icone: FontAwesomeIcons.circleExclamation,
            texto: _erroPasso!,
          ),
          const SizedBox(height: 16),
        ],
        Text(
          'Conecte a sua conta do GitHub para publicar o código num repositório seu. '
          'Você será levado ao GitHub para autorizar o acesso e depois volta para cá.',
          style: fonteIdv(tamanho: 14, cor: StyleProjetos.textoSecundario, altura: 1.45),
        ),
      ],
    );
  }

  Widget _buildAguardando() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCarregando('Aguardando autorização no navegador…'),
        Text(
          'Conclua a autorização na janela do GitHub. Esta tela atualiza sozinha quando a conexão for confirmada.',
          textAlign: TextAlign.center,
          style: fonteIdv(tamanho: 12.5, cor: StyleProjetos.textoSecundario, altura: 1.4),
        ),
        if (_navegadorNaoAbriu) ...[
          const SizedBox(height: 16),
          _buildCaixa(
            key: const Key('aviso-navegador'),
            tipo: _TipoCaixa.aviso,
            icone: FontAwesomeIcons.arrowUpRightFromSquare,
            texto: 'Não foi possível abrir o navegador automaticamente. Toque em “Abrir novamente”.',
          ),
        ],
      ],
    );
  }

  String _textoDoAviso() {
    final existente = widget.repositorioExistente;
    if (existente == null) {
      return 'Isto cria um repositório novo na sua conta do GitHub e envia todos os arquivos num único commit.';
    }
    if (!existente.publicado) {
      return 'O repositório ${existente.nomeCompleto} foi criado, mas o envio dos arquivos não foi concluído. '
          'Ao publicar novamente, o mesmo repositório é reaproveitado e todos os arquivos são enviados num '
          'único commit.';
    }
    return 'Este código já foi publicado em ${existente.nomeCompleto}. Ao publicar novamente, o mesmo '
        'repositório é reaproveitado (nome e visibilidade não mudam) e todos os arquivos são enviados de novo '
        'num único commit.';
  }

  String _textoAvisoPagesPrivado() {
    const base = 'No plano gratuito do GitHub, o Pages só funciona em repositório público: o código é publicado '
        'mesmo assim, mas o site pode não ser ligado.';
    return _republicando
        ? 'Este repositório é privado. $base Para ter o site, deixe o repositório público no GitHub '
            '(Settings → General) e publique de novo.'
        : 'Repositório privado. $base Para garantir o site, desmarque "Repositório privado".';
  }

  Widget _buildFormulario() {
    final erroDoNome = _erroDoNome;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Conta conectada, num campo da IDV.
        Container(
          padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
          decoration: BoxDecoration(
            color: CoresIdv.campo,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CoresIdv.borda),
          ),
          child: Row(
            children: [
              Icon(FontAwesomeIcons.github, size: 16, color: StyleProjetos.texto),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _login != null ? '@$_login' : 'Conta conectada',
                  key: const Key('login-github'),
                  style: fonteIdv(tamanho: 14, peso: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: (_publicando || _desconectando) ? null : _desconectar,
                style: TextButton.styleFrom(
                  foregroundColor: StyleProjetos.textoSecundario,
                  visualDensity: VisualDensity.compact,
                  textStyle: fonteIdv(tamanho: 12.5, peso: FontWeight.w600),
                ),
                child: const Text('Desconectar'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const RotuloIdv('Nome do repositório', obrigatorio: true),
        TextField(
          key: const Key('nome-repositorio'),
          controller: _nomeController,
          // Republicar reaproveita o repositório salvo: o nome é só informativo.
          enabled: !_publicando && !_republicando,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() => _erroNome = null),
          onSubmitted: (_) => _publicar(),
          style: fonteIdv(),
          decoration: decoracaoCampoIdv(dica: 'meu-projeto').copyWith(
            errorText: erroDoNome,
            errorMaxLines: 3,
            helperText: _republicando ? 'O repositório já existe: o nome não pode ser alterado.' : null,
            helperMaxLines: 2,
            helperStyle: fonteIdv(tamanho: 12, cor: StyleProjetos.textoSecundario),
          ),
        ),
        if (!_republicando) ...[
          const SizedBox(height: 18),
          const RotuloIdv('Descrição (opcional)'),
          TextField(
            key: const Key('descricao-repositorio'),
            controller: _descricaoController,
            enabled: !_publicando,
            maxLength: _limiteDescricao,
            maxLines: 2,
            style: fonteIdv(),
            decoration: decoracaoCampoIdv(dica: 'Uma frase sobre o que o projeto faz'),
          ),
          SwitchListTile(
            key: const Key('switch-privado'),
            contentPadding: EdgeInsets.zero,
            value: _privado,
            activeTrackColor: CoresIdv.laranja,
            onChanged: _publicando ? null : (valor) => setState(() => _privado = valor),
            title: Text('Repositório privado', style: fonteIdv(tamanho: 14, peso: FontWeight.w600)),
            subtitle: Text(
              _privado
                  ? 'Só você (e quem você convidar) poderá ver o repositório.'
                  : 'Qualquer pessoa na internet poderá ver o repositório.',
              style: fonteIdv(tamanho: 12.5, cor: StyleProjetos.textoSecundario),
            ),
          ),
        ],
        if (_mostrarPages) ...[
          SwitchListTile(
            key: const Key('switch-pages'),
            contentPadding: EdgeInsets.zero,
            value: _pages,
            activeTrackColor: CoresIdv.laranja,
            onChanged: _publicando ? null : (valor) => setState(() => _pages = valor),
            title: Text('Publicar como site (GitHub Pages)', style: fonteIdv(tamanho: 14, peso: FontWeight.w600)),
            subtitle: Text(
              'Prévia num endereço público (usuario.github.io/repositorio). Site em HTML vai direto; '
              'apps React (Vite) e Flutter são compilados pelo GitHub Actions.',
              style: fonteIdv(tamanho: 12.5, cor: StyleProjetos.textoSecundario),
            ),
          ),
          if (_pages && _privado) ...[
            const SizedBox(height: 4),
            _buildCaixa(
              key: const Key('aviso-pages-privado'),
              tipo: _TipoCaixa.aviso,
              icone: FontAwesomeIcons.triangleExclamation,
              texto: _textoAvisoPagesPrivado(),
            ),
          ],
        ],
        const SizedBox(height: 10),
        _buildCaixa(
          key: const Key('aviso-publicacao'),
          tipo: _TipoCaixa.info,
          icone: FontAwesomeIcons.circleInfo,
          texto: _textoDoAviso(),
        ),
        if (_erroPublicacao != null) ...[
          const SizedBox(height: 12),
          _buildErroDePublicacao(),
        ],
      ],
    );
  }

  Widget _buildErroDePublicacao() {
    final urlRepo = _repositorioUrlComErro;
    final acoes = <Widget>[
      if (_semPermissao)
        BotaoPrincipalIdv(
          key: const Key('reconectar-github'),
          rotulo: 'Reconectar GitHub',
          aoTocar: (_desconectando || _conectando) ? null : _reconectar,
        ),
      if (urlRepo != null)
        BotaoSecundarioIdv(
          key: const Key('abrir-repositorio-parcial'),
          rotulo: 'Abrir repositório',
          icone: FontAwesomeIcons.arrowUpRightFromSquare,
          aoTocar: () => _abrirRepositorio(urlRepo),
        ),
      if (_podeTentarDeNovo)
        BotaoSecundarioIdv(
          key: const Key('tentar-de-novo-publicacao'),
          rotulo: 'Tentar de novo',
          icone: FontAwesomeIcons.rotateRight,
          aoTocar: _publicando ? null : _publicar,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCaixa(
          key: const Key('erro-publicacao'),
          tipo: _TipoCaixa.erro,
          icone: FontAwesomeIcons.circleExclamation,
          texto: _erroPublicacao!,
        ),
        if (acoes.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 8, children: acoes),
        ],
      ],
    );
  }

  Widget _buildPublicado() {
    final resultado = _resultado!;
    final repo = resultado.repositorio;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 6),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: CoresIdv.verde.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: const Icon(FontAwesomeIcons.circleCheck, color: CoresIdv.verde, size: 28),
        ),
        const SizedBox(height: 14),
        Text('Publicado!', style: fonteIdv(tamanho: 20, peso: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          '${repo.nomeCompleto} · ${repo.privado ? 'privado' : 'público'}',
          key: const Key('repositorio-publicado'),
          textAlign: TextAlign.center,
          style: fonteIdv(tamanho: 14, peso: FontWeight.w600),
        ),
        if (resultado.publicados > 0) ...[
          const SizedBox(height: 4),
          Text(
            resultado.publicados == 1
                ? '1 arquivo enviado num único commit.'
                : '${resultado.publicados} arquivos enviados num único commit.',
            textAlign: TextAlign.center,
            style: fonteIdv(tamanho: 13, cor: StyleProjetos.textoSecundario),
          ),
        ],
        if (resultado.ci != null) ...[
          const SizedBox(height: 10),
          Text(
            resultado.ci!.descricao,
            key: const Key('resultado-ci'),
            textAlign: TextAlign.center,
            style: fonteIdv(
              tamanho: 12.5,
              cor: resultado.ci!.incluido ? StyleProjetos.textoSecundario : StyleProjetos.laranja,
              altura: 1.4,
            ),
          ),
        ],
        if (resultado.pages != null) ...[
          const SizedBox(height: 10),
          Text(
            resultado.pages!.ativado
                ? '${resultado.pages!.descricao}\n${resultado.pages!.url}'
                : resultado.pages!.descricao,
            key: const Key('resultado-pages'),
            textAlign: TextAlign.center,
            style: fonteIdv(
              tamanho: 12.5,
              cor: resultado.pages!.ativado ? StyleProjetos.textoSecundario : StyleProjetos.laranja,
              altura: 1.4,
            ),
          ),
        ],
        if (resultado.ignorados.isNotEmpty) ...[
          const SizedBox(height: 12),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: const Key('arquivos-ignorados'),
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              collapsedShape: const Border(),
              iconColor: CoresIdv.laranja,
              collapsedIconColor: StyleProjetos.textoSecundario,
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              expandedAlignment: Alignment.centerLeft,
              title: Text(
                resultado.ignorados.length == 1
                    ? '1 arquivo não foi enviado'
                    : '${resultado.ignorados.length} arquivos não foram enviados',
                style: fonteIdv(tamanho: 13, peso: FontWeight.w600, cor: CoresIdv.laranja),
              ),
              children: [
                for (final ignorado in resultado.ignorados)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      ignorado.motivo == null ? ignorado.caminho : '${ignorado.caminho} — ${ignorado.motivo}',
                      style: fonteIdv(tamanho: 12.5, cor: StyleProjetos.textoSecundario),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ------------------------------------------------------------------- Rodapé

  Widget _buildRodape(double margemHorizontal) {
    final botoes = _botoesDoRodape();
    if (botoes.isEmpty) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: StyleProjetos.tinta(0x1F)),
        Padding(
          padding: EdgeInsets.fromLTRB(margemHorizontal, 16, margemHorizontal, 18),
          // Encostados à direita; em tela estreita quebram de linha e
          // encolhem em vez de estourar.
          child: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [for (final b in botoes) FittedBox(fit: BoxFit.scaleDown, child: b)],
          ),
        ),
      ],
    );
  }

  List<Widget> _botoesDoRodape() {
    final cancelar = BotaoSecundarioIdv(rotulo: 'Cancelar', aoTocar: _fechar);
    final fechar = BotaoSecundarioIdv(rotulo: 'Fechar', aoTocar: _fechar);

    switch (_passo) {
      case _Passo.verificando:
        return [cancelar];
      case _Passo.erroStatus:
        return [
          fechar,
          BotaoPrincipalIdv(rotulo: 'Tentar de novo', aoTocar: _verificarStatus),
        ];
      case _Passo.naoConfigurado:
        return [fechar];
      case _Passo.desconectado:
        return [
          cancelar,
          BotaoPrincipalIdv(
            rotulo: 'Conectar ao GitHub',
            // O texto fica visível enquanto o link de autorização é pedido.
            aoTocar: _conectando ? null : _conectar,
          ),
        ];
      case _Passo.aguardando:
        return [
          TextButton(
            onPressed: _reabrirNavegador,
            style: TextButton.styleFrom(
              foregroundColor: CoresIdv.laranja,
              textStyle: fonteIdv(tamanho: 14, peso: FontWeight.w600),
            ),
            child: const Text('Abrir novamente'),
          ),
          BotaoSecundarioIdv(rotulo: 'Cancelar', aoTocar: _cancelarConexao),
        ];
      case _Passo.formulario:
        return [
          BotaoSecundarioIdv(rotulo: 'Cancelar', aoTocar: _publicando ? null : _fechar),
          // O texto continua visível durante o envio ("Publicando…").
          BotaoPrincipalIdv(
            rotulo: _publicando ? 'Publicando…' : 'Publicar',
            aoTocar: (_publicando || nomeRepoErro(_nome) != null) ? null : _publicar,
          ),
        ];
      case _Passo.publicado:
        final pages = _resultado?.pages;
        return [
          fechar,
          if (pages != null && pages.ativado)
            BotaoSecundarioIdv(
              key: const Key('abrir-site'),
              rotulo: 'Abrir site',
              icone: FontAwesomeIcons.globe,
              aoTocar: () => _abrirRepositorio(pages.url),
            ),
          BotaoPrincipalIdv(
            rotulo: 'Abrir no GitHub',
            aoTocar: () => _abrirRepositorio(_resultado?.repositorio.url),
          ),
        ];
    }
  }

  /// Aviso em bloco (erro, atenção, informação) no estilo dos avisos da IDV:
  /// fundo suave da cor, ícone colorido e o texto no tom do tema.
  Widget _buildCaixa({
    Key? key,
    required _TipoCaixa tipo,
    required IconData icone,
    required String texto,
  }) {
    final cor = switch (tipo) {
      _TipoCaixa.erro => CoresIdv.vermelho,
      _TipoCaixa.aviso => const Color(0xFFE0A100),
      _TipoCaixa.info => CoresIdv.laranja,
    };

    return Container(
      key: key,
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
            child: Icon(icone, size: 15, color: cor),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: fonteIdv(tamanho: 13, altura: 1.4))),
        ],
      ),
    );
  }
}
