---
title: Campo de texto
summary: Caixa clara com rótulo em cima, borda fina e foco laranja; o erro aparece embaixo da caixa.
status: estável
order: 20
code: lib/Widgets/Modal_de_criacao/components/painel_idv.dart (CampoIdv, RotuloIdv, decoracaoCampoIdv)
---

# Campo de texto

## O que é
Onde a pessoa digita um dado: nome do projeto, CNPJ, e-mail, valor. É formado por um **rótulo** acima (`RotuloIdv`), a **caixa** (`TextFormField` com `decoracaoCampoIdv`) e, quando há problema, uma **mensagem de erro** embaixo. `CampoIdv` junta os três.

## Quando usar
- Dados livres e curtos dentro de um [Painel lateral](#/componentes/painel-lateral).
- Com `linhas > 1`, para descrições e observações (área de texto).

## Quando não usar
- Para escolher de uma lista conhecida (tipo de recurso, nível de usuário): use [Seleção](#/componentes/selecao).
- Para escolher vários itens de uma lista grande (clientes): use [Busca com seleção](#/componentes/busca-selecao).
- Para datas: use [Período](#/componentes/periodo).
- Para filtrar uma lista na tela: use [Busca](#/componentes/busca).

## Exemplo

```preview Estados
<div class="stack" style="max-width:460px">
<label class="field"><span class="field__label">Nome do projeto <span class="field__req">*</span></span><input class="input" placeholder="Ex.: Sistema de estoque"></label>
<label class="field"><span class="field__label">E-mail</span><input class="input" value="contato@mercadobom.com.br"></label>
<label class="field"><span class="field__label">CNPJ <span class="field__req">*</span></span><input class="input" aria-invalid="true" aria-describedby="e1" value="12.345"><span class="field__error" id="e1">Informe um CNPJ válido.</span></label>
<label class="field"><span class="field__label">Criado por</span><input class="input" readonly value="Ana Souza"></label>
</div>
```

```preview Dois campos lado a lado (LinhaCamposIdv) e área de texto
<div class="stack" style="max-width:520px">
<div class="fields-row"><label class="field"><span class="field__label">CEP <span class="field__req">*</span></span><input class="input" placeholder="00000-000"></label><label class="field"><span class="field__label">Número</span><input class="input" placeholder="Ex.: 120"></label></div>
<label class="field"><span class="field__label">Descrição <span class="field__help" title="Explique o objetivo do projeto em poucas linhas.">?</span></span><textarea class="textarea" placeholder="O que o sistema precisa fazer?"></textarea></label>
</div>
```

## Anatomia
1. **Rótulo**: Inter 14px semibold, `text.default`. Obrigatório leva `*` laranja (no app, `#FF5F00`; o sistema recomenda `text.accent`, mais escuro). Pode ter o "?" de [Dica](#/componentes/dica).
2. **Caixa**: fundo `bg.field`, borda 1px `border.input`, raio 12px (`radius.control`), padding 15px × 16px.
3. **Placeholder**: `text.muted`, com um exemplo real ("Ex.: 120").
4. **Erro**: 12px, `text.danger`, logo abaixo da caixa.

## Estados
| Estado | Como aparece |
|---|---|
| Normal | Borda `border.input` |
| Foco | Borda laranja 1,5px (`border.focus`) |
| Erro | Borda `border.danger`; com foco, 1,5px |
| Somente leitura | Mesmo visual, sem cursor de edição (modo "ver") |
| Desabilitado | Mesma borda, sem reação |

## Comportamento
- Valida enquanto a pessoa digita, depois do primeiro toque no campo (`AutovalidateMode.onUserInteraction`), e de novo no envio. No envio, o painel leva à [aba](#/componentes/abas) que tem o campo com problema.
- Campo obrigatório vazio mostra "Preencha o campo <rótulo em minúsculas>" (ex.: "Preencha o campo cnpj"). Siglas ficam em minúsculas; ver [Achados](#/achados/achados).
- No modo "ver", campo vazio mostra "Não informado".
- `LinhaCamposIdv` coloca 2 ou 3 campos lado a lado e empilha em telas estreitas.
- Máscaras (CEP, CNPJ, telefone) usam o teclado numérico.

## Acessibilidade
- O rótulo visível também é o rótulo acessível (`labelText`/`Semantics`).
- O erro não é só cor: aparece em texto embaixo do campo.
- **Contraste:** a borda `border.input` (14% de azul-escuro) não chega a 3:1. O campo é reconhecível pelo fundo e pelo rótulo, mas ver [Achados](#/achados/achados).

## Conteúdo
- Rótulo curto, sem dois-pontos: "Nome do projeto", não "Digite o nome do projeto:".
- Erro diz o que fazer: "Informe um CNPJ válido.", não "Campo inválido".

## Faça e não faça

```do
Mostrar um exemplo no placeholder ("Ex.: Sistema de estoque") e manter o rótulo sempre visível.
```

```dont
Usar o placeholder como rótulo: ele some quando a pessoa começa a digitar.
```

## Tokens usados
`color.bg.field` · `color.border.input` · `color.border.focus` · `color.border.danger` · `color.text.default` · `color.text.muted` · `color.text.danger` · `color.text.accent` · `radius.control` · `font.size.base` · `font.size.sm` · `spacing.fieldGap`

## Onde está no produto
- Todos os painéis de criação e edição: projeto, cliente (e aba Endereço), usuário, tecnologia, recurso.
- Código: `CampoIdv`, `RotuloIdv`, `LinhaCamposIdv`, `decoracaoCampoIdv` em `painel_idv.dart`.
