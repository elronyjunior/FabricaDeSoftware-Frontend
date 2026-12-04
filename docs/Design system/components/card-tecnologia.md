---
title: Card de tecnologia
summary: Mesmo esqueleto do card de projeto (214px, ícone redondo azul-escuro, título, descrição de 2 linhas), com a categoria no lugar do cliente e Editar/Excluir no hover.
status: estável
order: 57
code: lib/screens/Tecnologias/Tecnologias.dart (_CardTecnologia, _Acao)
---

# Card de tecnologia

## O que é
O card de cada tecnologia na Gestão de Tecnologias, desenhado no modo grade do `PaginaGestao`. Copia de propósito a estrutura do [Card de projeto](#/componentes/card-projeto): mesma superfície, altura, raio, sombra, paddings e animação de hover. Muda o conteúdo: o ícone vem da **categoria**, o subtítulo é a categoria e não há status nem equipe.

Clicar no card abre os detalhes (painel em modo "ver"). No hover, o rodapé troca a categoria por **Editar** e **Excluir**.

## Quando usar
- Para cada item da Gestão de Tecnologias.
- Como modelo para outros cadastros simples em grade (nome + categoria + descrição) que queiram o visual dos cards de projeto.

## Quando não usar
- Para projetos: use o [Card de projeto](#/componentes/card-projeto), que tem status, equipe e fixar.
- Para cadastros com várias colunas a comparar (clientes, usuários, recursos): use [Tabela](#/componentes/tabela).
- Para mostrar uma tecnologia dentro de um formulário (tecnologias do projeto): use [Etiqueta](#/componentes/etiqueta) ou [Busca com seleção](#/componentes/busca-selecao).

## Exemplo

```preview Normal, hover (ações) e sem descrição
<div class="canvas"><div class="row" style="gap:24px;align-items:flex-start">
<article class="tcard" tabindex="0" aria-label="PostgreSQL, Banco de dados"><div class="tcard__head"><span class="tcard__icon"><span class="mi-r" aria-hidden="true">storage</span></span><div class="tcard__titles"><div class="tcard__title">PostgreSQL</div><div class="tcard__sub">Banco de dados</div></div></div><p class="tcard__desc">Banco relacional usado no back-end para projetos, clientes e equipes.</p><div class="tcard__foot"><span class="tcard__meta">BANCO DE DADOS</span><span class="tcard__acts"><button class="card-act" aria-label="Editar PostgreSQL" title="Editar"><span class="mi-o" aria-hidden="true">edit</span></button><button class="card-act card-act--danger" aria-label="Excluir PostgreSQL" title="Excluir"><span class="mi-o" aria-hidden="true">delete</span></button></span></div></article>
<article class="tcard is-hover" tabindex="0" aria-label="Flutter, Framework"><div class="tcard__head"><span class="tcard__icon"><span class="mi-o" aria-hidden="true">layers</span></span><div class="tcard__titles"><div class="tcard__title">Flutter</div><div class="tcard__sub">Framework</div></div></div><p class="tcard__desc">Interface web e mobile do app.</p><div class="tcard__foot"><span class="tcard__meta">FRAMEWORK</span><span class="tcard__acts"><button class="card-act" aria-label="Editar Flutter" title="Editar"><span class="mi-o" aria-hidden="true">edit</span></button><button class="card-act card-act--danger" aria-label="Excluir Flutter" title="Excluir"><span class="mi-o" aria-hidden="true">delete</span></button></span></div></article>
<article class="tcard" tabindex="0" aria-label="Figma, Sem categoria"><div class="tcard__head"><span class="tcard__icon"><span class="mi-r" aria-hidden="true">memory</span></span><div class="tcard__titles"><div class="tcard__title">Figma</div><div class="tcard__sub">Sem categoria</div></div></div><p class="tcard__desc">Sem descrição</p><div class="tcard__foot"><span class="tcard__meta">SEM CATEGORIA</span><span class="tcard__acts"><button class="card-act" aria-label="Editar Figma" title="Editar"><span class="mi-o" aria-hidden="true">edit</span></button><button class="card-act card-act--danger" aria-label="Excluir Figma" title="Excluir"><span class="mi-o" aria-hidden="true">delete</span></button></span></div></article>
</div></div>
```

```preview Ícone por categoria
<div class="row">
<span class="person"><span class="tcard__icon"><span class="mi-r" aria-hidden="true">storage</span></span>Banco / dados</span>
<span class="person"><span class="tcard__icon"><span class="mi-r" aria-hidden="true">code</span></span>Linguagem</span>
<span class="person"><span class="tcard__icon"><span class="mi-o" aria-hidden="true">smart_toy</span></span>IA</span>
<span class="person"><span class="tcard__icon"><span class="mi-o" aria-hidden="true">cloud</span></span>Plataforma / nuvem</span>
<span class="person"><span class="tcard__icon"><span class="mi-o" aria-hidden="true">layers</span></span>Framework / biblioteca</span>
<span class="person"><span class="tcard__icon"><span class="mi-r" aria-hidden="true">memory</span></span>Outras</span>
</div>
```

```preview Lado a lado com o card de projeto
<div class="canvas"><div class="row" style="gap:24px;align-items:flex-start">
<article class="tcard" tabindex="0"><div class="tcard__head"><span class="tcard__icon"><span class="mi-r" aria-hidden="true">code</span></span><div class="tcard__titles"><div class="tcard__title">Dart</div><div class="tcard__sub">Linguagem</div></div></div><p class="tcard__desc">Linguagem do Flutter.</p><div class="tcard__foot"><span class="tcard__meta">LINGUAGEM</span></div></article>
<article class="tcard" tabindex="0"><div class="tcard__head"><span class="tcard__icon"><span class="mi" aria-hidden="true">language</span></span><div class="tcard__titles"><div class="tcard__title">Portal do aluno</div><div class="tcard__sub">Escola Horizonte</div></div><span class="status status--progress">Em processo</span></div><p class="tcard__desc">Área do aluno com notas, frequência e boletos.</p><div class="tcard__foot"><span class="avatars"><span class="avatar avatar--brand">AS</span><span class="avatar avatar--brand">CM</span><small>+2</small></span><span class="tcard__meta">WEB</span></div></article>
</div></div>
```

## Anatomia
1. **Superfície**: `bg.surface` (`#F5F6FA`, sólida para todos os cards ficarem iguais sobre o degradê), raio 14px (`radius.card`), sombra `shadow.card`, altura 214px. Padding 25px em cima, 25px à direita, 18px embaixo e 22px à esquerda.
2. **Ícone**: círculo de 44px `bg.brand` com ícone branco de 24px, escolhido pela categoria.
3. **Título**: nome da tecnologia, 16px semibold, 1 linha com reticências.
4. **Subtítulo**: categoria, 14px `text.muted`. Sem categoria: "Sem categoria".
5. **Descrição**: 13px `text.muted`, altura de linha 1,3, até 2 linhas. Vazia: "Sem descrição".
6. **Rodapé** (30px, à direita): a categoria em MAIÚSCULAS (13px `text.muted`); no hover, as ações Editar (azul-escuro) e Excluir (vermelho).

### Comparação com o card de projeto
| Parte | Card de tecnologia | [Card de projeto](#/componentes/card-projeto) |
|---|---|---|
| Ícone | Pela categoria | Pelo tipo (Web, Mobile, API, IA, Desktop, Data) |
| Subtítulo | Categoria | Cliente ("Cliente não informado") |
| Canto direito do cabeçalho | Nada | [Etiqueta de status](#/componentes/etiqueta-status) |
| Rodapé à esquerda | Nada | Pilha de avatares da equipe ("+N") |
| Rodapé à direita | Categoria em maiúsculas | Tipo em maiúsculas (e o pino, se fixado) |
| Ações no hover | Editar, Excluir | Fixar, Editar, Excluir |
| Ação de ícone | 17px; hover cresce 1,18×; repouso 75% | 16px; hover cresce 1,22× e sobe; repouso 70% |
| Clique | Painel da tecnologia em modo "ver" | Tela de detalhes do projeto (fade de 220ms) |

## Variações e tamanhos
Uma só variação. A largura vem da [Grade de cards](#/componentes/grade-cards) (mínimo de 240px, até 4 por linha em Tecnologias); a altura é sempre 214px.

## Estados
| Estado | Como aparece |
|---|---|
| Normal | Como acima; rodapé com a categoria |
| Hover | Card cresce para 1,06× (220ms, `easeOutCubic`) e fica por cima dos vizinhos; rodapé troca para as ações (fade de 160ms) |
| Pressionado | Volta para 1,02× (90ms), como se afundasse |
| Hover na ação | Ícone cresce 1,18× e fica com a cor cheia; dica "Editar"/"Excluir" |
| Foco (teclado) | Sem indicador próprio: o `InkWell` tem véu e onda transparentes |

## Comportamento
- Clique no card: abre o [Painel lateral](#/componentes/painel-lateral) "Detalhes da tecnologia" (modo ver).
- Editar: abre "Editar tecnologia" com o botão "Salvar alterações".
- Excluir: abre a [Confirmação](#/componentes/confirmacao) "Excluir tecnologia" ("Flutter será excluída. Essa ação não pode ser desfeita."). Os modais de tecnologia não fecham clicando fora (`barrierDismissible: false`); a exclusão de projeto fecha.
- O ícone é escolhido por palavras na categoria: "banco"/"dados" → `storage`; "linguagem" → `code`; "ia"/"intelig" → `smart_toy`; "plataforma"/"cloud"/"nuvem" → `cloud`; "framework"/"biblioteca" → `layers`; qualquer outra → `memory`.

## Acessibilidade
- **Editar e Excluir só existem no hover.** No toque e no teclado eles não aparecem; a única forma de chegar lá é abrir o card. As ações são `GestureDetector` (não focáveis e não anunciadas como botão). No exemplo, `:focus-within` mostra o que deveria acontecer. Ver [Achados](#/achados/achados).
- O card inteiro é um `InkWell` focável, mas sem rótulo próprio: o leitor de tela lê os textos soltos (nome, categoria, descrição, categoria de novo).
- A categoria aparece duas vezes (subtítulo e rodapé), o que repete a informação para leitor de tela.
- O ícone é decorativo e não tem rótulo: correto.
- O ampliar no hover não respeita "reduzir movimento".

## Conteúdo
- Nome como a tecnologia é escrita oficialmente: "PostgreSQL", "Node.js".
- Categoria curta e reaproveitável (ela vira opção do [Filtro](#/componentes/filtro) "Categoria"): "Linguagem", "Banco de dados", "Framework".
- Descrição de uma frase sobre **para que** a tecnologia é usada.

## Faça e não faça

```do
Usar as categorias já existentes (o filtro e o ícone dependem do texto delas).
```

```dont
Criar variações de escrita da mesma categoria ("Banco", "BD", "Database"): cada uma vira uma opção separada no filtro.
```

```do-preview
<article class="tcard" tabindex="0"><div class="tcard__head"><span class="tcard__icon"><span class="mi-r" aria-hidden="true">code</span></span><div class="tcard__titles"><div class="tcard__title">TypeScript</div><div class="tcard__sub">Linguagem</div></div></div><p class="tcard__desc">Front-end dos painéis administrativos.</p><div class="tcard__foot"><span class="tcard__meta">LINGUAGEM</span></div></article>
```

```dont-preview
<article class="tcard" tabindex="0"><div class="tcard__head"><span class="tcard__icon" style="background:var(--color-bg-primary)"><span class="mi-r" aria-hidden="true">code</span></span><div class="tcard__titles"><div class="tcard__title">TypeScript</div><div class="tcard__sub">Linguagem</div></div><span class="status status--done">Ativa</span></div><p class="tcard__desc">Front-end dos painéis administrativos.</p><div class="tcard__foot"><span class="tcard__meta">LINGUAGEM</span></div></article>
```

## Tokens usados
`color.bg.surface` · `color.bg.brand` · `color.text.default` · `color.text.muted` · `color.text.on-brand` · `color.icon.default` · `color.text.danger` · `color.border.focus` · `radius.card` · `shadow.card` · `font.size.xl` · `font.size.base` · `font.size.md` · `font.weight.semibold` · `duration.medium` · `ease.out-cubic`

## Onde está no produto
- Gestão de Tecnologias (menu "Gestão de tecnologias", rota `/Tecnologias`).
- Código: `Tecnologias.dart` (`_CardTecnologia`, `_Acao`, `_abrirModalTecnologia`), `Tecnologia_modal.dart` (modos ver, editar, excluir), `style_projetos.dart` (`superficie`, `cardAltura`).
