---
title: Listas e tabelas
summary: As telas de gestão usam a PaginaGestao, com tabela num painel único ou grade de cards, ações por linha e rolagem infinita em lotes de 20.
order: 20
---

# Listas e tabelas

## Problema
Clientes, usuários, recursos, tecnologias e projetos são listas que crescem e que a pessoa precisa percorrer, comparar e abrir. Antes cada linha era um bloco com sombra própria, e entre blocos vizinhos apareciam faixas escuras. As ações (ver, editar, excluir) mudavam de lugar de uma tela para outra.

## Solução
Toda tela de gestão é uma `PaginaGestao<T>`. Ela monta sempre a mesma sequência:

1. **Cabeçalho da tela** (ver [Layout de página](#/padroes/layout-de-pagina)): título e o botão "+ Novo …".
2. **[Barra de ferramentas](#/componentes/barra-ferramentas)** (ver [Filtros e busca](#/padroes/filtros-e-busca)), 82px abaixo do cabeçalho no desktop.
3. **A lista**, 22px abaixo da barra, em um destes dois modos:

**Tabela** (padrão, quando há colunas para comparar)
- Um **[Painel](#/componentes/painel) único** (`StyleProjetos.painel()`: fundo `bg.surface`, borda fina, raio 18px, sombra bem leve) que contém o cabeçalho e todas as linhas. 24px de folga embaixo.
- Cabeçalho da [Tabela](#/componentes/tabela) em `bg.subtle`, 12px semibold, padding 12px × 20px.
- Linhas com padding 12px × 20px e divisória fina embaixo. No hover, a linha ganha um tom azulado bem claro (120ms); nunca branco.
- Colunas por peso (`ColunaGestao(flex:)`), com texto, [Avatar](#/componentes/avatar) + nome (`NomeComAvatar`) na primeira coluna e [Etiqueta](#/componentes/etiqueta) (`EtiquetaGestao`) para categorias. Vazio vira "—" em cinza.
- **Ações por linha** na última coluna, centralizadas, sempre visíveis: Ver (`visibility`), Editar (`edit`) e Excluir (`delete`, vermelho), cada uma com tooltip. Cada ação abre o [Painel lateral](#/componentes/painel-lateral) no modo certo; Excluir abre a [Confirmação](#/componentes/confirmacao).

**Grade de cards** (quando o item é melhor reconhecido pelo visual)
- [Grade de cards](#/componentes/grade-cards): até `colunasGrade` cards por linha (3 por padrão, 4 em Tecnologias), cada card com pelo menos 240px; 24px entre cards. Altura fixa de 214px.
- No hover o card cresce e é desenhado por cima dos vizinhos; a área de rolagem tem 22px de folga para a sombra não ser cortada.

**Rolagem e quantidade**
- Não há paginação: a lista mostra 20 itens e carrega mais 20 quando a rolagem chega a 300px do fim. Enquanto há mais, aparece um indicador laranja pequeno no rodapé da lista.
- Ao rolar, o topo da lista esmaece em 28px em vez de cortar seco na borda.
- Mudar busca, filtro ou ordem volta a lista ao topo e ao primeiro lote.
- O contador da barra ("12 clientes encontrados") sempre reflete a lista filtrada, no gênero certo (`feminino: true` → "encontradas").

```preview Tabela em painel único (Gestão de Clientes)
<div class="panel" style="max-width:900px">
<table class="table">
<thead><tr><th>Razão social</th><th>CNPJ</th><th class="pd-centro">Setor</th><th>Contato</th><th class="pd-centro">Projeto</th><th class="pd-centro">Ações</th></tr></thead>
<tbody>
<tr><td><span class="person"><span class="avatar avatar--brand">MB</span>Mercado Bom Ltda.</span></td><td>12.345.678/0001-90</td><td class="pd-centro"><span class="tag">Varejo</span></td><td>contato@mercadobom.com.br</td><td class="pd-centro">2 Projetos</td><td class="pd-centro"><span class="pd-acoes"><button class="icon-btn" title="Ver" aria-label="Ver"><span class="mi">visibility</span></button><button class="icon-btn" title="Editar" aria-label="Editar"><span class="mi">edit</span></button><button class="icon-btn pd-perigo" title="Excluir" aria-label="Excluir"><span class="mi">delete</span></button></span></td></tr>
<tr><td><span class="person"><span class="avatar avatar--c4">CS</span>Clínica Saúde Viva</span></td><td>98.765.432/0001-10</td><td class="pd-centro"><span class="tag tag--success">Saúde</span></td><td>adm@saudeviva.com.br</td><td class="pd-centro" style="color:var(--color-text-muted)">0 Projetos</td><td class="pd-centro"><span class="pd-acoes"><button class="icon-btn" title="Ver" aria-label="Ver"><span class="mi">visibility</span></button><button class="icon-btn" title="Editar" aria-label="Editar"><span class="mi">edit</span></button><button class="icon-btn pd-perigo" title="Excluir" aria-label="Excluir"><span class="mi">delete</span></button></span></td></tr>
<tr><td><span class="person"><span class="avatar avatar--c6">TL</span>Transportes Lima</span></td><td>11.222.333/0001-44</td><td class="pd-centro" style="color:var(--color-text-muted)">—</td><td>lima@translima.com</td><td class="pd-centro">1 Projeto</td><td class="pd-centro"><span class="pd-acoes"><button class="icon-btn" title="Ver" aria-label="Ver"><span class="mi">visibility</span></button><button class="icon-btn" title="Editar" aria-label="Editar"><span class="mi">edit</span></button><button class="icon-btn pd-perigo" title="Excluir" aria-label="Excluir"><span class="mi">delete</span></button></span></td></tr>
</tbody>
</table>
<div class="pd-mais"><span class="spinner spinner--sm" role="status" aria-label="Carregando mais clientes"></span></div>
</div>
```

```preview Grade de cards (Gestão de Tecnologias)
<div class="canvas"><div class="pd-grade">
<div class="card"><span class="card__title">Flutter</span><span class="card__sub">Framework</span><span class="card__desc">Interface multiplataforma do app.</span><div class="card__foot"><span class="tag">Mobile</span><span>3 projetos</span></div></div>
<div class="card"><span class="card__title">PostgreSQL</span><span class="card__sub">Banco de dados</span><span class="card__desc">Banco relacional dos sistemas web.</span><div class="card__foot"><span class="tag">Dados</span><span>5 projetos</span></div></div>
<div class="card"><span class="card__title">FastAPI</span><span class="card__sub">Back-end</span><span class="card__desc">APIs em Python.</span><div class="card__foot"><span class="tag">Back-end</span><span>2 projetos</span></div></div>
</div></div>
```

## Variações
| Variação | Quando usar | Exemplo |
|---|---|---|
| Tabela | Itens com 4+ dados para comparar lado a lado | Clientes, Usuários, Recursos |
| Grade de cards | O item tem nome, categoria e descrição curta | Tecnologias (`card:`, `colunasGrade: 4`) |
| Grade de projetos | Cards maiores com status, cliente e ações no próprio card; fixados no topo | Projetos (tela própria, mesma lógica de lotes) |
| Lista dentro do painel | Itens de um projeto, com ações por item (editar, desvincular) | Recursos do projeto |
| Duas listas lado a lado | Arrastar de uma para a outra | Equipe (projetos à esquerda, pessoas à direita) |

Os estados carregando, vazio, erro e sem resultados ficam no lugar da lista: ver [Estados de dados](#/padroes/estados-de-dados).

## Onde aparece no produto
- Base: `lib/Widgets/Gestao/pagina_gestao.dart` (`PaginaGestao`, `_LinhaGestao`, `_grade`, `TextoCelula`, `NomeComAvatar`, `EtiquetaGestao`).
- Gestão de Clientes: `lib/screens/Clientes/Clientes.dart`. Gestão de Usuários: `lib/screens/Usuarios/usuarios.dart`. Gestão de Recursos: `lib/screens/Recursos/Recursos.dart`.
- Gestão de Tecnologias (grade): `lib/screens/Tecnologias/Tecnologias.dart`.
- Projetos (grade própria, lotes e hover iguais): `lib/screens/Gerenciar_Projetos/Gerenciar_projetos.dart`.

## Erros comuns

```dont
Um cartão com sombra por linha. Entre cartões vizinhos a sombra forma faixas escuras; use um painel único com divisórias.
```

```dont
Esconder as ações até o hover. No app elas ficam sempre visíveis na última coluna; no toque não existe hover.
```

```dont
Pintar a linha em hover de branco ou de laranja. O hover é o tom azulado claro (`linhaHover`); laranja é só para a ação principal.
```

```dont
Adicionar paginação numerada a uma tela de gestão. O padrão do app é carregar em lotes ao rolar, com o contador mostrando o total.
```
