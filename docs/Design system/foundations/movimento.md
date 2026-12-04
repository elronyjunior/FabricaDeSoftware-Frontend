---
title: Movimento
summary: Movimentos curtos e de desaceleração: 150ms no hover, 180 na troca de aba, 220 para o painel entrar.
tokens: motion
order: 60
---

# Movimento

## O que é
O movimento confirma o que mudou, sem chamar atenção. Quase tudo usa **ease-out** (`Curves.easeOut`): começa rápido e assenta devagar.

| Token | Valor | Uso | No código |
|---|---|---|---|
| `duration.hover` | 150ms | Hover de linha, card e botão | `AnimatedContainer` das linhas |
| `duration.toggle` | 180ms | Troca de aba, seleção, saída do painel | `AbasIdv`, `reverseDuration` |
| `duration.enter` | 220ms | Painel lateral desliza da direita | `CamadaModal` |
| `duration.expand` | 280ms | Abrir/fechar o menu lateral | `SidebarFlutuante` |
| `easing.standard` | ease-out | Trocas de estado | `Curves.easeOut` |
| `easing.enter` | ease-out-cubic | Painéis entrando | `Curves.easeOutCubic` |

```preview Passe o mouse e troque a aba
<div class="stack" style="max-width:420px">
<div class="tabs" role="tablist"><button class="tabs__tab" role="tab" aria-selected="true" onclick="this.parentNode.querySelectorAll('button').forEach(b=>b.setAttribute('aria-selected',b===this))">Dados da empresa</button><button class="tabs__tab" role="tab" aria-selected="false" onclick="this.parentNode.querySelectorAll('button').forEach(b=>b.setAttribute('aria-selected',b===this))">Endereço</button></div>
<div class="card" style="width:auto"><span class="card__title">Card com hover</span><span class="card__sub">Sobe 2px em 150ms</span></div>
</div>
```

## Regras de uso
- Nada passa de 300ms, fora o carregamento.
- Conteúdo que entra desliza **de onde vem** (o painel vem da direita, onde fica).
- Respeite `prefers-reduced-motion`: sem deslizar, só aparecer (`MediaQuery.disableAnimations` no Flutter).

```dont
Animar a troca de página inteira ou o carregamento de uma tabela com efeitos longos.
```
