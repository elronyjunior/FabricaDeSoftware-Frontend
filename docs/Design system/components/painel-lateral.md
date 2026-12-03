---
title: Painel lateral
summary: Painel branco que desliza da direita para criar, editar ou ver um item, com cabeçalho, abas opcionais e rodapé fixo.
status: estável
order: 84
code: lib/Widgets/Modal_de_criacao/components/painel_idv.dart (PainelIdv); lib/Widgets/Layout_principal/layout_principal.dart (mostrarDialogo, CamadaModal)
---

# Painel lateral

## O que é
O lugar onde **toda criação e edição** acontece: Novo projeto, Novo cliente, usuário, tecnologia, recurso, filtros de relatório. É um painel branco, alto, com cantos de 28px, que entra deslizando da direita sobre um véu escuro. A tela de trás continua visível, então a pessoa não perde o contexto. No código é `PainelIdv`, aberto com `mostrarDialogo`.

Ele substitui os antigos modais centralizados e evita **modal em cima de modal**: quando há mais de um grupo de campos (ex.: dados do cliente e endereço), eles viram [Abas](#/componentes/abas) do mesmo painel.

## Quando usar
- Criar ou editar um registro (formulário com mais de 2 campos).
- Ver os detalhes de um registro em modo somente leitura.
- Filtros com várias opções (Relatórios).

## Quando não usar
- Para confirmar uma ação ("Excluir este cliente?"): use a [Confirmação](#/componentes/confirmacao).
- Para avisar que algo deu certo ou errado: use o [Aviso](#/componentes/aviso).
- Para abrir outro painel por cima deste: transforme o conteúdo em [Abas](#/componentes/abas).

## Exemplo

```preview Painel com abas sobre o véu
<div class="scrim">
<section class="sheet" role="dialog" aria-modal="true" aria-labelledby="t1">
<header class="sheet__head"><span class="sheet__title" id="t1">Novo cliente</span><span class="field__help" title="Cadastre a empresa e o endereço.">?</span><button class="icon-btn icon-btn--muted" aria-label="Fechar"><span class="mi-r">close</span></button></header>
<div class="sheet__tabs"><div class="tabs" role="tablist"><button class="tabs__tab" role="tab" aria-selected="true">Dados da empresa</button><button class="tabs__tab" role="tab" aria-selected="false">Endereço</button></div></div>
<div class="sheet__body">
<div><p class="section-title">Empresa</p><p class="section-desc">Dados que aparecem nos projetos e relatórios.</p></div>
<label class="field"><span class="field__label">Razão social <span class="field__req">*</span></span><input class="input" placeholder="Ex.: Mercado Bom Preço Ltda."></label>
<div class="fields-row"><label class="field"><span class="field__label">CNPJ <span class="field__req">*</span></span><input class="input" placeholder="00.000.000/0000-00"></label><label class="field"><span class="field__label">Telefone</span><input class="input" placeholder="(00) 00000-0000"></label></div>
</div>
<footer class="sheet__foot"><button class="btn btn--secondary">Cancelar</button><button class="btn btn--primary">Criar cliente</button></footer>
</section>
</div>
```

## Anatomia
1. **Véu**: `bg.scrim` (preto 54%) sobre a tela; clicar nele fecha.
2. **Contêiner**: `bg.panel` (branco), largura 600px (640 com abas; nunca maior que a tela − 32px), altura total, raio 28px (`radius.sheet`).
3. **Cabeçalho**: título 22px bold, "?" de [Dica](#/componentes/dica) opcional, X (`Icons.close`, `icon.muted`) à direita. Divisória `border.default` embaixo.
4. **Abas** (opcional): [Abas](#/componentes/abas) fora da rolagem, com 8px de folga branca embaixo.
5. **Corpo**: rola; margem de 28px (`spacing.panelInset`); seções com [Título de seção](#/componentes/secao).
6. **Rodapé**: fixo, botões à direita ([Botão](#/componentes/botao) secundário + principal); ações extras à esquerda.
7. **Avisos**: o painel tem sua própria camada de [Aviso](#/componentes/aviso), no canto superior direito dele.

## Estados
| Estado | Como aparece |
|---|---|
| Criando / editando | Campos editáveis, botão principal "Criar …" / "Salvar" |
| Vendo | Campos somente leitura; rodapé só com "Fechar" (e "Editar") |
| Salvando | Botão principal carregando; X e abas desativados |
| Carregando dados | Indicador no corpo (ex.: endereço do cliente) |

## Comportamento
- Entra da direita em 220ms (`duration.enter`, ease-out-cubic) e sai em 180ms.
- O X, "Cancelar", `Esc` e o clique no véu fecham (`barrierDismissible: true` por padrão em `mostrarDialogo`); enquanto salva, o X fica desativado.
- Ao salvar com erro de validação, o painel leva à aba com o campo errado e mostra um aviso.
- Abas ficam montadas: o que foi digitado numa aba não se perde ao trocar.

## Acessibilidade
- Usa a rota de diálogo do Flutter, que bloqueia a tela de trás para leitores de tela.
- O X tem tooltip "Fechar"; confira que também tem rótulo semântico.
- Nenhum campo recebe `autofocus` ao abrir: quem usa teclado precisa dar Tab até o primeiro campo. Ver [Achados](#/achados/achados).

## Conteúdo
- Título com verbo ou objeto: "Novo projeto", "Editar cliente", "Recursos do projeto".
- Botão principal repete a ação do título: "Criar projeto", "Salvar alterações".

## Faça e não faça

```do
Juntar dados e endereço do cliente em duas abas do mesmo painel.
```

```dont
Abrir um segundo painel ou modal por cima do painel (o antigo "Editar endereço" fazia isso).
```

## Tokens usados
`color.bg.panel` · `color.bg.scrim` · `color.border.default` · `color.icon.muted` · `radius.sheet` · `shadow.overlay` · `spacing.panelInset` · `size.panelWidth` · `duration.enter` · `easing.enter` · `font.size.3xl`

## Onde está no produto
- Novo projeto (assistente com abas), Cliente (abas Dados da empresa / Endereço), Usuário, Tecnologia, Recurso, Recursos do projeto, Filtros de relatório.
- Código: `PainelIdv`, `CamadaModal` e `mostrarDialogo`.
