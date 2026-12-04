---
title: Caixa de seleção
summary: Quadrado de 20px com cantos de 6px; marcado fica azul-escuro com um visto branco. Hoje só existe dentro das linhas da Busca com seleção.
status: em revisão
order: 32
code: lib/Widgets/Modal_de_criacao/components/idv_formulario.dart (_Marcador)
---

# Caixa de seleção

## O que é
O marcador quadrado que indica "escolhido / não escolhido". No código é `_Marcador`, um widget **privado** de `idv_formulario.dart`: ele só desenha o quadrado e não reage a cliques sozinho. Quem trata o clique é a linha inteira que o contém, na [Busca com seleção](#/componentes/busca-selecao). Ainda não há uma caixa de seleção da IDV para usar solta num formulário; o único outro checkbox do app é o `Checkbox` padrão do Material, no editor de documentos.

## Quando usar
- Em listas em que se marcam **vários** itens e a linha inteira é clicável (resultados da [Busca com seleção](#/componentes/busca-selecao)).
- Para ligar/desligar uma opção independente num formulário ("Selecionar para retrabalhar com IA"), quando existir a versão pública do componente.

## Quando não usar
- Escolha de **um** entre poucos: use [Opções](#/componentes/opcoes).
- Filtros com poucas opções visíveis: use os chips do [Filtro](#/componentes/filtro) (o chip escolhido já mostra um visto).
- Ação imediata (ligar um recurso agora, sem "Salvar"): um interruptor seria mais claro, mas o app não tem um; não use a caixa para isso sem discutir antes.

## Exemplo

```preview Estados do marcador
<div class="row">
<span class="check-line"><span class="marcador" aria-hidden="true"></span>Não marcado</span>
<span class="check-line"><span class="marcador is-checked" aria-hidden="true"><span class="mi-r">check</span></span>Marcado</span>
<span class="check-line"><span class="marcador is-disabled" aria-hidden="true"></span>Desabilitado (proposta)</span>
</div>
```

```preview Dentro da linha da Busca com seleção (a linha é o alvo do clique)
<div class="bsel__list" style="max-width:420px" role="listbox" aria-multiselectable="true">
<div class="bsel__row is-selected" role="option" aria-selected="true"><span class="marcador is-checked"><span class="mi-r">check</span></span><span class="bsel__name">Flutter</span></div>
<div class="bsel__row" role="option" aria-selected="false"><span class="marcador"></span><span class="bsel__name">Spring Boot</span></div>
<div class="bsel__row" role="option" aria-selected="false"><span class="marcador"></span><span class="bsel__name">PostgreSQL</span></div>
</div>
```

```preview Uso solto em formulário (como deveria ficar)
<label class="check-line"><input type="checkbox" class="sr-only" style="position:absolute;opacity:0;width:1px;height:1px" checked><span class="marcador is-checked" aria-hidden="true"><span class="mi-r">check</span></span>Selecionar para retrabalhar com IA</label>
```

## Anatomia
1. **Quadrado**: 20 × 20px, raio 6px, borda 1,5px.
2. **Não marcado**: fundo branco (`bg.panel`), borda azul-escuro 35% (sem token semântico exato; aqui `border.control`, 55%).
3. **Marcado**: fundo e borda `bg.brand` (azul-escuro), visto `check_rounded` de 14px branco.
4. **Rótulo**: fica fora do marcador; na lista, 12px depois dele, em 14px medium.

## Variações e tamanhos
| Variação | Onde | Observação |
|---|---|---|
| Marcador IDV (`_Marcador`) | Linhas da [Busca com seleção](#/componentes/busca-selecao) | 20px, azul-escuro; não é focável |
| `Checkbox` do Material | Editor de documentos, seção ("Selecionar para retrabalhar com IA") | 20px, visual padrão do Material (não segue a IDV) |

## Estados
| Estado | Como aparece |
|---|---|
| Não marcado | Branco com borda navy 35% |
| Marcado | Azul-escuro com visto branco |
| Transição | Anima cor e borda em 150ms |
| Hover | Não muda o marcador; a linha ganha fundo navy 4% |
| Foco | Não existe no marcador |
| Desabilitado | Não existe no `_Marcador`; o `Checkbox` do editor fica desabilitado enquanto a IA retrabalha |
| Indeterminado | Não existe |

## Comportamento
- O marcador só reflete o valor que recebe (`marcado`); o clique é da linha (`InkWell`), que chama `aoAlternar`.
- No editor de documentos, marcar uma seção junto com a seção pai ou uma subseção não é aceito e mostra um [Aviso](#/componentes/aviso) informativo.

## Acessibilidade
- O `_Marcador` é só desenho: **não tem `Semantics`, não é focável e não anuncia "marcado"**. Na lista, o estado não chega ao leitor de tela. Ver [Achados](#/achados/achados).
- O `Checkbox` do Material no editor é focável e anunciado, e tem dica ("Selecionar para retrabalhar com IA"), mas usa `shrinkWrap`, com alvo de toque de 20px.
- A borda de 35% de azul-escuro sobre branco fica perto de 3:1; não reduza mais.
- Para a versão pública: rótulo clicável junto com o quadrado, `role="checkbox"`/`aria-checked`, Espaço alterna, anel de foco laranja de 2px.

## Conteúdo
- O rótulo diz o que acontece quando marcado, de forma afirmativa: "Selecionar para retrabalhar com IA", não "Não incluir…".
- Sem ponto final.

## Faça e não faça

```do-preview
<label class="check-line"><span class="marcador is-checked" aria-hidden="true"><span class="mi-r">check</span></span>Incluir no relatório</label>
```

```dont-preview
<label class="check-line"><span class="marcador" aria-hidden="true"></span>Não excluir do relatório</label>
```

```dont
Pintar o marcado de laranja: o laranja é só da ação principal e do foco. Marcado é azul-escuro.
```

## Tokens usados
`color.bg.panel` · `color.bg.brand` · `color.border.control` · `color.text.onBrand` · `color.text.default` · `color.border.focus` · `font.size.base` · `duration.fast`

## Onde está no produto
- Resultados da Busca com seleção: Novo projeto (cliente, tecnologias, equipe, recursos), Vincular recurso, filtros do Relatório.
- Editor de documentos: seleção de seções para retrabalhar com IA (`Checkbox` do Material).
- Código: `_Marcador` em `idv_formulario.dart` (linhas ~237-260); `Checkbox` em `screens/Documento/components/Secao_Widget.dart`.
