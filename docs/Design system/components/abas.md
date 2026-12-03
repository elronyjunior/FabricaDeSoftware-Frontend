---
title: Abas
summary: Trilho claro com a aba escolhida em azul-escuro e texto branco; cada aba tem a largura do seu texto e todas usam o mesmo tamanho de letra.
status: estável
order: 70
code: lib/Widgets/Modal_de_criacao/components/painel_idv.dart (AbasIdv, _Aba)
---

# Abas

## O que é
Divide um painel em partes que a pessoa abre em qualquer ordem, sem perder o que já preencheu. No código é `AbasIdv`: um trilho cinza-claro (`#EEF0F6`, `bg.track`) com raio 14px e, dentro, uma aba por rótulo. A escolhida fica em azul-escuro com texto branco. Cada aba ocupa **largura proporcional ao próprio texto**, e todas usam a **mesma escala de fonte**: se não couberem a 15px, todas encolhem juntas.

## Quando usar
- Dentro de um [Painel lateral](#/componentes/painel-lateral) com dois ou mais grupos de campos independentes: "Dados da empresa" / "Endereço" no Cliente.
- No [Assistente de etapas](#/componentes/assistente) do Novo projeto: "Informações", "Requisitos", "Casos de uso", "Equipe & recursos", "Planejamento".

## Quando não usar
- Para escolher um **valor** que vai ser salvo (tipo, prioridade, modelo): use [Opções](#/componentes/opcoes). Visual parecido, papel diferente.
- Para um período rápido ou filtro de uma lista: use as pílulas de [Período](#/componentes/periodo) ou o [Filtro](#/componentes/filtro).
- Para navegar entre telas do app: use o [Menu lateral](#/componentes/menu-lateral).
- Com uma aba só: esconda a barra (o Novo projeto faz isso no modo de edição).

## Exemplo

```preview Novo projeto (5 abas) e Cliente (2 abas)
<div class="stack" style="max-width:620px">
<div class="tabs tabs--fit" role="tablist" aria-label="Etapas do projeto">
  <button class="tabs__tab" role="tab" aria-selected="true" style="flex-grow:11">Informações</button>
  <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:10">Requisitos</button>
  <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:12">Casos de uso</button>
  <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:17">Equipe &amp; recursos</button>
  <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:12">Planejamento</button>
</div>
<div class="tabs tabs--fit" role="tablist" aria-label="Cliente" style="max-width:440px">
  <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:16">Dados da empresa</button>
  <button class="tabs__tab" role="tab" aria-selected="true" style="flex-grow:8">Endereço</button>
</div>
</div>
```

```preview Pouco espaço: todas encolhem juntas · Travada enquanto salva
<div class="stack" style="max-width:420px">
<div class="tabs tabs--fit tabs--sm" role="tablist">
  <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:11">Informações</button>
  <button class="tabs__tab" role="tab" aria-selected="true" style="flex-grow:10">Requisitos</button>
  <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:12">Casos de uso</button>
  <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:17">Equipe &amp; recursos</button>
  <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:12">Planejamento</button>
</div>
<div class="tabs tabs--fit" role="tablist" aria-disabled="true">
  <button class="tabs__tab" role="tab" aria-selected="true" disabled style="flex-grow:16">Dados da empresa</button>
  <button class="tabs__tab" role="tab" aria-selected="false" disabled style="flex-grow:8">Endereço</button>
</div>
</div>
```

```preview Variante divergente: abas sublinhadas da tela de Relatórios
<div class="tabs-line" role="tablist" style="max-width:520px">
  <button class="tabs-line__tab" role="tab" aria-selected="true">Resumo</button>
  <button class="tabs-line__tab" role="tab" aria-selected="false">Projetos</button>
  <button class="tabs-line__tab" role="tab" aria-selected="false">Testes</button>
  <button class="tabs-line__tab" role="tab" aria-selected="false">Treinamentos</button>
</div>
```

## Anatomia
1. **Trilho**: fundo `bg.track` (`#EEF0F6`), raio 14px (`radius.button`), padding 5px.
2. **Aba**: padding 10 × 8px, raio 10px (`radius.tab`), texto centralizado numa linha só (sem quebra; o excesso é cortado).
3. **Aba escolhida**: fundo `bg.brand` (`#0F1030`), texto branco semibold.
4. **Aba não escolhida**: transparente, texto `text.muted` medium.
5. **Texto**: Inter 15px (`text-lg`) × escala comum a todas.

## Variações e tamanhos
| Variação | Quando usar |
|---|---|
| `AbasIdv` (trilho + azul-escuro) | **Padrão.** Painéis e Novo projeto |
| Sublinhada laranja (`_Abas` de Relatórios) | Só existe em Relatórios. **Diverge** da IDV (laranja fora de ação principal e foco, outro tamanho de letra). Não copie; ver [Achados](#/achados/achados) |

Não há tamanho fixo: a barra ocupa a largura do painel (padding de 28px dos lados) e a fonte desce de 15px conforme a escala.

## Estados
| Estado | Como aparece |
|---|---|
| Escolhida | Fundo azul-escuro, texto branco 600 |
| Normal | Transparente, texto `text.muted` 500 |
| Hover | Só o cursor de mãozinha; **sem** mudança de cor |
| Travada (`aoTocar: null`) | Mesmo visual, sem cursor e sem resposta (enquanto o painel salva) |
| Foco (teclado) | **Não existe** hoje (ver Acessibilidade) |

## Comportamento
- **Largura**: mede cada rótulo a 15px semibold + 32px; o `flex` de cada aba é essa largura. Se a soma passa da largura disponível, `escala = disponível / soma` e **todas** usam `15 × escala`. Nenhuma aba fica com letra menor que as outras.
- A troca de cor anima em 180ms (`easeOut`).
- O conteúdo de cada aba é montado na primeira vez que ela abre e **fica montado** (`IndexedStack` / `Visibility(maintainState)`), então nada do que foi digitado se perde ao trocar.
- Na validação, o painel leva a pessoa para a aba que tem problema (no Cliente, para "Endereço" quando o formulário de endereço não valida, com o aviso "Preencha o endereço do cliente."; no Novo projeto, para a primeira aba obrigatória com erro ou não aberta).
- Enquanto o painel salva, `aoTocar` vira `null` e as abas não respondem.

## Acessibilidade
- **Falta:** cada aba é um `GestureDetector` dentro de `MouseRegion`. Não recebe foco do teclado, não responde a Enter/Espaço nem às setas, e o leitor de tela não sabe que é uma aba nem qual está escolhida. O exemplo daqui usa `role="tablist"`/`role="tab"` + `aria-selected`, como deveria ser.
- A escolhida não depende só de cor: muda também o peso da letra (500 → 600).
- Contraste: branco sobre azul-escuro 18,5:1; `text.muted` sobre `#EEF0F6` fica em 4,2:1, abaixo de 4,5:1 para texto de 15px. Ver [Achados](#/achados/achados).

## Conteúdo
- Um substantivo curto por aba: "Informações", "Requisitos", "Endereço". Use "&" quando juntar dois: "Equipe & recursos".
- Primeira letra maiúscula só na primeira palavra.
- Até cinco abas num painel; mais que isso, a fonte encolhe demais em telas estreitas.

## Faça e não faça

```do-preview
<div class="tabs tabs--fit" style="max-width:440px"><button class="tabs__tab" aria-selected="true" style="flex-grow:16">Dados da empresa</button><button class="tabs__tab" aria-selected="false" style="flex-grow:8">Endereço</button></div>
```

```dont-preview
<div class="tabs" style="max-width:440px"><button class="tabs__tab" aria-selected="true" style="background:var(--color-bg-primary)">Dados da empresa</button><button class="tabs__tab" aria-selected="false" style="font-size:var(--text-sm)">Endereço do cliente (opcional)</button></div>
```

```dont
Diminuir só a aba que não cabe, ou deixar o texto quebrar em duas linhas. A regra da `AbasIdv` é uma escala só para todas.
```

## Tokens usados
`color.bg.track` · `color.bg.brand` · `color.text.onBrand` · `color.text.muted` · `color.border.focus` · `radius.button` · `radius.tab` · `font.size.lg` · `font.weight.medium` · `font.weight.semibold` · `duration.toggle` · `ease.standard`

## Onde está no produto
- Novo projeto (5 abas) e Editar projeto (aba única, barra escondida): `Modal_novo_projeto.dart` (`_abas`).
- Painel do cliente ("Dados da empresa" / "Endereço"): `Cliente_modal.dart` via `PainelIdv(abas: …)`.
- Divergente: Relatórios (`Relatorio_Screen.dart`, `_Abas`).
- Código: `AbasIdv` e `_Aba` em `painel_idv.dart`.
