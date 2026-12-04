---
title: Painel
summary: Superfície clara única, com borda translúcida e sombra quase invisível, que agrupa tabelas, listas e gráficos sem formar faixas de sombra.
status: estável
order: 40
code: lib/screens/Gerenciar_Projetos/Styles/style_projetos.dart (StyleProjetos.painel, StyleProjetos.superficie)
---

# Painel

## O que é
O fundo de qualquer bloco grande de conteúdo: a tabela de uma tela de gestão, a lista de projetos da Equipe, cada cartão de gráfico do Relatório. No código é a decoração `StyleProjetos.painel()`: fundo `#F5F6FA`, raio 18px, borda fina azul-escuro a 8% e uma sombra difusa a 3%. A ideia é **um painel só por bloco**, com as linhas separadas por divisórias por dentro, em vez de um card com sombra por linha.

Existe uma irmã, `StyleProjetos.superficie()`: mesmo fundo, raio 14px, **sem borda** e com a sombra mais marcada (8%). Ela é a superfície dos cards soltos ([Card de projeto](#/componentes/card-projeto), cards de Tecnologias), não de painéis.

## Quando usar
- Para envolver uma [Tabela](#/componentes/tabela) ou lista inteira (cabeçalho + linhas no mesmo contêiner).
- Para cada cartão do Relatório (`CartaoRelatorio`), que mostra um [Gráfico](#/componentes/graficos), uma tabela ou um [Indicador](#/componentes/indicador).
- Para colunas de apoio fixas, como a lista "Pessoas" da tela de Equipe.

## Quando não usar
- Para um item que se repete numa grade e cresce no hover: use a superfície do [Card de projeto](#/componentes/card-projeto) (veja [Grade de cards](#/componentes/grade-cards)).
- Para conteúdo que abre por cima da tela (formulário, detalhe): use [Painel lateral](#/componentes/painel-lateral).
- Para separar grupos de campos dentro de um formulário: use [Título de seção](#/componentes/secao), não um painel dentro do outro.

## Exemplo

```preview Painel com lista e divisórias (passe o mouse nas linhas)
<div class="canvas" style="max-width:560px">
<div class="panel">
<ul class="panel-list">
<li><span class="grow">Sistema de estoque<small>Mercado Bom</small></span><span class="tag tag--pill tag--c3">3 pessoas</span><span class="mi-r" aria-hidden="true">keyboard_arrow_down</span></li>
<li><span class="grow">Portal do aluno<small>Escola Horizonte</small></span><span class="tag tag--pill tag--c3">1 pessoa</span><span class="mi-r" aria-hidden="true">keyboard_arrow_down</span></li>
<li><span class="grow">App de entregas<small>Rápido Log</small></span><span class="tag tag--pill tag--muted">Sem equipe</span><span class="mi-r" aria-hidden="true">keyboard_arrow_down</span></li>
</ul>
</div>
</div>
```

```preview Painel (borda + sombra leve) e superfície de card (sem borda, sombra marcada)
<div class="canvas"><div class="row" style="align-items:stretch">
<div class="panel panel--pad" style="width:240px"><p class="panel__title">Pessoas</p><p class="panel__sub">Arraste até um projeto</p></div>
<div class="surface" style="width:240px"><p class="panel__title">Flutter</p><p class="panel__sub">Framework · 4 projetos</p></div>
</div></div>
```

## Anatomia
1. **Contêiner**: fundo `bg.surface` (`#F5F6FA`), raio 18px (`radius.panel`), borda 1px `border.subtle` (azul-escuro a 8%).
2. **Sombra**: `shadow.panel` (azul-escuro a 3%, desfoque 12px, deslocamento 3px). Quase não se vê; serve só para soltar o painel do degradê do fundo.
3. **Conteúdo**: recortado nos cantos (`clipBehavior: Clip.antiAlias`), para o cabeçalho e o hover das linhas respeitarem o raio.
4. **Divisórias** (opcional): 1px `border.subtle` entre as linhas.

## Variações e tamanhos
| Variação | Código | Quando usar |
|---|---|---|
| Painel | `StyleProjetos.painel()` (raio 18) | Tabelas, listas, cartões do Relatório, colunas de apoio |
| Superfície | `StyleProjetos.superficie()` (raio 14, sem borda, sombra 8%) | Cards soltos em grade (Projetos, Tecnologias) |
| Indicador em destaque | decoração própria em `IndicadorRelatorio` | Só o KPI principal: ver [Indicador](#/componentes/indicador) |

O raio aceita outro valor (`painel(raio: …)`), mas nenhuma tela usa isso hoje. O recuo interno não faz parte da decoração: a tabela usa 20px nas linhas, o `CartaoRelatorio` usa 22×20px e a coluna "Pessoas" 16×18px.

## Estados
O painel em si não tem estados. Hover, seleção e carregamento são das linhas e do conteúdo (ver [Tabela](#/componentes/tabela) e [Carregamento](#/componentes/carregamento)).

## Comportamento
- Ocupa a altura que sobra na tela (`Expanded`) e a rolagem acontece **dentro** dele, então o cabeçalho da tabela fica fixo.
- Ao rolar, as primeiras linhas esmaecem nos 28px de cima (máscara de degradê), em vez de serem cortadas secas.

## Acessibilidade
- É só decoração: não tem papel nem rótulo. Quem dá sentido é o conteúdo (título do bloco, cabeçalho da tabela).
- A borda a 8% não atinge 3:1 contra o fundo da página; o painel é percebido pela diferença de tom, não pela borda. Isso é aceitável porque o painel não é interativo.

## Conteúdo
- Dê um título ao bloco fora ou dentro do painel ("Lista de Usuários", "Projetos recentes"); um painel sem título só faz sentido quando a tela inteira é ele.

## Faça e não faça

```do-preview
<div class="canvas" style="max-width:420px"><div class="panel"><ul class="panel-list"><li>Ana Souza</li><li>Bruno Lima</li><li>Carla Dias</li></ul></div></div>
```

```dont-preview
<div class="canvas" style="max-width:420px"><div class="stack-tight"><div class="surface">Ana Souza</div><div class="surface">Bruno Lima</div><div class="surface">Carla Dias</div></div></div>
```

```dont
Colocar um card com sombra para cada linha: as sombras vizinhas se somam e formam faixas escuras entre os blocos.
```

## Tokens usados
`color.bg.surface` · `color.border.subtle` · `shadow.panel` · `shadow.card` · `radius.panel` · `radius.card` · `color.bg.subtle`

## Onde está no produto
- Tabelas de Clientes, Usuários e Recursos (`PaginaGestao`).
- Equipe: lista de projetos e coluna "Pessoas" (`Gerenciar_Equipes_Screen.dart`).
- Relatório: todos os `CartaoRelatorio` e os indicadores normais (`pecas_relatorio.dart`).
- Superfície: `Card_Projeto.dart` e cards de `Tecnologias.dart`.
- Código: `style_projetos.dart` (`painel()`, `superficie()`, `divisoria`, `linhaHover`, `cabecalhoTabela`).
