---
title: Título de seção
summary: Título em negrito, com descrição opcional, que separa grupos de campos dentro de um painel lateral.
status: estável
order: 54
code: lib/Widgets/Modal_de_criacao/components/painel_idv.dart (SecaoIdv)
---

# Título de seção

## O que é
O título que divide um formulário longo em grupos: "Dados da empresa", "Contato", "Endereço". No código é `SecaoIdv(titulo, descricao:)`: um texto de 16px bold e, se houver, uma linha de descrição em 13px abaixo. Não tem linha, ícone nem fundo; o agrupamento vem só do espaço.

## Quando usar
- Dentro do [Painel lateral](#/componentes/painel-lateral), quando o formulário tem dois ou mais grupos de campos.
- No painel de filtros do Relatório, acima de cada grupo de opções ("Período", "Status", "Clientes").

## Quando não usar
- Para o título do painel ou da tela: use o cabeçalho do [Painel lateral](#/componentes/painel-lateral) ou o título do [Layout de página](#/componentes/layout-pagina).
- Para o título de um bloco de conteúdo na tela: use o título do [Painel](#/componentes/painel) ou do cartão do [Gráfico](#/componentes/graficos).
- Para dividir conteúdos que a pessoa vê um de cada vez: use [Abas](#/componentes/abas).

## Exemplo

```preview Só título, e título com descrição
<div class="sheet" style="max-width:460px"><div class="sheet__body">
<div><p class="section-title">Dados da empresa</p></div>
<label class="field"><span class="field__label">Razão social <span class="field__req">*</span></span><input class="input" placeholder="Ex.: Mercado Bom Ltda."></label>
<div style="margin-top:6px"><p class="section-title">Localização</p><p class="section-desc">Busque ou marque no mapa para preencher o endereço.</p></div>
<label class="field"><span class="field__label">CEP</span><input class="input" placeholder="00000-000"></label>
</div></div>
```

## Anatomia
1. **Título**: Inter 16px bold, `text.default`.
2. **Descrição** (opcional): 13px regular, `text.muted`, 4px abaixo do título.
3. **Espaço**: 6px acima e 16px abaixo do bloco (além do espaço entre campos do formulário).

## Variações e tamanhos
| Variação | Quando usar |
|---|---|
| Só título | O nome do grupo basta ("Contato", "Acesso") |
| Com descrição | O grupo precisa de uma instrução ou explica a regra ("Período": "Pela data de início de cada projeto.") |

Em "Localização", a descrição some quando o painel está só para leitura (`somenteLeitura`).

## Estados
Não tem estados.

## Comportamento
Nenhum: é texto estático. Não recolhe nem expande o grupo.

## Acessibilidade
- **Não é anunciado como título.** O `Text` não está em `Semantics(header: true)`, então leitores de tela não deixam pular de seção em seção.
- Contraste: 16px bold em `text.default` e 13px em `text.muted` sobre branco passam de 4,5:1.

## Conteúdo
- Substantivo curto, sem dois-pontos e sem ponto final ("Dados pessoais", não "Dados pessoais:").
- Descrição em uma frase completa, com ponto final, no máximo uma linha no painel.

## Faça e não faça

```do
Agrupar por assunto ("Dados da empresa", "Contato", "Endereço") e manter a ordem em que a pessoa tem os dados em mãos.
```

```dont
Criar uma seção para um único campo, ou usar o título de seção como rótulo de campo.
```

## Tokens usados
`color.text.default` · `color.text.muted` · `font.size.xl` · `font.size.md` · `font.weight.bold`

A classe `.section-title` da documentação usa `text.brand` (`#0F1030`); o código usa `StyleProjetos.texto` (`#14142B`, `text.default`). A diferença é quase invisível, mas o certo é `text.default`.

## Onde está no produto
- Painéis de Cliente ("Dados da empresa", "Contato"), Endereço ("Localização", "Endereço"), Usuário ("Dados pessoais", "Acesso"), Treinamento ("Informações gerais", "Período e carga horária"), Recurso ("Recurso", "Uso neste projeto", "Usado nos projetos").
- Filtros do Relatório ("Período", "Status", "Complexidade", "Clientes", "Tipo de projeto").
- Código: `painel_idv.dart` (`SecaoIdv`).
