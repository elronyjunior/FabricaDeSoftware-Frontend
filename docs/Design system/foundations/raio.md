---
title: Raio
summary: Cantos bem arredondados que crescem com o tamanho da peça: 12px no campo, 14 no botão e no card, 18 no painel, 28 no painel lateral.
tokens: radius
order: 40
---

# Raio

## O que é
A forma da marca é **macia**: nada tem canto vivo. O raio cresce junto com a peça, para que cantos internos e externos fiquem proporcionais (a aba de 10px dentro do trilho de 14px, o painel de 18px com linhas retas dentro).

```preview Raios por papel
<div class="row" style="align-items:flex-end">
<div class="stack" style="align-items:center;gap:6px"><div style="width:56px;height:40px;background:var(--color-bg-brand);border-radius:var(--radius-tab)"></div><code>tab · 10</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:72px;height:48px;background:var(--color-bg-field);border:1px solid var(--color-border-input);border-radius:var(--radius-control)"></div><code>control · 12</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:72px;height:46px;background:linear-gradient(90deg,var(--color-bg-primary),var(--color-bg-primary-end));border-radius:var(--radius-button)"></div><code>button/card · 14</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:72px;background:var(--color-bg-surface);box-shadow:var(--shadow-panel);border:1px solid var(--color-border-subtle);border-radius:var(--radius-panel)"></div><code>panel · 18</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:96px;height:96px;background:var(--color-bg-panel);box-shadow:var(--shadow-overlay);border-radius:var(--radius-sheet)"></div><code>sheet · 28</code></div>
<div class="stack" style="align-items:center;gap:6px"><div style="width:34px;height:96px;background:var(--color-bg-glass);border:1px solid var(--color-border-subtle);border-radius:var(--radius-rail)"></div><code>rail · 35</code></div>
<div class="stack" style="align-items:center;gap:6px"><span class="status status--progress">Em processo</span><code>pill · 999</code></div>
</div>
```

## Regras de uso
- Use o token pelo **papel** (`radius.control`, `radius.panel`), não pelo número. Se o papel não existe, questione o caso antes de criar.
- Componentes aninhados: o raio interno é menor que o externo (aba 10 dentro de trilho 14).
- Pílulas (`radius.pill`) só para etiquetas, avatares e controles de 30px da barra de ferramentas.

```dont
Arredondar um campo com 8px em uma tela e 12px em outra: hoje o app tem 8, 10, 12 e 14 em campos parecidos.
```
