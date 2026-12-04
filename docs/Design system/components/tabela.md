---
title: Tabela
summary: Lista de registros num painel único, com cabeçalho cinza-azulado, divisórias entre as linhas, hover suave e ações de ícone no fim de cada linha.
status: estável
order: 42
code: lib/Widgets/Gestao/pagina_gestao.dart (PaginaGestao modo tabela, _LinhaGestao, _Acao, ColunaGestao, AcoesGestao, TextoCelula)
---

# Tabela

## O que é
O modo tabela da `PaginaGestao`, a tela-padrão de gestão (Clientes, Usuários, Recursos). As colunas são declaradas com `ColunaGestao(título, flex, alinhamento)`, cada tela entrega as células de uma linha e a última coluna, **Ações**, é desenhada pelo próprio componente a partir de `AcoesGestao(aoVer, aoEditar, aoExcluir)`.

Tudo fica dentro de um [Painel](#/componentes/painel): o cabeçalho no topo, as linhas separadas por divisórias. Não é um `DataTable` do Flutter: são `Row`s com `Expanded(flex)`, então as larguras são proporcionais e não há rolagem horizontal.

Há uma segunda tabela, mais simples, nos cartões do Relatório (`TabelaRelatorio`): sem fundo no cabeçalho, sem hover e sem ações. Ela está documentada em [Gráficos](#/componentes/graficos).

## Quando usar
- Para listar cadastros com vários atributos curtos que a pessoa compara linha a linha (nome, e-mail, telefone, tipo).
- Quando cada registro tem as ações ver, editar e excluir.

## Quando não usar
- Para itens com muito texto ou imagem, ou que a pessoa reconhece visualmente: use a [Grade de cards](#/componentes/grade-cards) (`PaginaGestao` com `card:`), como em Tecnologias e Projetos.
- Para poucos números de resumo: use [Indicador](#/componentes/indicador).
- Para uma lista de apoio dentro de outra tela (pessoas, projetos da equipe): use um [Painel](#/componentes/painel) com linhas simples.

## Exemplo

```preview Usuários (passe o mouse nas linhas)
<div class="canvas">
<div class="panel">
<table class="table table--gestao">
<colgroup><col style="width:27%"><col style="width:27%"><col style="width:20%"><col style="width:13%"><col style="width:13%"></colgroup>
<thead><tr><th>Nome de usuário</th><th>E-mail</th><th>Telefone</th><th class="is-center">Tipo de conta</th><th class="is-center">Ações</th></tr></thead>
<tbody>
<tr><td><span class="person"><span class="avatar avatar--36 avatar--g1">AS</span>Ana Souza</span></td><td>ana@fabrica.dev</td><td>(41) 99876-1234</td><td class="is-center"><span class="tag tag--pill tag--navy">Administrador</span></td><td class="is-center"><span class="row-actions"><button aria-label="Ver" title="Ver"><span class="mi">visibility</span></button><button aria-label="Editar" title="Editar"><span class="mi">edit</span></button><button class="is-danger" aria-label="Excluir" title="Excluir"><span class="mi">delete</span></button></span></td></tr>
<tr><td><span class="person"><span class="avatar avatar--36 avatar--g4">BL</span>Bruno Lima</span></td><td>bruno@fabrica.dev</td><td class="is-muted">—</td><td class="is-center"><span class="tag tag--pill tag--c3">Master</span></td><td class="is-center"><span class="row-actions"><button aria-label="Ver" title="Ver"><span class="mi">visibility</span></button><button aria-label="Editar" title="Editar"><span class="mi">edit</span></button><button class="is-danger" aria-label="Excluir" title="Excluir"><span class="mi">delete</span></button></span></td></tr>
<tr><td><span class="person"><span class="avatar avatar--36 avatar--g2">CD</span>Carla Dias</span></td><td>carla@fabrica.dev</td><td>(41) 98765-4321</td><td class="is-center"><span class="tag tag--pill tag--c4">Usuário</span></td><td class="is-center"><span class="row-actions"><button aria-label="Ver" title="Ver"><span class="mi">visibility</span></button><button aria-label="Editar" title="Editar"><span class="mi">edit</span></button><button class="is-danger" aria-label="Excluir" title="Excluir"><span class="mi">delete</span></button></span></td></tr>
</tbody>
</table>
<div class="table-foot"><span class="spinner spinner--sm" role="status" aria-label="Carregando mais"></span></div>
</div>
</div>
```

```preview Estados da lista: carregando, vazio, sem resultado e erro
<div class="canvas"><div class="row" style="align-items:stretch">
<div class="panel" style="flex:1;min-width:200px"><table class="table table--gestao"><thead><tr><th>Razão social</th></tr></thead></table><div class="table-foot" style="padding:36px"><span class="spinner" role="status" aria-label="Carregando"></span></div></div>
<div class="panel" style="flex:1;min-width:200px"><table class="table table--gestao"><thead><tr><th>Razão social</th></tr></thead></table><p class="empty" style="padding:28px 16px">Nenhum cliente cadastrado.</p></div>
<div class="panel" style="flex:1;min-width:200px"><table class="table table--gestao"><thead><tr><th>Razão social</th></tr></thead></table><p class="empty" style="padding:28px 16px">Nenhum cliente encontrado. Ajuste a pesquisa ou o filtro.</p></div>
<div class="panel" style="flex:1;min-width:200px"><table class="table table--gestao"><thead><tr><th>Razão social</th></tr></thead></table><div class="empty" style="padding:28px 16px">Não foi possível carregar os clientes: tempo esgotado<button class="btn btn--secondary btn--compact" style="border:0;color:var(--color-text-accent)">Tentar novamente</button></div></div>
</div></div>
```

## Anatomia
1. **Painel**: `StyleProjetos.painel()`, ocupa a altura restante da tela; a rolagem é interna.
2. **Cabeçalho**: fundo `bg.subtle` (`#ECEEF5`), recuo 20×12px, Inter 12px semibold em `text.default`, sem caixa-alta.
3. **Linha**: fundo `bg.surface`, recuo 20×12px, divisória inferior 1px `border.subtle`.
4. **Células**: `TextoCelula` (13px, `text.default`; `secundario: true` usa `text.muted`, como no "—" de campo vazio), [Avatar](#/componentes/avatar) com nome (`NomeComAvatar`) ou [Etiqueta](#/componentes/etiqueta).
5. **Ações**: ícones Material de 20px (`visibility`, `edit`, `delete`), azul-escuro; o de excluir em vermelho. Cada um com dica (tooltip).
6. **Rodapé de carregamento**: indicador circular laranja de 22px enquanto houver mais linhas para trazer.

## Variações e tamanhos
| Variação | Onde | Diferença |
|---|---|---|
| Gestão (`PaginaGestao`) | Clientes, Usuários, Recursos | Cabeçalho com fundo, hover, ações por linha, rolagem infinita |
| Relatório (`TabelaRelatorio`) | Cartões do Relatório | Cabeçalho sem fundo em `text.muted`, linha 4px de recuo lateral, sem hover nem ações; ver [Gráficos](#/componentes/graficos) |

As larguras vêm do `flex` de cada coluna (ex.: Usuários 4/4/3/2/2). Colunas de etiqueta, contagem e ações costumam ser centralizadas (`alinhamento: Alignment.center`).

## Estados
| Estado | Como aparece |
|---|---|
| Linha normal | Fundo `bg.surface` |
| Linha em hover | Fundo `#ECEEF6` (azul-escuro bem claro, nunca branco), transição de 120ms |
| Ação em hover/toque | Ripple circular de raio 16px do `InkResponse` |
| Carregando (primeira vez) | Indicador laranja centralizado no painel |
| Carregando mais | Indicador de 22px no fim da lista |
| Vazio | "Nenhum cliente cadastrado." centralizado, 14px `text.muted` |
| Sem resultado | "Nenhum cliente encontrado. Ajuste a pesquisa ou o filtro." |
| Erro | Mensagem + botão de texto laranja "Tentar novamente" |

## Comportamento
- **Rolagem infinita**, sem [Paginação](#/componentes/paginacao): entram 20 linhas por vez; quando faltam 300px para o fim, carrega o próximo lote. Se a lista for curta demais para rolar, carrega o próximo lote sozinha.
- Ao rolar, as linhas esmaecem nos 28px de cima (220ms), sob o cabeçalho fixo.
- Busca, filtro e ordenação ficam na [Barra de ferramentas](#/componentes/barra-ferramentas) acima do painel. A busca ignora maiúsculas e acentos; qualquer mudança volta a lista ao topo e ao primeiro lote.
- A linha em si **não é clicável**: só as ações. Ver, editar e excluir abrem o diálogo da tela no modo correspondente; a exclusão passa por esse diálogo antes de apagar.
- As ações só aparecem se a tela passar o callback (Recursos, por exemplo, decide quais mostrar).

## Acessibilidade
- **Não há semântica de tabela.** As linhas são `Row`s; leitores de tela leem célula por célula, sem cabeçalho de coluna associado. Nenhum `Semantics` é usado no componente.
- As ações têm `Tooltip`, que o Flutter também expõe como rótulo acessível ("Ver", "Editar", "Excluir"), mas o rótulo não diz **de quem** ("Editar Ana Souza").
- A área de toque das ações é de cerca de 30×28px, abaixo dos 44px recomendados.
- O foco por teclado nas ações usa o realce padrão do Material, não o anel laranja do resto da IDV.
- O hover só existe para mouse; não há realce da linha quando o foco está numa ação dela.

## Conteúdo
- Cabeçalhos curtos, com só a primeira letra maiúscula ("Nome de usuário", "Tipo de conta").
- Campo vazio: "—" em `text.muted`, nunca a célula em branco.
- Contagens no singular e no plural certos ("1 projeto", "3 projetos").

## Faça e não faça

```do
Manter a tabela num painel só, com divisórias entre as linhas e o hover num tom levemente azulado.
```

```dont
Dar a cada linha a própria sombra ou deixar o hover branco: as sombras viram faixas e o branco "some" com o fundo do painel.
```

```dont
Colocar mais de três ações por linha ou ações sem dica; ações secundárias vão para o diálogo de ver/editar.
```

## Tokens usados
`color.bg.surface` · `color.bg.subtle` · `color.border.subtle` · `color.text.default` · `color.text.muted` · `color.icon.default` · `color.text.danger` · `color.bg.primary` (indicador) · `radius.panel` · `shadow.panel` · `font.size.sm` · `font.size.md` · `font.weight.semibold`

O hover `#ECEEF6` e o vermelho do excluir `#D62A1E` não têm token semântico próprio; aqui usamos `bg.subtle` e `text.danger`, os mais próximos.

## Onde está no produto
- Gestão de Clientes (`screens/Clientes/Clientes.dart`), Usuários (`screens/Usuarios/usuarios.dart`) e Recursos (`screens/Recursos/Recursos.dart`).
- Código: `Widgets/Gestao/pagina_gestao.dart` (`PaginaGestao`, `_LinhaGestao`, `_Acao`, `TextoCelula`).
