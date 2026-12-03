---
title: Busca
summary: Pílula de 30px no centro da barra de ferramentas que filtra a lista enquanto a pessoa digita, sem diferenciar acentos.
status: estável
order: 24
code: lib/Widgets/Gestao/pagina_gestao.dart (CampoPesquisaGestao)
---

# Busca

## O que é
O campo que filtra a lista da tela pelo nome (projetos, clientes, usuários, tecnologias, recursos). É uma pílula com contorno azul-escuro e lupa, que fica **no centro** da [Barra de ferramentas](#/componentes/barra-ferramentas). No código é `CampoPesquisaGestao`. Dentro de listas de seleção existe uma versão menor, `BuscaIdv`, usada pela [Busca com seleção](#/componentes/busca-selecao).

## Quando usar
- Telas de gestão com lista ou grade de itens.
- Relatórios, para achar um projeto na tabela.

## Quando não usar
- Para preencher um dado num formulário: use [Campo de texto](#/componentes/campo-texto).
- Para filtrar por atributos (status, cliente, tipo, período): use o [Filtro](#/componentes/filtro).
- Para escolher itens de uma lista longa dentro de um painel: use [Busca com seleção](#/componentes/busca-selecao).

## Exemplo

```preview Vazio e com texto
<div class="stack" style="max-width:420px">
<label class="search"><span class="mi-r" style="font-size:18px" aria-hidden="true">search</span><input type="search" placeholder="Pesquisa" aria-label="Pesquisar projetos"></label>
<label class="search" style="border-color:var(--color-border-focus);box-shadow:0 0 0 .5px var(--color-border-focus)"><span class="mi-r" style="font-size:18px" aria-hidden="true">search</span><input type="search" value="estoque" aria-label="Pesquisar projetos"></label>
</div>
```

```preview Na barra de ferramentas
<div class="toolbar" style="justify-content:space-between">
<span class="toolbar__title" style="font-size:var(--text-3xl)">Gestão de clientes</span>
<label class="search" style="max-width:300px"><span class="mi-r" style="font-size:18px" aria-hidden="true">search</span><input type="search" placeholder="Pesquisa" aria-label="Pesquisar clientes"></label>
<button class="btn btn--primary btn--header"><span class="mi-r">add</span>Novo cliente</button>
</div>
```

## Anatomia
1. **Contêiner**: 30px de altura (`size.toolbar`), raio de pílula, sem fundo, borda 1px azul-escuro (`icon.default`).
2. **Lupa**: `Icons.search`, 18px, azul-escuro.
3. **Texto**: Inter 15px; o placeholder "Pesquisa" usa a mesma cor do texto.

## Estados
| Estado | Como aparece |
|---|---|
| Normal | Borda azul-escuro 1px |
| Foco | Borda laranja 1,5px (`border.focus`) |
| Com texto | A lista já está filtrada |
| Sem resultados | A lista mostra o [Estado vazio](#/componentes/estado-vazio) |

## Comportamento
- Filtra a cada tecla, sem botão "buscar".
- Não diferencia maiúsculas nem acentos ("joao" encontra "João").
- Limite de 80 caracteres.
- Largura máxima de 397px, centralizada entre o título e as ferramentas da direita.

## Acessibilidade
- Hoje o campo não tem rótulo acessível: o "Pesquisa" é só placeholder. Adicione `Semantics(label: 'Pesquisar projetos')`.
- Não há botão para limpar; `Esc` também não limpa. Ver [Achados](#/achados/achados).
- O total de resultados não é anunciado para leitores de tela.

## Conteúdo
- Placeholder atual: "Pesquisa". Melhor dizer o que se busca: "Buscar projeto", "Buscar cliente por nome ou CNPJ".

## Faça e não faça

```do
Manter a busca no centro da barra, sempre no mesmo lugar em todas as telas de gestão.
```

```dont
Pôr a busca à esquerda do filtro numa tela e à direita em outra: na tela de Relatórios elas já estiveram invertidas.
```

## Tokens usados
`size.toolbar` · `radius.pill` · `color.icon.default` · `color.border.focus` · `color.text.default` · `font.size.lg`

## Onde está no produto
- Gestão de Projetos, Clientes, Usuários, Tecnologias, Recursos; Relatórios.
- Código: `CampoPesquisaGestao` em `pagina_gestao.dart`; `BuscaIdv` em `idv_formulario.dart`.
