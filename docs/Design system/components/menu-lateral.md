---
title: Menu lateral
summary: Menu flutuante de vidro à esquerda; fechado mostra só os ícones, aberto mostra os nomes e o rodapé com perfil, tema e sair.
status: estável
order: 70
code: lib/screens/Gerenciar_Projetos/components/sidebar_flutuante.dart (SidebarFlutuante, _RodapeUsuario)
---

# Menu lateral

## O que é
A navegação principal do sistema. É uma pílula vertical de vidro que **flutua** sobre o fundo, à esquerda. Fechada (70px), mostra só os ícones das áreas; aberta (400px), mostra os nomes e, no rodapé, o avatar, o nome e o nível de quem está logado, com os botões de tema e de sair na mesma linha.

## Quando usar
- Para ir de uma área do sistema a outra: Projetos, Equipe, Relatórios, Usuários, Clientes, Tecnologias, Recursos.

## Quando não usar
- Para trocar de seção dentro de um painel ou tela: use [Abas](#/componentes/abas).
- Para ações (criar, filtrar): use a [Barra de ferramentas](#/componentes/barra-ferramentas).

## Exemplo

```preview Fechado e aberto
<div class="canvas row" style="align-items:flex-start;gap:24px">
<nav class="rail" aria-label="Menu principal">
<span class="rail__item" title="Menu"><span class="mi lg">menu</span></span><span class="rail__sep"></span>
<span class="rail__item is-current" title="Projetos" aria-current="page"><span class="mi lg">account_tree</span></span>
<span class="rail__item" title="Equipe"><span class="mi lg">groups</span></span>
<span class="rail__item" title="Relatórios"><span class="mi lg">file_copy</span></span>
<span class="rail__item" title="Gestão de usuários"><span class="mi lg">manage_accounts</span></span>
<span class="rail__item" title="Gestão de clientes"><span class="mi lg">how_to_reg</span></span>
<span class="rail__item" title="Gestão de tecnologias"><span class="mi lg">memory</span></span>
<span class="rail__item" title="Gestão de recursos"><span class="mi lg">inventory_2</span></span>
<span class="rail__sep"></span><span class="avatar avatar--brand avatar--sm">A</span>
</nav>
<nav class="drawer" aria-label="Menu principal">
<span class="drawer__item is-current" aria-current="page"><span class="mi lg">account_tree</span>Projetos</span>
<span class="drawer__item"><span class="mi lg">groups</span>Equipe</span>
<span class="drawer__item"><span class="mi lg">file_copy</span>Relatórios</span>
<span class="drawer__item"><span class="mi lg">manage_accounts</span>Gestão de usuários</span>
<span class="drawer__item"><span class="mi lg">how_to_reg</span>Gestão de clientes</span>
<span class="drawer__item"><span class="mi lg">memory</span>Gestão de tecnologias</span>
<span class="drawer__item"><span class="mi lg">inventory_2</span>Gestão de recursos</span>
<div class="drawer__foot"><span class="person"><span class="avatar avatar--brand">A</span><span>Ana Souza<small>Administrador</small></span></span><button class="icon-btn" aria-label="Trocar tema"><span class="mi-o">dark_mode</span></button><button class="icon-btn" aria-label="Sair"><span class="mi-r">logout</span></button></div>
</nav>
</div>
```

## Anatomia
1. **Contêiner**: vidro branco translúcido (`bg.glass`, 55–60%) com desfoque e sombra `shadow.card`. Fechado: 70px de largura, raio 35px (`radius.rail`). Aberto: 400px, raio 28px.
2. **Itens**: ícone Material 22px azul-escuro; aberto, com o nome em Inter 15px. A área atual fica **laranja** (ícone e texto), sem fundo.
3. **Rodapé**: avatar com a inicial, nome e nível; botões de tema (`dark_mode_outlined`) e sair (`logout_rounded`). Fechado, só o avatar.

## Estados
| Estado | Como aparece |
|---|---|
| Fechado | Só ícones, com [Dica](#/componentes/dica) do nome no hover |
| Aberto | Ícones + nomes + rodapé completo (abre e fecha em ~280ms) |
| Item hover | Fundo `bg.selected` (azul-escuro 6–8%) |
| Item atual | Ícone e nome em laranja (`icon.accent`) |

## Comportamento
- O menu tem altura mínima de 660px; em telas mais baixas a página rola, para nenhum item ser cortado.
- O botão de tema existe, mas ainda não faz nada (`onAlternarTema` está pendente (sem implementação) em `layout_principal.dart`); o tema escuro é uma proposta (ver [Cores](#/fundamentos/cores)).
- Sair encerra a sessão direto, sem confirmação (`sairDaConta`).

## Acessibilidade
- Fechado, os itens são só ícones: cada um precisa de `Tooltip` e rótulo semântico. O `_comDica` só cria o Tooltip quando há um `Overlay`.
- O item atual deveria ser anunciado como selecionado (`Semantics(selected: true)`).
- O nome da área atual em laranja `#FF5F00` sobre o vidro claro tem cerca de 3:1, abaixo do AA para texto de 15px. Ver [Achados](#/achados/achados).
- Navegável por Tab; Enter abre a área.

## Conteúdo
- Nomes de área curtos e iguais ao título da tela ("Gestão de clientes" no menu e no topo da tela).

## Faça e não faça

```do
Usar o mesmo ícone da área em todo o sistema (`inventory_2` é sempre Recursos).
```

```dont
Pôr ações (criar, exportar) no menu: ele só navega.
```

## Tokens usados
`color.bg.glass` · `color.bg.selected` · `color.icon.accent` · `color.icon.default` · `color.text.brand` · `color.text.muted` · `radius.rail` · `radius.sheet` · `shadow.card` · `size.railWidth` · `duration.expand`

## Onde está no produto
- Em todas as telas, via `LayoutPrincipal` (`RotasApp`).
- Código: `SidebarFlutuante`, `_RodapeUsuario`, `_comDica` em `sidebar_flutuante.dart`.
