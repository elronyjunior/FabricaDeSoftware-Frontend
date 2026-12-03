---
title: Grade de cards
summary: Cards de 214px em colunas iguais (3 em Projetos, até 4 em Tecnologias), com rolagem infinita e o card em hover ampliado por cima dos vizinhos.
status: estável
order: 82
code: lib/screens/Gerenciar_Projetos/Gerenciar_projetos.dart (_GradeCards, _ComFolga) · lib/Widgets/Gestao/pagina_gestao.dart (PaginaGestao._grade)
---

# Grade de cards

## O que é
A forma de listar itens como cards em vez de linhas de [Tabela](#/componentes/tabela). Todos os cards têm a mesma altura (214px, `StyleProjetos.cardAltura`) e a mesma largura dentro da linha. Existem duas implementações com o mesmo visual:

- **Projetos** (`_GradeCards`): 3, 2 ou 1 coluna conforme a largura, espaço de 16px entre colunas e 15px entre linhas.
- **Modo grade do `PaginaGestao`** (`_grade`): usado quando a tela passa `card:`. Calcula quantas colunas cabem com pelo menos 240px cada, até o máximo `colunasGrade` (3 por padrão; Tecnologias usa 4), com 24px de espaço.

Nas duas, a área de rolagem tem 22px de folga dos lados e em cima, para o card ampliado no hover e a sombra dele não serem cortados.

## Quando usar
- Itens com identidade visual (ícone, status, equipe) e poucas informações por item, que a pessoa reconhece "de olho": projetos, tecnologias.
- Quando a ação principal é **abrir** o item, não comparar valores entre itens.

## Quando não usar
- Para comparar colunas (e-mail, setor, valor) entre muitos itens: use [Tabela](#/componentes/tabela) (o modo padrão do `PaginaGestao`, em Clientes, Usuários e Recursos).
- Para uma lista curta dentro de um painel: use uma lista simples ou o [Painel](#/componentes/painel).
- Para dividir resultados em páginas: o app usa rolagem infinita, não [Paginação](#/componentes/paginacao).

## Exemplo

```preview Grade de Projetos (3 colunas, o card do meio em hover)
<div class="canvas"><div class="cgrid cgrid--projects" style="padding:0">
<article class="tcard" tabindex="0"><div class="tcard__head"><span class="tcard__icon"><span class="mi" aria-hidden="true">language</span></span><div class="tcard__titles"><div class="tcard__title">Portal do aluno</div><div class="tcard__sub">Escola Horizonte</div></div><span class="status status--progress">Em processo</span></div><p class="tcard__desc">Área do aluno com notas, frequência e boletos.</p><div class="tcard__foot"><span class="avatars"><span class="avatar avatar--brand">AS</span><span class="avatar avatar--brand">CM</span><small>+2</small></span><span class="tcard__meta">WEB</span></div></article>
<article class="tcard is-hover" tabindex="0"><div class="tcard__head"><span class="tcard__icon"><span class="mi" aria-hidden="true">smartphone</span></span><div class="tcard__titles"><div class="tcard__title">App de entregas</div><div class="tcard__sub">Mercado Bom</div></div><span class="status status--late">Atrasado</span></div><p class="tcard__desc">Pedidos e rastreio dos entregadores em tempo real.</p><div class="tcard__foot"><span class="avatars"><span class="avatar avatar--brand">DR</span></span><span class="tcard__acts"><button class="card-act card-act--muted" aria-label="Fixar no topo" title="Fixar no topo"><span class="mi" aria-hidden="true">push_pin</span></button><button class="card-act" aria-label="Editar" title="Editar"><span class="mi-o" aria-hidden="true">edit</span></button><button class="card-act card-act--danger" aria-label="Excluir" title="Excluir"><span class="mi-o" aria-hidden="true">delete</span></button></span></div></article>
<article class="tcard" tabindex="0"><div class="tcard__head"><span class="tcard__icon"><span class="mi" aria-hidden="true">code</span></span><div class="tcard__titles"><div class="tcard__title">API de estoque</div><div class="tcard__sub">Cliente não informado</div></div><span class="status status--done">Concluído</span></div><p class="tcard__desc">Sem descrição</p><div class="tcard__foot"><span class="avatars"><span class="avatar avatar--brand">BL</span><span class="avatar avatar--brand">AS</span></span><span class="tcard__meta">API</span></div></article>
</div></div>
```

```preview Modo grade do PaginaGestao (Tecnologias, até 4 colunas)
<div class="canvas"><div class="cgrid cgrid--4" style="padding:0">
<article class="tcard" tabindex="0"><div class="tcard__head"><span class="tcard__icon"><span class="mi-r" aria-hidden="true">code</span></span><div class="tcard__titles"><div class="tcard__title">Dart</div><div class="tcard__sub">Linguagem</div></div></div><p class="tcard__desc">Linguagem do Flutter.</p><div class="tcard__foot"><span class="tcard__meta">LINGUAGEM</span></div></article>
<article class="tcard" tabindex="0"><div class="tcard__head"><span class="tcard__icon"><span class="mi-r" aria-hidden="true">storage</span></span><div class="tcard__titles"><div class="tcard__title">PostgreSQL</div><div class="tcard__sub">Banco de dados</div></div></div><p class="tcard__desc">Banco relacional usado no back-end.</p><div class="tcard__foot"><span class="tcard__meta">BANCO DE DADOS</span></div></article>
<article class="tcard" tabindex="0"><div class="tcard__head"><span class="tcard__icon"><span class="mi-o" aria-hidden="true">layers</span></span><div class="tcard__titles"><div class="tcard__title">Flutter</div><div class="tcard__sub">Framework</div></div></div><p class="tcard__desc">Interface web e mobile.</p><div class="tcard__foot"><span class="tcard__meta">FRAMEWORK</span></div></article>
<article class="tcard" tabindex="0"><div class="tcard__head"><span class="tcard__icon"><span class="mi-o" aria-hidden="true">cloud</span></span><div class="tcard__titles"><div class="tcard__title">Render</div><div class="tcard__sub">Plataforma</div></div></div><p class="tcard__desc">Sem descrição</p><div class="tcard__foot"><span class="tcard__meta">PLATAFORMA</span></div></article>
</div></div>
```

```preview Carregando mais, lista vazia e erro
<div class="row" style="align-items:stretch">
<div class="panel" style="flex:1;min-width:200px"><div class="empty"><span class="spinner spinner--sm" role="status" aria-label="Carregando mais"></span><span>Fim da grade: indicador de 22–24px enquanto há mais itens</span></div></div>
<div class="panel" style="flex:1;min-width:200px"><div class="empty"><span>Nenhum projeto encontrado. Ajuste os filtros ou crie um novo projeto.</span></div></div>
<div class="panel" style="flex:1;min-width:200px"><div class="empty"><span>Não foi possível carregar as tecnologias: tempo esgotado</span><button class="btn btn--secondary btn--compact" style="color:var(--color-text-accent);border-color:transparent">Tentar novamente</button></div></div>
</div>
```

## Anatomia
1. **Área de rolagem com folga**: 22px a mais dos lados e em cima (`_ComFolga` / `OverflowBox`), com o mesmo padding por dentro. Os cards ficam no lugar, mas o card ampliado não é cortado.
2. **Linha de cards**: altura fixa de 214px; cards posicionados à mão num `Stack`, não num `GridView`.
3. **Card**: [Card de projeto](#/componentes/card-projeto) ou [Card de tecnologia](#/componentes/card-tecnologia).
4. **Esmaecido no topo**: ao rolar, os cards somem suavemente nos primeiros 28–36px (máscara em degradê, 220ms), em vez de serem cortados secos pela barra de ferramentas.
5. **Rodapé**: indicador circular laranja enquanto há mais itens para carregar.

## Variações e tamanhos
| Grade | Colunas | Espaço | Regra |
|---|---|---|---|
| Projetos | 3 / 2 / 1 | 16px × 15px | Mais de 1050px: 3; mais de 680px: 2; senão 1 |
| `PaginaGestao` (padrão) | até 3 | 24px | Quantas couberem com 240px cada |
| Tecnologias | até 4 | 24px | `colunasGrade: 4` |

As larguras acima são medidas **na escala do Figma** (base 1280px): no desktop a tela inteira é desenhada em 1280px e ampliada ou reduzida (`EscalaDesign`, de 0,75× a 2×). Ver [Layout da página](#/componentes/layout-pagina).

## Estados
| Estado | Como aparece |
|---|---|
| Carregando (primeira vez) | [Carregamento](#/componentes/carregamento) laranja no centro |
| Carregando mais | Indicador de 22–24px abaixo da última linha |
| Vazio (sem cadastro) | "Nenhuma tecnologia cadastrada." |
| Vazio (filtro/busca) | "Nenhuma tecnologia encontrada. Ajuste a pesquisa ou o filtro." / "Nenhum projeto encontrado. Ajuste os filtros ou crie um novo projeto." |
| Erro | Mensagem + "Tentar novamente" (laranja). Em Projetos, com ícone `error_outline` vermelho de 48px |
| Card em hover | Ampliado (1,06×) e desenhado por cima dos vizinhos |

## Comportamento
- **Rolagem infinita**: entra um lote de itens por vez (20 no `PaginaGestao`) quando a rolagem chega perto do fim. Se o lote não enche a tela, o próximo já é carregado.
- O card com o mouse vai para o fim da pilha de desenho e fica por cima dos vizinhos; as chaves preservam o estado de cada card quando a ordem muda.
- Pesquisa, ordenação e filtro voltam a grade ao topo.
- Em Projetos, os projetos fixados ficam sempre no topo.
- **Não há alternância tabela/grade** no app: cada tela tem um modo fixo. O `PaginaGestao` desenha a grade quando recebe `card:` e a tabela quando não recebe; nenhuma tela oferece um botão para trocar.

## Acessibilidade
- A grade não informa a estrutura (linhas, colunas, total). O contador "N projetos encontrados" da barra de ferramentas ajuda quem enxerga, mas não é anunciado quando muda.
- A ordem do teclado segue a ordem de desenho do `Stack`: ao passar o mouse, o card em hover vai para o fim da lista de filhos e pode mudar a ordem de foco.
- O carregamento de mais itens não é anunciado.
- O ampliar no hover não respeita "reduzir movimento".

## Conteúdo
- Mensagens de vazio dizem o que fazer: "Ajuste a pesquisa ou o filtro.", "crie um novo projeto".
- Concordância de gênero vem de `feminino:` ("Nenhuma tecnologia encontrada").

## Faça e não faça

```do
Manter todos os cards com a mesma altura e o mesmo esqueleto (ícone, título, subtítulo, descrição de 2 linhas, rodapé), mesmo quando falta dado ("Sem descrição").
```

```dont
Usar grade para dados que a pessoa precisa comparar lado a lado (e-mails, valores, datas); para isso a [Tabela](#/componentes/tabela) é mais rápida de ler.
```

## Tokens usados
`color.bg.surface` · `color.bg.canvas` · `color.bg.canvas-start` · `color.bg.primary` · `color.text.muted` · `color.text.accent` · `radius.card` · `shadow.card` · `duration.medium` · `ease.out-cubic`

## Onde está no produto
- Gestão de Projetos (3 colunas, com fixar).
- Gestão de Tecnologias (modo grade do `PaginaGestao`, até 4 colunas).
- Código: `Gerenciar_projetos.dart` (`_grade`, `_GradeCards`, `_ComFolga`), `pagina_gestao.dart` (`_grade`, `_folgaGrade`, `_espacoGrade`), `Tecnologias.dart` (`colunasGrade: 4`).
