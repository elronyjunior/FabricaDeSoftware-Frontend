---
title: Barra de ferramentas
summary: Topo das telas de gestão. Título grande e "+ Novo" laranja em cima; embaixo, nome da lista, Filtro, pesquisa centralizada, ordenar, recarregar e o contador.
status: estável
order: 76
code: lib/Widgets/Gestao/pagina_gestao.dart (_barraFerramentas, BotaoNovoGestao, _BotaoFiltro, CampoPesquisaGestao, _BotaoFerramenta); lib/screens/Gerenciar_Projetos/Gerenciar_projetos.dart (_BarraFerramentas); lib/screens/Relatorio/Relatorio_Screen.dart
---

# Barra de ferramentas

## O que é
O topo de toda tela de lista. São duas linhas:

1. **Cabeçalho da página**: o título da tela (Inter 34px bold) e, à direita, a ação principal em laranja: "+ Novo Projeto", "+ Novo Cliente" ou, em Relatórios, "Exportar PDF".
2. **Barra da lista**: à esquerda, o nome da lista ("Lista de Projetos") e o [Filtro](#/componentes/filtro); no centro, a [Busca](#/componentes/busca) com no máximo 397px; à direita, os [Botões de ícone](#/componentes/botao-icone) de ordenar e recarregar e o contador ("24 projetos encontrados").

Os controles da barra têm todos 30px de altura (`size.toolbar`). `PaginaGestao` monta essa barra para Clientes, Usuários, Tecnologias e Recursos; Gestão de Projetos e Relatórios têm cópias próprias do mesmo desenho.

## Quando usar
- No topo de toda tela que lista cadastros (projetos, clientes, usuários, tecnologias, recursos).
- Em telas de painel com filtros e período (Relatórios), no mesmo arranjo: título + Filtro à esquerda, pesquisa no centro, ferramentas à direita.

## Quando não usar
- Dentro de um [Painel lateral](#/componentes/painel-lateral): lá as ações vão no rodapé ([Botão](#/componentes/botao)).
- Numa lista curta dentro de outra tela (pessoas da Equipe): basta um título + [Busca](#/componentes/busca).
- Para navegar entre telas: use o [Menu lateral](#/componentes/menu-lateral).

## Exemplo

```preview Gestão (desktop, ≥ 820px)
<div class="canvas stack" style="gap:28px">
  <div class="page-head"><h1 class="toolbar__title" style="margin:0">Gestão de Clientes</h1><button class="btn btn--primary btn--page"><span class="mi-r lg">add</span>Novo Cliente</button></div>
  <div class="toolbar toolbar--gestao" role="toolbar" aria-label="Lista de clientes">
    <div class="toolbar__lead"><span class="toolbar__sub">Lista de Clientes</span><button class="filter-pill filter-pill--brand"><span class="mi sm">filter_alt</span>Filtro<span class="filter-pill__badge" aria-label="2 filtros ativos">2</span></button></div>
    <div class="toolbar__center"><label class="search"><span class="mi sm" aria-hidden="true">search</span><input type="search" placeholder="Pesquisa" aria-label="Pesquisar clientes" maxlength="80"></label></div>
    <div class="toolbar__tools">
      <button class="tool-btn" title="Ordenar de A a Z" aria-label="Ordenar de A a Z"><span class="az"><span class="az__letters"><span>A</span><span>Z</span></span><span class="mi">arrow_downward</span></span></button>
      <button class="tool-btn" title="Recarregar" aria-label="Recarregar"><span class="mi">refresh</span></button>
      <span class="counter" role="status">24 clientes encontrados</span>
    </div>
  </div>
</div>
```

```preview Estados: pesquisa com foco, ordenação ativa (Z a A), sem filtro ativo
<div class="canvas">
  <div class="toolbar toolbar--gestao">
    <div class="toolbar__lead"><span class="toolbar__sub">Lista de Projetos</span><button class="filter-pill filter-pill--brand"><span class="mi sm">filter_alt</span>Filtro</button></div>
    <div class="toolbar__center"><label class="search" style="border-color:var(--color-border-focus)"><span class="mi sm" aria-hidden="true">search</span><input type="search" value="estoque" aria-label="Pesquisar projetos"></label></div>
    <div class="toolbar__tools">
      <button class="tool-btn is-active" aria-label="Voltar à ordem padrão (status e data final)"><span class="az"><span class="az__letters"><span>Z</span><span>A</span></span><span class="mi">arrow_downward</span></span></button>
      <button class="tool-btn" aria-label="Recarregar projetos"><span class="mi">refresh</span></button>
      <span class="counter">1 projeto encontrado</span>
    </div>
  </div>
</div>
```

```preview Relatórios: Exportar PDF, período rápido e recarregar (sem ordenar nem contador)
<div class="canvas stack" style="gap:24px">
  <div class="page-head"><h1 class="toolbar__title" style="margin:0">Relatórios</h1><button class="btn btn--primary btn--page"><span class="mi-r sm">file_download</span>Exportar PDF</button></div>
  <div class="toolbar toolbar--gestao">
    <div class="toolbar__lead"><span class="toolbar__sub">Indicadores</span><button class="filter-pill filter-pill--brand"><span class="mi sm">filter_alt</span>Filtro</button></div>
    <div class="toolbar__center"><label class="search"><span class="mi sm" aria-hidden="true">search</span><input type="search" placeholder="Pesquisa" aria-label="Pesquisar"></label></div>
    <div class="toolbar__tools" style="gap:8px">
      <div class="quick-range" role="group" aria-label="Período"><button class="quick-range__opt" aria-pressed="false">30 dias</button><button class="quick-range__opt" aria-pressed="true">3 meses</button><button class="quick-range__opt" aria-pressed="false">12 meses</button><button class="quick-range__opt" aria-pressed="false">Tudo</button></div>
      <button class="tool-btn" aria-label="Recarregar"><span class="mi">refresh</span></button>
    </div>
  </div>
</div>
```

```preview Tela estreita (< 820px): a pesquisa desce para a linha de baixo
<div class="canvas" style="max-width:420px">
  <div class="toolbar toolbar--stacked">
    <div class="toolbar__row"><span class="toolbar__sub">Lista de Usuários</span><button class="filter-pill filter-pill--brand"><span class="mi sm">filter_alt</span>Filtro</button><button class="tool-btn" aria-label="Ordenar de A a Z"><span class="az"><span class="az__letters"><span>A</span><span>Z</span></span><span class="mi">arrow_downward</span></span></button><button class="tool-btn" aria-label="Recarregar"><span class="mi">refresh</span></button><span class="counter">8 usuários encontrados</span></div>
    <label class="search"><span class="mi sm" aria-hidden="true">search</span><input type="search" placeholder="Pesquisa" aria-label="Pesquisar usuários"></label>
  </div>
</div>
```

> Em Relatórios, o ícone do Filtro é `FontAwesomeIcons.filter` (13px) e o do Exportar é `FontAwesomeIcons.fileArrowDown`; os exemplos usam os equivalentes do Material.

## Anatomia
1. **Título da página**: Inter 34px bold (`text-5xl`), espaçamento −0,3, uma linha com reticências. 24px no celular, com o ícone `menu` à esquerda para abrir o menu.
2. **Ação principal**: degradê laranja, 50px de altura, mínimo 172px, raio 24px, ícone `add_rounded` 22px + rótulo 15px semibold. Alinhada 10px abaixo do topo do título.
3. **Espaço**: 82px entre o cabeçalho e a barra no desktop (44px em Relatórios); 28px no celular.
4. **Nome da lista**: 17px semibold, `text.default`; 20px até o Filtro.
5. **Filtro**: pílula de 30px, borda 1px azul-escura, ícone `filter_alt` 18px **laranja**, "Filtro" 15px. Com filtros ativos, um círculo laranja de 20px com o número no canto superior direito. Só aparece se a tela define um campo de filtro.
6. **Pesquisa**: pílula de 30px, borda 1px azul-escura (1,5px laranja com foco), lupa 18px, placeholder "Pesquisa", texto 15px, até 80 caracteres. Centralizada no espaço que sobra, com no máximo 397px (incluindo 24px de folga de cada lado).
7. **Ordenar**: área de 30 × 30px com o ícone "A sobre Z + seta" (22px). Azul-escuro na ordem padrão; **laranja** quando a ordem é A–Z ou Z–A.
8. **Recarregar**: `refresh`, mesma área e cor.
9. **Contador**: 14px, `text.default`, 8px depois do recarregar.

## Variações e tamanhos
| Tela | Ação principal | Direita da barra |
|---|---|---|
| Gestão de Projetos | "Novo Projeto" (abre o [Assistente](#/componentes/assistente)) | Ordenar, recarregar, contador |
| Clientes / Tecnologias / Recursos | "Novo Cliente" / "Nova Tecnologia" / "Novo Recurso" | Ordenar, recarregar, contador |
| Usuários | "Criar Usuário" (difere das outras) | Ordenar, recarregar, contador |
| Relatórios | "Exportar PDF" (carrega no próprio botão; desativado sem dados) | [Período](#/componentes/periodo) rápido + recarregar |

| Largura | Arranjo |
|---|---|
| ≥ 820px (≥ 860px em Relatórios) | Uma linha: esquerda · pesquisa no centro · direita |
| < 820px | Nome + Filtro + ferramentas quebram em linhas (`Wrap`); a pesquisa ocupa a largura toda embaixo. Em Relatórios tudo quebra junto e a pesquisa fica com 260px |

## Estados
| Elemento | Estados |
|---|---|
| Filtro | Sem filtro · com número de filtros ativos |
| Pesquisa | Vazia ("Pesquisa") · com foco (borda laranja 1,5px) · com texto |
| Ordenar | Padrão (azul) · A–Z (laranja) · Z–A (laranja, letras invertidas) |
| Recarregar | Normal · em Relatórios, desativado enquanto carrega |
| Ação principal | Normal · carregando (Exportar PDF) · desativada (Exportar PDF sem dados) |
| Botões de ícone | Hover/toque: respingo circular do `InkResponse` (raio 18px) |

## Comportamento
- **Pesquisa** filtra enquanto digita, sem diferenciar maiúsculas nem acentos ("joao" acha "João"), no texto que cada tela define (`textoBusca`).
- **Ordenar** gira em três estados: padrão → A a Z → Z a A → padrão. A dica diz o **próximo** passo ("Ordenar de A a Z", "Ordenar de Z a A", "Voltar à ordem padrão"). Em Projetos, a ordem padrão é por status e data final.
- **Recarregar** busca de novo na API e volta a lista ao topo.
- **Filtro** abre o painel de filtro (`_PainelFiltro`; em Projetos, `PopoverFiltros`; em Relatórios, os filtros de relatório).
- Pesquisar, ordenar ou filtrar volta a [rolagem](#/componentes/paginacao) ao topo nas telas `PaginaGestao`.
- O contador mostra o total **filtrado**, com concordância ("1 cliente encontrado", "12 tecnologias encontradas").

## Acessibilidade
- Ordenar e recarregar têm `Tooltip`, que também é o nome lido pelo leitor de tela. O `InkResponse` recebe foco pelo teclado.
- O campo de pesquisa é um `TextField`, focável; mas o placeholder "Pesquisa" é o único rótulo, e some ao digitar.
- **Falta:** o número de filtros ativos (círculo laranja) é só visual; o botão continua sendo lido como "Filtro".
- **Falta:** o contador não é anunciado quando a pesquisa muda o resultado.
- **Falta:** a área de 30 × 30px dos botões de ícone fica abaixo dos 44px recomendados para toque.
- **Contraste:** o ícone laranja do Filtro e do ordenar ativo tem 2,8:1 sobre o degradê da página (mínimo 3:1 para ícones). Ver [Achados](#/achados/achados).

## Conteúdo
- Título da página: "Gestão de {itens}" (ou o nome da área: "Relatórios").
- Nome da lista: "Lista de {Itens}".
- Ação principal: "Novo {item}" / "Nova {item}". Use o mesmo verbo em todas; hoje Usuários diz "Criar Usuário". O [Botão](#/componentes/botao) pede maiúscula só na primeira palavra ("Novo cliente"), e o código usa "Novo Cliente".
- Placeholder da pesquisa: hoje é só "Pesquisa"; o ideal é dizer o que se busca ("Pesquisar cliente").

## Faça e não faça

```do
Reaproveitar `PaginaGestao` (ou `BotaoNovoGestao`, `CampoPesquisaGestao`) numa tela nova de lista. Barra, contador, vazio e rolagem já vêm prontos e iguais às outras.
```

```dont
Copiar a barra para dentro da tela. Projetos e Relatórios fizeram isso, e hoje o Filtro existe em três versões com ícone, tamanho e número diferentes.
```

```do-preview
<div class="toolbar toolbar--gestao"><div class="toolbar__lead"><span class="toolbar__sub">Lista de Tecnologias</span></div><div class="toolbar__center"><label class="search"><span class="mi sm">search</span><input placeholder="Pesquisa"></label></div><div class="toolbar__tools"><button class="tool-btn" aria-label="Recarregar"><span class="mi">refresh</span></button><span class="counter">12 tecnologias encontradas</span></div></div>
```

```dont-preview
<div class="toolbar toolbar--gestao"><div class="toolbar__lead"><span class="toolbar__sub">Lista de Tecnologias</span><button class="btn btn--primary btn--compact">Filtro</button></div><div class="toolbar__center"><button class="btn btn--primary btn--compact">Recarregar</button></div></div>
```

## Tokens usados
`color.text.default` · `color.icon.default` · `color.icon.accent` · `color.border.focus` · `color.bg.primary` · `color.bg.primaryEnd` · `color.text.onPrimary` · `color.bg.brand` · `color.text.onBrand` · `color.bg.selected` · `size.toolbar` · `radius.pill` · `font.size.5xl` · `font.size.2xl` · `font.size.lg` · `font.size.base` · `font.weight.bold` · `font.weight.semibold`

O nome da lista usa 17px, que não existe na escala (`text-xl` = 16px, `text-2xl` = 18px). O exemplo usa `text-2xl`.

## Onde está no produto
- Clientes, Usuários, Tecnologias, Recursos: `pagina_gestao.dart` (`_conteudo`, `_barraFerramentas`, `BotaoNovoGestao`, `_BotaoFiltro`, `CampoPesquisaGestao`, `_BotaoFerramenta`, `_IconeAZ`).
- Gestão de Projetos: `Gerenciar_projetos.dart` (`_BotaoNovoProjeto`, `_BarraFerramentas`, `_BotaoFerramenta`, `_IconeAZ`) + `components/filtro.dart` (`BotaoFiltro`, `CampoPesquisa`).
- Relatórios: `Relatorio_Screen.dart` (`_conteudo`, `_BotaoFiltro`, `_SeletorPeriodo`, `_BotaoExportar`).
