---
title: Mapa de endereço
summary: Busca por endereço ou CEP e um mapa do OpenStreetMap; marcar um ponto preenche os campos do endereço, conferidos no ViaCEP.
status: estável
order: 34
code: lib/screens/Clientes/components/mapa_endereco.dart (MapaEndereco, EnderecoDoMapa) · endereco_modal.dart (FormularioEndereco)
---

# Mapa de endereço

## O que é
Uma ajuda para preencher endereço: um campo de busca ("Buscar endereço ou CEP"), um mapa de 280px e uma linha de instrução. Buscar ou clicar no mapa marca o lugar com um pino laranja e **preenche sozinho** CEP, logradouro, número, bairro, cidade, UF e país nos [Campos de texto](#/componentes/campo-texto) logo abaixo. No código é `MapaEndereco`, montado por `FormularioEndereco` na aba Endereço do painel do cliente.

Usa só serviços públicos sem chave: mapa e busca do **OpenStreetMap/Nominatim**, e conferência de CEP, rua e bairro no **ViaCEP** (dados dos Correios, mais certos que os do mapa). **O ponto marcado não é salvo**: ele só preenche os campos.

## Quando usar
- Cadastro ou edição de endereço de cliente, quando a pessoa sabe o lugar mas não o CEP, ou sabe o CEP e quer conferir no mapa.
- No modo "ver", para mostrar o local aproximado do endereço.

## Quando não usar
- Só para digitar o CEP: um [Campo de texto](#/componentes/campo-texto) basta (os campos continuam editáveis abaixo do mapa).
- Endereços fora do Brasil: a busca é limitada a `countrycodes=br` e o ViaCEP é brasileiro.
- Como a única forma de preencher: os campos de texto continuam sendo a fonte do que é salvo.

## Exemplo

```preview Editar: busca, mapa com ponto marcado e campos preenchidos
<div class="stack" style="max-width:520px">
<div><p class="section-title">Localização</p><p class="section-desc">Busque ou marque no mapa para preencher o endereço.</p></div>
<div class="input-icon"><span class="mi-r">search</span><input class="input" value="Av. Paulista, 1000" aria-label="Buscar endereço ou CEP"><button class="icon-btn" aria-label="Buscar no mapa"><span class="mi-r">arrow_forward</span></button></div>
<div><div class="mapa" role="img" aria-label="Mapa com o ponto marcado"><span class="mi-r mapa__pin">location_on</span><span class="mapa__attr">OpenStreetMap</span></div>
<p class="mapa-msg">Clique no mapa para marcar o local. Os campos abaixo são preenchidos sozinhos (confira o número e o CEP).</p></div>
<p class="section-title">Endereço</p>
<div class="fields-row"><label class="field"><span class="field__label">CEP <span class="field__req">*</span></span><input class="input" value="01310-100"></label><label class="field"><span class="field__label">Número</span><input class="input" value="1000"></label></div>
<label class="field"><span class="field__label">Logradouro <span class="field__req">*</span></span><input class="input" value="Avenida Paulista"></label>
</div>
```

```preview Buscando e com erro
<div class="stack" style="max-width:520px">
<div><div class="mapa" style="height:160px"><span class="mapa__load"><span class="spinner spinner--sm" role="status" aria-label="Buscando"></span></span><span class="mapa__attr">OpenStreetMap</span></div>
<p class="mapa-msg">Clique no mapa para marcar o local. Os campos abaixo são preenchidos sozinhos (confira o número e o CEP).</p></div>
<div><div class="mapa" style="height:160px"><span class="mapa__attr">OpenStreetMap</span></div>
<p class="mapa-msg is-error" role="alert">CEP 99999-999 não encontrado.</p></div>
</div>
```

```preview Somente leitura (modo ver)
<div style="max-width:520px"><div class="mapa" style="height:200px"><span class="mi-r mapa__pin">location_on</span><span class="mapa__attr">OpenStreetMap</span></div><p class="mapa-msg">Local aproximado do endereço.</p></div>
```

## Anatomia
1. **Busca** (some no modo ver): campo da IDV (`decoracaoCampoIdv`) com lupa à esquerda e botão de seta (`arrow_forward_rounded`, azul-escuro, dica "Buscar no mapa") à direita.
2. **Mapa**: 280px de altura, raio 12px (`radius.control`), borda `border.input`. Começa no centro do Brasil (zoom 4); zoom de 3 a 19; não gira.
3. **Pino**: `location_on_rounded` 44px, laranja (`icon.accent`), com a ponta no ponto marcado.
4. **Carregando**: caixa branca de raio 10px com indicador laranja de 18px, no canto superior direito do mapa.
5. **Atribuição**: "OpenStreetMap" no canto do mapa (exigida pela licença).
6. **Mensagem**: 12px, `text.muted`; em erro, `text.danger`.

## Variações e tamanhos
| Variação | Parâmetro | Comportamento |
|---|---|---|
| Editar | padrão | Busca visível; clicar no mapa marca e preenche |
| Ver | `somenteLeitura: true` | Sem busca; clique não marca; dá para arrastar e dar zoom; mensagem "Local aproximado do endereço." |

## Estados
| Estado | Como aparece |
|---|---|
| Inicial | Brasil inteiro; se já há endereço, centraliza nele (sem mexer nos campos) |
| Buscando | Indicador no canto do mapa; botão de seta desativado |
| Ponto marcado | Pino laranja, zoom 17 |
| Erro | Mensagem vermelha no lugar da instrução: "CEP … não encontrado.", "Nenhum lugar encontrado para "…".", "Nenhum endereço encontrado nesse ponto.", "Não foi possível buscar: …" |

## Comportamento
- **Busca por CEP** (8 dígitos, só números/ponto/hífen): consulta o ViaCEP, preenche os campos e então move o mapa para a rua.
- **Busca por texto**: Nominatim (1 resultado, Brasil). Um número digitado depois de vírgula ou "nº" ("Av. Três de Março, 1317") vira o número do endereço.
- **Clique no mapa**: marca o ponto e traduz em endereço (Nominatim reverso, zoom 18).
- **Conferência no ViaCEP**: se o CEP do mapa é da mesma rua, valem CEP, rua, bairro, cidade e UF dos Correios; senão, procura a rua no ViaCEP pela cidade/UF e fica com o CEP dela. Nomes de rua são comparados sem acento, sem "Av./Rua" e com números por extenso ("3 de Março" = "Três de Março").
- **Ao preencher**: só sobrescreve campos com valor novo; o número é sempre trocado (fica vazio se a busca não tinha número); se a rua mudou, o bairro antigo é apagado; o complemento nunca é mexido.
- A busca só roda com Enter ou no botão de seta: não busca enquanto digita.

## Acessibilidade
- A busca é um `TextField` com rótulo pela dica, e o botão de seta tem dica ("Buscar no mapa"): os dois funcionam pelo teclado.
- **O mapa não é acessível pelo teclado**: marcar um ponto só dá com clique. A busca é o caminho alternativo, e os campos continuam editáveis.
- O pino e o mapa não têm `Semantics`; o indicador de carregando não anuncia nada.
- A mensagem de erro é texto (não só cor), mas não é anunciada (`liveRegion`) quando aparece.
- As mensagens "Não foi possível…" incluem o texto técnico da exceção. Ver [Achados](#/achados/achados).

## Conteúdo
- A instrução lembra de conferir: "(confira o número e o CEP)", porque o mapa erra número e bairro com frequência.
- Placeholder com exemplo real: "Buscar endereço ou CEP (ex.: Av. Paulista, 1000)".
- Erros dizem o que foi procurado: "Nenhum lugar encontrado para "Rua X"."

## Faça e não faça

```do
Deixar os campos de endereço sempre editáveis abaixo do mapa: o mapa ajuda a preencher, a pessoa confere e corrige.
```

```dont
Salvar a latitude/longitude do ponto como se fosse o endereço: o ponto não é guardado e pode estar a algumas casas de distância.
```

```dont
Pintar o pino de outra cor ou trocar o laranja do carregando por azul: no mapa, o laranja marca "onde está a ação".
```

## Tokens usados
`color.bg.field` · `color.bg.panel` · `color.border.input` · `color.border.focus` · `color.icon.accent` · `color.icon.default` · `color.icon.muted` · `color.text.muted` · `color.text.danger` · `radius.control` · `radius.md` · `shadow.card` · `font.size.sm` · `font.size.base`

## Onde está no produto
- Clientes › painel do cliente › aba **Endereço** (criar, editar e ver), seções "Localização" e "Endereço".
- Código: `MapaEndereco` e `EnderecoDoMapa` em `screens/Clientes/components/mapa_endereco.dart`; `FormularioEndereco` e `EnderecoControles` em `screens/Clientes/components/endereco_modal.dart`; usado em `Cliente_modal.dart`.
