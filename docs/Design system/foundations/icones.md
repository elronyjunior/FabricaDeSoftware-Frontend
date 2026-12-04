---
title: Ícones
summary: Material Icons (do Flutter), preferindo a variante arredondada; 22px no menu, 20 nas ferramentas, 16–18 dentro de campos.
order: 70
---

# Ícones

## Biblioteca
O app usa a fonte **Material Icons** que vem com o Flutter (`Icons.*`). O traço preenchido e as pontas arredondadas combinam com o Inter semibold. Também aparece a **Font Awesome** (`FontAwesomeIcons.*`) em algumas telas antigas (editar, excluir, varinha de IA).

**Regra do sistema:** use **Material Icons**, de preferência a variante `_rounded` (`Icons.close_rounded`, `Icons.search_rounded`). A Font Awesome fica só onde já está, até a tela ser revisada (ver [Achados](#/achados/achados)).

## Tamanhos

| Tamanho | Onde |
|---|---|
| 16px | Dentro de etiquetas, chips e no X de avisos |
| 18–20px | Dentro de campos (lupa, calendário, seta) e botões de ferramenta |
| 22px | Itens do menu lateral, ordenar e recarregar (`ferramentaIcone`) |
| 28px+ | Estados vazios e ícone de confirmação |

## Cor
Ícones herdam a cor do texto, ou usam `color.icon.default` (azul-escuro, navegação e ferramentas), `color.icon.muted` (auxiliares dentro de campos) e `color.icon.accent` (destaque raro).

## Ícones em uso

```preview Menu lateral (Icons.*, filled)
<div class="row" style="gap:22px;color:var(--color-icon-default)">
<span class="stack" style="align-items:center;gap:4px"><span class="mi lg">account_tree</span><small>Projetos</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi lg">groups</span><small>Equipe</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi lg">file_copy</span><small>Relatórios</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi lg">manage_accounts</span><small>Usuários</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi lg">how_to_reg</span><small>Clientes</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi lg">memory</span><small>Tecnologias</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi lg">inventory_2</span><small>Recursos</small></span>
</div>
```

```preview Ações e ferramentas (Icons.*_rounded)
<div class="row" style="gap:22px;color:var(--color-icon-default)">
<span class="stack" style="align-items:center;gap:4px"><span class="mi-r">add</span><small>Criar</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-r">search</span><small>Buscar</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-r">tune</span><small>Filtrar</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-r">refresh</span><small>Recarregar</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-o">edit</span><small>Editar</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-o">delete</span><small>Excluir</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-r">close</span><small>Fechar</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-r">help_outline</span><small>Ajuda</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-r">keyboard_arrow_down</span><small>Abrir lista</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-o">calendar_today</span><small>Data</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi">auto_awesome</span><small>IA</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-r">dark_mode</span><small>Tema</small></span>
<span class="stack" style="align-items:center;gap:4px"><span class="mi-r">logout</span><small>Sair</small></span>
</div>
```

## Ícone sozinho ou com texto
- **Sozinho** só quando o significado é universal: fechar, buscar, recarregar, ordenar, menu. Sempre com `Tooltip` (`_comDica` no menu) e rótulo semântico (`Semantics(label:)` / `tooltip:` no `IconButton`).
- **Com texto** em tudo o que cria, salva ou apaga ("+ Novo projeto", "Excluir").
- O mesmo ícone significa sempre a mesma coisa: `auto_awesome` é IA, `tune` é filtro, `delete` é excluir.

```dont
Usar a lixeira da Font Awesome numa tela e `Icons.delete_outline` em outra para a mesma ação.
```
