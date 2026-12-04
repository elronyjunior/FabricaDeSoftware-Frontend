---
title: Botão
summary: Dispara uma ação. O principal é o degradê laranja; o secundário, um contorno; o de perigo, vermelho.
status: estável
order: 10
code: lib/Widgets/Modal_de_criacao/components/painel_idv.dart (BotaoPrincipalIdv, BotaoSecundarioIdv)
---

# Botão

## O que é
O elemento que executa uma ação: criar, salvar, cancelar, excluir. Existem três variantes, e só uma delas usa a cor da marca. No código são `BotaoPrincipalIdv` (com `perigo: true` vira vermelho) e `BotaoSecundarioIdv`.

## Quando usar
- No rodapé do [Painel lateral](#/componentes/painel-lateral): "Cancelar" + "Salvar"/"Criar".
- No cabeçalho da tela, ao lado do título, para a ação de criar ("+ Novo projeto", "+ Novo cliente").
- Na [Confirmação](#/componentes/confirmacao) de ações destrutivas.

## Quando não usar
- Para uma ação de ferramenta sem texto (ordenar, recarregar, fechar): use [Botão de ícone](#/componentes/botao-icone).
- Para escolher entre opções que ficam marcadas: use [Opções](#/componentes/opcoes) ou [Abas](#/componentes/abas).
- Para filtrar uma lista: use o [Filtro](#/componentes/filtro) da barra de ferramentas.

## Exemplo

```preview Variantes
<div class="row">
<button class="btn btn--primary">Criar projeto</button>
<button class="btn btn--secondary">Cancelar</button>
<button class="btn btn--danger">Excluir</button>
</div>
```

```preview Estados
<div class="row">
<button class="btn btn--primary">Normal</button>
<button class="btn btn--primary is-loading" aria-busy="true">Salvando</button>
<button class="btn btn--primary" disabled>Desabilitado</button>
<button class="btn btn--secondary" disabled>Cancelar</button>
</div>
```

```preview No cabeçalho da tela (+ Novo, 50px)
<div class="row"><button class="btn btn--primary btn--header"><span class="mi-r">add</span>Novo projeto</button></div>
```

## Anatomia
1. **Contêiner**: altura 46px (`size.button`), raio 14px (`radius.button`). Principal: degradê `bg.primary` → `bg.primaryEnd`. Secundário: transparente com borda `border.strong`. Perigo: `bg.danger`.
2. **Rótulo**: Inter 15px semibold (`text-lg`), branco no principal e no perigo, `text.default` no secundário.
3. **Carregando**: o rótulo dá lugar a um indicador circular de 20px, branco, e o botão não responde.

## Variações e tamanhos
| Variação | Largura mínima | Quando usar |
|---|---|---|
| Principal | 160px | A ação principal do painel ou da tela; **uma por área** |
| Secundário | 120px | Cancelar, Fechar e ações extras do rodapé |
| Perigo | 160px | Excluir e ações sem volta, sempre após uma [Confirmação](#/componentes/confirmacao) |
| Cabeçalho ("+ Novo") | — | Ao lado do título da tela: 50px de altura, raio 24px, com ícone `add` |

## Estados
| Estado | Como aparece |
|---|---|
| Normal | Como acima |
| Hover | Principal e perigo escurecem levemente; secundário ganha fundo `bg.subtle` |
| Foco (teclado) | Anel de 2px `border.focus` |
| Carregando | Indicador no lugar do rótulo; `onPressed` desativado |
| Desabilitado | Texto `white70` no principal; sem reação |

## Comportamento
- O rodapé do painel fica fixo (fora da rolagem), com os botões à direita: secundário à esquerda, principal à direita.
- Enquanto salva, o principal mostra "carregando" e o painel não fecha (o X também fica desativado).

## Acessibilidade
- Usa `ElevatedButton`/`OutlinedButton`, que já são focáveis e anunciados como botão.
- **Contraste:** o texto branco sobre o laranja `#FF5F00` tem 3,05:1. Passa para texto grande, mas o rótulo tem 15px. Ver [Achados](#/achados/achados).
- O estado de carregando deve manter um rótulo para leitores de tela (`Semantics(label: 'Salvando')`).

## Conteúdo
- Verbo + objeto: "Criar projeto", "Salvar alterações", "Excluir cliente". Evite "OK" e "Confirmar".
- Sem ponto final, primeira letra maiúscula só na primeira palavra.

## Faça e não faça

```do-preview
<div class="row"><button class="btn btn--secondary">Cancelar</button><button class="btn btn--primary">Salvar alterações</button></div>
```

```dont-preview
<div class="row"><button class="btn btn--primary">Salvar alterações</button><button class="btn btn--primary">Cancelar</button></div>
```

```dont
Usar o botão de perigo sem confirmação, ou um botão principal laranja para "Excluir".
```

## Tokens usados
`color.bg.primary` · `color.bg.primaryEnd` · `color.bg.danger` · `color.text.onPrimary` · `color.text.default` · `color.border.strong` · `color.bg.subtle` · `color.border.focus` · `radius.button` · `size.button` · `font.size.lg` · `font.weight.semibold`

## Onde está no produto
- Rodapé de todos os painéis (Novo projeto, Novo cliente, usuário, tecnologia, recurso, filtros de relatório).
- "+ Novo …" na barra de ferramentas das telas de gestão.
- Código: `painel_idv.dart` (`BotaoPrincipalIdv`, `BotaoSecundarioIdv`).
