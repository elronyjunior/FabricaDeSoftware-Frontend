---
title: Layout de página
summary: Fundo em degradê claro, menu lateral flutuante fixo à esquerda, cabeçalho com título e ação de criar, conteúdo desenhado na escala de 1280px e painéis que entram pela direita sobre um véu que cobre tudo.
order: 70
---

# Layout de página

## Problema
O app roda em monitores de 1280 a 1920px e também em janelas estreitas. As telas foram desenhadas no Figma em 1280×832 e precisam manter as proporções; o menu precisa estar sempre à mão; e os painéis de criação não podem deixar o menu clicável por trás.

## Solução
**Estrutura (de trás para a frente)**
1. **Fundo**: um degradê só, de `bg.canvasStart` (canto superior esquerdo) a `bg.canvas` (inferior direito), desenhado pelo `LayoutPrincipal`. Passa contínuo por trás do menu e da tela, sem emenda. As telas não pintam fundo próprio no desktop.
2. **[Menu lateral](#/componentes/menu-lateral)** (`SidebarFlutuante`): pílula de vidro de 70px de largura, solta 26px da esquerda e 23px do topo, da altura da janela. 7 itens: Projetos, Equipe, Relatórios, Gestão de usuários, de clientes, de tecnologias e de recursos; rodapé com tema e sair. Aberto, vira um painel de 400px por cima da tela.
3. **Área da tela**: começa depois do menu (26 + 70px na escala) e é desenhada na largura de referência de 1280px; tudo amplia ou reduz na mesma proporção, entre 0,75× e 2× (`EscalaDesign`).
4. **Camada de modais**: [Painel lateral](#/componentes/painel-lateral), [Confirmação](#/componentes/confirmacao) e filtros abrem na `CamadaModal`, que cobre a janela **inteira, inclusive o menu**, com um véu preto a 54% (`bg.scrim`). O menu e a tela escurecem juntos, na mesma animação (220ms).
5. **Avisos** (`AvisosIdv` global): canto superior direito, por cima de tudo, até dos modais.

**[Layout da página](#/componentes/layout-pagina) de uma tela de gestão (desktop)**
- Margens: 62px em cima, 25px à esquerda (depois do recuo do menu), 36px à direita.
- **Cabeçalho da tela**: título de 34px bold ("Gestão de Clientes") à esquerda e o botão "+ Novo …" (degradê laranja, 50px de altura, ícone `add`) à direita, 10px mais baixo para alinhar com a linha do título.
- 82px abaixo: a [Barra de ferramentas](#/componentes/barra-ferramentas). A distância alinha a barra com o 2º ícone do menu.
- 22px abaixo: a lista, que ocupa o resto da altura e rola sozinha (ver [Listas e tabelas](#/padroes/listas-e-tabelas)). O cabeçalho e a barra ficam parados.

**Telas estreitas (abaixo de 900px)**
- O menu deixa de ser fixo e abre como Drawer pelo ícone `menu` à esquerda do título.
- O fundo em degradê passa a ser pintado pela própria tela; margens de 16px; título de 24px; 28px entre cabeçalho e barra.
- A barra quebra abaixo de 820px (busca na segunda linha). Painéis laterais ocupam a largura da tela menos 32px.

**Painel por cima**
- O painel lateral encosta à direita com 16px de margem em todos os lados, raio de 28px, e entra deslizando 8% da largura enquanto aparece (260ms).
- Enquanto há um modal aberto, o menu não responde ao mouse nem ao teclado e o foco não alcança a tela de trás.

```preview Tela de gestão no desktop (escala reduzida)
<div class="pd-tela">
<nav class="rail" aria-label="Menu principal" style="height:380px;justify-content:flex-start">
<span class="rail__item" title="Projetos"><span class="mi">account_tree</span></span>
<span class="rail__item" title="Equipe"><span class="mi">groups</span></span>
<span class="rail__item" title="Relatórios"><span class="mi">file_copy</span></span>
<span class="rail__item" title="Gestão de usuários"><span class="mi">manage_accounts</span></span>
<span class="rail__item is-current" title="Gestão de clientes" aria-current="page"><span class="mi">how_to_reg</span></span>
<span class="rail__item" title="Gestão de tecnologias"><span class="mi">memory</span></span>
<span class="rail__item" title="Gestão de recursos"><span class="mi">inventory_2</span></span>
</nav>
<div class="pd-tela__main">
<div class="pd-cabecalho" style="margin-bottom:36px"><span class="toolbar__title">Gestão de Clientes</span><button class="btn btn--primary"><span class="mi-r">add</span>Novo Cliente</button></div>
<div class="pd-toolbar">
<div class="pd-toolbar__esq"><span class="pd-subtitulo">Lista de Clientes</span><span class="pd-filtro"><button class="filter-pill"><span class="mi">filter_alt</span>Filtro</button></span></div>
<div class="pd-toolbar__centro"><label class="search"><span class="mi sm">search</span><input type="search" placeholder="Pesquisa" aria-label="Pesquisar clientes"></label></div>
<div class="pd-toolbar__dir"><button class="icon-btn" aria-label="Ordenar de A a Z" title="Ordenar de A a Z"><span class="mi">sort_by_alpha</span></button><button class="icon-btn" aria-label="Recarregar" title="Recarregar"><span class="mi">refresh</span></button><span class="pd-contador">3 clientes encontrados</span></div>
</div>
<div class="panel"><table class="table"><thead><tr><th>Razão social</th><th>CNPJ</th><th>Contato</th></tr></thead><tbody>
<tr><td><span class="person"><span class="avatar avatar--brand">MB</span>Mercado Bom Ltda.</span></td><td>12.345.678/0001-90</td><td>contato@mercadobom.com.br</td></tr>
<tr><td><span class="person"><span class="avatar avatar--c4">CS</span>Clínica Saúde Viva</span></td><td>98.765.432/0001-10</td><td>adm@saudeviva.com.br</td></tr>
</tbody></table></div>
</div>
</div>
```

```preview Painel por cima: véu cobre tela e menu, painel encaixado à direita
<div class="pd-sobreposicao">
<div class="pd-tela" style="min-height:360px">
<nav class="rail" aria-hidden="true" style="height:300px"><span class="rail__item"><span class="mi">account_tree</span></span><span class="rail__item is-current"><span class="mi">how_to_reg</span></span><span class="rail__item"><span class="mi">inventory_2</span></span></nav>
<div class="pd-tela__main"><span class="toolbar__title">Gestão de Clientes</span></div>
</div>
<div class="scrim">
<div class="sheet">
<div class="sheet__head"><span class="sheet__title">Novo cliente</span><button class="icon-btn icon-btn--muted" aria-label="Fechar"><span class="mi">close</span></button></div>
<div class="sheet__body"><label class="field"><span class="field__label">Razão social <span class="field__req">*</span></span><input class="input" placeholder="Ex.: Mercado Bom Ltda."></label></div>
<div class="sheet__foot" style="margin-top:auto"><button class="btn btn--secondary">Cancelar</button><button class="btn btn--primary">Criar cliente</button></div>
</div>
</div>
</div>
```

```preview Tela estreita: menu vira Drawer pelo ícone ao lado do título
<div class="pd-tela pd-tela--estreita" style="max-width:380px;min-height:0">
<div class="pd-cabecalho" style="flex-wrap:nowrap;gap:8px;margin-bottom:28px"><button class="icon-btn" aria-label="Abrir menu"><span class="mi">menu</span></button><span class="toolbar__title" style="flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">Gestão de Clientes</span><button class="btn btn--primary" style="min-width:0;padding:0 16px"><span class="mi-r">add</span>Novo Cliente</button></div>
<div class="pd-toolbar"><div class="pd-toolbar__esq"><span class="pd-subtitulo">Lista de Clientes</span><span class="pd-filtro"><button class="filter-pill"><span class="mi">filter_alt</span>Filtro</button></span></div><div class="pd-toolbar__dir"><button class="icon-btn" aria-label="Recarregar"><span class="mi">refresh</span></button><span class="pd-contador">3 clientes</span></div></div>
<label class="search" style="margin-top:14px;max-width:none"><span class="mi sm">search</span><input type="search" placeholder="Pesquisa" aria-label="Pesquisar clientes"></label>
</div>
```

## Variações
| Tela | Diferença no layout |
|---|---|
| Projetos | Grade de cards em vez de tabela; mesmo cabeçalho, mesmas distâncias (82px até a barra) |
| Relatórios | Ação do cabeçalho é "Exportar PDF"; 44px até a barra; [Abas](#/componentes/abas) entre a barra e os painéis de [Gráficos](#/componentes/graficos) e [Indicadores](#/componentes/indicador) |
| Equipe | Dois painéis lado a lado (projetos e pessoas), arrastar e soltar |
| Login, Cadastro, Recuperar senha | Sem menu lateral (`RotasApp.semMenu`) |
| Novo projeto | Painel lateral mais largo (58% da tela) e um painel filho do [Assistente](#/componentes/assistente) à esquerda dele, quando cabe |

## Onde aparece no produto
- Estrutura global, menu fixo, véu e avisos: `lib/Widgets/Layout_principal/layout_principal.dart` (`LayoutPrincipal`, `CamadaModal`, `mostrarDialogo`).
- Menu: `lib/screens/Gerenciar_Projetos/components/sidebar_flutuante.dart`. Escala: `lib/screens/Gerenciar_Projetos/components/escala_design.dart`.
- Cabeçalho e distâncias: `lib/Widgets/Gestao/pagina_gestao.dart` (`_conteudo`, `BotaoNovoGestao`), `lib/screens/Gerenciar_Projetos/Gerenciar_projetos.dart`, `lib/screens/Relatorio/Relatorio_Screen.dart`.
- Medidas e degradês: `lib/screens/Gerenciar_Projetos/Styles/style_projetos.dart` (`StyleProjetos`).

## Erros comuns

```dont
Pintar o degradê dentro de cada tela no desktop. Cada tela ganha um degradê próprio e aparece uma emenda ao lado do menu; o fundo é um só, do LayoutPrincipal.
```

```dont
Abrir um diálogo com showDialog direto: o véu cobre só a área à direita do menu e o menu continua clicável. Use mostrarDialogo.
```

```dont
Fixar larguras em pixels de tela no conteúdo. A tela é desenhada em 1280px e escalada; medidas absolutas quebram a proporção em monitores grandes.
```

```dont
Colocar a ação de criar dentro da barra de ferramentas. Ela fica no cabeçalho, à direita do título, sozinha.
```
