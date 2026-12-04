---
title: Busca com seleção
summary: Campo de busca com resultados logo abaixo; o que foi escolhido vira etiqueta embaixo do campo. Serve para listas grandes, com um ou vários itens.
status: estável
order: 26
code: lib/Widgets/Modal_de_criacao/components/idv_formulario.dart (BuscaSelecaoIdv, _Marcador)
---

# Busca com seleção

## O que é
Um campo no visual dos campos da IDV que, ao receber foco, abre uma lista de resultados **dentro do formulário** (não flutua por cima). Cada linha tem uma [Caixa de seleção](#/componentes/checkbox); o que fica marcado aparece em etiquetas abaixo do campo, cada uma com um X para remover. No código é `BuscaSelecaoIdv`. Foi feito para listas que podem ter centenas ou milhares de itens (pessoas, tecnologias, clientes): só aparecem os resultados da busca.

## Quando usar
- Escolher **vários** itens de uma lista grande: equipe e recursos do Novo projeto, tecnologias, clientes e tipos de projeto nos filtros do Relatório.
- Escolher **um** item de uma lista grande, com `unico: true`: o cliente do projeto, o recurso em "Vincular recurso". A lista fecha ao escolher.
- Quando a pessoa precisa ver o que já escolheu o tempo todo (as etiquetas ficam visíveis).

## Quando não usar
- Lista curta e conhecida (até ~7 itens), um só valor: use [Seleção](#/componentes/selecao).
- Duas a quatro opções curtas que cabem lado a lado: use [Opções](#/componentes/opcoes).
- Filtrar a lista que está na tela: use [Busca](#/componentes/busca).
- Ligar ou desligar uma única coisa: use a [Caixa de seleção](#/componentes/checkbox) sozinha.

## Exemplo

```preview Fechado: nada escolhido e com escolhas
<div class="stack" style="max-width:460px">
<div class="bsel"><label class="bsel__field"><span class="mi-r">search</span><input placeholder="Pesquisar cliente" aria-label="Pesquisar cliente"></label><p class="bsel__empty">Todos os clientes.</p></div>
<div class="bsel"><label class="bsel__field"><span class="mi-r">search</span><input placeholder="Pesquisar cliente" aria-label="Pesquisar cliente"></label>
<div class="bsel__chosen"><span class="bsel__tag">Mercado Bom<button aria-label="Remover Mercado Bom"><span class="mi-r">close</span></button></span><span class="bsel__tag">Padaria Central<button aria-label="Remover Padaria Central"><span class="mi-r">close</span></button></span></div></div>
</div>
```

```preview Aberto: resultados agrupados, com detalhe e rodapé
<div class="bsel is-open" style="max-width:460px">
<label class="bsel__field"><span class="mi-r">search</span><input value="re" aria-label="Pesquisar recurso ou tipo"><button class="icon-btn icon-btn--muted" aria-label="Fechar lista"><span class="mi-r sm">close</span></button></label>
<div class="bsel__list" role="listbox" aria-multiselectable="true">
<div class="bsel__group">Banco de dados · 2</div>
<div class="bsel__row is-selected" role="option" aria-selected="true"><span class="marcador is-checked"><span class="mi-r">check</span></span><span class="bsel__name">PostgreSQL gerenciado</span><span class="bsel__detail">Banco de dados</span></div>
<div class="bsel__row" role="option" aria-selected="false"><span class="marcador"></span><span class="bsel__name">Redis</span><span class="bsel__detail">Banco de dados</span></div>
<div class="bsel__group">Hospedagem · 1</div>
<div class="bsel__row" role="option" aria-selected="false"><span class="marcador"></span><span class="bsel__name">Servidor de homologação</span><span class="bsel__detail">Hospedagem</span></div>
<div class="bsel__foot">Mostrando 40 de 126. Continue digitando para refinar.</div>
</div>
<div class="bsel__chosen"><span class="bsel__tag">PostgreSQL gerenciado <small>Banco de dados</small><button aria-label="Remover PostgreSQL gerenciado"><span class="mi-r">close</span></button></span></div>
</div>
```

```preview Com avatar (equipe) e avisos da lista
<div class="stack" style="max-width:460px">
<div class="bsel is-open"><label class="bsel__field"><span class="mi-r">search</span><input placeholder="Pesquisar pessoa" aria-label="Pesquisar pessoa"><button class="icon-btn icon-btn--muted" aria-label="Fechar lista"><span class="mi-r sm">close</span></button></label>
<div class="bsel__list"><div class="bsel__row is-selected"><span class="marcador is-checked"><span class="mi-r">check</span></span><span class="bsel__avatar">A</span><span class="bsel__name">Ana Souza</span><span class="bsel__detail">Gerente</span></div>
<div class="bsel__row"><span class="marcador"></span><span class="bsel__avatar">B</span><span class="bsel__name">Bruno Lima</span><span class="bsel__detail">Contribuidor</span></div>
<div class="bsel__foot">1.240 cadastrados. Digite um nome para encontrar mais rápido.</div></div>
<div class="bsel__chosen"><span class="bsel__tag bsel__tag--avatar"><span class="bsel__avatar bsel__avatar--sm">A</span>Ana Souza <small>Gerente</small><button aria-label="Remover Ana Souza"><span class="mi-r">close</span></button></span></div></div>
<div class="bsel__notice">Nenhum resultado para "zzz".</div>
<div class="bsel__notice">Nenhum usuário cadastrado em Gestão de usuários.</div>
</div>
```

## Anatomia
1. **Campo**: 46px de altura, fundo `bg.field`, borda 1px `border.input`, raio 12px (`radius.control`). Lupa (`search_rounded`, 20px, `icon.muted`) à esquerda.
2. **Botão fechar** (só com a lista aberta): X 18px, dica "Fechar lista".
3. **Lista de resultados**: abaixo do campo (8px), fundo branco (`bg.panel`), borda `border.input`, raio 12px, altura máxima 300px com rolagem. Sem sombra.
4. **Cabeçalho de grupo** (com `grupo`): "NOME · 3", 11px bold em caixa alta, `text.muted`. "Outros" vai sempre por último.
5. **Linha**: [Caixa de seleção](#/componentes/checkbox) 20px + (avatar opcional) + nome 14px medium + detalhe 13px `text.muted` à direita. Marcada: fundo `bg.selected`.
6. **Rodapé**: faixa `bg.field` com texto 12px quando a lista foi cortada.
7. **Etiquetas escolhidas**: fundo `bg.selected`, raio 10px, nome 13px semibold, detalhe 12px, X 15px. Nome longo vira "…" (a etiqueta nunca passa da largura do campo).
8. **Texto sem escolha**: 13px `text.muted` ("Nada selecionado ainda." por padrão).

## Variações e tamanhos
| Variação | Parâmetro | Quando usar |
|---|---|---|
| Vários itens | padrão | Equipe, recursos, tecnologias, filtros do Relatório |
| Um item só | `unico: true` | Cliente do projeto, recurso a vincular; fecha ao escolher |
| Agrupada | `grupo` | Itens com categoria (tecnologias por categoria, recursos por tipo) |
| Com avatar | `comAvatar: true` | Pessoas (inicial em círculo azul-escuro) |
| Lista tudo ao focar | `listarSemBusca: true` | Listas médias em que ver tudo ajuda (tecnologias, recursos a vincular) |

## Estados
| Estado | Como aparece |
|---|---|
| Fechado, vazio | Campo + texto "nada selecionado" |
| Fechado, com escolhas | Campo + etiquetas |
| Aberto | Borda do campo em **azul-escuro** (não laranja), X à direita, lista abaixo |
| Sugestões (sem digitar) | Primeiros 8 itens + rodapé "N cadastrados. Digite um nome…" |
| Resultados | Até 40 itens + rodapé "Mostrando 40 de N…" quando há mais |
| Sem resultado | Caixa "Nenhum resultado para "termo"." |
| Lista vazia | Caixa com `textoVazio` ("Nenhum cliente cadastrado.") |
| Hover na linha | Fundo navy 4% |

## Comportamento
- **Abre ao focar** e, depois de ~200ms, rola o formulário até a lista aparecer inteira (`Scrollable.ensureVisible`, 280ms).
- A busca não diferencia maiúsculas e procura no nome, no detalhe e no grupo ("bd" encontra recursos do tipo "BD"). **Diferencia acentos**: "joao" não encontra "João".
- Clicar numa linha marca/desmarca e devolve o foco ao campo, para continuar escolhendo. Com `unico`, limpa a busca e fecha.
- **Enter** marca o primeiro resultado ainda não marcado.
- Fecha ao clicar fora (`TapRegion`) ou no X; o X também limpa o texto.
- Abre e fecha com animação de altura (180ms, `easeOut`).
- O componente não guarda a seleção: quem usa passa `marcado` e trata `aoAlternar`.

## Acessibilidade
- O campo é um `TextField` com foco de teclado, mas **as linhas da lista não recebem foco por Tab nem por setas**: pelo teclado só dá para escolher o primeiro resultado com Enter. Ver [Achados](#/achados/achados).
- As linhas são `InkWell` sem `Semantics`: leitores de tela não anunciam "marcado/desmarcado" nem a quantidade de resultados.
- O X das etiquetas é um `InkWell` de ~21px, sem rótulo acessível e abaixo do alvo mínimo de 24px.
- O X do campo tem dica ("Fechar lista"), que vira rótulo acessível.
- O estado aberto é indicado só pela cor da borda (azul-escuro), diferente do foco laranja dos outros campos.

## Conteúdo
- `hintBusca` diz o que se procura e por onde: "Pesquisar cliente ou CNPJ", "Pesquisar recurso ou tipo".
- `textoNenhumSelecionado` explica o efeito de não escolher: em filtros, "Todos os clientes."; em formulários, "Ninguém na equipe ainda.".
- `textoVazio` diz onde cadastrar quando dá: "Nenhum usuário cadastrado em Gestão de usuários."

## Faça e não faça

```do-preview
<div class="bsel" style="max-width:420px"><label class="bsel__field"><span class="mi-r">search</span><input placeholder="Pesquisar tipo" aria-label="Pesquisar tipo"></label><p class="bsel__empty">Todos os tipos.</p></div>
```

```dont-preview
<div class="bsel" style="max-width:420px"><label class="bsel__field"><span class="mi-r">search</span><input placeholder="Pesquisar" aria-label="Pesquisar"></label><p class="bsel__empty">Nada selecionado ainda.</p></div>
```

```do
Num filtro, dizer o que acontece sem escolha ("Todos os clientes.") e nomear o que se pesquisa no placeholder.
```

```dont
Usar a busca com seleção para três opções fixas (Baixa, Média, Alta): mostre-as direto como chips do [Filtro](#/componentes/filtro) ou [Opções](#/componentes/opcoes).
```

## Tokens usados
`color.bg.field` · `color.bg.panel` · `color.bg.selected` · `color.bg.subtle` · `color.bg.brand` · `color.border.input` · `color.border.control` · `color.icon.default` · `color.icon.muted` · `color.text.default` · `color.text.muted` · `color.text.onBrand` · `radius.control` · `radius.md` · `font.size.base` · `font.size.md` · `font.size.sm` · `font.size.xs` · `font.weight.medium` · `font.weight.semibold` · `font.weight.bold`

## Onde está no produto
- Novo projeto › Configuração inicial: Cliente (`unico`) e Tecnologias utilizadas (agrupada, `listarSemBusca`).
- Novo projeto › Alocação de recursos: Equipe do projeto (`comAvatar`) e Recursos (agrupada por tipo).
- Recursos do projeto › Vincular recurso (`unico`, `listarSemBusca`).
- Relatório › Filtros: Clientes e Tipo de projeto.
- Código: `BuscaSelecaoIdv` em `idv_formulario.dart`; usos em `Configuracao_Inicial_Projeto_step.dart`, `Alocacao_Recursos_step.dart`, `recursos_do_projeto.dart`, `filtros_relatorio.dart`.
