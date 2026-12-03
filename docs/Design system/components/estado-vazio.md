---
title: Estado vazio
summary: Frase curta e centralizada no lugar da lista quando não há nada para mostrar; diz se não existe nada ainda ou se a busca não achou.
status: estável
order: 66
code: lib/Widgets/Gestao/pagina_gestao.dart (_mensagem), screens/Relatorio/components/pecas_relatorio.dart (SemDados), screens/Recursos/recursos_do_projeto.dart (_Vazio)
---

# Estado vazio

## O que é
O que aparece no lugar de uma lista, tabela ou gráfico quando não há itens. No app ele tem três formas: **só texto** (a mais comum, nas telas de gestão e na Equipe), **ícone + texto** (painéis de relatório, `SemDados`) e **caixa com ação** (recursos de um projeto, `_Vazio`). A mesma área também mostra o **erro de carregamento**, com "Tentar novamente".

## Quando usar
- A lista carregou e **não tem nenhum item cadastrado**: "Nenhum cliente cadastrado."
- A lista tem itens, mas **a pesquisa ou o filtro não achou nada**: "Nenhum cliente encontrado. Ajuste a pesquisa ou o filtro."
- Um gráfico ou tabela de relatório ficou **sem dados no filtro atual**.
- Um bloco dentro de um painel ainda não tem nada e existe **um próximo passo claro** ("Vincular recurso").

