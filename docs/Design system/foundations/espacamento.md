---
title: Espaçamento e medidas
summary: Base 4px; o painel lateral respira com 28px de margem, os campos ficam a 16px uns dos outros.
tokens: space
order: 30
---

# Espaçamento e medidas

## O que é
Todo espaço sai de uma escala de **4 em 4px** (`--spacing-1` = 4px … `--spacing-16` = 64px). O app é denso nas listas e arejado nos painéis: a margem interna do painel lateral é 28px (`spacing.panelInset`), enquanto linhas de tabela usam 12px na vertical.

```preview Escala
<div class="stack" style="gap:6px">
<div class="row"><div style="width:4px;height:16px;background:var(--color-bg-primary);border-radius:2px"></div><code>1 · 4px</code></div>
<div class="row"><div style="width:8px;height:16px;background:var(--color-bg-primary);border-radius:2px"></div><code>2 · 8px</code></div>
<div class="row"><div style="width:12px;height:16px;background:var(--color-bg-primary);border-radius:2px"></div><code>3 · 12px</code></div>
<div class="row"><div style="width:16px;height:16px;background:var(--color-bg-primary);border-radius:2px"></div><code>4 · 16px · fieldGap</code></div>
<div class="row"><div style="width:24px;height:16px;background:var(--color-bg-primary);border-radius:2px"></div><code>6 · 24px · sectionGap</code></div>
<div class="row"><div style="width:28px;height:16px;background:var(--color-bg-primary);border-radius:2px"></div><code>7 · 28px · panelInset</code></div>
<div class="row"><div style="width:32px;height:16px;background:var(--color-bg-primary);border-radius:2px"></div><code>8 · 32px · pageGutter</code></div>
</div>
```

## Medidas fixas de componente

| Token | Valor | Onde |
|---|---|---|
| `size.button` | 46px | Botões do rodapé do painel |
| `size.toolbar` | 30px | Filtro e pesquisa nas barras de ferramentas |
| `size.railWidth` | 70px | Menu lateral fechado (aberto: 400px) |
| `size.panelWidth` | 600px | Painel lateral (640px quando tem abas) |
| Altura do card de projeto | 214px | `StyleProjetos.cardAltura` |

## Regras de uso
- Entre campos de um formulário: 16px. Entre seções (`SecaoIdv`): 24px.
- Dentro de painéis: 28px nas laterais, sempre igual no cabeçalho, nas abas, no corpo e no rodapé, para tudo alinhar numa coluna só.
- Grade de cards: 16–20px entre cards.

```dont
Usar 10, 14 ou 18px como espaçamento: ficam fora da base 4 e quebram o alinhamento com os vizinhos.
```
