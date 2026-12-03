---
title: Avatar
summary: Círculo com as iniciais da pessoa ou empresa; nas tabelas, com um degradê escolhido pelo nome e o nome ao lado.
status: estável
order: 48
code: lib/Widgets/Gestao/pagina_gestao.dart (NomeComAvatar); lib/screens/Gerenciar_Projetos/components/sidebar_flutuante.dart (_RodapeUsuario)
---

# Avatar

## O que é
O cadastro ainda não tem foto, então toda pessoa (e toda empresa) aparece como um círculo com as **iniciais**: a primeira letra do primeiro nome e a primeira do último ("Ana Paula Souza" → "AS"). Não existe um widget único: há uma versão por contexto, todas com a mesma regra de iniciais, exceto o menu, que mostra só a primeira letra.

- `NomeComAvatar` (tabelas): 36px, degradê escolhido pelo nome, nome ao lado.
- `_Avatar` da Equipe: 34px, azul-escuro chapado.
- `_Avatar` do Card de projeto: 26px, com anel claro, empilhado ("+N").
- Rodapé do [Menu lateral](#/componentes/menu-lateral): 40px, azul-escuro, **uma letra**, clicável (abre o perfil).

## Quando usar
- Na primeira coluna de uma [Tabela](#/componentes/tabela) de pessoas ou empresas (`NomeComAvatar`).
- Para mostrar quem está num projeto ([Card de projeto](#/componentes/card-projeto), [Membro da equipe](#/componentes/membro-equipe)).
- Para a pessoa logada, no rodapé do menu.

## Quando não usar
- Para coisas que não são pessoas nem empresas (tecnologia, recurso físico): use um ícone ou [Etiqueta](#/componentes/etiqueta). Hoje Recursos usa `NomeComAvatar` para itens; prefira não estender isso.
- Como único jeito de identificar alguém: o nome deve estar ao lado ou numa dica.

## Exemplo

```preview Nas tabelas (NomeComAvatar): cinco degradês, escolhidos pelo nome
<div class="stack" style="max-width:280px">
<span class="person"><span class="avatar avatar--36 avatar--g1">AS</span>Ana Souza</span>
<span class="person"><span class="avatar avatar--36 avatar--g2">MB</span>Mercado Bom</span>
<span class="person"><span class="avatar avatar--36 avatar--g3">CD</span>Carla Dias</span>
<span class="person"><span class="avatar avatar--36 avatar--g4">BL</span>Bruno Lima</span>
<span class="person"><span class="avatar avatar--36 avatar--g5">EH</span>Escola Horizonte</span>
</div>
```

```preview Equipe (34px), card de projeto (26px, empilhado e sem equipe) e rodapé do menu (40px)
<div class="row" style="gap:28px">
<span class="avatar avatar--brand">AS</span>
<span class="avatar-stack" title="Ana Souza, Bruno Lima, Carla Dias, Davi Rocha, Eva Nunes"><span class="avatar avatar--sm avatar--brand avatar--ring">AS</span><span class="avatar avatar--sm avatar--alt avatar--ring">BL</span>+3</span>
<span class="avatar avatar--sm avatar--empty" aria-label="Sem equipe"><span class="mi sm">person</span></span>
<span class="person person--menu"><span class="avatar avatar--40 avatar--brand">A</span><span>Ana Souza<small>Administrador</small></span></span>
</div>
```

## Anatomia
1. **Círculo**: tamanho fixo por contexto (26, 34, 36 ou 40px).
2. **Fundo**: degradê diagonal (`NomeComAvatar`) ou azul-escuro chapado (demais).
3. **Iniciais**: Inter bold, branco. 13px no de 36px; 36% do diâmetro na Equipe; 9,5px no card; 16px no menu.
4. **Nome ao lado** (`NomeComAvatar`, menu): 12px de espaço, nome em 14px medium (tabela) ou 16px semibold + perfil em 13px `text.muted` (menu).
5. **Anel** (só no card): 2px `#EEF0F6`, para separar avatares sobrepostos.

## Variações e tamanhos
| Variação | Tamanho | Fundo | Onde |
|---|---|---|---|
| `NomeComAvatar` | 36px | 1 de 5 degradês pelo nome: azul-escuro→`#4A4E6E`, verde `#1E4D2B`→`#6BAA70`, rosa `#D0507E`→`#F2B6CB`, laranja→laranja claro, índigo `#3D4BA0`→`#A9B4F0` | Tabelas de gestão |
| Equipe | 34px (configurável) | `bg.brand` | Lista de pessoas da Equipe |
| Card de projeto | 26px, até 2 sobrepostos (9px) + "+N" | alterna `bg.brand` e `#4A4E6E` | Rodapé do card |
| Sem equipe | 24px | `#D9DBE5` com ícone `person` | Card de projeto sem membros |
| Menu | 40px, 1 letra | `bg.brand` | Rodapé do menu lateral |

## Estados
| Estado | Como aparece |
|---|---|
| Normal | Como acima |
| Hover (só no menu) | Ripple do `InkWell` sobre o círculo; dica "Perfil" |
| Nome vazio | "?" (tabelas, Equipe, menu) ou "Meu perfil" como nome no menu |

## Comportamento
- Cor do `NomeComAvatar`: `soma dos códigos das letras % 5`, então o mesmo nome tem sempre a mesma cor, em qualquer tela.
- No card, a dica (tooltip) lista todos os nomes da equipe, um por linha.
- No menu fechado só o avatar aparece; aberto, nome e perfil deslizam ao lado. Clicar no avatar ou no nome abre o perfil.

## Acessibilidade
- As iniciais são lidas como texto solto ("A S"); não há `Semantics` dizendo de quem é o avatar. Nas tabelas isso é compensado pelo nome escrito ao lado.
- **Contraste:** iniciais brancas sobre o degradê rosa (≈2,6:1), laranja (≈2,3 a 3:1) e índigo (≈3,8:1) ficam abaixo de 4,5:1 para texto de 13px. Ver [Achados](#/achados/achados).
- O avatar do menu é um botão real (`InkWell`) com dica "Perfil", mas o rótulo acessível é a letra; a dica ajuda só quem usa mouse.

## Conteúdo
- Iniciais em maiúsculas, no máximo duas letras.
- Empresas usam a razão social ("Mercado Bom" → "MB").

## Faça e não faça

```do-preview
<span class="person"><span class="avatar avatar--36 avatar--g1">AS</span>Ana Souza</span>
```

```dont-preview
<span class="avatar avatar--36 avatar--g3" title="Carla Dias">CD</span>
```

```dont
Escolher a cor do avatar à mão ou por posição na lista: a mesma pessoa mudaria de cor entre telas.
```

## Tokens usados
`color.bg.brand` · `color.bg.primary` · `color.bg.primary-end` · `color.bg.success` · `color.chart.3` · `color.chart.4` · `color.chart.8` · `color.text.on-primary` · `color.text.on-brand` · `color.text.muted` · `color.bg.track` · `radius.pill` · `font.weight.bold`

Três dos cinco degradês (verde, rosa, índigo) e o cinza `#4A4E6E` não têm token; os exemplos acima usam os tokens mais próximos.

## Onde está no produto
- Clientes, Usuários e Recursos: primeira coluna da tabela (`pagina_gestao.dart`, `NomeComAvatar`).
- Equipe: lista de pessoas e membros (`Gerenciar_Equipes_Screen.dart`, `_Avatar`).
- Gestão de Projetos: rodapé do card (`Card_Projeto.dart`, `_Avatares`, `_Avatar`).
- Menu lateral: rodapé do usuário (`sidebar_flutuante.dart`, `_RodapeUsuario`).
- Formulários com seleção de pessoas: `idv_formulario.dart` (`_AvatarIdv`, uma letra, `CircleAvatar`).
