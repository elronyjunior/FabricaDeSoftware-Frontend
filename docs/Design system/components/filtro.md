---
title: Filtro
summary: Pílula "Filtro" na barra de ferramentas, com o número de filtros em uso; abre um painel à direita com chips, campos e "Limpar filtro".
status: em revisão
order: 36
code: lib/screens/Gerenciar_Projetos/components/filtro.dart (BotaoFiltro, PopoverFiltros) · lib/Widgets/Gestao/pagina_gestao.dart (_BotaoFiltro, _PainelFiltro) · lib/screens/Relatorio/components/filtros_relatorio.dart (abrirFiltrosRelatorio)
---

# Filtro

## O que é
O jeito de reduzir uma lista ou um relatório por critérios (status, tipo, cliente, data). Tem duas partes:
1. **Pílula "Filtro"** na [Barra de ferramentas](#/componentes/barra-ferramentas): contorno azul-escuro, funil laranja e, quando há filtros em uso, uma bolinha laranja com o número.
2. **Painel de filtros**, que abre preso à direita da tela, com os critérios em chips e campos, "Limpar filtro" e o botão de aplicar.

Hoje existem **três implementações** com visuais diferentes (ver Variações, abaixo, e [Achados](#/achados/achados)): o popover de Gerenciar projetos, o painel genérico das telas de gestão e o painel do Relatório (este último já é um [Painel lateral](#/componentes/painel-lateral) `PainelIdv`).

## Quando usar
- Telas de lista com critérios que se combinam (status + tipo + cliente).
- Quando o critério é uma escolha entre valores conhecidos; para um nome digitado, a [Busca](#/componentes/busca) ao lado já resolve.
- No Relatório, para que números, gráficos e PDF usem o mesmo recorte.

## Quando não usar
- Procurar um item pelo nome: use [Busca](#/componentes/busca).
- Ordenar: use o [Botão de ícone](#/componentes/botao-icone) de ordenar.
- Trocar de visão (cards ↔ tabela) ou de seção: use [Abas](#/componentes/abas) ou [Opções](#/componentes/opcoes).
- Uma única escolha dentro de um formulário: use [Seleção](#/componentes/selecao).

## Exemplo

```preview Pílula na barra de ferramentas: sem e com filtros em uso
<div class="row" style="gap:28px;padding-top:10px">
<button class="fpill"><span class="mi">filter_alt</span>Filtro</button>
<button class="fpill" aria-label="Filtro, 2 em uso"><span class="mi">filter_alt</span>Filtro<span class="fpill__badge" aria-hidden="true">2</span></button>
<label class="search" style="max-width:300px"><span class="mi">search</span><input placeholder="Pesquisa" aria-label="Pesquisar projeto"></label>
</div>
```

```preview Chips: azul-escuro (Relatório) e laranja (gestão e projetos)
<div class="stack">
<div class="row" style="gap:8px"><button class="fchip" aria-pressed="false">30 dias</button><button class="fchip" aria-pressed="false">3 meses</button><button class="fchip" aria-pressed="true"><span class="mi-r">check</span>12 meses</button><button class="fchip" aria-pressed="false">Tudo</button><button class="fchip" aria-pressed="false">Personalizado</button></div>
<div class="row" style="gap:8px"><button class="fchip fchip--laranja" aria-pressed="true">Em processo</button><button class="fchip fchip--laranja" aria-pressed="false">Atrasado</button><button class="fchip fchip--laranja" aria-pressed="false">Concluído</button></div>
</div>
```

```preview Popover "Filtrar projetos" (Gerenciar projetos)
<div class="scrim">
<div class="fpop" role="dialog" aria-label="Filtrar projetos">
<div class="fpop__head"><span>Filtrar projetos</span><button class="icon-btn" aria-label="Fechar"><span class="mi-r lg">close</span></button></div>
<div class="fpop__body">
<div class="fpop__line">Status: <button class="fchip fchip--laranja" aria-pressed="true">Em processo</button><button class="fchip fchip--laranja" aria-pressed="false">Atrasado</button><button class="fchip fchip--laranja" aria-pressed="false">Concluído</button></div>
<div class="fpop__pill"><span>Data: <em>qualquer conclusão</em></span><span class="mi-r" style="flex:none">calendar_month</span></div>
<div class="fpop__pill"><span>Tipo: Sistema web</span><span class="mi-r" style="flex:none">keyboard_arrow_down</span></div>
<div class="fpop__pill"><span>Cliente: <em>todos</em></span><span class="mi-r" style="flex:none">search</span></div>
<div class="fpop__pill"><span>Membros: <em>pesquisar pessoa</em></span><span class="mi-r" style="flex:none">search</span></div>
</div>
<div class="fpop__foot"><button class="link-btn"><span class="mi-r sm">refresh</span> Limpar filtro</button><button class="btn btn--navy"><span class="mi-r sm">tune</span>Filtrar</button></div>
</div></div>
```

```preview Painel "Filtros" do Relatório (PainelIdv)
<div class="scrim">
<div class="sheet" style="max-width:520px">
<div class="sheet__head"><span class="sheet__title">Filtros</span><span class="field__help" title="Os filtros valem para todos os números, gráficos e para o PDF exportado.">?</span><button class="icon-btn" aria-label="Fechar"><span class="mi-r">close</span></button></div>
<div class="sheet__body">
<div><p class="section-title">Período</p><p class="section-desc">Pela data de início de cada projeto.</p></div>
<div class="row" style="gap:8px"><button class="fchip" aria-pressed="false">30 dias</button><button class="fchip" aria-pressed="false">3 meses</button><button class="fchip" aria-pressed="false">12 meses</button><button class="fchip" aria-pressed="true"><span class="mi-r">check</span>Tudo</button><button class="fchip" aria-pressed="false">Personalizado</button></div>
<p class="section-title">Status</p>
<div class="row" style="gap:8px"><button class="fchip" aria-pressed="true"><span class="mi-r">check</span>Atrasado</button><button class="fchip" aria-pressed="false">Em processo</button><button class="fchip" aria-pressed="false">Concluído</button></div>
<p class="section-title">Clientes</p>
<div class="bsel"><label class="bsel__field"><span class="mi-r">search</span><input placeholder="Pesquisar cliente" aria-label="Pesquisar cliente"></label><p class="bsel__empty">Todos os clientes.</p></div>
</div>
<div class="sheet__foot"><button class="link-btn link-btn--accent">Limpar filtros</button><button class="btn btn--secondary">Cancelar</button><button class="btn btn--primary">Aplicar filtros</button></div>
</div></div>
```

## Anatomia
**Pílula (`BotaoFiltro`)**
1. Contêiner: 30px de altura (`size.toolbar`), formato pílula, contorno 1px azul-escuro, fundo transparente.
2. Ícone: `filter_alt` 18px laranja (`icon.accent`). No Relatório: funil do FontAwesome de 13px.
3. Rótulo "Filtro": Inter 15px `text.default`.
4. Contador: círculo laranja de 20px, preso no canto superior direito (−10px, −6px), número 12px branco. Só aparece com filtros em uso.

**Painel (gestão e projetos)**
1. Cartão preso à direita (16px das bordas), até 480px, quase a altura toda; raio 28px (`radius.sheet`), fundo `bg.surface`, sombra de sobreposição e desfoque de 24px no fundo.
2. Cabeçalho: título 22px bold ("Filtrar projetos", "Filtrar clientes") e X laranja de 26px.
3. Corpo rolável: chips de status e "pílulas de campo" de 54px ("Data:", "Tipo:", "Cliente:", "Membros:") com contorno navy 35%.
4. Rodapé fixo: "Limpar filtro" (texto `text.muted` com ícone `refresh`) à esquerda e "Filtrar" (azul-escuro, 150 × 50px, ícone `tune`) à direita.

**Painel do Relatório**: [Painel lateral](#/componentes/painel-lateral) de 520px, título "Filtros" com [Dica](#/componentes/dica), [Seções](#/componentes/secao) "Período", "Status", "Complexidade", "Clientes", "Tipo de projeto"; rodapé "Limpar filtros" + "Cancelar" + "Aplicar filtros".

## Variações e tamanhos
| Variação | Código | Critérios | Chip escolhido | Botão de aplicar |
|---|---|---|---|---|
| Projetos | `PopoverFiltros` (filtro.dart) | Status, data de conclusão (`CalendarioDiaIdv`), tipo (menu), cliente (busca com sugestões), membros (busca + chips) | Laranja: fundo 8%, borda e texto laranja | "Filtrar", azul-escuro |
| Gestão (Clientes, Recursos, Tecnologias, Usuários) | `_PainelFiltro` (pagina_gestao.dart) | Um critério só: Setor, Tipo, Categoria ou Tipo de conta | Laranja (igual a Projetos) | "Filtrar", azul-escuro |
| Relatório | `abrirFiltrosRelatorio` (filtros_relatorio.dart) | Período (chips + [Período](#/componentes/periodo) em "Personalizado"), status, complexidade, clientes e tipos ([Busca com seleção](#/componentes/busca-selecao)) | Azul-escuro com visto branco | "Aplicar filtros", laranja (`BotaoPrincipalIdv`) |

O chip azul-escuro do Relatório é o que segue a IDV (azul-escuro = escolhido; laranja só na ação principal e no foco).

## Estados
| Estado | Como aparece |
|---|---|
| Pílula sem filtro | Só contorno, funil e "Filtro" |
| Pílula com filtro | Bolinha laranja com o número de critérios em uso |
| Pílula hover | Efeito de tinta do `InkWell` |
| Chip não escolhido | Relatório: fundo `bg.field`, borda `border.input`. Gestão/Projetos: fundo branco 50%, borda navy 35%, texto `text.muted` |
| Chip escolhido | Ver tabela de variações; troca anima em 150ms |
| Nenhuma opção (gestão) | "Nenhuma opção disponível." em `text.muted` |
| "Limpar filtros" (Relatório) sem filtros | Desativado, cinza; com filtros, laranja |

## Comportamento
- **Projetos e gestão**: o painel abre numa camada sobre a janela inteira (`CamadaModal`), que escurece e desfoca até o menu lateral. Clicar fora ou no X fecha **sem aplicar**. "Filtrar" aplica e fecha. "Limpar filtro" **aplica na hora** (zera a lista) e mantém o painel aberto.
- **Relatório**: "Aplicar filtros" devolve os filtros; "Cancelar"/X descartam. "Limpar filtros" só zera o rascunho (é preciso aplicar); mantém o período rápido, exceto "Personalizado", que volta para "Tudo".
- Chips de status e complexidade são de **várias escolhas**; o período rápido do Relatório é de **uma escolha**.
- Projetos: "Cliente" sugere até 5 nomes enquanto digita; Enter escolhe o primeiro. "Membros" sugere até 5, adiciona como chip com X e continua no campo. "Tipo" abre um menu com "Todos" + tipos. "Data" abre o calendário de um dia, que fecha ao escolher.
- Ao aplicar, as telas de gestão voltam a lista para o topo.
- O contador **não conta igual nas três telas**: em Projetos conta critérios (2 status = 1, `FiltrosProjeto.ativos`); na gestão e no Relatório conta valores (2 status = 2). No Relatório, os períodos rápidos ("30 dias", "12 meses") não contam; só "Personalizado" conta 1.

## Acessibilidade
- A pílula é um `InkWell` (focável, Enter abre), mas **o contador não entra no nome acessível**: o leitor lê só "Filtro". O exemplo usa `aria-label="Filtro, 2 em uso"`.
- **Os chips são `GestureDetector`**: não recebem foco nem respondem a Enter/Espaço, e não anunciam "selecionado". Pelo teclado não dá para escolher status, complexidade, setor ou período. Ver [Achados](#/achados/achados).
- O chip laranja da gestão depende só da cor (sem visto); o do Relatório tem o visto, que ajuda quem não distingue cores.
- O X laranja do popover tem dica "Fechar". O foco não fica preso no painel de gestão/projetos; o do Relatório herda o comportamento do `PainelIdv`.
- O texto laranja sobre fundo laranja 8% (chip escolhido da gestão) fica abaixo de 4,5:1 em 14px.

## Conteúdo
- Pílula sempre "Filtro"; título do painel "Filtrar {plural}" ("Filtrar clientes").
- Pílulas de campo no formato "Rótulo: valor", com o vazio dizendo o efeito: "Data: qualquer conclusão", "Tipo: Todos", "Cliente: todos".
- No Relatório, o texto vazio da busca diz o efeito: "Todos os clientes."
- Os nomes do mesmo botão variam: "Limpar filtro" × "Limpar filtros", "Filtrar" × "Aplicar filtros". Prefira "Limpar filtros" e "Aplicar filtros".

## Faça e não faça

```do-preview
<div class="row" style="gap:8px"><button class="fchip" aria-pressed="true"><span class="mi-r">check</span>Atrasado</button><button class="fchip" aria-pressed="false">Em processo</button><button class="fchip" aria-pressed="false">Concluído</button></div>
```

```dont-preview
<div class="row" style="gap:8px"><button class="fchip fchip--laranja" aria-pressed="true">Atrasado</button><button class="fchip fchip--laranja" aria-pressed="false">Em processo</button><button class="fchip fchip--laranja" aria-pressed="false">Concluído</button></div>
```

```do
Mostrar quantos filtros estão em uso na pílula e oferecer "Limpar filtros" no painel.
```

```dont
Pintar de laranja o que está escolhido, o X de fechar ou o "Limpar filtros": o laranja fica com "Aplicar filtros" e com o foco.
```

## Tokens usados
`color.bg.brand` · `color.bg.primary` · `color.bg.primarySubtle` · `color.bg.field` · `color.bg.glass` · `color.bg.surface` · `color.bg.selected` · `color.border.input` · `color.border.control` · `color.border.focus` · `color.border.default` · `color.icon.accent` · `color.icon.default` · `color.text.default` · `color.text.muted` · `color.text.accent` · `color.text.onBrand` · `color.text.onPrimary` · `radius.pill` · `radius.sheet` · `radius.control` · `shadow.overlay` · `size.toolbar` · `font.size.lg` · `font.size.md` · `font.size.sm` · `duration.fast`

## Onde está no produto
- Gerenciar projetos: pílula + popover "Filtrar projetos" (`Gerenciar_projetos.dart` → `BotaoFiltro` em `components/filtro.dart`).
- Clientes (Setor), Recursos (Tipo), Tecnologias (Categoria), Usuários (Tipo de conta): pílula + painel genérico (`_BotaoFiltro` e `_PainelFiltro` em `Widgets/Gestao/pagina_gestao.dart`).
- Relatório: pílula (`_BotaoFiltro` em `Relatorio_Screen.dart`) + painel "Filtros" (`filtros_relatorio.dart`).
