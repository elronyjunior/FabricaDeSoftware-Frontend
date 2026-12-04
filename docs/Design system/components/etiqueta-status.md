---
title: Etiqueta de status
summary: Pílula em degradê que mostra a situação de um projeto (Em processo, Concluído, Pausado, Atrasado, Cancelado).
status: estável
order: 44
code: lib/screens/Gerenciar_Projetos/Styles/style_projetos.dart (EstiloStatus.de)
---

# Etiqueta de status

## O que é
A pílula colorida que diz em que pé está um projeto. A cor vem de `EstiloStatus.de(status)`, que devolve um degradê horizontal e a cor do texto para cada status. Ela é desenhada em dois lugares: `_PillStatus` no [Card de projeto](#/componentes/card-projeto) e `EtiquetaStatusRelatorio` nas tabelas do Relatório. É o único uso de degradê em etiquetas; as outras etiquetas são de cor chapada (ver [Etiqueta](#/componentes/etiqueta)).

## Quando usar
- Para o status de um **projeto**, sempre que ele aparecer em card ou tabela.

## Quando não usar
- Para categorias, tipos ou níveis (setor, tipo de conta, tipo de recurso): use [Etiqueta](#/componentes/etiqueta).
- Para a situação de testes ou treinamentos: hoje não existe etiqueta própria; o Relatório usa cores da [Rosca](#/componentes/graficos). Não reaproveite estes degradês com outro significado.
- Para avisar o resultado de uma ação: use [Aviso](#/componentes/aviso).

## Exemplo

```preview Os quatro estilos
<div class="row">
<span class="status status--progress">Em processo</span>
<span class="status status--done">Concluído</span>
<span class="status status--paused">Pausado</span>
<span class="status status--late">Atrasado</span>
<span class="status status--late">Cancelado</span>
</div>
```

```preview No rodapé do card e numa tabela do Relatório
<div class="canvas"><div class="row" style="align-items:flex-start">
<div class="card"><span class="card__title">Sistema de estoque</span><span class="card__sub">Mercado Bom</span><div class="card__foot"><span>12/03/2026</span><span class="status status--progress">Em processo</span></div></div>
<div class="chart-card" style="width:300px"><table class="table table--report"><thead><tr><th>Projeto</th><th>Status</th></tr></thead><tbody><tr><td class="strong">Portal do aluno</td><td><span class="status status--done">Concluído</span></td></tr><tr><td class="strong">App de entregas</td><td><span class="status status--late">Atrasado</span></td></tr></tbody></table></div>
</div></div>
```

## Anatomia
1. **Pílula**: altura 22px, raio total, recuo lateral 10px, largura mínima 62px (no card).
2. **Degradê**: da esquerda para a direita, duas paradas por status (tabela abaixo).
3. **Texto**: Inter 11px semibold (`StyleProjetos.pill`), o próprio nome do status.

## Variações e tamanhos
| Status | Degradê | Texto | Token |
|---|---|---|---|
| Em processo (e qualquer status desconhecido) | `#A6EBB8` → `#2EBD5F` | azul-escuro | `status.progress.*` |
| Concluído | `#A9C3F5` → `#0F1030` | branco | `status.done.*` |
| Pausado | `#FFF7A1` → `#FFE600` | azul-escuro | `status.paused.*` |
| Atrasado | `#D62A1E` → `#F4A09A` | branco | `status.late.*` |
| Cancelado | igual a Atrasado | branco | `status.late.*` |

No card a pílula tem altura fixa de 22px e raio 11; no Relatório ela usa recuo vertical de 4px e raio 999, o que dá praticamente o mesmo tamanho.

## Estados
Não tem estados: não é clicável nem focável.

## Comportamento
- O status vem do banco como texto e é comparado **literalmente** ("Concluído", com acento). Qualquer valor fora da lista cai no estilo verde de "Em processo".

## Acessibilidade
- O texto do status está sempre escrito, então a cor não é a única pista.
- **Contraste:** o branco sobre o degradê de "Atrasado" fica perto de 2:1 na ponta clara (`#F4A09A`) e cerca de 3,8:1 no meio, abaixo dos 4,5:1 exigidos para 11px. "Concluído" também começa claro (`#A9C3F5`) sob texto branco. Ver [Achados](#/achados/achados).
- "Cancelado" e "Atrasado" são visualmente idênticos; só o texto os diferencia.

## Conteúdo
- Use exatamente os nomes do banco: "Em processo", "Concluído", "Pausado", "Atrasado", "Cancelado".
- Uma palavra ou duas, sem abreviar.

## Faça e não faça

```do-preview
<div class="row"><span class="status status--late">Atrasado</span><span class="status status--done">Concluído</span></div>
```

```dont-preview
<div class="row"><span class="status status--late">Urgente</span><span class="status status--done">Administrador</span></div>
```

```dont
Usar os degradês de status para categorias ou níveis de acesso: a cor passa a significar duas coisas.
```

## Tokens usados
`color.status.progress.from` · `color.status.progress.to` · `color.status.done.from` · `color.status.done.to` · `color.status.paused.from` · `color.status.paused.to` · `color.status.late.from` · `color.status.late.to` · `color.text.on-brand` · `radius.pill` · `font.size.xs` · `font.weight.semibold`

## Onde está no produto
- Gestão de Projetos: rodapé de cada card (`Card_Projeto.dart`, `_PillStatus`).
- Relatório: coluna Status das tabelas de projetos (`pecas_relatorio.dart`, `EtiquetaStatusRelatorio`).
- Código: `style_projetos.dart` (`EstiloStatus`).
