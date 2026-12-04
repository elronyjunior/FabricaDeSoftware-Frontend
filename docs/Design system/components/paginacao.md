---
title: Paginação
summary: O app não tem páginas numeradas. As listas usam rolagem infinita, com um indicador laranja no fim enquanto entra o próximo lote e o total na barra de ferramentas.
status: estável
order: 74
code: lib/screens/Gerenciar_Projetos/Gerenciar_projetos.dart (_aoRolar, _carregarMais, _lote = 12); lib/Widgets/Gestao/pagina_gestao.dart (_lote = 20, _rodapeCarregando)
---

# Paginação

## O que é
Como uma lista longa é dividida. **No app não existe paginação numerada** ("1 2 3 › Próxima"): desde a v1.3.6 todas as telas de gestão usam **rolagem infinita em lotes**. A lista mostra os primeiros itens e, quando a rolagem chega perto do fim, desenha mais um lote, com um indicador laranja no rodapé enquanto houver mais. O total aparece sempre no contador da [Barra de ferramentas](#/componentes/barra-ferramentas) ("24 projetos encontrados").

> O estilo `StyleProjetos.paginacao` (Inter 18px) ainda existe em `style_projetos.dart`, mas **nenhuma tela o usa**. É sobra da paginação antiga. Ver [Achados](#/achados/achados).

## Quando usar
- Em toda lista ou grade de tela inteira que pode crescer: Projetos (cards), Clientes, Usuários, Tecnologias, Recursos (tabela ou cards).
- Junto com a [Busca](#/componentes/busca) e o [Filtro](#/componentes/filtro): quem procura um item específico pesquisa, não rola.

## Quando não usar
- Em listas curtas dentro de painéis (recursos do projeto, pessoas da Equipe): mostre tudo numa rolagem simples.
- Em tabelas de relatório: elas mostram tudo o que o filtro pegou.
- Quando a pessoa precisa voltar a um ponto exato ou citar "a página 3" (não há caso assim hoje). Aí, sim, uma paginação numerada faria sentido; não há componente pronto para isso.

## Exemplo

```preview Lista rolando: topo esmaecido, lote seguinte carregando
<div class="panel" style="max-width:560px">
  <table class="table"><thead><tr><th>Razão social</th><th>Setor</th><th>Projetos</th></tr></thead></table>
  <div class="infinite is-scrolled" role="region" aria-label="Lista de clientes" tabindex="0">
    <table class="table"><tbody>
      <tr><td>Mercado Bom Ltda.</td><td>Varejo</td><td>3</td></tr>
      <tr><td>Clínica Vida</td><td>Saúde</td><td>1</td></tr>
      <tr><td>Transportes Sul</td><td>Logística</td><td>2</td></tr>
      <tr><td>Escola Aprender</td><td>Educação</td><td>1</td></tr>
      <tr><td>Padaria Central</td><td>Alimentação</td><td>0</td></tr>
      <tr><td>Construtora Alfa</td><td>Construção</td><td>4</td></tr>
    </tbody></table>
    <div class="list-foot" role="status" aria-label="Carregando mais clientes"><span class="spinner spinner--bare spinner--md"></span></div>
  </div>
</div>
```

```preview Fim da lista (sem indicador) e o contador na barra
<div class="stack" style="max-width:560px;gap:10px">
  <div class="row" style="justify-content:flex-end"><button class="tool-btn" aria-label="Recarregar"><span class="mi">refresh</span></button><span class="counter" role="status">24 clientes encontrados</span></div>
  <div class="panel"><table class="table"><tbody><tr><td>Transportes Sul</td><td>Logística</td></tr><tr><td>Zeta Software</td><td>Tecnologia</td></tr></tbody></table><div class="list-foot"></div></div>
</div>
```

## Anatomia
1. **Lista**: a tabela (dentro de um [Painel](#/componentes/painel)) ou a [Grade de cards](#/componentes/grade-cards).
2. **Borda de cima esmaecida**: quando a lista já desceu, os primeiros 28px (tabela) ou 36px (cards de Projetos) somem em degradê, em vez de serem cortados secos pela barra.
3. **Rodapé carregando**: [Carregamento](#/componentes/carregamento) circular laranja, 22px (gestão) ou 24px (Projetos), traço 2, centralizado com 20–28px de espaço em cima e embaixo. Some quando não há mais itens.
4. **Contador**: na barra de ferramentas, "1 projeto encontrado" / "N projetos encontrados" (14px, `text.default`).

## Variações e tamanhos
| Tela | Lote | Indicador |
|---|---|---|
| Gestão de Projetos (cards) | 12 cards | 24px |
| Clientes, Usuários, Tecnologias, Recursos (`PaginaGestao`, tabela ou cards) | 20 itens | 22px |

## Estados
| Estado | Como aparece |
|---|---|
| Primeiro lote | Lista do topo, sem esmaecer |
| Rolando | Borda de cima esmaece (anima em 220ms) |
| Há mais itens | Indicador no rodapé |
| Fim da lista | Rodapé vazio (o espaço continua) |
| Lista curta demais para rolar | Carrega o próximo lote sozinho até encher a tela |

## Comportamento
- **Gatilho**: quando faltam 300px para o fim da rolagem, `_carregarMais` soma um lote (`_quantidade += _lote`).
- **Os dados já estão no app**: a API devolve a lista inteira de uma vez; os lotes só controlam quantos itens são **desenhados**. O indicador do rodapé aparece por um instante, não espera rede.
- **Volta ao topo** (e ao primeiro lote): nas telas `PaginaGestao`, ao pesquisar, ordenar, filtrar ou recarregar. Em Gestão de Projetos, só ao ordenar ou recarregar; pesquisa e filtro mudam a lista sem voltar ao topo nem reiniciar o lote.
- O contador conta o resultado filtrado inteiro, não só o que já foi desenhado.
- Na grade, a área de rolagem é 22px maior para os lados e para cima, para o card ampliado no hover e a sombra não serem cortados.

## Acessibilidade
- A rolagem funciona com roda do mouse, barra de rolagem, teclado (quando a lista tem foco) e toque.
- **Falta:** a chegada de novos itens não é anunciada, e o indicador não tem `semanticsLabel`.
- **Falta:** não há atalho para "ir ao fim" nem para voltar ao topo; com teclado, chegar ao último cliente de uma lista grande exige rolar tudo. A [Busca](#/componentes/busca) é o caminho recomendado.
- O contador é texto comum; não é anunciado quando muda.

## Conteúdo
- Contador: número + item no plural + "encontrados", concordando em gênero ("12 tecnologias encontradas", "1 cliente encontrado").
- Não escreva "Carregar mais" nem "Ver mais": a lista carrega sozinha.

## Faça e não faça

```do
Mostrar o total na barra de ferramentas e deixar a lista carregar sozinha. A pessoa sabe quantos itens existem sem precisar chegar ao fim.
```

```dont
Trazer de volta números de página ou um botão "Carregar mais" numa tela de gestão. As outras telas não têm, e o padrão do app é rolagem contínua.
```

```dont-preview
<div class="row" style="justify-content:center;gap:6px;font-family:var(--font-sans)"><button class="tool-btn" aria-label="Anterior"><span class="mi-r">chevron_left</span></button><span>1</span><b>2</b><span>3</span><button class="tool-btn" aria-label="Próxima"><span class="mi-r">chevron_right</span></button></div>
```

## Tokens usados
`color.bg.primary` · `color.text.default` · `color.border.subtle` · `color.bg.subtle` · `font.size.base` · `duration.medium`

## Onde está no produto
- Gestão de Projetos: `Gerenciar_projetos.dart` (`_aoRolar`, `_carregarMais`, `_garantirTelaCheia`, `_lote = 12`).
- Clientes, Usuários, Tecnologias, Recursos: `pagina_gestao.dart` (`_lote = 20`, `_rodapeCarregando`, `_tabela`, `_grade`).
- Única "página X de Y" do app: o rodapé do PDF exportado em Relatórios (`exportar_relatorio.dart`), que não é componente de tela.
