---
title: Sombras
summary: Três níveis, sempre azulados e difusos; painéis vizinhos quase sem sombra para não formar faixas escuras.
tokens: shadow
order: 50
---

# Sombras

## O que é
As sombras usam o azul-escuro `#1C1F3A`, nunca preto puro, e são difusas. A elevação é discreta: quem separa as peças é a superfície clara sobre o degradê, não a sombra.

```preview Níveis
<div class="row" style="gap:28px;padding:12px">
<div class="stack" style="align-items:center;gap:8px"><div style="width:120px;height:80px;border-radius:18px;background:var(--color-bg-surface);border:1px solid var(--color-border-subtle);box-shadow:var(--shadow-panel)"></div><code>shadow.panel</code></div>
<div class="stack" style="align-items:center;gap:8px"><div style="width:120px;height:80px;border-radius:14px;background:var(--color-bg-surface);box-shadow:var(--shadow-card)"></div><code>shadow.card</code></div>
<div class="stack" style="align-items:center;gap:8px"><div style="width:120px;height:80px;border-radius:18px;background:var(--color-bg-panel);box-shadow:var(--shadow-overlay)"></div><code>shadow.overlay</code></div>
</div>
```

| Token | Valor | Quando |
|---|---|---|
| `shadow.panel` | 0 3 12 · 3% | Tabelas, gráficos e KPIs, que ficam lado a lado. Vem sempre com borda `border.subtle`. |
| `shadow.card` | 0 4 14 · 8% | Cards soltos numa grade (projetos, tecnologias) e menu lateral. |
| `shadow.overlay` | 0 12 32 · 14% | Painel lateral, menus suspensos, avisos e confirmação. |

## Por que a sombra do painel é tão fraca
Quando a tabela usava a sombra de card em cada linha, blocos vizinhos somavam as sombras e formavam **faixas escuras** entre eles. A solução foi um painel único com borda fina e sombra quase invisível.

```dont
Dar sombra a cada linha de uma lista ou a cards encostados: use um painel só com divisórias.
```

No tema escuro (proposta), as sombras somem; a elevação vem da superfície um passo mais clara.
