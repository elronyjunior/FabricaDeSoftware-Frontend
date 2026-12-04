---
title: Card de projeto
summary: Resumo de um projeto na grade: tipo, nome, cliente, status, descrição e equipe; no hover, as ações.
status: estável
order: 41
code: lib/screens/Gerenciar_Projetos/components/Card_Projeto.dart
---

# Card de projeto

## O que é
O bloco que representa um projeto na grade da **Gestão de Projetos**. Mostra o essencial para reconhecer e priorizar o projeto: o tipo (ícone num círculo azul-escuro), o nome, o cliente, a [Etiqueta de status](#/componentes/etiqueta-status), duas linhas de descrição e, no rodapé, a equipe e o tipo. Quando o mouse passa por cima, o tipo dá lugar às ações: fixar, editar e excluir.

## Quando usar
- Na grade da Gestão de Projetos, onde ver vários projetos de uma vez importa mais que comparar colunas.

## Quando não usar
- Para listas que se comparam por colunas (clientes, usuários): use a [Tabela](#/componentes/tabela).
- Para tecnologias: use o [Card de tecnologia](#/componentes/card-tecnologia).
- Para um bloco de conteúdo genérico (gráfico, KPI): use o [Painel](#/componentes/painel) ou o [Indicador](#/componentes/indicador).

## Exemplo

```preview Normal, com hover e fixado
<div class="row" style="align-items:stretch">
<article class="pcard"><div class="pcard__head"><span class="pcard__type"><span class="mi">language</span></span><div class="pcard__names"><div class="pcard__title">Portal do Cliente</div><div class="pcard__client">Mercado Bom Preço</div></div><span class="status status--progress">Em processo</span></div><p class="pcard__desc">Portal para clientes acompanharem pedidos e emitirem segunda via de boletos.</p><div class="pcard__foot"><span class="pcard__faces"><span class="avatar">AS</span><span class="avatar">JL</span><span class="avatar">MR</span></span><span class="pcard__kind">Web</span></div></article>
<article class="pcard is-hover"><div class="pcard__head"><span class="pcard__type"><span class="mi">smartphone</span></span><div class="pcard__names"><div class="pcard__title">App de Entregas</div><div class="pcard__client">Rápido Log</div></div><span class="status status--late">Atrasado</span></div><p class="pcard__desc">Aplicativo para motoristas registrarem entregas com foto e assinatura.</p><div class="pcard__foot"><span class="pcard__faces"><span class="avatar">CF</span><span class="avatar">RB</span></span><span class="pcard__actions"><span class="mi" style="color:var(--color-text-muted)" title="Fixar no topo">push_pin</span><span class="mi-o" style="color:var(--color-icon-default)" title="Editar">edit</span><span class="mi-o" style="color:var(--color-text-danger)" title="Excluir">delete</span></span></div></article>
<article class="pcard"><div class="pcard__head"><span class="pcard__type"><span class="mi">code</span></span><div class="pcard__names"><div class="pcard__title">API de Pagamentos</div><div class="pcard__client">Fintech Alfa</div></div><span class="status status--done">Concluído</span></div><p class="pcard__desc">Integração com gateways de pagamento e conciliação diária.</p><div class="pcard__foot"><span class="pcard__faces"><span class="avatar">PT</span></span><span class="pcard__kind"><span class="mi sm pcard__pin">push_pin</span>API</span></div></article>
</div>
```

## Anatomia
1. **Superfície**: 214px de altura, `bg.surface`, raio 14px (`radius.card`), `shadow.card`. Padding 25/25/18/22.
2. **Ícone do tipo**: círculo de 44px `bg.brand` com ícone branco de 24px (Web `language`, Mobile `smartphone`, API `code`, IA `smart_toy`, Desktop `monitor`, Dados `analytics`, outro `folder_open`).
3. **Nome**: 16px semibold, uma linha com reticências. **Cliente**: 14px `text.muted` ("Cliente não informado" se vazio).
4. **Status**: [Etiqueta de status](#/componentes/etiqueta-status) à direita.
5. **Descrição**: 13px, até 2 linhas ("Sem descrição" se vazio).
6. **Rodapé** (30px): avatares sobrepostos da equipe (24px, anel claro, "+N" se passar do limite) e o tipo; com fixado, um alfinete laranja antes do tipo.

## Estados
| Estado | Como aparece |
|---|---|
| Normal | Tipo no rodapé |
| Hover | Rodapé troca o tipo por fixar/editar/excluir (fade de 160ms, alinhado à direita) |
| Fixado | Alfinete laranja; o card vai para o topo da grade |
| Clique | Abre o visualizador do projeto |

## Acessibilidade
- As ações só aparecem no hover: **não há como chegar a elas pelo teclado** nem em tela de toque. Ver [Achados](#/achados/achados).
- Cada ação tem `Tooltip` ("Fixar no topo", "Editar", "Excluir").
- O status não depende só da cor: o texto da etiqueta diz o status.

## Conteúdo
- Nome do projeto como o cliente conhece; descrição começando pelo que o sistema faz.

## Faça e não faça

```do
Manter todos os cards com a mesma altura e o mesmo fundo, para a grade ficar alinhada sobre o degradê.
```

```dont
Excluir direto pelo ícone de lixeira: sempre abra a [Confirmação](#/componentes/confirmacao).
```

## Tokens usados
`color.bg.surface` · `shadow.card` · `radius.card` · `color.bg.brand` · `color.text.onBrand` · `color.text.default` · `color.text.muted` · `color.text.danger` · `color.icon.accent` · `font.size.xl` · `font.size.base` · `font.size.md`

## Onde está no produto
- Gestão de Projetos (grade, [Grade de cards](#/componentes/grade-cards)).
- Código: `Card_Projeto.dart`; estilos em `StyleProjetos` (`cardTitulo`, `cardCliente`, `cardDescricao`, `cardRodape`, `superficie()`).
