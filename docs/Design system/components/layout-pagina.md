---
title: Layout da página
summary: Fundo em degradê, menu lateral de vidro flutuando à esquerda e a tela desenhada na escala do Figma (1280px). Modais e avisos ficam numa camada por cima de tudo, inclusive do menu.
status: estável
order: 80
code: lib/Widgets/Layout_principal/layout_principal.dart (LayoutPrincipal, CamadaModal, mostrarDialogo) · escala_design.dart (EscalaDesign)
---

# Layout da página

## O que é
A moldura comum a todas as telas depois do login. O `LayoutPrincipal` envolve o `Navigator` do app (no `MaterialApp.builder`) e monta, de baixo para cima:

1. **Fundo**: degradê diagonal `#E1E4EE → #F3F4FA` (`bg.canvas-start` → `bg.canvas`).
2. **Área de conteúdo**: a tela atual, deslocada para a direita o espaço do menu fechado.
3. **[Menu lateral](#/componentes/menu-lateral)**: pílula de vidro de 70px, flutuando a 26px da esquerda e 23px do topo.
4. **Escurecido do menu**: quando um diálogo abre pelo `Navigator` principal, o menu escurece junto.
5. **Camada de modal** (`CamadaModal`): fundo escuro e o modal, cobrindo a janela toda.
6. **[Avisos](#/componentes/aviso)** (`AvisosIdv`): canto superior direito, por cima de tudo.

## Quando usar
- Sempre: toda tela nova entra nesta moldura automaticamente, porque ela está no `builder` do app.
- Para abrir qualquer modal ou diálogo: use `CamadaModal.abrir` ou `mostrarDialogo` (no lugar de `showDialog`), para o fundo escuro cobrir também o menu.

## Quando não usar
- Login, cadastro e recuperar senha: estão em `RotasApp.semMenu` e aparecem sem o menu.
- Para dividir o conteúdo dentro da tela: use [Seção](#/componentes/secao), [Painel](#/componentes/painel) e a [Barra de ferramentas](#/componentes/barra-ferramentas).
- Para um formulário lateral: use o [Painel lateral](#/componentes/painel-lateral), que abre dentro da camada de modal.

## Exemplo

```preview Desktop: menu flutuante e área de conteúdo
<div class="canvas page-demo" aria-label="Esquema do layout no desktop">
<nav class="page-demo__rail" aria-label="Menu"><i class="is-current"><span class="mi" aria-hidden="true">account_tree</span></i><i><span class="mi" aria-hidden="true">groups</span></i><i><span class="mi" aria-hidden="true">file_copy</span></i><i><span class="mi" aria-hidden="true">manage_accounts</span></i><i><span class="mi" aria-hidden="true">how_to_reg</span></i><i><span class="mi" aria-hidden="true">memory</span></i><i><span class="mi" aria-hidden="true">inventory_2</span></i><span class="grow"></span><span class="avatar avatar--brand avatar--sm">AS</span></nav>
<div class="page-demo__content">
<div class="page-demo__title">Gestão de Projetos</div>
<div class="page-demo__bar"><strong>Lista de Projetos</strong><span class="grow"></span><span>12 projetos encontrados</span></div>
<div class="page-demo__cards"><span></span><span></span><span></span><span></span><span></span><span></span></div>
</div>
<span class="page-demo__label" style="left:8px;bottom:8px">menu 70px · 26px da borda</span>
<span class="page-demo__label" style="right:10px;bottom:8px">conteúdo · escala 1280px</span>
</div>
```

```preview Com modal aberto (cobre o menu) e aviso por cima
<div class="canvas page-demo" aria-label="Esquema do layout com modal">
<nav class="page-demo__rail" aria-hidden="true"><i class="is-current"><span class="mi">account_tree</span></i><i><span class="mi">groups</span></i><i><span class="mi">file_copy</span></i><i><span class="mi">manage_accounts</span></i><span class="grow"></span></nav>
<div class="page-demo__content"><div class="page-demo__title">Gestão de Projetos</div><div class="page-demo__cards"><span></span><span></span><span></span></div></div>
<div class="page-demo__scrim"><div class="page-demo__sheet"></div></div>
<div class="page-demo__toast" role="status">Projeto criado.</div>
</div>
```

```preview Celular (menos de 900px): sem menu fixo, botão de menu abre a gaveta
<div class="canvas page-demo page-demo--mobile" aria-label="Esquema do layout no celular">
<div class="page-demo__content">
<div class="page-demo__mtop"><button class="icon-btn" aria-label="Abrir menu"><span class="mi" aria-hidden="true">menu</span></button><span class="page-demo__title" style="font-size:var(--text-4xl)">Projetos</span></div>
<div class="page-demo__cards" style="grid-template-columns:1fr"><span></span><span></span><span></span></div>
</div>
</div>
```

## Anatomia
1. **Fundo**: degradê de cima-esquerda para baixo-direita. No celular (sem menu fixo) cada tela pinta o próprio degradê, porque o `Scaffold` não é transparente.
2. **Recuo do conteúdo**: 96px na escala do Figma (26px de margem + 70px do menu fechado), arredondado para o pixel físico.
3. **Conteúdo**: desenhado em 1184px de largura (1280 − 96) e ampliado/reduzido por `EscalaDesign` de 0,75× a 2×. Padding da tela: 25px à esquerda, 62px no topo, 36px à direita (desktop); 16px em volta (celular).
4. **Menu**: posição `26 × escala`, `23 × escala`; altura = altura da janela − `46 × escala`. O menu abre por cima do conteúdo (de 70px para 400px) sem empurrar nada.
5. **Altura mínima do menu**: 660px na escala do Figma (os 7 itens + o rodapé do usuário). Em janelas mais baixas, o menu inteiro diminui de escala para caber.
6. **Camada de modal**: `Colors.black54` (`bg.scrim`) cobrindo tela e menu num só fundo; o modal entra com fade e escala 0,97 → 1.
7. **Avisos**: `AvisosIdv` envolve tudo, então aparece por cima de telas, menu e modais.

## Variações e tamanhos
| Largura da janela | Menu | Conteúdo |
|---|---|---|
| ≥ 900px (`larguraDesktop`) | Fixo, flutuante à esquerda, na escala da tela | Recuado 96px (× escala), em `EscalaDesign` |
| < 900px | Escondido; abre como gaveta (`Drawer` de até 424px ou 90% da largura) pelo botão `menu` | Largura toda, sem escala, título de 24px |
| Login, cadastro, recuperar senha | Nenhum | Largura toda |

| Escala | Valor |
|---|---|
| Base do Figma | 1280px |
| Mínima / máxima | 0,75× / 2× |
| Exemplo | Monitor de 1920px → tudo 1,5× maior |

## Estados
| Estado | O que muda |
|---|---|
| Normal | Menu e conteúdo respondem ao mouse e ao teclado |
| Diálogo pelo `Navigator` principal | Faixa do menu escurece com `black54` em 200ms; menu não responde nem recebe foco |
| Modal na `CamadaModal` | Um fundo único escurece tela e menu (entrada 220ms, saída 180ms, `easeOutCubic`); a tela de trás perde o foco do teclado (`ExcludeFocus`) |
| Saindo do modal | Os toques já passam para a tela de trás durante a animação de saída |

## Comportamento
- A árvore de widgets é sempre a mesma: mostrar ou esconder o menu (ao redimensionar a janela) **não recria** o `Navigator` nem o modal aberto. O modal tem chave própria e não perde a conversa do [Assistente de IA](#/componentes/chat-ia).
- O item ativo do menu vem do `ObservadorRotas`: telas abertas por dentro de outra (ex.: detalhes do projeto) herdam o item da tela de origem.
- Navegar pelo menu limpa a pilha (`pushNamedAndRemoveUntil`): o menu é a navegação principal, não há "voltar" entre seções.
- Cada modal ganha um `Navigator` próprio; confirmações e calendários abertos de dentro dele aparecem por cima dele.
- Só um modal da `CamadaModal` por vez: abrir outro fecha o anterior.

## Acessibilidade
- Com modal aberto, o conteúdo e o menu saem da ordem de foco (`ExcludeFocus`) e não recebem toques: bom, funciona como um modal de verdade.
- Não há link "pular para o conteúdo" nem marcação de regiões (navegação, principal). O menu não é anunciado como navegação.
- A escala por `FittedBox` amplia tudo, inclusive o texto, mas **ignora o tamanho de fonte do sistema**: quem aumenta a fonte no navegador não vê diferença no desktop.
- O botão `menu` do celular não tem `tooltip` (sem nome acessível). Ver [Botão de ícone](#/componentes/botao-icone).
- O botão Tema do rodapé do menu não faz nada ainda (`onAlternarTema` está pendente (sem implementação)).
- O menu abre no **hover** (com 90ms de atraso); detalhes em [Menu lateral](#/componentes/menu-lateral).

## Conteúdo
- Toda tela começa pelo título (34px bold no desktop, 24px no celular) alinhado ao topo do menu, com a ação principal à direita.
- A barra da lista fica alinhada ao 2º ícone do menu (82px abaixo do título, na escala do Figma).

## Faça e não faça

```do
Abrir diálogos com `mostrarDialogo` ou `CamadaModal.abrir`, para o fundo escuro cobrir tela e menu juntos.
```

```dont
Usar `showDialog` direto do `Navigator` principal: o escurecido fica só à direita do menu e o menu precisa ser escurecido à parte.
```

```do
Medir espaçamentos na escala do Figma (base 1280px) dentro de `EscalaDesign`; a escala cuida do resto.
```

```dont
Somar a largura do menu ao padding da tela: o recuo já é feito pelo `LayoutPrincipal`.
```

## Tokens usados
`color.bg.canvas-start` · `color.bg.canvas` · `color.bg.glass` · `color.bg.scrim` · `color.bg.surface` · `color.bg.brand` · `color.border.subtle` · `size.rail-width` · `radius.rail` · `shadow.card` · `shadow.overlay` · `spacing.page-gutter` · `duration.enter` · `ease.out-cubic`

## Onde está no produto
- Todas as telas internas: Projetos, Equipe, Relatórios, Usuários, Clientes, Tecnologias, Recursos e Perfil.
- Código: `layout_principal.dart` (`LayoutPrincipal`, `_menuEscalado`, `CamadaModal`, `_CamadaModalView`, `mostrarDialogo`, `ObservadorRotas`, `RotasApp`), `escala_design.dart` (`EscalaDesign`), `Barra_Lateral.dart` (gaveta do celular), `style_projetos.dart` (`gradienteFundo`).