## Quando não usar
- Enquanto os dados ainda estão chegando: use [Carregamento](#/componentes/carregamento).
- Para um erro de uma ação (salvar, excluir): use [Aviso](#/componentes/aviso).
- Para um campo sem valor dentro de um cadastro ("Sem descrição", "Sem cliente"): é só o texto do valor, sem este componente.

## Exemplo

```preview Só texto: nada cadastrado × nada encontrado
<div class="row" style="align-items:stretch">
<div class="panel" style="flex:1;min-width:240px"><div class="empty empty--plain" role="status">Nenhum cliente cadastrado.</div></div>
<div class="panel" style="flex:1;min-width:240px"><div class="empty empty--plain" role="status">Nenhum cliente encontrado. Ajuste a pesquisa ou o filtro.</div></div>
</div>
```

```preview Com ícone (relatório) e em caixa com ação (recursos do projeto)
<div class="row" style="align-items:stretch">
<div class="panel" style="flex:1;min-width:240px"><div class="panel__head">Testes por status</div><div class="empty empty--compact" role="status"><span class="mi-o lg empty__glyph" aria-hidden="true">insights</span>Nenhum teste no filtro atual.</div></div>
<div style="flex:1;min-width:280px"><div class="empty empty--boxed" role="status"><span class="mi-o xl empty__glyph" aria-hidden="true">inventory_2</span><div class="empty__title">Este projeto ainda não usa nenhum recurso</div><div class="empty__desc">Vincule um recurso já cadastrado ou cadastre um novo.</div><button class="btn btn--secondary"><span class="mi-r sm">add_link</span>Vincular recurso</button></div></div>
</div>
```

```preview Erro de carregamento (mesma área)
<div class="panel" style="max-width:520px"><div class="empty-error" role="alert"><span>Não foi possível carregar os clientes: tempo esgotado.</span><button class="link-btn">Tentar novamente</button></div></div>
```

## Anatomia
1. **Texto** (todas as formas): Inter 13–14px, `text.muted`, centralizado na área da lista.
2. **Ícone** (opcional): contorno, em `icon.muted`. 26px no relatório (`insights_outlined`), 30px na caixa (`inventory_2_outlined`).
3. **Título + descrição** (só na caixa): título 14px semibold `text.default`; descrição 13px `text.muted`.
4. **Ação** (só na caixa): [Botão](#/componentes/botao) secundário com ícone.
5. **Caixa** (só na caixa): borda 1px `border.input`, raio 14px, padding 32 × 20px.

## Variações e tamanhos
| Variação | Quando usar | Exemplo no produto |
|---|---|---|
| Só texto | Listas e tabelas de tela inteira; a ação de criar já está na [Barra de ferramentas](#/componentes/barra-ferramentas) | Projetos, Clientes, Usuários, Tecnologias, Recursos, Equipe |
| Ícone + texto | Painel pequeno (gráfico, tabela de relatório) | Relatórios (`SemDados`, `TabelaRelatorio`) |
| Caixa com ação | Bloco dentro de um painel em que a ação não está à vista | Recursos do projeto (`_Vazio`) |
| Erro | A carga falhou | Mesmas áreas, com "Tentar novamente" |

## Estados
| Estado | Texto |
|---|---|
| Nada cadastrado | "Nenhum(a) {item} cadastrado(a)." |
| Nada encontrado (pesquisa/filtro) | "Nenhum(a) {item} encontrado(a). Ajuste a pesquisa ou o filtro." |
| Sem dados no filtro (relatório) | "Nenhum {item} no filtro atual." / "Sem dados no filtro atual." |
| Erro | "Não foi possível carregar os {itens}: {erro}" + "Tentar novamente" |

## Comportamento
- `PaginaGestao` escolhe o texto sozinho: compara a lista completa com a filtrada. Lista completa vazia = "cadastrado"; só a filtrada vazia = "encontrado". Concorda em gênero com `feminino: true` ("Nenhuma tecnologia cadastrada.").
- Gestão de Projetos usa uma frase só para os dois casos: "Nenhum projeto encontrado. Ajuste os filtros ou crie um novo projeto."
- A barra de ferramentas (pesquisa, filtro, "+ Novo") continua disponível acima do vazio, então a saída está sempre à vista.
- No erro, "Tentar novamente" chama o mesmo recarregar do botão da barra.

## Acessibilidade
- O texto é texto de verdade (lido pelo leitor de tela), não imagem.
- **Falta:** a troca de lista para vazio não é anunciada (sem `Semantics(liveRegion: true)`). Quem pesquisa às cegas não sabe que a busca não achou nada.
- **Contraste:** `text.muted` (`#6E7183`) passa sobre branco (4,8:1), mas fica no limite dentro do painel da tabela (`#F5F6FA`, 4,47:1) e abaixo sobre o degradê da página, onde fica o vazio de Projetos (3,8:1 no tom mais escuro). As telas antigas com `Colors.grey[400]` ficam em 1,9:1. Ver [Achados](#/achados/achados).
- O ícone é decorativo.

## Conteúdo
- Diga **o que** não há e, quando der, **o que fazer**: "Nenhum usuário cadastrado. Cadastre em Gestão de usuários."
- Diferencie "cadastrado" (não existe) de "encontrado" (existe, mas a busca não pegou).
- Frase com ponto final. Sem ilustração, sem humor, sem "Ops!".
- Erro: "Não foi possível carregar…" + o botão "Tentar novamente". Hoje parte das telas escreve "Tentar de novo"; padronize em "Tentar novamente".

## Faça e não faça

```do-preview
<div class="panel" style="max-width:420px"><div class="empty empty--plain">Nenhuma tecnologia encontrada. Ajuste a pesquisa ou o filtro.</div></div>
```

```dont-preview
<div class="panel" style="max-width:420px"><div class="empty empty--plain" style="color:var(--color-border-strong)">Nenhum teste encontrado</div></div>
```

```dont
Mostrar "Nenhum projeto cadastrado." quando o filtro é que escondeu tudo. A pessoa pensa que perdeu os dados.
```

## Tokens usados
`color.text.muted` · `color.text.default` · `color.icon.muted` · `color.border.input` · `color.text.accent` · `radius.button` · `font.size.base` · `font.size.md` · `font.weight.semibold`

## Onde está no produto
- Telas de gestão (Clientes, Usuários, Tecnologias, Recursos): `pagina_gestao.dart`, `_lista` + `_mensagem`.
- Gestão de Projetos: `Gerenciar_projetos.dart`, `_grade`.
- Equipe (projetos e pessoas): `Gerenciar_Equipes_Screen.dart`.
- Relatórios: `pecas_relatorio.dart` (`SemDados`, `TabelaRelatorio.vazio`) e `Relatorio_Screen.dart`.
- Recursos do projeto: `recursos_do_projeto.dart` (`_Vazio`); projetos de um recurso: `Recursos_modal.dart` ("Ainda não está em nenhum projeto.").
- Telas antigas com cinza claro: `Documentos_Projeto_Screen.dart`, `Teste_screen.dart`, `ListaTreinamentosScreen.dart`.
