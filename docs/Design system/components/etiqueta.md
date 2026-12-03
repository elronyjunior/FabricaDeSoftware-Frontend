---
title: Etiqueta
summary: Pílula de cor chapada para categorias, tipos e níveis (setor, tipo de conta, tipo de recurso, tamanho da equipe).
status: estável
order: 46
code: lib/Widgets/Gestao/pagina_gestao.dart (EtiquetaGestao)
---

# Etiqueta

## O que é
Uma pílula pequena com texto de 11px que classifica um registro. No código é `EtiquetaGestao(texto, fundo:, corTexto:)`. Sem `fundo`, a cor é **escolhida pelo próprio texto** numa paleta de seis cores (a soma dos códigos das letras define a cor), então o mesmo setor tem sempre a mesma cor em qualquer tela. Com `fundo`, a tela fixa a cor com significado (ex.: Administrador em azul-escuro).

## Quando usar
- Categorias abertas que vêm do cadastro: setor do cliente, tipo de recurso.
- Níveis fixos com cor definida: tipo de conta (Administrador, Master, Usuário), disponível/indisponível.
- Contagem curta ao lado de um título de linha: "3 pessoas", "Sem equipe".

## Quando não usar
- Para status de projeto: use [Etiqueta de status](#/componentes/etiqueta-status).
- Para um filtro aplicado que a pessoa pode remover: use o chip do [Filtro](#/componentes/filtro) ou da [Busca com seleção](#/componentes/busca-selecao).
- Para um número de destaque: use [Indicador](#/componentes/indicador).

## Exemplo

```preview Cor automática (paleta de seis, escolhida pelo texto)
<div class="row">
<span class="tag tag--pill tag--c3">Tecnologia</span>
<span class="tag tag--pill tag--c4">Varejo</span>
<span class="tag tag--pill tag--c8">Saúde</span>
<span class="tag tag--pill tag--c5">Educação</span>
<span class="tag tag--pill tag--c6">Logística</span>
<span class="tag tag--pill tag--c7">Indústria</span>
</div>
```

```preview Cor fixa por significado
<div class="row">
<span class="tag tag--pill tag--navy">Administrador</span>
<span class="tag tag--pill tag--c3">Master</span>
<span class="tag tag--pill tag--c4">Usuário</span>
<span class="tag tag--pill tag--c4">Disponível</span>
<span class="tag tag--pill tag--muted">Indisponível</span>
<span class="tag tag--pill tag--c3">3 pessoas</span>
<span class="tag tag--pill tag--muted">Sem equipe</span>
</div>
```

## Anatomia
1. **Pílula**: recuo 12×4px (≈22px de altura), raio 11px, fundo chapado.
2. **Texto**: Inter 11px semibold, uma linha com reticências; azul-escuro na maioria das cores, branco no rosa e no azul-escuro.

## Variações e tamanhos
| Cor | Valor no código | Texto | Token mais próximo |
|---|---|---|---|
| Azul claro | `#A9B4F0` | azul-escuro | `chart.3` |
| Verde | `#7DC08A` | azul-escuro | `chart.4` |
| Rosa | `#C9456F` | branco | `chart.8` |
| Pêssego | `#FFB27A` | azul-escuro | `chart.5` |
| Azul-piscina | `#7FC6D6` | azul-escuro | `chart.6` |
| Mostarda | `#E3C46B` | azul-escuro | `chart.7` |
| Azul-escuro (fixa) | `StyleProjetos.azulEscuro` | branco | `bg.brand` |
| Neutra (fixa) | `#0F1030` a 8% | azul-escuro | `bg.selected` |

Há um só tamanho.

## Estados
Não tem estados: não é clicável nem focável.

## Comportamento
- Cor automática: `soma dos códigos das letras (em minúsculas) % 6`. Textos diferentes podem cair na mesma cor; a cor identifica, mas não é única.
- Texto longo é cortado com reticências, sem dica mostrando o texto inteiro.

## Acessibilidade
- O texto está sempre escrito; a cor é reforço.
- Contraste: azul-escuro sobre as cores claras passa com folga. Branco sobre o rosa `#C9456F` fica em torno de 4,6:1, no limite.
- Quando cortado com reticências, o texto completo não fica disponível nem para leitor de tela.

## Conteúdo
- Uma ou duas palavras, com a primeira letra maiúscula ("Administrador", "Sem equipe").
- Contagens concordam em número ("1 pessoa", "3 pessoas").

## Faça e não faça

```do
Fixar a cor (`fundo:`) quando a etiqueta tem significado de nível, como em tipo de conta.
```

```dont
Usar vermelho, laranja da marca ou os degradês de status numa etiqueta de categoria.
```

## Tokens usados
`color.chart.3` · `color.chart.4` · `color.chart.5` · `color.chart.6` · `color.chart.7` · `color.chart.8` · `color.bg.brand` · `color.bg.selected` · `color.text.brand` · `color.text.on-brand` · `color.text.on-primary` · `radius.pill` · `font.size.xs` · `font.weight.semibold`

## Onde está no produto
- Clientes: coluna Setor (cor automática).
- Usuários: coluna Tipo de conta (cor fixa, `usuarios.dart`).
- Recursos: Tipo (automática) e Disponível (fixa).
- Equipe: tamanho da equipe de cada projeto (`Gerenciar_Equipes_Screen.dart`).
- Código: `pagina_gestao.dart` (`EtiquetaGestao`).
