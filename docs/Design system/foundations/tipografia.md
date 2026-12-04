---
title: Tipografia
summary: Inter em tudo, com base de 14px e títulos pesados; escala densa, pensada para telas de gestão.
tokens: typography
order: 20
---

# Tipografia

## O que é
Uma única família, **Inter** (`GoogleFonts.inter`), em toda a interface. A base é **14px**, porque o produto é uma ferramenta de gestão cheia de listas, tabelas e formulários. Os títulos de página são grandes e pesados (34px, peso 700, letras levemente juntas), o que dá personalidade sem precisar de uma segunda fonte.

## Estilos

```preview Estilos em uso
<div class="stack" style="gap:14px">
<div style="font-size:var(--text-5xl);font-weight:700;letter-spacing:var(--tracking-tight)">Gestão de Projetos</div>
<div style="font-size:var(--text-3xl);font-weight:700">Novo projeto</div>
<div style="font-size:var(--text-2xl);font-weight:600">Indicadores do período</div>
<div style="font-size:var(--text-xl);font-weight:600">Sistema de Estoque</div>
<div style="font-size:var(--text-lg);font-weight:600">Dados da empresa</div>
<div style="font-size:var(--text-base)">Texto de interface: campos, linhas de tabela, itens de menu.</div>
<div style="font-size:var(--text-md);color:var(--color-text-muted)">Descrição do card, com até três linhas e altura de linha 1.3.</div>
<div style="font-size:var(--text-sm);color:var(--color-text-muted)">Legenda, erro de campo, cabeçalho de tabela</div>
<div style="font-size:var(--text-xs);font-weight:600">ETIQUETA DE STATUS</div>
</div>
```

| Estilo | Tamanho | Peso | Line-height | Uso | No código |
|---|---|---|---|---|---|
| Título de página | 34 (`5xl`) | 700 | 1.2 · −0.01em | Topo das telas de gestão | `StyleProjetos.titulo` |
| Título de painel | 22 (`3xl`) | 700 | 1.2 | Cabeçalho do PainelIdv | `_CabecalhoPainel` |
| Título de seção | 18 (`2xl`) | 600 | 1.3 | Seções de relatório, confirmação | — |
| Título de card | 16 (`xl`) | 600 | 1.3 | Nome do projeto, título de painel | `cardTitulo` |
| Subtítulo / botão | 15 (`lg`) | 600 | 1 | Botões, abas, subtítulos | `botao`, `subtitulo` (17) |
| Corpo | 14 (`base`) | 400 | 1.5 | Campos, tabelas, menus | `pesquisa`, `fonteIdv` |
| Descrição | 13 (`md`) | 400 | 1.3 | Descrição e rodapé de card | `cardDescricao` |
| Legenda | 12 (`sm`) | 400–600 | 1.3 | Erros, cabeçalho de tabela | `errorStyle` |
| Etiqueta | 11 (`xs`) | 600 | 1 | Pílulas de status | `pill` |
| Micro | 10 (`2xs`) | 700 | 1 | Contador de filtros | — |

## Regras de uso
- **Só Inter.** Não misture outra família nem para números.
- **Quatro pesos:** 400 (texto), 500 (aba não escolhida, itens de menu), 600 (rótulos, botões, títulos de card), 700 (títulos de página e painel).
- **Hierarquia por peso e cor, não por tamanho.** Entre o título do card e o cliente, a diferença é 600 → 400 e `text.default` → `text.muted`, não 16 → 12.
- Tamanhos fora da escala (9, 9.5, 12.5, 17, 26, 32, 36px) aparecem no app; ao mexer nessas telas, use o passo mais próximo (ver [Achados](#/achados/achados)).

## Faça e não faça

```do
Usar 14px para texto de interface e 13px para descrições secundárias.
```

```dont
Criar um tamanho novo (ex.: 12.5px) para "caber" um texto: ajuste o layout ou use o passo da escala.
```
