---
title: Botão de ícone
summary: Ação de ferramenta sem texto (ordenar, recarregar, fechar, sair), sempre com dica no mouse. Azul-escuro em repouso; laranja só quando está ativo.
status: estável
order: 12
code: lib/Widgets/Gestao/pagina_gestao.dart (_BotaoFerramenta, _Acao) · sidebar_flutuante.dart (_BotaoRodape) · painel_idv.dart (_CabecalhoPainel)
---

# Botão de ícone

## O que é
Um botão que mostra só um ícone e executa uma ação pequena e frequente. O texto que falta vai na **dica** (tooltip) que aparece ao passar o mouse. No app existem quatro desenhos para a mesma ideia, todos com ícone azul-escuro e sem fundo em repouso:

- **Ferramenta** (`_BotaoFerramenta`): ordenar A-Z e recarregar, na barra de ferramentas das telas de gestão. Área de 30 × 30px, ícone de 22px, fica laranja quando a ordenação está ligada.
- **Ação de linha** (`_Acao` da tabela): Ver, Editar e Excluir na última coluna da [Tabela](#/componentes/tabela). Ícone de 20px; Excluir é vermelho.
- **Fechar** (`IconButton` com `Icons.close`): o X no canto do [Painel lateral](#/componentes/painel-lateral) e do [Assistente de IA](#/componentes/chat-ia). Ícone cinza (`icon.muted`).
- **Rodapé do menu** (`_BotaoRodape`): Tema e Sair, no rodapé do [Menu lateral](#/componentes/menu-lateral). Ícone de 22px.

## Quando usar
- Ações de ferramenta que se repetem na tela e têm um ícone conhecido: ordenar, recarregar, fechar, sair.
- Ações por item numa linha de tabela, onde não cabe um botão com texto para cada uma.
- Quando o mesmo conjunto de ícones aparece em todas as telas, na mesma posição (a pessoa aprende onde ficam).

## Quando não usar
- Para a ação principal da tela ou do painel ("Novo projeto", "Salvar"): use [Botão](#/componentes/botao), com texto.
- Para ações sem um ícone universal: escreva o texto num [Botão](#/componentes/botao) secundário. Um ícone ambíguo com dica obriga a pessoa a passar o mouse em tudo.
- Para alternar entre modos que ficam marcados: use [Opções](#/componentes/opcoes) ou [Abas](#/componentes/abas).
- Para ações dentro de um card (fixar, editar, excluir): use as ações do [Card de projeto](#/componentes/card-projeto), que têm outro desenho (ver abaixo).

## Exemplo

```preview Ferramentas da barra: normal e ativo (ordenação ligada)
<div class="toolbar">
<button class="tool-btn" aria-label="Ordenar de A a Z" title="Ordenar de A a Z"><span class="az-ico" aria-hidden="true"><span class="az-ico__letters"><span>A</span><span>Z</span></span><span class="mi">arrow_downward</span></span></button>
<button class="tool-btn" aria-label="Recarregar" title="Recarregar"><span class="mi" aria-hidden="true">refresh</span></button>
<span style="font-size:var(--text-base);color:var(--color-text-default)">12 clientes encontrados</span>
</div>
<div class="toolbar" style="margin-top:12px">
<button class="tool-btn is-active" aria-label="Ordenar de Z a A" aria-pressed="true" title="Ordenar de Z a A"><span class="az-ico" aria-hidden="true"><span class="az-ico__letters"><span>A</span><span>Z</span></span><span class="mi">arrow_downward</span></span></button>
<button class="tool-btn is-active" aria-label="Voltar à ordem padrão" aria-pressed="true" title="Voltar à ordem padrão"><span class="az-ico" aria-hidden="true"><span class="az-ico__letters"><span>Z</span><span>A</span></span><span class="mi">arrow_downward</span></span></button>
<button class="tool-btn" aria-label="Recarregar" title="Recarregar"><span class="mi" aria-hidden="true">refresh</span></button>
</div>
```

```preview Ações de linha, fechar e rodapé do menu
<div class="row">
<span class="row" style="gap:0">
<button class="icon-btn icon-btn--row" aria-label="Ver" title="Ver"><span class="mi" aria-hidden="true">visibility</span></button>
<button class="icon-btn icon-btn--row" aria-label="Editar" title="Editar"><span class="mi" aria-hidden="true">edit</span></button>
<button class="icon-btn icon-btn--row icon-btn--danger" aria-label="Excluir" title="Excluir"><span class="mi" aria-hidden="true">delete</span></button>
</span>
<button class="icon-btn icon-btn--muted" aria-label="Fechar" title="Fechar"><span class="mi" aria-hidden="true">close</span></button>
<button class="icon-btn" aria-label="Tema de preferência" title="Tema de preferência"><span class="mi-o lg" aria-hidden="true">dark_mode</span></button>
<button class="icon-btn" aria-label="Sair" title="Sair"><span class="mi-r lg" aria-hidden="true">logout</span></button>
<button class="icon-btn" aria-label="Fechar" disabled><span class="mi" aria-hidden="true">close</span></button>
</div>
```

```preview No cabeçalho do painel lateral
<div class="sheet" style="max-width:440px">
<div class="sheet__head"><span class="sheet__title">Novo cliente</span><button class="icon-btn icon-btn--muted" aria-label="Fechar" title="Fechar"><span class="mi" aria-hidden="true">close</span></button></div>
</div>
```

## Anatomia
1. **Área de clique**: invisível em repouso. Ferramenta: 30 × 30px (`size.toolbar`, a mesma altura da [Busca](#/componentes/busca) e do [Filtro](#/componentes/filtro)), com a onda do Material num círculo de raio 18px. Fechar e rodapé: `IconButton` padrão do Flutter (48 × 48px).
2. **Ícone**: Material Icons. 22px na barra e no rodapé do menu, 20px na tabela, 24px (padrão) no X. Cor `icon.default` (azul-escuro `#0F1030`); no X, `icon.muted`.
3. **Dica**: `Tooltip` com o nome da ação. Na ordenação o texto muda com o estado ("Ordenar de A a Z" → "Ordenar de Z a A" → "Voltar à ordem padrão").
4. **Ícone A-Z** (`_IconeAZ`): desenhado no código, letras "A" sobre "Z" em Inter 700 + seta para baixo. Na ordem Z-A as letras se invertem.

## Variações e tamanhos
| Variação | Área | Ícone | Cor | Onde |
|---|---|---|---|---|
| Ferramenta | 30 × 30px | 22px | `icon.default`; ativo `icon.accent` | Barra de ferramentas (ordenar, recarregar) |
| Ação de linha | ~30 × 28px | 20px | `icon.default`; Excluir `text.danger` | Coluna de ações da [Tabela](#/componentes/tabela) |
| Fechar | 48 × 48px | 24px | `icon.muted` | [Painel lateral](#/componentes/painel-lateral), [Assistente de IA](#/componentes/chat-ia) |
| Rodapé do menu | 48 × 48px | 22px | `icon.default` | [Menu lateral](#/componentes/menu-lateral) (Tema, Sair) |
| Menu (celular) | 48 × 48px | 24px | `icon.default` | Ícone `menu` que abre a gaveta em telas estreitas |

## Estados
| Estado | Como aparece |
|---|---|
| Normal | Só o ícone, sem fundo |
| Hover | Onda/realce circular do Material (`InkResponse`/`IconButton`) e a dica aparece |
| Ativo (só ferramenta) | Ícone laranja `icon.accent`. Usado quando a ordenação não é a padrão |
| Foco (teclado) | Realce de foco padrão do Material. **Não** há anel laranja definido no código |
| Desabilitado | `onPressed: null`: o X do painel fica cinza-claro enquanto salva |

## Comportamento
- Ordenar é um ciclo de três cliques: padrão → A-Z → Z-A → padrão. A ordem ignora acentos. Ao mudar, a lista volta ao topo.
- Recarregar volta a lista ao topo e chama de novo o serviço; o resultado aparece na própria lista ([Carregamento](#/componentes/carregamento)).
- Excluir abre uma [Confirmação](#/componentes/confirmacao) antes de apagar.
- No menu fixo do desktop a dica do rodapé **não aparece**: o menu fica fora do `Navigator` e não tem `Overlay` (`_comDica`). Na gaveta do celular, aparece.
- Fechar o painel durante o salvamento fica desativado (`aoFechar` nulo).

## Acessibilidade
- `IconButton(tooltip: …)` (X do painel e do assistente) usa a dica como rótulo acessível: correto.
- `_BotaoFerramenta`, `_Acao` e `_BotaoRodape` usam `Tooltip` + `InkResponse`/`IconButton` **sem** `tooltip:` próprio. O `Tooltip` dá um rótulo ao leitor de tela, mas o `InkResponse` não se anuncia como botão. Falta `Semantics(button: true, label: …)`.
- O estado "ativo" da ordenação é só cor (laranja). Falta anunciar como alternância (`Semantics(toggled: …)`), como faria o `aria-pressed` do exemplo.
- No desktop, Tema e Sair ficam **sem** dica nem rótulo (ver Comportamento). Para leitor de tela são botões sem nome.
- O ícone `menu` do celular é um `IconButton` sem `tooltip` (`pagina_gestao.dart`, `Gerenciar_projetos.dart`, `Gerenciar_Equipes_Screen.dart`): sem nome acessível.
- Área de clique da ferramenta: 30 × 30px, abaixo dos 44px recomendados para toque. Em telas estreitas a barra continua com 30px.
- O botão Tema ainda não faz nada (`onAlternarTema` está pendente (sem implementação) em `layout_principal.dart`). Ver [Achados](#/achados/achados).

## Conteúdo
- A dica é o nome da ação, curto e com verbo: "Recarregar", "Editar", "Excluir", "Fechar", "Sair".
- Se a ação muda com o estado, a dica diz **o que o próximo clique faz** ("Ordenar de Z a A"), não o estado atual.
- Pode especificar o objeto quando ajuda: "Recarregar projetos", "Fechar assistente".

## Faça e não faça

```do-preview
<div class="toolbar"><button class="tool-btn" aria-label="Recarregar" title="Recarregar"><span class="mi" aria-hidden="true">refresh</span></button><button class="icon-btn icon-btn--row icon-btn--danger" aria-label="Excluir" title="Excluir"><span class="mi" aria-hidden="true">delete</span></button></div>
```

```dont-preview
<div class="toolbar"><button class="tool-btn" style="color:var(--color-icon-accent)"><span class="mi" aria-hidden="true">refresh</span></button><button class="icon-btn icon-btn--row"><span class="mi" aria-hidden="true">auto_awesome</span></button></div>
```

```dont
Pintar de laranja um botão de ícone que não está ativo, ou usar um ícone sem dica e sem rótulo acessível. O laranja é reservado para a ação principal, o foco e o estado ativo.
```

## Tokens usados
`color.icon.default` · `color.icon.muted` · `color.icon.accent` · `color.text.danger` · `color.bg.selected` · `color.border.focus` · `size.toolbar` · `radius.sm` · `duration.hover`

## Onde está no produto
- Barra de ferramentas de Gestão de Projetos, Clientes, Usuários, Tecnologias e Recursos (ordenar, recarregar).
- Coluna de ações das tabelas de Clientes, Usuários e Recursos (Ver, Editar, Excluir).
- X de todos os painéis laterais e do assistente de IA; Tema e Sair no rodapé do menu.
- Código: `pagina_gestao.dart` (`_BotaoFerramenta`, `_Acao`, `_IconeAZ`), `Gerenciar_projetos.dart` (cópia de `_BotaoFerramenta` e `_IconeAZ`), `sidebar_flutuante.dart` (`_BotaoRodape`), `painel_idv.dart` (`_CabecalhoPainel`), `Chat_IA_Panel.dart` (`_cabecalho`).
