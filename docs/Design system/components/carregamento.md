---
title: Carregamento
summary: Indicador circular laranja enquanto a lista chega, branco dentro do botão que está salvando, e barra laranja quando há progresso para mostrar.
status: estável
order: 64
code: CircularProgressIndicator / LinearProgressIndicator do Flutter (sem widget próprio); ex. pagina_gestao.dart, painel_idv.dart (BotaoPrincipalIdv), Chat_IA_Panel.dart (_Digitando)
---

# Carregamento

## O que é
Mostra que o app está trabalhando: buscando a lista, salvando um formulário, gerando algo com IA. Não existe um widget próprio de carregamento. Cada tela usa o `CircularProgressIndicator` do Flutter com a cor e o tamanho do lugar, e algumas usam `LinearProgressIndicator` ou os três pontos do chat. Esta página junta o que se repete, para que as próximas telas façam igual.

## Quando usar
- **Tela ou área carregando pela primeira vez** (lista de projetos, clientes, relatórios, equipe): indicador grande, laranja, no centro da área.
- **Mais itens chegando no fim da lista** ([rolagem infinita](#/componentes/paginacao)): indicador pequeno (22–24px, traço 2) centralizado no rodapé.
- **Botão que está enviando** ("Criar projeto", "Salvar alterações", "Exportar PDF", "Gerar requisitos"): indicador branco de 16–20px dentro do botão.
- **Parte de um painel** (endereço do cliente, projetos de um recurso, busca no mapa): indicador no lugar do conteúdo que falta.
- **Processo com etapas conhecidas** (gerar documento com IA): barra de progresso com o texto da etapa e a porcentagem.
- **IA respondendo no chat**: três pontos piscando numa bolha.

## Quando não usar
- Para dizer que acabou (ou falhou): use [Aviso](#/componentes/aviso).
- Para uma lista que carregou e veio vazia: use [Estado vazio](#/componentes/estado-vazio).
- Para mostrar um percentual que é **dado** (andamento do projeto, presença), e não espera: é [Indicador](#/componentes/indicador) ou [Gráficos](#/componentes/graficos), mesmo que use a mesma barra.

## Exemplo

```preview Tamanhos e lugares
<div class="row" style="gap:32px;align-items:center">
  <div class="stack" style="align-items:center;gap:8px"><div class="spinner spinner--bare spinner--lg" role="progressbar" aria-label="Carregando projetos"></div><small>Área inteira</small></div>
  <div class="stack" style="align-items:center;gap:8px"><div class="spinner spinner--bare spinner--md" role="progressbar" aria-label="Carregando mais"></div><small>Fim da lista</small></div>
  <div class="stack" style="align-items:center;gap:8px"><span class="loading-chip"><span class="spinner spinner--bare spinner--sm" role="progressbar" aria-label="Buscando endereço"></span></span><small>Sobre o mapa</small></div>
  <div class="stack" style="align-items:center;gap:8px"><div class="typing" role="status" aria-label="A IA está respondendo"><i></i><i></i><i></i></div><small>Chat de IA</small></div>
</div>
```

```preview Botões carregando
<div class="row">
  <button class="btn btn--primary is-loading" aria-busy="true" aria-label="Criando projeto">Criar projeto</button>
  <button class="btn btn--primary btn--page" disabled aria-busy="true"><span class="spinner spinner--on-dark spinner--sm"></span>Exportar PDF</button>
</div>
```

```preview Progresso conhecido (gerar documento) e barra de dado (relatório)
<div class="stack" style="max-width:420px">
  <div class="progress-box" role="progressbar" aria-valuenow="45" aria-valuemin="0" aria-valuemax="100" aria-label="Gerando documento">
    <div class="progress-box__head"><span>Gerando conteúdo com IA...</span><b>45%</b></div>
    <div class="progress__track"><div class="progress__bar" style="width:45%"></div></div>
  </div>
  <div class="progress"><div class="progress__track"><div class="progress__bar" style="width:72%"></div></div><span class="progress__value">72%</span></div>
</div>
```

```preview Lista carregando (área da tabela)
<div class="panel" style="max-width:520px"><div class="loading-area"><div class="spinner spinner--bare spinner--lg" role="progressbar" aria-label="Carregando clientes"></div></div></div>
```

## Anatomia
1. **Indicador circular**: arco animado, sem trilho. Laranja (`bg.primary`) sobre superfícies claras; branco (`text.onPrimary`) dentro de botões laranja ou azul-escuro. Tamanho padrão do Flutter (36px, traço 4) na área inteira; 18–24px com traço 2 nos outros lugares.
2. **Cartão do mapa**: o indicador de 18px dentro de um quadrado branco com raio 10px e sombra leve, no canto superior direito do mapa.
3. **Barra linear**: 8px de altura, cantos arredondados, preenchimento laranja. No gerador de documentos fica numa caixa laranja-clara (`bg.primarySubtle`) com o texto da etapa e a porcentagem em laranja.
4. **Pontos do chat**: três círculos de 7px em `icon.muted` que acendem um de cada vez (ciclo de 1,1s), dentro de uma bolha branca.

## Variações e tamanhos
| Variação | Tamanho | Cor | Onde |
|---|---|---|---|
| Área inteira | 36px (padrão do Flutter) | Laranja | Primeira carga de Projetos, Clientes, Usuários, Tecnologias, Recursos, Relatórios, Equipe |
| Fim da lista | 22–24px, traço 2 | Laranja | Rodapé da rolagem infinita |
| Dentro do botão | 16–20px, traço 2 | Branco | `BotaoPrincipalIdv`, `BotaoIa`, Exportar PDF, enviar no chat |
| Em linha / painel | 18–20px, traço 2 | Laranja | Endereço do cliente, projetos de um recurso, mapa |
| Barra | 8px de altura | Laranja | Gerar documento (com etapa e %) |
| Pontos | 3 × 7px | `icon.muted` | Chat de IA |

## Estados
| Estado | Como aparece |
|---|---|
| Carregando, sem dados | Só o indicador no centro da área (a barra de ferramentas continua visível) |
| Recarregando, com dados | A lista continua na tela; o indicador **não** aparece de novo (`carregando && itens.isEmpty`) |
| Botão carregando | Indicador no lugar do rótulo (`BotaoPrincipalIdv`) ou ao lado de um rótulo novo ("Gerando requisitos...", `BotaoIa`); o botão fica desativado |
| Erro | O indicador dá lugar a uma mensagem + "Tentar novamente". Ver [Estado vazio](#/componentes/estado-vazio) |

## Comportamento
- Indeterminado em quase todo lugar: o app não sabe quanto falta. Só o gerador de documentos tem porcentagem (animada em 350ms).
- Enquanto um painel salva, os botões do rodapé, o X e as [Abas](#/componentes/abas) ficam travados e o painel não fecha.
- Nas telas de gestão, ao recarregar com dados na tela, a lista antiga fica visível até a nova chegar.
- O rótulo de botão carregando, quando existe, usa reticências: "Gerando diagrama...", "Salvando...", "Gerando...".

## Acessibilidade
- **Falta:** nenhum indicador tem `semanticsLabel`, e não há `Semantics` em todo o `lib/`. O leitor de tela não anuncia "Carregando" nem o fim do carregamento.
- **Falta:** no `BotaoPrincipalIdv` o rótulo some e fica só o indicador; o botão desativado não tem nome acessível enquanto salva.
- **Falta:** nenhuma animação respeita "reduzir movimento" (`MediaQuery.disableAnimations` não é usado). Os exemplos daqui desaceleram com `prefers-reduced-motion`.
- **Contraste:** o laranja `#FF5F00` tem 3,05:1 sobre branco (passa para elemento gráfico), mas 2,8:1 sobre o degradê claro da página, onde fica o indicador grande de Projetos e Relatórios.

## Conteúdo
- Quando houver texto, diga o que está acontecendo, no gerúndio e com reticências: "Gerando requisitos...", "Buscando dados do projeto...".
- Não use "Aguarde" sozinho.

## Faça e não faça

```do
Manter a barra de ferramentas e o título visíveis e carregar só a área da lista. A pessoa sabe onde está e o que está vindo.
```

```dont
Usar `CircularProgressIndicator()` sem cor. O app usa `ColorScheme.fromSeed(Colors.blue)` (`main.dart:85`), então o indicador sai **azul** e destoa do resto. Sempre passe `color: StyleProjetos.laranja` (ou branco em botão).
```

```do-preview
<button class="btn btn--primary is-loading" aria-label="Salvando">Salvar alterações</button>
```

```dont-preview
<div class="stack" style="align-items:center"><div class="spinner spinner--lg" style="border-top-color:var(--color-bg-info)"></div><small>Carregando, aguarde...</small></div>
```

## Tokens usados
`color.bg.primary` · `color.bg.primarySubtle` · `color.text.onPrimary` · `color.text.accent` · `color.bg.track` · `color.bg.panel` · `color.icon.muted` · `color.border.input` · `radius.md` · `radius.control` · `shadow.card` · `font.size.md` · `font.size.sm` · `font.weight.semibold`

## Onde está no produto
- Área inteira: `Gerenciar_projetos.dart` (`_grade`), `pagina_gestao.dart` (`_lista`), `Relatorio_Screen.dart` (`_corpo`), `Gerenciar_Equipes_Screen.dart`, `recursos_do_projeto.dart`.
- Fim da lista: `Gerenciar_projetos.dart` e `pagina_gestao.dart` (`_rodapeCarregando`).
- Botões: `painel_idv.dart` (`BotaoPrincipalIdv`), `idv_formulario.dart` (`BotaoIa`), `Modal_novo_projeto.dart` (rodapé), `Relatorio_Screen.dart` (`_BotaoExportar`), `Chat_IA_Panel.dart` (enviar).
- Painéis: aba Endereço do cliente (`Cliente_modal.dart`), projetos do recurso (`Recursos_modal.dart`), busca no mapa (`mapa_endereco.dart`, `_Carregando`).
- Barra: `Criar_Doc_Modal.dart` (`_buildBarraDeProgresso`). Pontos: `Chat_IA_Panel.dart` (`_Digitando`).
- Sem cor (sai azul): Documentos, Visualizar documento, Testes, Treinamentos, Controle de presença e as etapas antigas do Novo projeto. Ver [Achados](#/achados/achados).
