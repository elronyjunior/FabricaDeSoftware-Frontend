---
title: Indicador (KPI)
summary: Cartão com um número grande, um ícone e uma linha de contexto; o principal da linha vai em azul-escuro com o ícone laranja.
status: estável
order: 50
code: lib/screens/Relatorio/components/pecas_relatorio.dart (IndicadorRelatorio)
---

# Indicador (KPI)

## O que é
O resumo numérico do topo de cada aba do Relatório: "Orçamento estimado", "Total de projetos", "Testes concluídos". No código é `IndicadorRelatorio(icone, titulo, valor, complemento, detalhe, destaque)`. A versão normal é um [Painel](#/componentes/painel); com `destaque: true`, vira um cartão azul-escuro em degradê com o ícone num círculo laranja.

## Quando usar
- Numa linha de 3 ou 4 números que resumem a aba, acima dos [Gráficos](#/componentes/graficos).
- Para um valor que a pessoa lê de relance (total, soma, percentual), com uma frase curta de contexto.

## Quando não usar
- Para mostrar evolução ou proporção: use um [Gráfico](#/componentes/graficos).
- Para vários valores do mesmo tipo comparados entre si: use uma [Tabela](#/componentes/tabela) ou barras horizontais.
- Para um número pequeno dentro de uma linha: use [Etiqueta](#/componentes/etiqueta).

## Exemplo

```preview Linha da aba Resumo geral (o primeiro em destaque)
<div class="canvas"><div class="kpis">
<div class="kpi kpi--featured"><div class="kpi__head"><span class="kpi__icon"><span class="mi">savings</span></span><span class="kpi__title">Orçamento estimado</span></div><div class="kpi__value">R$ 1.640.000,00</div><div class="kpi__detail">Soma de 22 projetos · 2026</div></div>
<div class="kpi"><div class="kpi__head"><span class="kpi__icon"><span class="mi">account_tree</span></span><span class="kpi__title">Total de projetos</span></div><div class="kpi__value">22</div><div class="kpi__detail">9 em processo · 3 atrasados</div></div>
<div class="kpi"><div class="kpi__head"><span class="kpi__icon"><span class="mi">groups</span></span><span class="kpi__title">Custo de recursos</span></div><div class="kpi__value">R$ 84,5 mil</div><div class="kpi__detail">31 alocações de recursos</div></div>
<div class="kpi"><div class="kpi__head"><span class="kpi__icon"><span class="mi">fact_check</span></span><span class="kpi__title">Testes concluídos</span></div><div class="kpi__value">68<span class="kpi__unit">%</span></div><div class="kpi__detail">34 de 50 testes</div></div>
</div></div>
```

```preview Com complemento e sem dado
<div class="canvas"><div class="kpis">
<div class="kpi kpi--featured"><div class="kpi__head"><span class="kpi__icon"><span class="mi">school</span></span><span class="kpi__title">Treinamentos concluídos</span></div><div class="kpi__value">7<span class="kpi__unit">/12</span></div><div class="kpi__detail">Terminaram antes de hoje</div></div>
<div class="kpi"><div class="kpi__head"><span class="kpi__icon"><span class="mi">schedule</span></span><span class="kpi__title">Carga horária</span></div><div class="kpi__value">96<span class="kpi__unit"> h</span></div><div class="kpi__detail">Soma de todos os treinamentos</div></div>
<div class="kpi"><div class="kpi__head"><span class="kpi__icon"><span class="mi">fact_check</span></span><span class="kpi__title">Testes concluídos</span></div><div class="kpi__value">—</div><div class="kpi__detail">Nenhum teste no filtro</div></div>
</div></div>
```

Os ícones do app vêm do **Font Awesome** (`sackDollar`, `diagramProject`, `peopleGroup`, `clipboardCheck`, `graduationCap`, `clock`…). Os exemplos usam o equivalente mais próximo do Material, a única fonte de ícones da documentação.

## Anatomia
1. **Cartão**: recuo 20×18px. Normal: `StyleProjetos.painel()`. Destaque: raio 18px, degradê diagonal `#0F1030` → `#2A2C5C`, sombra azul-escuro a 10%.
2. **Ícone**: círculo de 34px, ícone branco de 17px. Fundo `bg.brand` no normal, degradê laranja no destaque.
3. **Título**: 13,5px semibold, até 2 linhas, 10px à direita do ícone.
4. **Valor**: 28px bold, espaçamento −0,5px; encolhe para caber (`FittedBox`), nunca quebra.
5. **Complemento** (opcional): logo após o valor, 16px medium em cor secundária ("%", "/12", " h").
6. **Detalhe** (opcional): 12px em cor secundária, uma linha com reticências.

## Variações e tamanhos
| Variação | Quando usar |
|---|---|
| Normal | Os demais indicadores da linha |
| Destaque (`destaque: true`) | **Um por linha**, o número mais importante da aba, sempre o primeiro |

A largura vem da linha: os indicadores dividem o espaço igualmente; abaixo de 900px a linha quebra (`_linha(..., quebra: 900)` na tela).

## Estados
| Estado | Como aparece |
|---|---|
| Com valor | Como acima |
| Sem dado | Valor "—" e o detalhe explica ("Nenhum teste no filtro") |
| Carregando | Não há estado próprio; a tela inteira mostra o [Carregamento](#/componentes/carregamento) |

Não é clicável e não tem hover.

## Comportamento
- Os valores seguem os filtros do Relatório (período, status, clientes…); ao mudar o filtro, todos os indicadores mudam juntos.
- Valores em dinheiro grandes usam a forma curta ("R$ 84,5 mil", "R$ 1,6 mi") via `dinheiroCurto`; abaixo de mil, o valor inteiro. O orçamento total, no destaque, usa o valor completo.

## Acessibilidade
- Título, valor e detalhe são textos comuns, lidos em ordem. Não há `Semantics` agrupando o cartão, então o leitor anuncia as três partes separadas.
- O ícone é decorativo, mas não está marcado como tal (o Flutter não anuncia `Icon` sem rótulo, então na prática fica em silêncio).
- No destaque, o detalhe é branco a 70% sobre azul-escuro: passa de 4,5:1.
- Quando o valor encolhe para caber, pode ficar pequeno demais; não há limite mínimo.

## Conteúdo
- Título: o que é medido, em 2 a 4 palavras ("Custo de recursos").
- Detalhe: de onde vem o número ou o que ele significa ("34 de 50 testes", "Soma de todos os treinamentos").
- Unidade no complemento, não no valor ("68" + "%").

## Faça e não faça

```do-preview
<div class="kpis" style="max-width:520px"><div class="kpi kpi--featured"><div class="kpi__head"><span class="kpi__icon"><span class="mi">fact_check</span></span><span class="kpi__title">Testes concluídos</span></div><div class="kpi__value">68<span class="kpi__unit">%</span></div><div class="kpi__detail">34 de 50 testes</div></div><div class="kpi"><div class="kpi__head"><span class="kpi__icon"><span class="mi">checklist</span></span><span class="kpi__title">Total de testes</span></div><div class="kpi__value">50</div><div class="kpi__detail">Em 12 projetos</div></div></div>
```

```dont-preview
<div class="kpis" style="max-width:520px"><div class="kpi kpi--featured"><div class="kpi__head"><span class="kpi__icon"><span class="mi">fact_check</span></span><span class="kpi__title">Testes concluídos</span></div><div class="kpi__value">68<span class="kpi__unit">%</span></div></div><div class="kpi kpi--featured"><div class="kpi__head"><span class="kpi__icon"><span class="mi">checklist</span></span><span class="kpi__title">Total de testes</span></div><div class="kpi__value">50</div></div></div>
```

```dont
Pôr dois indicadores em destaque na mesma linha, ou um indicador sem detalhe que explique de onde vem o número.
```

## Tokens usados
`color.bg.surface` · `color.border.subtle` · `shadow.panel` · `radius.panel` · `color.bg.brand` · `color.bg.primary` · `color.bg.primary-end` · `color.text.default` · `color.text.muted` · `color.text.on-primary` · `color.text.on-brand` · `font.size.sm` · `font.size.base` · `font.size.xl` · `font.weight.semibold` · `font.weight.bold`

Faltam tokens para o valor de 28px (a escala vai de 24 a 34) e para o fim do degradê do destaque (`#2A2C5C`).

## Onde está no produto
- Relatório, abas Resumo geral (4), Testes (4) e Treinamentos (3) (`screens/Relatorio/Relatorio_Screen.dart`).
- Código: `screens/Relatorio/components/pecas_relatorio.dart` (`IndicadorRelatorio`).
