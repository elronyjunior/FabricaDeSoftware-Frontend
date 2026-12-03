---
title: Seleção
summary: Caixa com seta que abre uma lista de opções fixas; mesmo visual do campo de texto.
status: estável
order: 22
code: lib/Widgets/Modal_de_criacao/components/idv_formulario.dart (SelecaoIdv)
---

# Seleção

## O que é
Um campo que abre uma lista para escolher **uma** opção conhecida: tipo de recurso, nível do usuário, cliente do projeto. Tem a mesma caixa do [Campo de texto](#/componentes/campo-texto) e uma seta à direita. No código é `SelecaoIdv<T>`, sobre o `DropdownButton` do Flutter.

## Quando usar
- Lista fechada e curta (até ~15 opções): nível do usuário (Usuário, Master, Administrador), tipo de recurso.
- Quando os valores vêm do banco como enum e não podem ser digitados livremente.

## Quando não usar
- Lista longa ou que cresce (clientes, pessoas): use [Busca com seleção](#/componentes/busca-selecao).
- Duas a quatro opções que cabem na tela: use [Opções](#/componentes/opcoes), que mostra todas de uma vez.
- Valor livre: use [Campo de texto](#/componentes/campo-texto).

## Exemplo

```preview Fechada, preenchida e aberta
<div class="stack" style="max-width:420px">
<label class="field"><span class="field__label">Nível <span class="field__req">*</span></span><div class="select is-placeholder" role="combobox" aria-expanded="false" tabindex="0">Selecione o nível<span class="mi-r ico">keyboard_arrow_down</span></div></label>
<label class="field"><span class="field__label">Tipo de recurso</span><div class="select" role="combobox" aria-expanded="false" tabindex="0">Servidor<span class="mi-r ico">keyboard_arrow_down</span></div></label>
<div class="field"><span class="field__label">Nível</span><div class="select is-open" role="combobox" aria-expanded="true" tabindex="0">Master<span class="mi-r ico">keyboard_arrow_up</span></div>
<div class="menu" role="listbox"><div class="menu__item" role="option">Usuário</div><div class="menu__item is-selected" role="option" aria-selected="true">Master</div><div class="menu__item" role="option">Administrador</div></div></div>
</div>
```

## Anatomia
1. **Caixa**: altura 50px, `bg.field`, borda `border.input`, raio 12px.
2. **Valor ou dica**: Inter 14px; a dica ("Selecione…") em `text.muted`.
3. **Seta**: `Icons.keyboard_arrow_down_rounded`, `icon.muted`.
4. **Lista**: fundo branco (`bg.panel`), raio 12px, sombra baixa, altura máxima de 320px com rolagem.

## Estados
| Estado | Como aparece |
|---|---|
| Vazia | Mostra a dica em `text.muted` |
| Preenchida | Mostra o rótulo da opção |
| Aberta | Lista abaixo; opção atual destacada |
| Desabilitada | `aoMudar: null`; seta e texto esmaecidos |
| Erro | Não tem estado de erro próprio; a validação fica no envio (ver [Achados](#/achados/achados)) |

## Comportamento
- Abre com clique, Enter ou Espaço; setas navegam; Enter escolhe; Esc fecha (comportamento do `DropdownButton`).
- O valor mostrado vem de `rotulo(item)`; o enviado ao back-end é o valor do enum (`USUARIO`, `MASTER`, `ADMINISTRADOR`).

## Acessibilidade
- O `DropdownButton` é focável e anunciado como botão com o valor atual.
- O rótulo visível fica num `RotuloIdv` separado; associe com `Semantics(label:)` para o leitor de tela ler "Nível, Master".

## Conteúdo
- Dica com verbo: "Selecione o nível", "Escolha o tipo".
- Opções em português e com maiúscula só na primeira letra, mesmo que o banco guarde em caixa-alta.

## Faça e não faça

```do
Mostrar "Administrador" e enviar `ADMINISTRADOR`: a pessoa nunca vê o valor técnico.
```

```dont
Usar uma Seleção com 80 clientes: a pessoa precisa rolar e não consegue digitar para achar.
```

## Tokens usados
`color.bg.field` · `color.border.input` · `color.text.default` · `color.text.muted` · `color.icon.muted` · `color.bg.panel` · `color.bg.selected` · `radius.control` · `shadow.overlay`

## Onde está no produto
- Usuário (nível), Recurso (tipo), Novo projeto (cliente, tipo), filtros.
- Código: `SelecaoIdv` em `idv_formulario.dart`.
