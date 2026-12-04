---
title: Gráficos
summary: Colunas, rosca, barras horizontais e tabela simples dos cartões do Relatório, em azul-escuro e azul claro, com o laranja só no maior valor.
status: estável
order: 52
code: lib/screens/Relatorio/components/pecas_relatorio.dart (CartaoRelatorio, GraficoColunas, GraficoRosca, BarrasHorizontais, TabelaRelatorio, CelulaRelatorio, SemDados)
---

# Gráficos

## O que é
As peças visuais da tela de Relatório. Cada gráfico fica dentro de um `CartaoRelatorio` (um [Painel](#/componentes/painel) com título, subtítulo e, opcionalmente, uma ação à direita). Colunas e rosca usam a biblioteca **fl_chart**; as barras horizontais são `LinearProgressIndicator`s; a tabela é feita de `Row`s.

A regra de cor é a mesma em todos: **azul-escuro e azul claro para os dados, laranja só para o destaque** (a maior coluna, o primeiro do ranking).

## Quando usar
| Peça | Para mostrar |
|---|---|
| `GraficoColunas` | Quantidade ao longo do tempo (projetos ou treinamentos iniciados por mês ou ano) |
| `GraficoRosca` | Partes de um total com poucas categorias (2 a 4): status, complexidade, situação dos testes |
| `BarrasHorizontais` | Ranking com nomes longos (custo por projeto, orçamento por cliente) |
| `TabelaRelatorio` | Lista curta de registros com várias colunas (projetos recentes, testes por projeto) |

## Quando não usar
- Para um único número: use [Indicador](#/componentes/indicador).
- Para listas longas, com busca e ações por linha: use a [Tabela](#/componentes/tabela) da gestão.
- Rosca com mais de 5 fatias ou fatias quase iguais: use barras horizontais.

## Exemplo

```preview Colunas (maior em laranja; balão em hover) e rosca com total no meio
<div class="canvas"><div class="charts">
<div class="chart-card"><div><p class="chart-card__title">Projetos iniciados</p><p class="chart-card__sub">Por mês, pela data de início</p></div>
<svg class="chart-svg" viewBox="0 0 360 220" role="img" aria-label="Projetos iniciados por mês: jan 2, fev 4, mar 3, abr 6, mai 5, jun 3">
<line class="grid" x1="30" x2="350" y1="190" y2="190"/><line class="grid" x1="30" x2="350" y1="145" y2="145"/><line class="grid" x1="30" x2="350" y1="100" y2="100"/><line class="grid" x1="30" x2="350" y1="55" y2="55"/><line class="grid" x1="30" x2="350" y1="10" y2="10"/>
<text class="axis" x="22" y="193" text-anchor="end">0</text><text class="axis" x="22" y="148" text-anchor="end">2</text><text class="axis" x="22" y="103" text-anchor="end">4</text><text class="axis" x="22" y="58" text-anchor="end">6</text>
<g opacity=".55"><rect class="track" x="43.7" y="10" width="26" height="180" rx="13"/><rect class="track" x="97" y="10" width="26" height="180" rx="13"/><rect class="track" x="150.3" y="10" width="26" height="180" rx="13"/><rect class="track" x="203.7" y="10" width="26" height="180" rx="13"/><rect class="track" x="257" y="10" width="26" height="180" rx="13"/><rect class="track" x="310.3" y="10" width="26" height="180" rx="13"/></g>
<rect class="bar" x="43.7" y="145" width="26" height="45" rx="13"/><rect class="bar" x="97" y="100" width="26" height="90" rx="13"/><rect class="bar" x="150.3" y="122.5" width="26" height="67.5" rx="13"/><rect class="bar bar--top" x="203.7" y="55" width="26" height="135" rx="13"/><rect class="bar" x="257" y="77.5" width="26" height="112.5" rx="13"/><rect class="bar" x="310.3" y="122.5" width="26" height="67.5" rx="13"/>
<text class="axis" x="56.7" y="208" text-anchor="middle">Jan</text><text class="axis" x="110" y="208" text-anchor="middle">Fev</text><text class="axis" x="163.3" y="208" text-anchor="middle">Mar</text><text class="axis axis--strong" x="216.7" y="208" text-anchor="middle">Abr</text><text class="axis" x="270" y="208" text-anchor="middle">Mai</text><text class="axis" x="323.3" y="208" text-anchor="middle">Jun</text>
<rect class="tip" x="174.7" y="14" width="84" height="32" rx="10"/><text class="tip-text" x="216.7" y="35" text-anchor="middle">Abr/2026 · 6</text>
</svg></div>
<div class="chart-card"><div><p class="chart-card__title">Status dos projetos</p><p class="chart-card__sub">Concluído, atrasado (passou do prazo) ou em processo</p></div>
<div class="donut-wrap">
<svg class="chart-svg" viewBox="0 0 150 150" style="width:150px" role="img" aria-label="22 projetos: 9 em processo, 3 atrasados, 10 concluídos">
<g transform="rotate(-90 75 75)" fill="none" stroke-width="20">
<circle cx="75" cy="75" r="60" style="stroke:var(--color-status-progress-to)" stroke-dasharray="151.2 225.8" stroke-dashoffset="0"/>
<circle cx="75" cy="75" r="60" style="stroke:var(--color-status-late-from)" stroke-dasharray="48.4 328.6" stroke-dashoffset="-154.2"/>
<circle cx="75" cy="75" r="60" style="stroke:var(--color-chart-1)" stroke-dasharray="168.4 208.6" stroke-dashoffset="-205.6"/>
</g>
<text class="center-value" x="75" y="78" text-anchor="middle">22</text><text class="center-label" x="75" y="94" text-anchor="middle">projetos</text>
</svg>
<ul class="legend"><li><i style="background:var(--color-status-progress-to)"></i>Em processo <b>9 · 41%</b></li><li><i style="background:var(--color-status-late-from)"></i>Atrasado <b>3 · 14%</b></li><li><i style="background:var(--color-chart-1)"></i>Concluído <b>10 · 45%</b></li></ul>
</div></div>
</div></div>
```

```preview Barras horizontais (ranking) e tabela simples
<div class="canvas"><div class="charts">
<div class="chart-card"><div><p class="chart-card__title">Custo de recursos</p><p class="chart-card__sub">Projetos que mais gastam com recursos</p></div>
<div class="hbar">
<div class="hbar__row"><div class="hbar__label"><span>Sistema de estoque</span><b>R$ 32,4 mil</b></div><div class="hbar__track"><div class="hbar__fill" style="width:100%"></div></div></div>
<div class="hbar__row"><div class="hbar__label"><span>Portal do aluno</span><b>R$ 21 mil</b></div><div class="hbar__track"><div class="hbar__fill" style="width:65%"></div></div></div>
<div class="hbar__row"><div class="hbar__label"><span>App de entregas</span><b>R$ 18,7 mil</b></div><div class="hbar__track"><div class="hbar__fill" style="width:58%"></div></div></div>
<div class="hbar__row"><div class="hbar__label"><span>ERP Horizonte</span><b>R$ 12,4 mil</b></div><div class="hbar__track"><div class="hbar__fill" style="width:38%"></div></div></div>
</div></div>
<div class="chart-card"><div><p class="chart-card__title">Projetos recentes</p><p class="chart-card__sub">Os mais novos no filtro atual</p></div>
<table class="table table--report"><thead><tr><th>Projeto</th><th>Início</th><th>Status</th></tr></thead><tbody>
<tr><td class="strong">App de entregas<small>Rápido Log</small></td><td>02/06/2026</td><td><span class="status status--progress">Em processo</span></td></tr>
<tr><td class="strong">Portal do aluno<small>Escola Horizonte</small></td><td>14/04/2026</td><td><span class="status status--late">Atrasado</span></td></tr>
<tr><td class="strong">Sistema de estoque<small>Mercado Bom</small></td><td>03/02/2026</td><td><span class="status status--done">Concluído</span></td></tr>
</tbody></table></div>
</div></div>
```

```preview Sem dados (SemDados)
<div class="chart-card" style="max-width:360px"><div><p class="chart-card__title">Situação dos testes</p></div><div class="no-data"><span class="mi-o xl" aria-hidden="true">insights</span>Sem dados no filtro atual.</div></div>
```

## Anatomia
**Cartão (`CartaoRelatorio`)**: painel com recuo 22×20px; título 16px semibold; subtítulo 12,5px `text.muted`; 18px até o conteúdo. Com `altura` (300px nos de colunas e rosca), o gráfico ocupa o resto.

**Colunas**
1. Grade horizontal tracejada (4/4px) em azul-escuro a 10%; sem linhas verticais nem borda.
2. Eixo Y com 4 divisões em números redondos (teto múltiplo de 4, ~20% acima do maior valor); o rótulo do topo é omitido. Texto 10,5px `text.muted`.
3. Colunas de largura `220 / n` (entre 10 e 34px), pontas arredondadas, com trilho `#E4E6F0` a 55% até o teto.
4. Maior coluna: degradê laranja de baixo para cima; as outras `#A9B4F0` (`chart.3`). Rótulo do eixo X dela em semibold `text.default`.
5. Balão (tooltip) azul-escuro, raio 10: rótulo em branco 70% e valor em 13px bold.

**Rosca**
1. Anel de 150px, furo de raio 50, espessura 20, 3px entre fatias, começando no topo.
2. Centro: total em 24px bold e rótulo ("projetos", "testes") em 11px `text.muted`.
3. Legenda ao lado (abaixo em telas estreitas): bolinha de 10px, nome em 13px, "valor · %" em 12,5px semibold `text.muted`.

**Barras horizontais**
1. Por item: nome (13px medium, reticências) e valor (13px semibold) na mesma linha; barra de 8px, raio 6, trilho `#E4E6F0`.
2. Primeiro item em laranja, os demais em azul-escuro; comprimento relativo ao primeiro.

**Tabela (`TabelaRelatorio`)**
1. Cabeçalho sem fundo: 12px semibold `text.muted`, divisória azul-escuro a 12%.
2. Linhas 12px de recuo vertical, 4px lateral, divisória a 8%; colunas por `pesos`.
3. `CelulaRelatorio`: texto 13px (semibold com `forte`) e segunda linha opcional 11,5px `text.muted`.

## Variações e tamanhos
| Peça | Cores | Quem decide a cor |
|---|---|---|
| Colunas | `chart.3` + laranja no maior | O componente |
| Rosca de status | Em processo `#2EBD5F`, Atrasado `#D62A1E`, Concluído azul-escuro | `corDoStatus()` |
| Rosca de complexidade | Baixa `#A9B4F0`, Média azul-escuro, Alta laranja | A tela |
| Rosca de testes | Concluído azul-escuro, Em execução `#A9B4F0`, Pendente `#C9CCDA`, Falha `#D62A1E` | A tela |
| Barras horizontais | Laranja no primeiro, azul-escuro nos demais | O componente |

## Estados
| Estado | Como aparece |
|---|---|
| Com dados | Como acima |
| Sem dados | `SemDados`: ícone `insights_outlined` 26px + "Sem dados no filtro atual." (a tabela aceita outro texto, ex. "Nenhum teste no filtro atual.") |
| Hover numa coluna | Balão com rótulo e valor (padrão do fl_chart) |
| Hover na rosca, nas barras e na tabela | Nada |

## Comportamento
- Todos seguem os filtros do Relatório; a mudança de filtro redesenha tudo (o fl_chart anima a transição).
- Colunas empatadas no maior valor: só a **mais recente** fica laranja.
- A rosca ignora fatias com valor zero, mas a legenda continua listando-as com "0 · 0%".
- As barras horizontais assumem que a lista já vem ordenada do maior para o menor (a escala usa o primeiro item).

## Acessibilidade
- **Os gráficos do fl_chart não têm semântica.** Colunas e fatias não são lidas por leitor de tela; o valor exato de cada coluna só aparece no balão, que depende de mouse ou toque. Nos exemplos acima, o SVG leva um `aria-label` com os dados; no app não há equivalente.
- A rosca é compreensível sem a cor porque a legenda escreve nome, valor e percentual.
- Nas colunas, o destaque laranja vem acompanhado do rótulo em semibold, mas nada diz em texto qual é o maior.
- Barras horizontais: nome e valor são texto, então o ranking é legível sem as barras.
- `TabelaRelatorio` não tem semântica de tabela (mesma limitação da [Tabela](#/componentes/tabela)).

## Conteúdo
- Título do cartão: o que é medido ("Status dos projetos"). Subtítulo: o recorte ou a regra ("Por mês, pela data de início").
- Valores em dinheiro na forma curta ("R$ 32,4 mil"); datas `dd/MM/aaaa`; vazio como "—".
- O rótulo do centro da rosca é o substantivo no plural, em minúsculas ("projetos").

## Faça e não faça

```do
Destacar em laranja um único dado por gráfico (o maior, o primeiro), com o resto em azul-escuro ou azul claro.
```

```dont
Pintar cada coluna de uma cor ou usar o laranja para mais de um valor: o destaque deixa de apontar para algo.
```

```dont
Usar rosca para comparar muitas categorias ou valores parecidos; nesses casos, barras horizontais leem melhor.
```

## Tokens usados
`color.chart.1` · `color.chart.2` · `color.chart.3` · `color.bg.primary` · `color.bg.brand` · `color.bg.track` · `color.status.progress.to` · `color.status.late.from` · `color.border.default` · `color.border.subtle` · `color.text.default` · `color.text.muted` · `color.text.on-brand` · `color.bg.surface` · `radius.panel` · `shadow.panel`

O trilho `#E4E6F0`, o cinza de "Pendente" `#C9CCDA` e a grade a 10% não têm token; os exemplos usam `bg.track` e `border.default`.

## Onde está no produto
- Relatório, aba Resumo geral: colunas (projetos iniciados), rosca (status), tabela (projetos recentes), barras (custo de recursos).
- Aba Projetos: barras (orçamento por cliente), rosca (complexidade), tabela (todos os projetos).
- Aba Testes: rosca (situação), tabela (testes por projeto).
- Aba Treinamentos: colunas (treinamentos por período), tabela (treinamentos).
- Código: `screens/Relatorio/components/pecas_relatorio.dart`; uso em `screens/Relatorio/Relatorio_Screen.dart`.
