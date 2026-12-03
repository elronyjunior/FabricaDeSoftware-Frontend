---
title: Membro de equipe (arrastar e soltar)
summary: Monta a equipe de cada projeto arrastando pessoas do painel "Pessoas" até a linha do projeto; cada membro vira um chip com X para sair.
status: beta
order: 56
code: lib/screens/Equipe/Gerenciar_Equipes_Screen.dart (_ProjetoEquipe, _ChipMembro, _PainelPessoas, _Pessoa) · lib/providers/equipes_provider.dart
---

# Membro de equipe (arrastar e soltar)

## O que é
O conjunto de peças da tela **Gestão de Equipes**. À direita fica o painel **Pessoas** (os usuários do sistema), cada um numa linha que se arrasta (`_Pessoa`). À esquerda, a lista de projetos: cada linha (`_ProjetoEquipe`) é um alvo de soltar e, aberta, mostra a equipe como **chips de membro** (`_ChipMembro`) com um X para tirar a pessoa.

São três peças:
1. **Pessoa arrastável**: avatar, nome, nível e em quantos projetos está, com a alça `drag_indicator`.
2. **Linha do projeto (alvo)**: nome, cliente, contador de pessoas e a seta de abrir. Ao passar uma pessoa por cima, ganha fundo laranja claro e faixa laranja de 3px à esquerda.
3. **Chip de membro**: pílula com avatar de 26px, nome e X.

## Quando usar
- Para ligar muitas pessoas a muitos itens de uma vez, vendo os dois lados ao mesmo tempo.
- Quando a lista de destino é curta o bastante para caber na tela (a pessoa precisa enxergar onde soltar).

