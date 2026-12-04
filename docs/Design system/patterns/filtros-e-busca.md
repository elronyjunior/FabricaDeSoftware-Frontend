---
title: Filtros e busca
summary: Uma barra igual em todas as listas (título e Filtro à esquerda, busca no centro, ferramentas e contador à direita), busca que ignora acentos e filtros num painel com o número de filtros em uso.
order: 30
---

# Filtros e busca

## Problema
As listas chegam a centenas de itens e a pessoa precisa achar um cliente pelo CNPJ, todos os projetos atrasados de um cliente ou os usuários de um tipo de conta. Sem um lugar fixo para isso, cada tela colocava a busca e os filtros num canto diferente, e não dava para saber se a lista estava filtrada.

## Solução
**Barra de ferramentas** ([Barra de ferramentas](#/componentes/barra-ferramentas)), sempre nesta ordem, com controles de 30px de altura:

1. **À esquerda**: o título da lista ("Lista de Clientes", 17px semibold) e, 20px depois, o botão [Filtro](#/componentes/filtro) com o ícone de funil laranja.
2. **No centro**: a [Busca](#/componentes/busca) (`CampoPesquisaGestao`), pílula de no máximo 397px com 24px de respiro dos dois lados. Placeholder "Pesquisa".
3. **À direita**: as ferramentas como [Botão de ícone](#/componentes/botao-icone) (ordenar A→Z, Z→A, ordem padrão; recarregar), 6px entre elas, e o contador "N itens encontrados". No Relatório, o [Período](#/componentes/periodo) rápido entra antes do recarregar.

A ação de criar ("+ Novo cliente") **não** fica na barra: ela está no cabeçalho da tela, acima (ver [Layout de página](#/padroes/layout-de-pagina)). Abaixo de 820px a barra quebra em duas linhas: título, Filtro e ferramentas em cima; busca embaixo.

**Busca**
- Filtra enquanto a pessoa digita, sem botão. Compara sem acento e sem diferença de maiúsculas ("Sao" acha "São Paulo"; "clinica" acha "Clínica").
- Procura em vários campos do item, não só no nome. Em Clientes: razão social, CNPJ com e sem máscara, setor, e-mail e contato.
- Limite de 80 caracteres. Foco deixa a borda laranja.

**Filtros**
- Abrem num painel à direita, por cima da tela, com rodapé "Limpar filtro(s)" à esquerda e a ação de aplicar à direita. Nada muda na lista até aplicar.
- **Poucas opções fixas** (status, complexidade, período): pílulas que se marcam ([Etiqueta](#/componentes/etiqueta) selecionável).
- **Muitas opções ou opções que crescem** (clientes, tipos de projeto, membros): [Busca com seleção](#/componentes/busca-selecao). Só aparecem os resultados da busca e o que foi escolhido vira etiqueta abaixo do campo; o vazio diz "Todos os clientes.".
- **Contador de filtros ativos**: com algum filtro em uso, um círculo laranja com o número aparece no canto do botão Filtro. É o único sinal, fora a própria lista, de que ela está filtrada.
- Aplicar filtro, buscar ou mudar a ordem volta a lista ao topo.

**Relatório e PDF**
- No Relatório, os filtros e a busca valem para todos os números, gráficos e para o PDF ("Exportar PDF" gera o que está na tela). O "?" do painel de filtros diz isso.

```preview Barra de ferramentas com 2 filtros ativos
<div class="pd-toolbar" style="max-width:1000px">
<div class="pd-toolbar__esq"><span class="pd-subtitulo">Lista de Clientes</span><span class="pd-filtro"><button class="filter-pill"><span class="mi">filter_alt</span>Filtro</button><span class="pd-badge">2</span></span></div>
<div class="pd-toolbar__centro"><label class="search"><span class="mi sm">search</span><input type="search" placeholder="Pesquisa" aria-label="Pesquisar clientes" value="clinica"></label></div>
<div class="pd-toolbar__dir"><button class="icon-btn is-active" title="Ordenar de Z a A" aria-label="Ordenar de Z a A"><span class="mi">sort_by_alpha</span></button><button class="icon-btn" title="Recarregar" aria-label="Recarregar"><span class="mi">refresh</span></button><span class="pd-contador">3 clientes encontrados</span></div>
</div>
```

```preview Barra do Relatório: período rápido antes do recarregar
<div class="pd-toolbar" style="max-width:1000px">
<div class="pd-toolbar__esq"><span class="pd-subtitulo">Indicadores</span><span class="pd-filtro"><button class="filter-pill"><span class="mi">filter_alt</span>Filtro</button></span></div>
<div class="pd-toolbar__centro"><label class="search"><span class="mi sm">search</span><input type="search" placeholder="Pesquisa" aria-label="Pesquisar no relatório"></label></div>
<div class="pd-toolbar__dir"><div class="pd-periodo" role="group" aria-label="Período"><button aria-pressed="false">30 dias</button><button aria-pressed="true">3 meses</button><button aria-pressed="false">12 meses</button><button aria-pressed="false">Tudo</button></div><button class="icon-btn" title="Recarregar" aria-label="Recarregar"><span class="mi">refresh</span></button></div>
</div>
```

```preview Painel de filtros do Relatório: pílulas para poucas opções, busca com seleção para muitas
<div class="sheet" style="max-width:520px">
<div class="sheet__head"><span class="sheet__title">Filtros</span><span class="field__help" title="Os filtros valem para todos os números, gráficos e para o PDF exportado.">?</span><button class="icon-btn icon-btn--muted" aria-label="Fechar"><span class="mi">close</span></button></div>
<div class="sheet__body">
<div><h3 class="section-title">Status</h3></div>
<div class="chips"><span class="chip chip--active"><span class="mi sm">check</span>Atrasado</span><span class="chip">Em processo</span><span class="chip">Concluído</span></div>
<div><h3 class="section-title pd-grupo">Clientes</h3></div>
<label class="search" style="max-width:none;height:46px;border-radius:var(--radius-control)"><span class="mi sm">search</span><input type="search" placeholder="Pesquisar cliente" aria-label="Pesquisar cliente" value="mer"></label>
<div class="menu" style="margin-top:0"><div class="menu__item">Mercado Bom Ltda.</div><div class="menu__item">Mercearia Central</div></div>
<div class="chips"><span class="chip">Clínica Saúde Viva <button aria-label="Remover"><span class="mi sm">close</span></button></span></div>
</div>
<div class="sheet__foot"><button class="pd-link" style="margin-right:auto">Limpar filtros</button><button class="btn btn--secondary">Cancelar</button><button class="btn btn--primary">Aplicar filtros</button></div>
</div>
```

## Variações
| Variação | Como funciona | Onde |
|---|---|---|
| Filtro por um campo | `rotuloFiltro` + `valorFiltro` na `PaginaGestao`; as opções vêm dos próprios itens e aparecem como pílulas | Clientes (Setor), Usuários (Tipo de conta), Recursos (Tipo), Tecnologias (Categoria) |
| Filtro de projetos | Painel com Status (pílulas), Data de conclusão (calendário), Tipo (menu), Cliente e Membros (busca com sugestões) | Projetos |
| Filtro de relatório | `PainelIdv` com Período, Status, Complexidade, Clientes e Tipo de projeto; "Aplicar filtros" | Relatórios |
| Sem filtro | Sem `valorFiltro`, o botão Filtro não aparece | — |

## Onde aparece no produto
- Barra, busca e filtro por campo: `lib/Widgets/Gestao/pagina_gestao.dart` (`_barraFerramentas`, `_semAcento`, `_BotaoFiltro`, `CampoPesquisaGestao`, `_PainelFiltro`).
- Projetos: `lib/screens/Gerenciar_Projetos/components/filtro.dart` (`BotaoFiltro`, `PopoverFiltros`, `CampoPesquisa`).
- Relatórios: `lib/screens/Relatorio/Relatorio_Screen.dart` (barra e `_SeletorPeriodo`), `components/filtros_relatorio.dart` (painel) e `exportar_relatorio.dart` (PDF com os mesmos filtros).

## Erros comuns

```dont
Listar dezenas de clientes como pílulas no painel de filtro. Acima de poucas opções fixas, use a Busca com seleção.
```

```dont
Filtrar sem mostrar o contador no botão Filtro. A pessoa acha que a lista está incompleta.
```

```dont
Buscar com `contains` direto no texto: "sao" não acha "São". Normalize sem acento dos dois lados, como `_semAcento`.
```

```dont
Exportar o PDF com dados diferentes dos que estão na tela. O PDF segue os mesmos filtros e a mesma busca.
```
