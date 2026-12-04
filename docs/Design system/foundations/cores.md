---
title: Cores
summary: Azul-escuro como base e laranja só na ação principal, sobre superfícies claras e frias. O escuro é uma proposta.
tokens: color
order: 10
---

# Cores

## O que são
A Fábrica de Software é **clara e fria**: o fundo é um degradê suave de cinza-azulado (`#E1E4EE` → `#F3F4FA`), o conteúdo fica em superfícies quase brancas, e duas cores fazem o trabalho de marca:

- **Azul-escuro `#0F1030`** (navy): texto forte, ícones, aba escolhida, KPI de destaque. É a "voz" da marca.
- **Laranja `#FF5F00`** (em degradê até `#FF8A1F`): só na **ação principal** e no foco. Se tudo é laranja, nada chama atenção.

As cores estão em duas camadas:
- **Primitivas** (`--color-navy-*`, `--color-slate-*`, `--color-orange-*`…): os valores exatos do app. Não use direto em componentes.
- **Semânticas** (`--color-bg-*`, `--color-text-*`, `--color-border-*`, `--color-icon-*`, `--color-status-*`, `--color-chart-*`): dizem *para que* a cor serve. É isso que componentes e telas usam.

## Papéis principais

```preview Fundos e superfícies
<div class="row">
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:linear-gradient(135deg,var(--color-bg-canvas-start),var(--color-bg-canvas));border:1px solid var(--color-border-subtle)"></div><code>bg.canvas*</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:var(--color-bg-surface);box-shadow:var(--shadow-card)"></div><code>bg.surface</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:var(--color-bg-panel);border:1px solid var(--color-border-subtle)"></div><code>bg.panel</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:var(--color-bg-field);border:1px solid var(--color-border-input)"></div><code>bg.field</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:var(--color-bg-subtle)"></div><code>bg.subtle</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:var(--color-bg-track)"></div><code>bg.track</code></div>
</div>
```

```preview Marca, ação e feedback
<div class="row">
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:var(--color-bg-brand)"></div><code>bg.brand</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:linear-gradient(90deg,var(--color-bg-primary),var(--color-bg-primary-end))"></div><code>bg.primary → primaryEnd</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:var(--color-bg-primary-subtle)"></div><code>bg.primarySubtle</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:var(--color-bg-danger)"></div><code>bg.danger</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:var(--color-bg-success)"></div><code>bg.success</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:64px;border-radius:12px;background:var(--color-bg-warning-subtle)"></div><code>bg.warningSubtle</code></div>
</div>
```

```preview Texto sobre a superfície
<div class="panel" style="padding:18px 22px;display:flex;flex-direction:column;gap:6px;max-width:460px">
<span style="color:var(--color-text-default);font-weight:600;font-size:16px">text.default · Sistema de Estoque</span>
<span style="color:var(--color-text-muted)">text.muted · Cliente: Mercado Bom Preço</span>
<span style="color:var(--color-text-accent);font-weight:600">text.accent · Ver recursos</span>
<span style="color:var(--color-text-danger)">text.danger · Informe o CNPJ.</span>
<span style="color:var(--color-text-success)">text.success · Projeto salvo.</span>
</div>
```

## Status de projeto
Cada status é um **degradê** em pílula (`EstiloStatus`). Os pares `from/to` são tokens próprios para não depender das escalas.

```preview Etiquetas de status
<div class="row"><span class="status status--progress">Em processo</span><span class="status status--paused">Pausado</span><span class="status status--done">Concluído</span><span class="status status--late">Atrasado</span><span class="status status--late">Cancelado</span></div>
```

## Gráficos e avatares
A mesma sequência de 8 cores serve às séries dos gráficos (Relatórios) e ao fundo dos avatares. A ordem importa: a série 1 é sempre o azul-escuro, a 2 é o laranja.

```preview Sequência --color-chart-1…8
<div class="row">
<div style="width:44px;height:44px;border-radius:10px;background:var(--color-chart-1)"></div><div style="width:44px;height:44px;border-radius:10px;background:var(--color-chart-2)"></div><div style="width:44px;height:44px;border-radius:10px;background:var(--color-chart-3)"></div><div style="width:44px;height:44px;border-radius:10px;background:var(--color-chart-4)"></div><div style="width:44px;height:44px;border-radius:10px;background:var(--color-chart-5)"></div><div style="width:44px;height:44px;border-radius:10px;background:var(--color-chart-6)"></div><div style="width:44px;height:44px;border-radius:10px;background:var(--color-chart-7)"></div><div style="width:44px;height:44px;border-radius:10px;background:var(--color-chart-8)"></div>
</div>
```

## Regras de uso
- **Laranja é para agir.** Botão principal, foco de campo, contador de filtros. Não pinte títulos, ícones de menu nem fundos grandes de laranja.
- **Uma superfície de conteúdo.** Cards, tabelas, KPIs e gráficos usam o mesmo `bg.surface`; assim nenhum bloco "pega um tom" diferente do degradê de fundo.
- **Bordas são translúcidas** (azul-escuro com 8% a 20% de opacidade), então funcionam sobre qualquer superfície clara.
- **Hover nunca vai para branco.** Linhas e itens escurecem levemente (`bg.subtle`, `bg.selected`).
- **Tema escuro:** os semânticos já têm valores `dark`, mas o app ainda não troca de tema (o botão de lua no menu ainda não tem efeito). Trate o escuro como proposta.

## Faça e não faça

```do
Usar o laranja só no botão da ação principal da tela ou do painel ("Novo projeto", "Salvar", "Criar").
```

```dont
Colocar dois botões laranja lado a lado, ou usar laranja para um texto pequeno sem o tom escurecido (`text.accent`).
```

```do-preview
<div class="row"><button class="btn btn--secondary">Cancelar</button><button class="btn btn--primary">Salvar</button></div>
```

```dont-preview
<div class="row"><button class="btn btn--primary">Cancelar</button><button class="btn btn--primary">Salvar</button></div>
```

## Ajustes feitos para acessibilidade
Alguns valores do app foram ajustados no sistema para passar no WCAG AA (o app ainda usa os originais; veja [Achados](#/achados/achados)):

| Papel | No app | No sistema | Por quê |
|---|---|---|---|
| `text.muted` | `#6E7183` | `#5F6274` | 4,47:1 sobre o card; agora 5,4:1 |
| `bg.danger` | `#D64545` | `#C73A3A` | texto branco a 4,38:1; agora 4,9:1 |
| `bg.success` | `#2E8B57` | `#2A7F4F` | texto branco a 4,25:1; agora 4,9:1 |
| `text.accent` | `#FF5F00` | `#C24A00` | laranja puro em texto tem 3:1 |
| `border.control` | 35% | 55% | checkbox desmarcado precisa de 3:1 |
