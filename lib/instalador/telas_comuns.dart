import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'passos.dart';
import 'processos.dart';

const laranjaInstalador = Color(0xFFFF5F00);

ThemeData temaInstalador() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: laranjaInstalador)
          .copyWith(primary: laranjaInstalador),
    );

/// Moldura das telas do assistente: título, conteúdo rolável e botões.
class MolduraInstalador extends StatelessWidget {
  const MolduraInstalador({
    super.key,
    required this.titulo,
    this.subtitulo,
    required this.conteudo,
    this.botoes = const [],
    this.etapa,
  });

  final String titulo;
  final String? subtitulo;
  final Widget conteudo;
  final List<Widget> botoes;

  /// Ex.: "Etapa 2 de 4".
  final String? etapa;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      backgroundColor: tema.colorScheme.surfaceContainerLowest,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Card(
              margin: const EdgeInsets.all(24),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      const Icon(Icons.factory_outlined,
                          color: laranjaInstalador),
                      const SizedBox(width: 8),
                      Text('Fábrica de Software',
                          style: tema.textTheme.labelLarge),
                      const Spacer(),
                      if (etapa != null)
                        Text(etapa!, style: tema.textTheme.labelMedium),
                    ]),
                    const SizedBox(height: 16),
                    Text(titulo, style: tema.textTheme.headlineSmall),
                    if (subtitulo != null) ...[
                      const SizedBox(height: 6),
                      Text(subtitulo!,
                          style: tema.textTheme.bodyMedium?.copyWith(
                              color: tema.colorScheme.onSurfaceVariant)),
                    ],
                    const SizedBox(height: 20),
                    Expanded(child: SingleChildScrollView(child: conteudo)),
                    if (botoes.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 12,
                        runSpacing: 8,
                        children: botoes,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Roda uma lista de [Passo] em ordem. Numa nova tentativa recomeça do
/// passo que falhou (todos podem ser repetidos).
class ExecutorPassos extends ChangeNotifier {
  ExecutorPassos(this.passos);

  final List<Passo> passos;
  final List<String> registro = [];
  bool rodando = false;
  String? erro;

  bool get terminou =>
      passos.every((p) => p.situacao == SituacaoPasso.ok);

  void log(String linha) {
    registro.add(linha);
    if (registro.length > 800) registro.removeRange(0, 200);
    notifyListeners();
  }

  Future<bool> rodar() async {
    if (rodando) return false;
    rodando = true;
    erro = null;
    notifyListeners();
    try {
      for (final p in passos) {
        if (p.situacao == SituacaoPasso.ok) continue;
        p.situacao = SituacaoPasso.rodando;
        p.detalhe = null;
        log('▶ ${p.titulo}');
        notifyListeners();
        try {
          await p.acao();
          p.situacao = SituacaoPasso.ok;
          notifyListeners();
        } catch (e) {
          p.situacao = SituacaoPasso.erro;
          p.detalhe = e is FalhaInstalacao ? e.mensagem : e.toString();
          erro = p.detalhe;
          log('✖ ${p.detalhe}');
          return false;
        }
      }
      return true;
    } finally {
      rodando = false;
      notifyListeners();
    }
  }
}

/// Lista de etapas com ícone de situação, mais o registro dos comandos.
class PainelPassos extends StatefulWidget {
  const PainelPassos({super.key, required this.executor});

  final ExecutorPassos executor;

  @override
  State<PainelPassos> createState() => _PainelPassosState();
}

class _PainelPassosState extends State<PainelPassos> {
  final _rolagem = ScrollController();
  final _inicio = DateTime.now();

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  Widget _icone(SituacaoPasso s, ColorScheme cores) {
    switch (s) {
      case SituacaoPasso.pendente:
        return Icon(Icons.radio_button_unchecked, color: cores.outline);
      case SituacaoPasso.rodando:
        return const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5));
      case SituacaoPasso.ok:
        return const Icon(Icons.check_circle, color: Colors.green);
      case SituacaoPasso.erro:
        return Icon(Icons.error, color: cores.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: widget.executor,
      builder: (context, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_rolagem.hasClients) {
            _rolagem.jumpTo(_rolagem.position.maxScrollExtent);
          }
        });
        final ex = widget.executor;
        final minutos = DateTime.now().difference(_inicio).inMinutes;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in ex.passos)
              ListTile(
                dense: true,
                leading: _icone(p.situacao, cores),
                title: Text(p.titulo),
                subtitle: p.detalhe != null
                    ? Text(p.detalhe!,
                        style: TextStyle(
                            color: p.situacao == SituacaoPasso.erro
                                ? cores.error
                                : null))
                    : (p.demora != null && p.situacao == SituacaoPasso.rodando
                        ? Text('Pode levar ${p.demora}.')
                        : null),
              ),
            if (ex.rodando)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 16),
                child: Text(
                    'Em andamento há $minutos min. Não feche esta janela.',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
            const SizedBox(height: 12),
            ExpansionTile(
              title: const Text('Registro detalhado'),
              initiallyExpanded: ex.erro != null,
              children: [
                Container(
                  height: 220,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListView.builder(
                    controller: _rolagem,
                    itemCount: ex.registro.length,
                    itemBuilder: (_, i) => Text(
                      ex.registro[i],
                      style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: Color(0xFFDDDDDD)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

Future<void> abrirLink(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// Campo de texto padrão do assistente.
class CampoInstalador extends StatelessWidget {
  const CampoInstalador({
    super.key,
    required this.rotulo,
    required this.controle,
    this.ajuda,
    this.linhas = 1,
    this.oculto = false,
    this.sufixo,
  });

  final String rotulo;
  final TextEditingController controle;
  final String? ajuda;
  final int linhas;
  final bool oculto;
  final Widget? sufixo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controle,
        obscureText: oculto,
        minLines: linhas,
        maxLines: oculto ? 1 : linhas,
        style: linhas > 1
            ? const TextStyle(fontFamily: 'monospace', fontSize: 12)
            : null,
        decoration: InputDecoration(
          labelText: rotulo,
          helperText: ajuda,
          helperMaxLines: 3,
          border: const OutlineInputBorder(),
          suffixIcon: sufixo,
          alignLabelWithHint: linhas > 1,
        ),
      ),
    );
  }
}
