---
title: Estados de dados
summary: Carregando, vazio, erro e sem resultados aparecem no lugar da lista, centralizados, com uma frase que diz o que houve e, no erro, "Tentar novamente".
order: 50
---

# Estados de dados

## Problema
Toda lista e todo painel dependem do back-end. Enquanto os dados não chegam, quando a busca não acha nada ou quando o servidor está fora, a área da lista não pode ficar em branco: a pessoa não sabe se deve esperar, cadastrar algo ou tentar de novo.

## Solução
Os estados ocupam **o mesmo lugar da lista**: dentro do painel da tabela, logo abaixo do cabeçalho, ou na área da grade. O cabeçalho da tela e a barra de ferramentas continuam visíveis, para a pessoa poder recarregar, limpar a busca ou criar um item.

A `PaginaGestao` decide nesta ordem:

| # | Estado | Quando | Como aparece |
|---|---|---|---|
| 1 | **Carregando** | Carregando e ainda sem nenhum item | [Indicador](#/componentes/carregamento) circular laranja, centralizado |
| 2 | **Erro** | O carregamento falhou | "Não foi possível carregar os clientes: {motivo}" + botão de texto "Tentar novamente" |
| 3 | **Vazio** | Nenhum item cadastrado | "Nenhum cliente cadastrado." |
| 4 | **Sem resultados** | Há itens, mas a busca ou o filtro não deixou nenhum | "Nenhum cliente encontrado. Ajuste a pesquisa ou o filtro." |
| — | **Carregando mais** | Rolagem infinita com mais itens para mostrar | Indicador pequeno (22px) no rodapé da lista |

- **Recarregar com dados na tela** não troca a lista pelo indicador: os itens continuam e são substituídos quando chegam.
- As frases concordam com o item: "Nenhuma tecnologia cadastrada." (`feminino: true`).
- O texto é 14px, `text.muted`, centralizado. O "Tentar novamente" é um botão de texto laranja que chama o mesmo recarregar da barra.
- **Dentro de um painel lateral**, uma parte que ainda carrega (ex.: o endereço do cliente) mostra o indicador laranja centralizado com 40px de respiro, só naquela aba.
- **Dentro de um campo de seleção**, o vazio é uma frase curta do próprio componente: "Nada cadastrado.", "Nada selecionado ainda.", "Todos os clientes." (ver [Busca com seleção](#/componentes/busca-selecao)).
- **No relatório**, cada painel sem dados diz o filtro: "Nenhum teste no filtro atual.".

```preview Os quatro estados no painel da lista
<div class="row" style="align-items:stretch">
<div class="panel" style="width:260px"><table class="table"><thead><tr><th>Razão social</th></tr></thead></table><div class="empty" style="padding:48px 24px"><span class="spinner" role="status" aria-label="Carregando clientes"></span></div></div>
<div class="panel" style="width:260px"><table class="table"><thead><tr><th>Razão social</th></tr></thead></table><div class="empty"><span>Não foi possível carregar os clientes: tempo de conexão esgotado.</span><button class="pd-link">Tentar novamente</button></div></div>
<div class="panel" style="width:260px"><table class="table"><thead><tr><th>Razão social</th></tr></thead></table><div class="empty"><span>Nenhum cliente cadastrado.</span></div></div>
<div class="panel" style="width:260px"><table class="table"><thead><tr><th>Razão social</th></tr></thead></table><div class="empty"><span>Nenhum cliente encontrado. Ajuste a pesquisa ou o filtro.</span></div></div>
</div>
```

```preview Erro no Relatório: título, motivo e nova tentativa
<div class="canvas" style="max-width:520px"><div class="empty"><span class="empty__title" style="font-size:var(--text-xl)">Não foi possível carregar os relatórios.</span><span>Failed to fetch</span><button class="pd-link">Tentar de novo</button></div></div>
```

## Variações
| Variação | Diferença | Onde |
|---|---|---|
| Projetos | Erro com ícone vermelho de 48px acima da frase; vazio diz "Nenhum projeto encontrado. Ajuste os filtros ou crie um novo projeto."; hoje o indicador substitui os cards a cada recarregar (foge da regra acima) | Projetos |
| Relatório | Erro com título + motivo em linhas separadas e "Tentar de novo"; vazio por painel ("… no filtro atual") | Relatórios |
| Aba que carrega | Indicador só dentro da aba, o resto do painel funciona | Cliente › Endereço |
| Ação em andamento | O próprio botão mostra o carregamento (ver [Formulários](#/padroes/formularios)) | Salvar, Excluir, Exportar PDF |

O [Estado vazio](#/componentes/estado-vazio) com ícone e título existe no sistema para telas que precisam explicar mais; as listas de gestão hoje usam só a frase.

## Onde aparece no produto
- `lib/Widgets/Gestao/pagina_gestao.dart` (`_lista`, `_mensagem`, `_rodapeCarregando`): Clientes, Usuários, Recursos, Tecnologias.
- `lib/screens/Gerenciar_Projetos/Gerenciar_projetos.dart` (`_grade`): Projetos.
- `lib/screens/Relatorio/Relatorio_Screen.dart` (`_corpo`): Relatórios.
- `lib/screens/Clientes/components/Cliente_modal.dart` (aba Endereço carregando).

## Erros comuns

```dont
Usar a mesma frase para "não há nada cadastrado" e "a busca não achou nada". No segundo caso a pessoa precisa saber que é a pesquisa ou o filtro que esconde os itens.
```

```dont
Trocar a lista inteira pelo indicador a cada recarregar. Com dados na tela, mantenha os itens até os novos chegarem.
```

```dont
Mostrar o erro sem saída. Todo erro de carregamento tem "Tentar novamente" ali mesmo.
```

```dont
Esconder a barra de ferramentas no estado vazio ou sem resultados: é por ela que a pessoa limpa a busca, ajusta o filtro ou recarrega.
```
