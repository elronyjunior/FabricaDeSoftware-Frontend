---
title: Assistente de etapas
summary: Painel grande do Novo projeto: as etapas viram abas que se abrem em qualquer ordem, o projeto é criado pelo rodapé e um chat de IA abre ao lado.
status: estável
order: 72
code: lib/Widgets/Modal_de_criacao/Modal_novo_projeto.dart (abrirModalNovoProjeto, ModalNovoProjeto); components/Modal_step.dart; components/Steps/
---

# Assistente de etapas

## O que é
O fluxo para criar (ou editar) um projeto, que tem dados demais para um formulário só. É um [Painel lateral](#/componentes/painel-lateral) largo que entra pela direita, com cinco [Abas](#/componentes/abas): **Informações**, **Requisitos**, **Casos de uso**, **Equipe & recursos** e **Planejamento**. Não é um passo a passo com "Próximo": a pessoa abre as abas na ordem que quiser e cria o projeto pelo botão do rodapé, que confere tudo antes de enviar. Nas abas com IA (Requisitos e Casos de uso), um [Chat de IA](#/componentes/chat-ia) abre num painel ao lado.

Cada etapa é uma classe `ModalStep` com `tabName`, `ajuda`, `obrigatoria`, `validar()`, `salvar()` e `buildBody()`.

## Quando usar
- Para criar algo com várias partes que dependem pouco umas das outras e que a pessoa pode preencher fora de ordem.
- Quando alguma parte é opcional (Casos de uso) e outras são obrigatórias.
- Quando a IA ajuda a preencher uma parte (gerar requisitos, gerar diagrama, estimar orçamento).

## Quando não usar
- Para cadastros curtos (cliente, usuário, tecnologia, recurso): use [Painel lateral](#/componentes/painel-lateral), com [Abas](#/componentes/abas) se tiver dois grupos.
- Para confirmar uma ação: use [Confirmação](#/componentes/confirmacao).
- Para editar só as informações gerais de um projeto: o mesmo painel, mas com **uma** etapa (`EdicaoProjetoStep`), sem barra de abas.

## Exemplo

```preview Novo projeto com a aba do assistente ao lado
<div class="canvas"><div class="wizard">
  <div class="wizard__aside"><button class="ai-tab" aria-label="Abrir o assistente de IA"><span class="mi">auto_fix_high</span>Assistente IA</button></div>
  <div class="sheet" role="dialog" aria-labelledby="w1">
    <div class="sheet__head"><span class="sheet__title" id="w1">Novo projeto</span><span class="help" aria-label="Ajuda"><span class="mi-r">help_outline</span></span><button class="icon-btn icon-btn--muted" aria-label="Fechar"><span class="mi">close</span></button></div>
    <div class="sheet__tabs"><div class="tabs tabs--fit tabs--sm" role="tablist">
      <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:11">Informações</button>
      <button class="tabs__tab" role="tab" aria-selected="true" style="flex-grow:10">Requisitos</button>
      <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:12">Casos de uso</button>
      <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:17">Equipe &amp; recursos</button>
      <button class="tabs__tab" role="tab" aria-selected="false" style="flex-grow:12">Planejamento</button>
    </div></div>
    <div class="sheet__body">
      <label class="field"><span class="field__label">Escopo do projeto</span><textarea class="textarea" placeholder="O que o sistema precisa fazer?"></textarea></label>
    </div>
    <div class="sheet__foot"><button class="btn btn--secondary">Cancelar</button><button class="btn btn--primary">Criar projeto</button></div>
  </div>
</div></div>
```

```preview Assistente aberto ao lado · Criando
<div class="canvas"><div class="wizard">
  <div class="chat-mini" role="complementary" aria-label="Assistente de IA">
    <div class="chat-mini__head"><span class="mi" style="color:var(--color-icon-accent)">auto_fix_high</span>Assistente IA</div>
    <div class="chat-mini__body"><div class="chat-mini__msg">Posso juntar os requisitos 3 e 4 num só?</div><div class="typing" role="status" aria-label="A IA está respondendo"><i></i><i></i><i></i></div></div>
  </div>
  <div class="sheet" style="max-width:360px">
    <div class="sheet__head"><span class="sheet__title">Novo projeto</span><button class="icon-btn icon-btn--muted" aria-label="Fechar" disabled><span class="mi">close</span></button></div>
    <div class="sheet__body"><div class="skeleton" style="height:90px"></div></div>
    <div class="sheet__foot"><button class="btn btn--secondary" disabled>Cancelar</button><button class="btn btn--primary is-loading" aria-label="Criando projeto">Criar projeto</button></div>
  </div>
</div></div>
```

> O ícone do assistente no app é `FontAwesomeIcons.wandMagicSparkles` (varinha). Os exemplos usam `auto_fix_high`, o equivalente do Material.

## Anatomia
1. **Painel**: branco, raio 28px (`radius.sheet`), encostado à direita com 16px de margem. Largura: 58% da tela, entre 720 e 1180px; em telas com menos de 760px, a tela toda menos 32px.
2. **Cabeçalho**: "Novo projeto" ou "Editar projeto" (22px bold), a [Dica](#/componentes/dica) "?" da aba aberta e o X "Fechar".
3. **Abas**: [Abas](#/componentes/abas) com os `tabName` das etapas, padding 24px em cima e 28px dos lados. Some quando há uma etapa só.
4. **Corpo**: o `buildBody` da aba. As abas com layout próprio (`temPainelProprio`: Requisitos, Casos de uso) cuidam da própria rolagem; as outras rolam com padding de 28px.
5. **Rodapé fixo**: "Cancelar" + "Criar projeto" (ou "Salvar alterações"), separado por uma linha.
6. **Aba do assistente** (opcional): botão azul-escuro de 48px de altura, "Assistente IA" com a varinha laranja, à esquerda do painel e na altura das abas (113px do topo).
7. **Painel do assistente** (opcional): branco, raio 28px, 340–420px de largura, à esquerda do painel principal, com o chat da aba.
8. **Avisos**: aparecem no canto superior direito do painel ([Aviso](#/componentes/aviso)).

## Variações e tamanhos
| Variação | Etapas | Botão do rodapé |
|---|---|---|
| Criar (`iniciarCriacao`) | Informações, Requisitos, Casos de uso (opcional), Equipe & recursos, Planejamento | "Criar projeto" |
| Editar (`iniciarEdicao`) | Só Informações (sem barra de abas) | "Salvar alterações" |

| Espaço à esquerda do painel | Onde fica o assistente |
|---|---|
| ≥ 360px | Aba "Assistente IA" ao lado; o chat abre ao lado do painel |
| < 360px | Botão de texto "Assistente IA" no cabeçalho; o chat abre **por cima** da parte esquerda do painel, com sombra |

## Estados
| Estado | Como aparece |
|---|---|
| Abrindo | Desliza 8% da direita + esmaece, 260ms (`easeOutCubic`) |
| Aba não aberta | Não é montada (não ocupa memória nem chama a API) |
| Aba aberta | Fica montada; trocar de aba chama `salvar()` da anterior e não perde nada |
| Faltando aba obrigatória | Ao criar, vai para ela e avisa: *Preencha a aba "Equipe & recursos" para continuar.* |
| Aba com erro | Ao criar, vai para ela; a própria etapa mostra o aviso ("Adicione pelo menos um requisito para continuar.") |
| Criando | X, Cancelar e abas travados; botão com indicador |
| Criado | Fecha e mostra o aviso "Projeto criado!" (ou "Projeto atualizado!") na tela de trás |

## Comportamento
- **Ordem livre**: só a primeira aba abre no início; as outras são montadas quando a pessoa clica nelas.
- **Validação no fim**: "Criar projeto" grava as abas abertas, percorre as etapas em ordem e para na primeira obrigatória não aberta ou inválida. Casos de uso (`obrigatoria: false`) pode ficar fechada.
- **Envio**: quem cria é a etapa Planejamento (`PlanejamentoOrcamentoStep.concluir()`), com tudo o que as outras gravaram no rascunho (`projetoDraft`).
- **Cancelar / X**: limpam o rascunho e fecham, **sem pedir confirmação**, mesmo com dados preenchidos.
- **Fora do painel**: clicar no fundo não fecha (`barrierDismissible: false`).
- **Assistente**: pertence à aba. Ao trocar de aba, o assistente da anterior fecha; a nova aba registra o seu, se tiver. A aba/painel do assistente entra com esmaecer + deslizar, 220ms.
- A [Ajuda](#/componentes/dica) do cabeçalho troca de texto junto com a aba.

## Acessibilidade
- O painel é uma rota de diálogo (`RawDialogRoute`, `barrierLabel` "Novo projeto"/"Editar projeto"), então o foco fica dentro dele.
- **Falta:** as abas não recebem foco do teclado (ver [Abas](#/componentes/abas)). Quem usa só teclado não troca de etapa.
- **Falta:** ao pular para uma aba com erro, o foco não vai para o campo com problema; só o aviso visual aparece.
- **Falta:** o "?" da ajuda não é focável; o chat não anuncia respostas novas.
- **Falta:** as animações de entrada não respeitam "reduzir movimento".

## Conteúdo
- Título do painel: "Novo projeto" / "Editar projeto".
- Nome de aba: substantivo curto ("Planejamento"), não o título longo da etapa ("Planejamento & Orçamento" fica no `title`, que o painel não mostra).
- Ajuda de cada aba: o que fazer ali + a regra ("É preciso ter ao menos um requisito."). Diga quando a aba é opcional ("Esta aba é opcional.").
- Aviso de aba faltando: *Preencha a aba "{nome}" para continuar.*

## Faça e não faça

```do
Deixar a pessoa abrir as abas em qualquer ordem e validar tudo só no "Criar projeto", levando direto à aba que falta.
```

```dont
Pôr "Próximo" e "Voltar" em cada aba, ou travar as abas seguintes até a anterior estar completa. O modal antigo (`Modal_de_criacao.dart`, com barra de progresso azul) fazia isso e não é mais usado.
```

```dont
Fechar o painel no "Cancelar" sem avisar quando há dados preenchidos. Hoje o código faz isso; uma [Confirmação](#/componentes/confirmacao) evitaria perder o trabalho.
```

## Tokens usados
`color.bg.panel` · `color.bg.scrim` · `color.bg.brand` · `color.text.onBrand` · `color.bg.primaryEnd` · `color.border.default` · `radius.sheet` · `radius.button` · `spacing.panelInset` · `font.size.3xl` · `font.size.lg` · `font.weight.bold` · `font.weight.semibold` · `duration.enter` · `ease.enter` · `shadow.overlay`

## Onde está no produto
- Gestão de Projetos → "+ Novo Projeto" (criar) e menu do card → editar.
- Código: `abrirModalNovoProjeto` e `ModalNovoProjeto` em `Modal_novo_projeto.dart`; etapas em `components/Steps/` (`Configuracao_Inicial_Projeto_step`, `Levantamentos_Requisitos_step`, `Diagrama_Caso_Uso_step`, `Alocacao_Recursos_step`, `Planejamento_Orcamento_step`, `Edicao_Projeto_step`); lista das etapas em `providers/modal_criacao_projeto_provider.dart`; assistente em `idv_formulario.dart` (`AssistenteIdv`, `AbaAssistenteIdv`).
