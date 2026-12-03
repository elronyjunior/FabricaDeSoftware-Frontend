---
title: Opções
summary: Duas a quatro escolhas lado a lado num trilho no visual do campo; a escolhida fica azul-escuro. Uma é sempre a ativa.
status: estável
order: 28
code: lib/Widgets/Modal_de_criacao/components/idv_formulario.dart (OpcoesIdv)
---

# Opções

## O que é
Um controle segmentado: todas as opções aparecem de uma vez, lado a lado, dentro de uma caixa com o mesmo fundo e borda do [Campo de texto](#/componentes/campo-texto). A opção escolhida ganha fundo azul-escuro e texto branco. No código é `OpcoesIdv<T>`, genérico: recebe a lista de opções, o valor atual e uma função de rótulo.

## Quando usar
- Escolher **um** valor entre 2 a 4 opções curtas que a pessoa precisa comparar: "Por hora · Por mês · Valor único", "Texto · Diagrama Mermaid".
- Quando a escolha muda os campos seguintes na hora (o rótulo "Valor por hora (cada)" muda para "Valor por mês (cada)").
- Quando sempre há um valor escolhido (não existe "nenhum").

## Quando não usar
- Mais de 4 opções ou rótulos longos: use [Seleção](#/componentes/selecao).
- Pode escolher vários: use os chips do [Filtro](#/componentes/filtro) ou a [Busca com seleção](#/componentes/busca-selecao).
- Trocar de conteúdo/seção da tela ou do painel: use [Abas](#/componentes/abas). Abas mudam o que se vê; opções mudam um dado.
- Ligar/desligar uma coisa: use [Caixa de seleção](#/componentes/checkbox).

## Exemplo

```preview Cobrança do recurso e formato do documento
<div class="stack" style="max-width:460px">
<div class="field"><span class="field__label" id="lb-cob">Como é cobrado</span>
<div class="opcoes" role="radiogroup" aria-labelledby="lb-cob"><button class="opcoes__opt" role="radio" aria-checked="true">Por hora</button><button class="opcoes__opt" role="radio" aria-checked="false">Por mês</button><button class="opcoes__opt" role="radio" aria-checked="false">Valor único</button></div></div>
<div class="field"><span class="field__label" id="lb-fmt">Formato</span>
<div class="opcoes" role="radiogroup" aria-labelledby="lb-fmt"><button class="opcoes__opt" role="radio" aria-checked="false">Texto</button><button class="opcoes__opt" role="radio" aria-checked="true">Diagrama Mermaid</button></div></div>
</div>
```

```preview A escolha muda o campo seguinte
<div class="stack" style="max-width:460px">
<div class="opcoes" role="radiogroup" aria-label="Como é cobrado"><button class="opcoes__opt" role="radio" aria-checked="false">Por hora</button><button class="opcoes__opt" role="radio" aria-checked="true">Por mês</button><button class="opcoes__opt" role="radio" aria-checked="false">Valor único</button></div>
<div class="fields-row"><label class="field"><span class="field__label">Quantidade</span><input class="input" value="2"></label><label class="field"><span class="field__label">Valor por mês (cada)</span><input class="input" placeholder="R$ 0,00"></label></div>
</div>
```

## Anatomia
1. **Trilho**: 46px de altura, padding 4px, fundo `bg.field`, borda 1px `border.input`, raio 12px (`radius.control`). É a mesma caixa dos campos.
2. **Opção**: divide a largura igualmente (`Expanded`), raio 9px, texto Inter 13px semibold `text.muted`.
3. **Opção escolhida**: fundo `bg.brand` (azul-escuro), texto branco.
4. **Rótulo do grupo**: fica fora do componente, com [`RotuloIdv`](#/componentes/campo-texto) acima.

## Variações e tamanhos
| Variação | Quando usar |
|---|---|
| 2 opções | Escolha binária com nomes (Texto / Diagrama Mermaid) |
| 3 opções | Cobrança: Por hora / Por mês / Valor único |
| 4 opções | Limite prático; acima disso, use [Seleção](#/componentes/selecao) |

Há um só tamanho (46px). O texto **encolhe** para caber (`FittedBox`) em vez de cortar com "…".

## Estados
| Estado | Como aparece |
|---|---|
| Não escolhida | Texto `text.muted`, fundo transparente |
| Escolhida | Fundo azul-escuro, texto branco |
| Hover | Só o cursor de mão; sem mudança de cor |
| Foco (teclado) | **Não existe**: as opções não recebem foco |
| Desabilitado | Não existe no componente |

## Comportamento
- Clique numa opção chama `aoMudar` com o valor; quem usa guarda o estado.
- A troca anima a cor (150ms).
- Não há opção vazia: o componente sempre recebe um `valor`.

## Acessibilidade
- Cada opção é um `GestureDetector`: **não recebe foco por Tab, não responde a Enter/Espaço/setas e não é anunciada** como botão de opção. Pelo teclado não dá para trocar a cobrança. Ver [Achados](#/achados/achados).
- O que se espera (e o exemplo desta página mostra): `role="radiogroup"` com rótulo, cada opção `role="radio"` com `aria-checked`, setas para mudar e anel de foco laranja.
- O texto escolhido (branco sobre azul-escuro) tem contraste alto; o não escolhido (`text.muted` sobre `bg.field`) passa de 4,5:1.
- Como o texto encolhe para caber, em telas estreitas pode ficar menor que 13px.

## Conteúdo
- Rótulos de 1 a 2 palavras, no mesmo formato: "Por hora · Por mês · Valor único".
- A ordem segue a frequência de uso ou a ordem natural (hora → mês → único).

## Faça e não faça

```do-preview
<div class="opcoes" style="max-width:420px" role="radiogroup" aria-label="Prioridade"><button class="opcoes__opt" role="radio" aria-checked="false">Baixa</button><button class="opcoes__opt" role="radio" aria-checked="true">Média</button><button class="opcoes__opt" role="radio" aria-checked="false">Alta</button></div>
```

```dont-preview
<div class="opcoes" style="max-width:420px" role="radiogroup" aria-label="Setor"><button class="opcoes__opt" role="radio" aria-checked="true">Varejo</button><button class="opcoes__opt" role="radio" aria-checked="false">Indústria</button><button class="opcoes__opt" role="radio" aria-checked="false">Serviços</button><button class="opcoes__opt" role="radio" aria-checked="false">Agro</button><button class="opcoes__opt" role="radio" aria-checked="false">Saúde</button><button class="opcoes__opt" role="radio" aria-checked="false">Educação</button></div>
```

```dont
Usar Opções como abas para trocar o conteúdo de um painel: para isso existem as [Abas](#/componentes/abas), com trilho `bg.track`.
```

## Tokens usados
`color.bg.field` · `color.border.input` · `color.bg.brand` · `color.text.onBrand` · `color.text.muted` · `color.border.focus` · `radius.control` · `font.size.md` · `font.weight.semibold` · `duration.fast`

## Onde está no produto
- Recursos do projeto › Vincular recurso: "Como é cobrado" (Por hora / Por mês / Valor único).
- Documentos › Criar documento: "Formato" (Texto / Diagrama Mermaid).
- Código: `OpcoesIdv` em `idv_formulario.dart`; usos em `screens/Recursos/recursos_do_projeto.dart` e `screens/Documento/Criar_Doc_Modal.dart`.
