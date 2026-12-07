import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'estado.dart';
import 'ferramentas.dart';
import 'instalacao_aws.dart';
import 'instalacao_local.dart';
import 'passos.dart';
import 'telas_comuns.dart';

enum _Fase { resumo, executando, ferramentas, fim }

/// Desinstalador: apaga tudo o que o assistente criou (AWS, contêineres,
/// banco, imagens, configurações) e pergunta se a pessoa quer remover
/// também o Docker e o AWS CLI.
///
/// Aberto com `--desinstalar` (Windows/Linux) ou `FABRICA_MODO=desinstalar`
/// (macOS) pelo desinstalador do sistema, ou pelo assistente para desfazer
/// uma instalação que falhou.
class Desinstalador extends StatefulWidget {
  const Desinstalador({super.key, this.aoTerminar, this.credenciaisAws});

  /// null = fecha o app (código 0 se removeu, 1 se cancelou).
  final void Function(bool removeu)? aoTerminar;

  final CredenciaisAws? credenciaisAws;

  @override
  State<Desinstalador> createState() => _DesinstaladorState();
}

class _DesinstaladorState extends State<Desinstalador> {
  final estado = EstadoInstalacao.carregar();
  final credenciais = TextEditingController();
  _Fase fase = _Fase.resumo;
  bool confirmou = false;
  bool usarCliConfigurado = false;
  String? erro;
  ExecutorPassos? executor;

  /// Ferramentas ainda a perguntar e o que já foi respondido.
  late final List<Ferramenta> perguntas = [
    for (final f in Ferramenta.values)
      if (f.instalada) f
  ];
  final List<String> resultados = [];
  bool removendoFerramenta = false;

  bool get _temAws => EstadoInstalacao.lista(estado.aws, 'stacks').isNotEmpty ||
      EstadoInstalacao.lista(estado.aws, 'imagens').isNotEmpty;
  bool get _temLocal =>
      estado.local.isNotEmpty || File(InstalacaoLocal.arquivoCompose).existsSync();

  @override
  void initState() {
    super.initState();
    if (widget.credenciaisAws != null) usarCliConfigurado = false;
  }

  @override
  void dispose() {
    credenciais.dispose();
    super.dispose();
  }

  void _sair(bool removeu) {
    if (widget.aoTerminar != null) {
      widget.aoTerminar!(removeu);
    } else {
      exit(removeu ? 0 : 1);
    }
  }

  void _comecar() {
    final op = OpcoesAws.doEstado(estado);
    if (_temAws) {
      if (widget.credenciaisAws != null && credenciais.text.trim().isEmpty) {
        op.credenciais = widget.credenciaisAws;
      } else if (!usarCliConfigurado) {
        final c = CredenciaisAws.doTexto(credenciais.text);
        if (c == null) {
          setState(() => erro =
              'Cole as credenciais da AWS (bloco com aws_access_key_id).');
          return;
        }
        op.credenciais = c;
      }
    }
    late final ExecutorPassos ex;
    final passos = <Passo>[
      if (_temAws) ...InstalacaoAws.passosRemocao(estado, op, (l) => ex.log(l)),
      if (_temLocal) ...InstalacaoLocal.passosRemocao(estado, (l) => ex.log(l)),
      Passo('Apagando configurações e dados do app', () async {
        await EstadoInstalacao.apagarTudo();
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
      }),
    ];
    ex = ExecutorPassos(passos);
    setState(() {
      erro = null;
      executor = ex;
      fase = _Fase.executando;
    });
    _rodar();
  }

  Future<void> _rodar() async {
    final ok = await executor!.rodar();
    if (ok && mounted) {
      setState(() =>
          fase = perguntas.isEmpty ? _Fase.fim : _Fase.ferramentas);
    }
  }