## Quando não usar
- Para escolher membros dentro de um formulário: use [Busca com seleção](#/componentes/busca-selecao), que funciona com teclado e toque.
- Para mostrar a equipe só para leitura (card, tabela): use [Avatar](#/componentes/avatar) ou a pilha de avatares do [Card de projeto](#/componentes/card-projeto).
- Para filtros removíveis: use [Etiqueta](#/componentes/etiqueta) ou os chips do [Filtro](#/componentes/filtro).

## Exemplo

```preview Pessoa: normal, deixada para trás e sendo arrastada
<div class="people-panel">
<div class="people-panel__title">Pessoas</div>
<div class="people-panel__hint">Arraste até um projeto</div>
<label class="search"><span class="mi sm" aria-hidden="true">search</span><input type="search" placeholder="Pesquisa" aria-label="Pesquisar pessoas"></label>
<div class="person-drag"><span class="avatar avatar--brand">AS</span><span class="person-drag__txt"><span class="person-drag__name">Ana Souza</span><span class="person-drag__sub">Admin · 2 projetos</span></span><span class="mi-r sm person-drag__grip" aria-hidden="true">drag_indicator</span></div>
<div class="person-drag is-ghost"><span class="avatar avatar--brand">BL</span><span class="person-drag__txt"><span class="person-drag__name">Bruno Lima</span><span class="person-drag__sub">Usuário · sem projeto</span></span><span class="mi-r sm person-drag__grip" aria-hidden="true">drag_indicator</span></div>
<div class="person-drag"><span class="avatar avatar--brand">CM</span><span class="person-drag__txt"><span class="person-drag__name">Carla Mendes</span><span class="person-drag__sub">Gestor · 1 projeto</span></span><span class="mi-r sm person-drag__grip" aria-hidden="true">drag_indicator</span></div>
</div>
<div class="person-drag is-dragging" style="margin-top:16px"><span class="avatar avatar--brand">BL</span><span class="person-drag__txt"><span class="person-drag__name">Bruno Lima</span><span class="person-drag__sub">Usuário</span></span><span class="mi-r sm person-drag__grip" aria-hidden="true">drag_indicator</span></div>
```

```preview Linha do projeto: fechada, recebendo uma pessoa e aberta com a equipe
<div class="team-list" style="max-width:560px">
<div class="team-row"><div class="team-row__head"><div class="team-row__txt"><div class="team-row__title">Sistema de estoque</div><div class="team-row__sub">Mercado Bom</div></div><span class="tag">Sem equipe</span><span class="mi-r team-row__chev" aria-hidden="true">keyboard_arrow_down</span></div></div>
<div class="team-row is-over"><div class="team-row__head"><div class="team-row__txt"><div class="team-row__title">App de entregas</div><div class="team-row__sub">Solte para adicionar à equipe</div></div><span class="tag" style="background:var(--color-chart-3)">2 pessoas</span><span class="mi-r team-row__chev" aria-hidden="true">keyboard_arrow_down</span></div></div>
<div class="team-row is-open"><div class="team-row__head"><div class="team-row__txt"><div class="team-row__title">Portal do aluno</div><div class="team-row__sub">Escola Horizonte</div></div><span class="tag" style="background:var(--color-chart-3)">3 pessoas</span><span class="mi-r team-row__chev" aria-hidden="true">keyboard_arrow_down</span></div>
<div class="team-row__body">
<span class="member-chip"><span class="avatar avatar--brand avatar--sm">AS</span>Ana Souza<button class="member-chip__x" aria-label="Tirar Ana Souza da equipe"><span class="mi-r" aria-hidden="true">close</span></button></span>
<span class="member-chip"><span class="avatar avatar--brand avatar--sm">CM</span>Carla Mendes<button class="member-chip__x" aria-label="Tirar Carla Mendes da equipe"><span class="mi-r" aria-hidden="true">close</span></button></span>
<span class="member-chip"><span class="avatar avatar--brand avatar--sm">DR</span>Diego Rocha<button class="member-chip__x" aria-label="Tirar Diego Rocha da equipe"><span class="mi-r" aria-hidden="true">close</span></button></span>
</div></div>
<div class="team-row is-open"><div class="team-row__head"><div class="team-row__txt"><div class="team-row__title">Site institucional</div><div class="team-row__sub">Sem cliente</div></div><span class="tag">Sem equipe</span><span class="mi-r team-row__chev" aria-hidden="true">keyboard_arrow_down</span></div>
<div class="team-row__body"><span class="team-row__empty">Ninguém ainda. Arraste uma pessoa da lista para cá.</span></div></div>
</div>
```

## Anatomia
1. **Painel Pessoas**: painel claro (`bg.surface`, borda `border.subtle`, raio 18px) de 320px, com título "Pessoas", a instrução "Arraste até um projeto", uma [Busca](#/componentes/busca) e a lista.
2. **Pessoa** (54px de altura, raio 12px): [Avatar](#/componentes/avatar) azul-escuro de 34px com iniciais, nome (14px medium), linha "Nível · N projetos" (12px, `text.muted`) e a alça `drag_indicator` em azul-escuro a 40%.
3. **Cópia arrastada**: a mesma linha com 260px, fundo `bg.surface` e sombra forte; a original fica a 35% de opacidade.
4. **Linha do projeto**: nome (16px semibold), cliente (13px), [Etiqueta](#/componentes/etiqueta) com a contagem ("Sem equipe", "1 pessoa", "N pessoas") e a seta `keyboard_arrow_down`, que gira 180° ao abrir.
5. **Faixa de soltar**: borda esquerda de 3px `border.focus` e fundo laranja claro; o cliente dá lugar a "Solte para adicionar à equipe" em laranja.
6. **Chip de membro**: pílula `bg.field` com borda `border.input`, avatar de 26px, nome 13px medium e X (`close`, 15px, `icon.muted`).

## Variações e tamanhos
| Peça | Medida | Observação |
|---|---|---|
| Pessoa | 54px de altura | Cursor de "agarrar" no desktop |
| Pessoa arrastada | 260px de largura | Sem a contagem de projetos, só o nível |
| Chip de membro | ~34px de altura | Quebra em várias linhas (`Wrap`, 8px) |
| Painel Pessoas | 320px | Abaixo de 860px de largura, vai para baixo da lista de projetos (60/40 da altura) |

## Estados
| Peça | Estado | Como aparece |
|---|---|---|
| Pessoa | Arrastando | Original a 35%; cópia com sombra segue o ponteiro |
| Linha do projeto | Hover | Fundo `bg.subtle` (azulado claro) |
| Linha do projeto | Recebendo | Fundo laranja claro + faixa laranja de 3px, em 150ms |
| Linha do projeto | Aberta | Seta girada; chips abaixo (animação de altura de 200ms) |
| Linha do projeto | Aberta e vazia | "Ninguém ainda. Arraste uma pessoa da lista para cá." |
| Painel Pessoas | Sem resultado | "Ninguém encontrado." ou, sem nenhum usuário, "Nenhum usuário cadastrado. Cadastre em Gestão de usuários." |
| Tela | Carregando / erro | [Carregamento](#/componentes/carregamento) central; erro com "Tentar de novo" |

## Comportamento
- **Soltar** numa linha abre essa linha e chama `adicionarUsuario`. Se a pessoa ainda não existe como contribuidor, o provider cria um com o mesmo e-mail antes de criar o vínculo. O resultado aparece num [Aviso](#/componentes/aviso): "Ana Souza entrou na equipe." ou a mensagem de erro.
- Soltar alguém que **já está** na equipe não faz nada além de um aviso informativo: "Ana Souza já está nesta equipe."
- O **X** do chip tira a pessoa na hora, **sem confirmação**, e avisa "Ana Souza saiu da equipe.". Não há desfazer.
- A linha aceita qualquer pessoa (`onWillAcceptWithDetails` sempre `true`); a checagem de duplicado acontece só depois de soltar.
- As duas buscas ignoram acentos e maiúsculas. A de projetos procura no nome e no cliente; a de pessoas, no nome e no e-mail.
- Tocar na linha do projeto abre e fecha a equipe.

## Acessibilidade
- **Não há alternativa ao arrastar.** Quem usa teclado, leitor de tela ou só toque (o `Draggable` precisa de arrastar, não de pressionar e segurar) não consegue adicionar ninguém à equipe. Esta é a maior lacuna da tela. Ver [Achados](#/achados/achados).
- O X do chip é um `InkResponse` sem `Tooltip` nem `Semantics`: o leitor de tela não diz o que ele faz nem de quem. No exemplo, o rótulo "Tirar Ana Souza da equipe" é o recomendado.
- O estado "recebendo" é anunciado também por texto ("Solte para adicionar à equipe"), não só pela cor: bom.
- A linha do projeto é um `InkWell` (focável), mas não informa se está aberta ou fechada (`expanded`).
- Remover sem confirmação e sem desfazer contraria o padrão das outras exclusões do app.

## Conteúdo
- Instrução curta no topo do painel: "Arraste até um projeto".
- Contagem com concordância: "Sem equipe", "1 pessoa", "3 pessoas"; "sem projeto", "1 projeto", "2 projetos".
- Avisos com o nome da pessoa: "Ana Souza entrou na equipe.", "Ana Souza saiu da equipe.", "Ana Souza já está nesta equipe."
- O nível vem do cadastro com a primeira letra maiúscula ("admin" → "Admin"); vazio vira "Usuário".

## Faça e não faça

```do
Mostrar, durante o arrasto, onde a pessoa vai cair (faixa laranja) e dizer em texto o que acontece ao soltar.
```

```dont
Ter o arrastar como único caminho. Ofereça também um botão "Adicionar pessoa" na linha do projeto, que abra uma [Busca com seleção](#/componentes/busca-selecao).
```

```do-preview
<span class="member-chip"><span class="avatar avatar--brand avatar--sm">AS</span>Ana Souza<button class="member-chip__x" aria-label="Tirar Ana Souza da equipe" title="Tirar da equipe"><span class="mi-r" aria-hidden="true">close</span></button></span>
```

```dont-preview
<span class="member-chip"><span class="avatar avatar--brand avatar--sm">AS</span>Ana Souza<button class="member-chip__x" style="color:var(--color-text-danger)"><span class="mi-r" aria-hidden="true">delete</span></button></span>
```

## Tokens usados
`color.bg.surface` · `color.bg.field` · `color.bg.subtle` · `color.bg.brand` · `color.bg.primary-subtle` · `color.border.subtle` · `color.border.input` · `color.border.focus` · `color.text.default` · `color.text.muted` · `color.text.accent` · `color.text.on-brand` · `color.icon.muted` · `radius.panel` · `radius.control` · `radius.pill` · `shadow.panel` · `shadow.overlay` · `duration.fast` · `duration.base`

## Onde está no produto
- Gestão de Equipes (menu "Equipe", rota `/Equipes`).
- Código: `Gerenciar_Equipes_Screen.dart` (`_ProjetoEquipe`, `_ChipMembro`, `_PainelPessoas`, `_Pessoa`, `_Avatar`) e `equipes_provider.dart` (`adicionarUsuario`, `removerMembro`, `usuarioNoProjeto`).
