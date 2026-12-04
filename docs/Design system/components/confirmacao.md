---
title: Confirmação
summary: Cartão branco no centro que pede um "sim" antes de excluir ou desvincular algo. Ícone, título, texto e dois botões.
status: estável
order: 62
code: lib/Widgets/Modal_de_criacao/components/painel_idv.dart (ConfirmacaoIdv)
---

# Confirmação

## O que é
Um diálogo curto que interrompe a pessoa antes de uma ação sem volta: excluir um projeto, um cliente, um usuário, remover uma seção ou desvincular um recurso. No código é `ConfirmacaoIdv`: cartão branco de 460px no centro da tela, com um ícone redondo, o título, uma frase explicando o que vai acontecer e os botões "Cancelar" + ação. Abre sempre por `mostrarDialogo`, sobre o mesmo fundo escurecido dos outros modais (que também cobre o [Menu lateral](#/componentes/menu-lateral)).

## Quando usar
- Antes de **excluir** qualquer cadastro: projeto, cliente, usuário, tecnologia, recurso, teste, documento.
- Antes de **remover** uma parte de algo maior: seção de documento, dia do controle de presença.
- Antes de **desvincular** (ação reversível, mas que tira algo do projeto): "Desvincular recurso".

## Quando não usar
- Para avisar que algo deu certo ou errado depois da ação: use [Aviso](#/componentes/aviso).
- Para pedir dados (nome, motivo, data): use [Painel lateral](#/componentes/painel-lateral).
- Para ações que se desfazem sozinhas ou não perdem nada (fechar um painel, trocar de aba, limpar filtro): não confirme, só faça.

## Exemplo

```preview Perigo (padrão) e neutra (perigo: false)
<div class="row" style="align-items:flex-start">
<div class="confirm confirm--idv" role="alertdialog" aria-labelledby="c1t" aria-describedby="c1d">
  <div class="confirm__icon"><span class="mi-o">delete</span></div>
  <div class="confirm__title" id="c1t">Excluir projeto</div>
  <p class="confirm__text" id="c1d">"Sistema de estoque" será excluído. Essa ação não pode ser desfeita.</p>
  <div class="row"><button class="btn btn--secondary">Cancelar</button><button class="btn btn--danger">Excluir projeto</button></div>
</div>
<div class="confirm confirm--idv" role="alertdialog" aria-labelledby="c2t" aria-describedby="c2d">
  <div class="confirm__icon confirm__icon--neutral"><span class="mi-r">help_outline</span></div>
  <div class="confirm__title" id="c2t">Desvincular recurso</div>
  <p class="confirm__text" id="c2d">Servidor AWS sai do projeto "Sistema de estoque". O recurso continua no cadastro e pode ser vinculado de novo.</p>
  <div class="row"><button class="btn btn--secondary">Cancelar</button><button class="btn btn--primary">Desvincular</button></div>
</div>
</div>
```

```preview Estado: confirmando (carregando)
<div class="confirm confirm--idv" role="alertdialog" aria-labelledby="c3t" aria-busy="true">
  <div class="confirm__icon"><span class="mi-o">delete</span></div>
  <div class="confirm__title" id="c3t">Excluir cliente</div>
  <p class="confirm__text">Mercado Bom Ltda. será excluído. Essa ação não pode ser desfeita.</p>
  <div class="row"><button class="btn btn--secondary" disabled>Cancelar</button><button class="btn btn--danger is-loading" aria-label="Excluindo">Excluir cliente</button></div>
</div>
```

> Nota: no produto, a "neutra" (`perigo: false`) existe no componente, mas **nenhuma tela a usa hoje**. "Desvincular recurso" sai em vermelho, como as exclusões. O exemplo acima mostra como ficaria.

## Anatomia
1. **Cartão**: fundo `bg.panel`, raio 28px (`radius.sheet`), largura 460px, padding 28px (22px embaixo). Conteúdo alinhado à esquerda.
2. **Ícone**: círculo de 46px com 10% da cor da ação. Perigo: lixeira (`FontAwesomeIcons.trashCan`, aqui `delete`) em vermelho sobre `bg.dangerSubtle`. Neutra: `help_outline_rounded` em laranja sobre `bg.primarySubtle`.
3. **Título**: Inter 20px bold, `text.default`, espaçamento −0,2.
4. **Mensagem**: 14px, `text.muted`, altura de linha 1,45. Diz o que some e se dá para desfazer.
5. **Ações**: à direita, [Botão](#/componentes/botao) secundário "Cancelar" + principal com `rotuloAcao` (vermelho quando `perigo`).

## Variações e tamanhos
| Variação | Ícone e botão | Quando usar |
|---|---|---|
| Perigo (`perigo: true`, padrão) | Lixeira vermelha + botão vermelho | Excluir, remover, desvincular |
| Neutra (`perigo: false`) | "?" laranja + botão laranja | Confirmar algo que não apaga dados. **Sem uso hoje** |

Tamanho único: 460px de largura; em telas estreitas o `Dialog` do Flutter encolhe com margem lateral.

## Estados
| Estado | Como aparece |
|---|---|
| Aberto | Cartão no centro, fundo escurecido (`bg.scrim`) |
| Confirmando (`carregando: true`) | Botão de ação mostra o indicador circular branco; "Cancelar" fica desativado |
| Hover / foco nos botões | Os do [Botão](#/componentes/botao) |

## Comportamento
- "Cancelar" fecha sem valor (`Navigator.pop`). Clicar fora do cartão também fecha (`barrierDismissible` padrão é `true`), e o `Esc` fecha pelo comportamento padrão de diálogo do Flutter (não há atalho próprio no código).
- Quem chama decide o que acontece depois do "sim". Há dois jeitos no código:
  - **Espera dentro do cartão** (Cliente, Usuário, Recurso, Tecnologia, Desvincular): passa `carregando` e fecha só quando o servidor responde.
  - **Fecha antes e exclui depois** (Card de projeto, `Card_Projeto.dart`): `Navigator.pop` e só então `excluirProjeto`, sem estado de carregando no cartão.
- Enquanto confirma, só o "Cancelar" é travado; clicar fora ainda pode fechar o cartão (o código não desliga `barrierDismissible`).

## Acessibilidade
- Abre como `Dialog` do Flutter: o foco fica preso no cartão e o `Esc` fecha.
- **Falta:** não há `Semantics` dizendo que é um alerta (equivalente a `role="alertdialog"`), nem foco inicial no botão "Cancelar". Hoje o primeiro `Tab` vai para o primeiro botão, que por sorte é o Cancelar.
- O ícone é decorativo; título e mensagem carregam o sentido.
- Durante o carregamento o botão perde o rótulo (só o indicador). Ver [Carregamento](#/componentes/carregamento).

## Conteúdo
- **Título** = verbo + objeto, e o botão de ação repete o mesmo texto: título "Excluir projeto", botão "Excluir projeto".
- **Mensagem** em duas partes: o que acontece com o quê (com o nome do item entre aspas ou em destaque) + se dá para desfazer. Ex.: *"Sistema de estoque" será excluído. Essa ação não pode ser desfeita.*
- Quando apaga coisas que a pessoa não vê, diga: *O registro e o arquivo no Google Drive serão apagados.*
- Botão de ação nunca é "OK", "Sim" ou "Confirmar".

## Faça e não faça

```do-preview
<div class="confirm confirm--idv"><div class="confirm__icon"><span class="mi-o">delete</span></div><div class="confirm__title">Remover dia</div><p class="confirm__text">O dia e as presenças marcadas nele serão removidos. Essa ação não pode ser desfeita.</p><div class="row"><button class="btn btn--secondary">Cancelar</button><button class="btn btn--danger">Remover dia</button></div></div>
```

```dont-preview
<div class="confirm confirm--idv"><div class="confirm__icon"><span class="mi-o">delete</span></div><div class="confirm__title">Tem certeza?</div><p class="confirm__text">Deseja continuar?</p><div class="row"><button class="btn btn--secondary">Não</button><button class="btn btn--primary">Sim</button></div></div>
```

```dont
Fechar o cartão antes de a exclusão terminar sem mostrar nenhum retorno. Se a chamada falhar, a pessoa acha que excluiu.
```

## Tokens usados
`color.bg.panel` · `color.bg.scrim` · `color.bg.dangerSubtle` · `color.text.danger` · `color.bg.primarySubtle` · `color.icon.accent` · `color.text.default` · `color.text.muted` · `radius.sheet` · `font.size.3xl` · `font.size.base` · `font.weight.bold` · `shadow.overlay`

O título usa 20px, que não existe na escala (`text-2xl` = 18px, `text-3xl` = 22px). O exemplo usa `text-3xl`. Ver [Achados](#/achados/achados).

## Onde está no produto
- Excluir: projeto (menu do card em Gestão de Projetos), cliente, usuário, tecnologia, recurso, teste, documento.
- Remover seção (editor de documento) · Remover dia (Controle de presença) · Desvincular recurso (Recursos do projeto).
- Código: `ConfirmacaoIdv` em `painel_idv.dart`; chamadas em `Card_Projeto.dart`, `Cliente_modal.dart`, `usuario_modal.dart`, `Tecnologia_modal.dart`, `Recursos_modal.dart`, `recursos_do_projeto.dart`, `Teste_screen.dart`, `Documentos_Projeto_Screen.dart`, `Secao_Widget.dart`, `ControlePresencaScreen.dart`.
