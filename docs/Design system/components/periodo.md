---
title: Período
summary: Campo que abre um calendário no próprio formulário; o primeiro clique marca o início, o segundo marca o fim, e o texto mostra quantos dias são.
status: estável
order: 30
code: lib/Widgets/Modal_de_criacao/components/idv_formulario.dart (PeriodoIdv, CalendarioDiaIdv, formatarDataIdv)
---

# Período

## O que é
Um campo no visual dos campos da IDV que, ao ser clicado, abre um calendário **abaixo dele, dentro do formulário** (não é um diálogo). Início e fim são escolhidos no mesmo calendário: o primeiro clique marca o início, o segundo marca o fim e fecha. O texto do campo mostra "10/11/2026 → 14/11/2026 · 5 dias". No código é `PeriodoIdv`. Para uma data só existe o irmão `CalendarioDiaIdv`, usado no [Filtro](#/componentes/filtro) de projetos.

## Quando usar
- Datas de início e fim de alguma coisa: período do projeto, período de uso de um recurso, período personalizado do Relatório.
- Quando ver os dias no calendário ajuda (fins de semana, duração).

## Quando não usar
- Uma data só (prazo, "conclusão até"): use o calendário de um dia (`CalendarioDiaIdv`), descrito em Variações, abaixo.
- Períodos prontos ("30 dias", "12 meses"): ofereça chips no [Filtro](#/componentes/filtro) e abra o Período só em "Personalizado", como no Relatório.
- Data de nascimento ou datas muito distantes: o calendário só anda mês a mês; um [Campo de texto](#/componentes/campo-texto) com máscara é mais rápido.

## Exemplo

```preview Campo: vazio, só início e período completo
<div class="stack" style="max-width:520px">
<div class="periodo"><div class="periodo__field is-empty" role="button" tabindex="0"><span class="mi-r periodo__cal">calendar_month</span><span class="periodo__txt">Selecione o início e o fim</span><span class="mi-r periodo__chev">keyboard_arrow_down</span></div></div>
<div class="periodo"><div class="periodo__field" role="button" tabindex="0"><span class="mi-r periodo__cal">calendar_month</span><span class="periodo__txt">17/11/2026  →  selecione o fim</span><span class="mi-r periodo__chev">keyboard_arrow_down</span></div></div>
<div class="periodo"><div class="periodo__field" role="button" tabindex="0"><span class="mi-r periodo__cal">calendar_month</span><span class="periodo__txt">10/11/2026  →  14/11/2026   ·   5 dias</span><span class="mi-r periodo__chev">keyboard_arrow_down</span></div></div>
</div>
```

```preview Aberto, largo (dois meses): período marcado e hoje com anel laranja
<div class="periodo is-open" style="max-width:640px">
<div class="periodo__field" role="button" tabindex="0" aria-expanded="true"><span class="mi-r periodo__cal">calendar_month</span><span class="periodo__txt">10/11/2026  →  14/11/2026   ·   5 dias</span><span class="mi-r periodo__chev">keyboard_arrow_up</span></div>
<div class="cal">
<div class="cal__head"><button class="icon-btn" aria-label="Mês anterior"><span class="mi-r">chevron_left</span></button><span class="cal__title">Novembro 2026</span><span class="cal__title">Dezembro 2026</span><button class="icon-btn" aria-label="Próximo mês"><span class="mi-r">chevron_right</span></button></div>
<div class="cal__months"><div class="cal__grid"><span class="cal__wd">D</span><span class="cal__wd">S</span><span class="cal__wd">T</span><span class="cal__wd">Q</span><span class="cal__wd">Q</span><span class="cal__wd">S</span><span class="cal__wd">S</span><div class="cal__day"><span>1</span></div><div class="cal__day"><span>2</span></div><div class="cal__day"><span>3</span></div><div class="cal__day"><span>4</span></div><div class="cal__day"><span>5</span></div><div class="cal__day"><span>6</span></div><div class="cal__day"><span>7</span></div><div class="cal__day"><span>8</span></div><div class="cal__day"><span>9</span></div><div class="cal__day is-edge is-start"><span>10</span></div><div class="cal__day is-mid"><span>11</span></div><div class="cal__day is-mid"><span>12</span></div><div class="cal__day is-mid"><span>13</span></div><div class="cal__day is-edge is-end"><span>14</span></div><div class="cal__day"><span>15</span></div><div class="cal__day"><span>16</span></div><div class="cal__day"><span>17</span></div><div class="cal__day"><span>18</span></div><div class="cal__day"><span>19</span></div><div class="cal__day"><span>20</span></div><div class="cal__day"><span>21</span></div><div class="cal__day"><span>22</span></div><div class="cal__day is-today"><span>23</span></div><div class="cal__day"><span>24</span></div><div class="cal__day"><span>25</span></div><div class="cal__day"><span>26</span></div><div class="cal__day"><span>27</span></div><div class="cal__day"><span>28</span></div><div class="cal__day"><span>29</span></div><div class="cal__day"><span>30</span></div></div><div class="cal__grid"><span class="cal__wd">D</span><span class="cal__wd">S</span><span class="cal__wd">T</span><span class="cal__wd">Q</span><span class="cal__wd">Q</span><span class="cal__wd">S</span><span class="cal__wd">S</span><span></span><span></span><div class="cal__day"><span>1</span></div><div class="cal__day"><span>2</span></div><div class="cal__day"><span>3</span></div><div class="cal__day"><span>4</span></div><div class="cal__day"><span>5</span></div><div class="cal__day"><span>6</span></div><div class="cal__day"><span>7</span></div><div class="cal__day"><span>8</span></div><div class="cal__day"><span>9</span></div><div class="cal__day"><span>10</span></div><div class="cal__day"><span>11</span></div><div class="cal__day"><span>12</span></div><div class="cal__day"><span>13</span></div><div class="cal__day"><span>14</span></div><div class="cal__day"><span>15</span></div><div class="cal__day"><span>16</span></div><div class="cal__day"><span>17</span></div><div class="cal__day"><span>18</span></div><div class="cal__day"><span>19</span></div><div class="cal__day"><span>20</span></div><div class="cal__day"><span>21</span></div><div class="cal__day"><span>22</span></div><div class="cal__day"><span>23</span></div><div class="cal__day"><span>24</span></div><div class="cal__day"><span>25</span></div><div class="cal__day"><span>26</span></div><div class="cal__day"><span>27</span></div><div class="cal__day"><span>28</span></div><div class="cal__day"><span>29</span></div><div class="cal__day"><span>30</span></div><div class="cal__day"><span>31</span></div></div></div>
<div class="cal__foot"><span>Clique em outro dia para recomeçar.</span><button class="link-btn">Limpar</button></div>
</div></div>
```

```preview Aberto, estreito (um mês): esperando o fim
<div class="periodo is-open" style="max-width:420px">
<div class="periodo__field" role="button" tabindex="0" aria-expanded="true"><span class="mi-r periodo__cal">calendar_month</span><span class="periodo__txt">17/11/2026  →  selecione o fim</span><span class="mi-r periodo__chev">keyboard_arrow_up</span></div>
<div class="cal">
<div class="cal__head"><button class="icon-btn" aria-label="Mês anterior"><span class="mi-r">chevron_left</span></button><span class="cal__title">Novembro 2026</span><button class="icon-btn" aria-label="Próximo mês"><span class="mi-r">chevron_right</span></button></div>
<div class="cal__grid"><span class="cal__wd">D</span><span class="cal__wd">S</span><span class="cal__wd">T</span><span class="cal__wd">Q</span><span class="cal__wd">Q</span><span class="cal__wd">S</span><span class="cal__wd">S</span><div class="cal__day"><span>1</span></div><div class="cal__day"><span>2</span></div><div class="cal__day"><span>3</span></div><div class="cal__day"><span>4</span></div><div class="cal__day"><span>5</span></div><div class="cal__day"><span>6</span></div><div class="cal__day"><span>7</span></div><div class="cal__day"><span>8</span></div><div class="cal__day"><span>9</span></div><div class="cal__day"><span>10</span></div><div class="cal__day"><span>11</span></div><div class="cal__day"><span>12</span></div><div class="cal__day"><span>13</span></div><div class="cal__day"><span>14</span></div><div class="cal__day"><span>15</span></div><div class="cal__day"><span>16</span></div><div class="cal__day is-edge"><span>17</span></div><div class="cal__day"><span>18</span></div><div class="cal__day"><span>19</span></div><div class="cal__day"><span>20</span></div><div class="cal__day"><span>21</span></div><div class="cal__day"><span>22</span></div><div class="cal__day is-today"><span>23</span></div><div class="cal__day"><span>24</span></div><div class="cal__day"><span>25</span></div><div class="cal__day"><span>26</span></div><div class="cal__day"><span>27</span></div><div class="cal__day"><span>28</span></div><div class="cal__day"><span>29</span></div><div class="cal__day"><span>30</span></div></div>
<div class="cal__foot"><span>Agora clique no dia de término.</span><button class="link-btn">Limpar</button></div>
</div></div>
```

## Anatomia
1. **Campo**: 50px de altura, fundo `bg.field`, borda 1px `border.input`, raio 12px (`radius.control`), padding 16px.
2. **Ícone de calendário** (`calendar_month_rounded`, 20px): `icon.muted` vazio, `icon.default` (azul-escuro) preenchido.
3. **Texto**: 14px; placeholder "Selecione o início e o fim" em `text.muted`.
4. **Seta**: `keyboard_arrow_down`/`up`, `icon.muted`.
5. **Calendário**: 10px abaixo do campo, fundo branco, borda `border.input`, raio 14px, sem sombra.
6. **Cabeçalho**: setas de mês (`chevron_left`/`right`) e "Novembro 2026" em 14px semibold. Com largura ≥ 560px mostra **dois meses** lado a lado.
7. **Dias da semana**: D S T Q Q S S, 12px semibold `text.muted`. A semana começa no domingo.
8. **Dia**: círculo de 34px, 13px medium. Início e fim: fundo azul-escuro, texto branco bold. Entre eles: faixa contínua `bg.selected`. Hoje: anel laranja 1,5px (`border.focus`).
9. **Rodapé**: instrução do próximo passo (12px `text.muted`) e "Limpar" quando há início.

## Variações e tamanhos
| Variação | Componente | Quando usar |
|---|---|---|
| Período, um mês | `PeriodoIdv` em largura < 560px | Painéis estreitos (Vincular recurso) |
| Período, dois meses | `PeriodoIdv` em largura ≥ 560px | Novo projeto › Planejamento |
| Data única | `CalendarioDiaIdv` | "Conclusão até" no filtro de projetos. Raio 18px, mês em 15px, sem campo próprio (quem usa fornece o gatilho) e botão "Limpar data" |

## Estados
| Estado | Como aparece |
|---|---|
| Vazio | Ícone e texto `text.muted` |
| Só início | "17/11/2026 → selecione o fim"; ao passar o mouse, a faixa acompanha o cursor até o dia apontado |
| Completo | "10/11/2026 → 14/11/2026 · 5 dias" (conta os dois dias) |
| Aberto | Borda do campo em **azul-escuro**, seta para cima |
| Hoje | Anel laranja, desde que não seja início nem fim |
| Erro | Não existe no componente; a validação (ex.: período obrigatório) fica com a tela |

## Comportamento
- Clicar no campo abre/fecha (animação de altura 200ms, `easeOut`). O calendário abre no mês do início, ou no mês atual.
- Primeiro clique: marca o início. Segundo clique num dia igual ou depois: marca o fim **e fecha**. Clique num dia antes do início: recomeça a partir dele. Com período completo, qualquer clique recomeça.
- Início e fim podem ser o mesmo dia (1 dia).
- "Limpar" zera os dois sem fechar.
- Não há data mínima nem máxima: dá para escolher datas passadas.
- O texto usa `formatarDataIdv` (dd/mm/aaaa) e a seta "→".
- `CalendarioDiaIdv`: um clique escolhe; quem usa decide fechar (o filtro de projetos fecha ao escolher).

## Acessibilidade
- O campo e os dias são `GestureDetector`: **não recebem foco por Tab nem respondem a Enter/Espaço/setas**. Só as setas de mês (`IconButton`) são focáveis. Pelo teclado não dá para escolher um período. Ver [Achados](#/achados/achados).
- Os dias não têm `Semantics`: o leitor de tela lê só o número ("10"), sem mês, sem "início"/"fim" e sem "hoje".
- As setas de mês não têm dica nem rótulo ("Mês anterior"/"Próximo mês" foram colocados só no exemplo desta página).
- O rodapé diz em texto o próximo passo, o que ajuda quem não percebe a faixa colorida.
- A faixa do período (`bg.selected`, navy 8%) tem pouco contraste com o branco; início e fim são reconhecíveis pelo círculo azul-escuro.

## Conteúdo
- Placeholder diz as duas ações: "Selecione o início e o fim".
- O rodapé guia passo a passo: "Clique no dia de início." → "Agora clique no dia de término." → "Clique em outro dia para recomeçar."
- Mostrar a duração ("5 dias") evita contas de cabeça.

## Faça e não faça

```do
Dar um rótulo ao campo com `RotuloIdv` ("Período do projeto *", "Período de uso *"): o componente não tem rótulo próprio.
```

```dont
Usar dois Períodos (um para "Início" e outro para "Fim"): o mesmo calendário marca os dois e mostra a faixa entre eles.
```

## Tokens usados
`color.bg.field` · `color.bg.panel` · `color.bg.brand` · `color.bg.selected` · `color.border.input` · `color.border.focus` · `color.icon.default` · `color.icon.muted` · `color.text.default` · `color.text.muted` · `color.text.onBrand` · `radius.control` · `radius.button` · `radius.panel` · `font.size.base` · `font.size.md` · `font.size.sm` · `font.weight.medium` · `font.weight.semibold` · `font.weight.bold`

## Onde está no produto
- Novo projeto › Planejamento e orçamento: "Período do projeto".
- Recursos do projeto › Vincular recurso: "Período de uso".
- Relatório › Filtros: aparece ao escolher o chip "Personalizado".
- Gerenciar projetos › Filtro: "Data: conclusão até" (`CalendarioDiaIdv`).
- Código: `PeriodoIdv` e `CalendarioDiaIdv` em `idv_formulario.dart`; usos em `Planejamento_Orcamento_step.dart`, `recursos_do_projeto.dart`, `filtros_relatorio.dart` e `Gerenciar_Projetos/components/filtro.dart`.