  Future<void> _responder(bool remover) async {
    final f = perguntas.first;
    if (remover) {
      setState(() => removendoFerramenta = true);
      final msg = await desinstalarFerramenta(f, (_) {});
      resultados.add(msg);
    } else {
      resultados.add('${f.nome} mantido.');
    }
    if (!mounted) return;
    setState(() {
      removendoFerramenta = false;
      perguntas.removeAt(0);
      if (perguntas.isEmpty) fase = _Fase.fim;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (fase) {
      case _Fase.resumo:
        return _telaResumo();
      case _Fase.executando:
        return ListenableBuilder(
          listenable: executor!,
          builder: (context, _) {
            final ex = executor!;
            return MolduraInstalador(
              titulo: 'Desinstalando',
              subtitulo: ex.erro == null
                  ? 'Apagando tudo na ordem certa. Não feche esta janela.'
                  : 'Uma etapa falhou. Corrija e tente de novo: continua de '
                      'onde parou.',
              conteudo: PainelPassos(executor: ex),
              botoes: [
                if (!ex.rodando && ex.erro != null) ...[
                  TextButton(
                      onPressed: () => _sair(false),
                      child: const Text('Fechar sem terminar')),
                  FilledButton(
                      onPressed: _rodar, child: const Text('Tentar de novo')),
                ],
              ],
            );
          },
        );
      case _Fase.ferramentas:
        final f = perguntas.first;
        return MolduraInstalador(
          titulo: 'Desinstalar também o ${f.nome}?',
          subtitulo: 'O ${f.nome} foi instalado por você, à parte. Se outros '
              'programas usam ele, escolha manter.',
          conteudo: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final r in resultados) Text('• $r'),
              if (removendoFerramenta) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
                const SizedBox(height: 8),
                const Text('O sistema pode pedir a senha de administrador.'),
              ],
            ],
          ),
          botoes: [
            OutlinedButton(
                onPressed: removendoFerramenta ? null : () => _responder(false),
                child: const Text('Não, manter')),
            FilledButton(
                onPressed: removendoFerramenta ? null : () => _responder(true),
                child: Text('Sim, desinstalar o ${f.nome}')),
          ],
        );
      case _Fase.fim:
        return MolduraInstalador(
          titulo: 'Tudo removido',
          subtitulo: 'O que o assistente criou foi apagado.',
          conteudo: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final r in resultados) Text('• $r')],
          ),
          botoes: [
            FilledButton(
                onPressed: () => _sair(true), child: const Text('Concluir')),
          ],
        );
    }
  }

  Widget _telaResumo() {
    final tema = Theme.of(context);
    final aws = estado.aws;
    final itens = <String>[
      if (_temAws) ...[
        'Na AWS (conta ${aws['conta'] ?? '?'}, região ${aws['regiao'] ?? '?'}, '
            'ambiente ${aws['ambiente'] ?? '?'}):',
        '   stacks ${EstadoInstalacao.lista(aws, 'stacks').join(', ')}',
        '   banco RDS e snapshot final, bucket do site, imagens do ECR, segredos',
      ],
      if (_temLocal) 'Neste computador: contêineres, banco (volume) e imagens Docker',
      'Configurações e dados salvos pelo app',
    ];
    return MolduraInstalador(
      titulo: 'Desinstalar a Fábrica de Software',
      subtitulo: 'Isto apaga o servidor e TODOS os dados do banco. Não dá '
          'para desfazer.',
      conteudo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Será apagado:', style: tema.textTheme.titleSmall),
          const SizedBox(height: 6),
          for (final i in itens) Text(i),
          if (estado.modo == 'externo')
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('O servidor externo não foi criado por este app e '
                  'não será mexido.'),
            ),
          if (_temAws) ...[
            const SizedBox(height: 16),
            if (widget.credenciaisAws == null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: usarCliConfigurado,
                onChanged: (v) => setState(() => usarCliConfigurado = v),
                title: const Text('Usar o AWS CLI já configurado'),
              ),
            if (!usarCliConfigurado)
              CampoInstalador(
                rotulo: 'Credenciais da AWS',
                controle: credenciais,
                linhas: 4,
                ajuda: widget.credenciaisAws != null
                    ? 'Em branco = usa as mesmas da instalação.'
                    : 'No Learner Lab: inicie o lab e copie o bloco [default] '
                        'em AWS Details → AWS CLI → Show.',
              ),
          ],
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: confirmou,
            onChanged: (v) => setState(() => confirmou = v ?? false),
            title: const Text('Entendo que tudo isso será apagado'),
          ),
          if (erro != null)
            Text(erro!, style: TextStyle(color: tema.colorScheme.error)),
        ],
      ),
      botoes: [
        TextButton(onPressed: () => _sair(false), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: tema.colorScheme.error),
          onPressed: confirmou ? _comecar : null,
          child: const Text('Desinstalar tudo'),
        ),
      ],
    );
  }
}
