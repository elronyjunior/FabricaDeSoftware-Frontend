---
title: Dica
summary: Balão azul-escuro que explica um título ou uma aba ao passar o mouse no "?"; nos botões só de ícone, o balão cinza do Flutter diz o nome da ação.
status: estável
order: 68
code: lib/Widgets/Modal_de_criacao/components/idv_formulario.dart (AjudaIdv); lib/screens/Gerenciar_Projetos/components/sidebar_flutuante.dart (_comDica)
---

# Dica

## O que é
Texto curto que aparece ao passar o mouse e some ao sair. Há dois tipos no app:

- **Ajuda** (`AjudaIdv`): um ícone "?" ao lado do título de um painel. O balão é azul-escuro, de até 360px, e explica para que serve a tela ou a aba ("Os campos com * são obrigatórios.").
- **Nome da ação** (`Tooltip` do Flutter, sem tema): o balão cinza padrão que dá nome a um [Botão de ícone](#/componentes/botao-icone): "Recarregar", "Ordenar de A a Z", "Fechar", "Ver", "Editar", "Excluir". No menu lateral, o helper `_comDica` só põe esse balão onde ele funciona (no menu do celular).

## Quando usar
- **Ajuda**: no título de um [Painel lateral](#/componentes/painel-lateral) ou do [Assistente de etapas](#/componentes/assistente), quando a tela tem regra que não cabe no rótulo (o que é obrigatório, o que a IA faz, onde cadastrar antes).
- **Nome da ação**: em todo botão que só tem ícone.

## Quando não usar
- Para informação que a pessoa **precisa** para preencher um campo: escreva embaixo do [Campo de texto](#/componentes/campo-texto) ou no placeholder. A dica some e não aparece no toque.
- Para erro de validação: use a mensagem de erro do campo ou um [Aviso](#/componentes/aviso).
- Para repetir o rótulo de um botão que já tem texto.

## Exemplo

```preview Ajuda no título do painel (AjudaIdv)
<div class="tip-demo">
  <div class="row" style="gap:10px"><span class="sheet__title">Novo projeto</span><button class="help" aria-label="Ajuda" aria-describedby="t1"><span class="mi-r">help_outline</span></button></div>
  <span class="tip" role="tooltip" id="t1">Dados gerais do projeto: nome, tipo, modelo, cliente e tecnologias. Os campos com * são obrigatórios.</span>
</div>
```

```preview Nome da ação em botões de ícone (Tooltip padrão)
<div class="row" style="gap:40px;align-items:flex-start">
  <div class="tip-demo tip-demo--center"><button class="tool-btn" aria-describedby="t2"><span class="mi">refresh</span></button><span class="tip tip--plain" role="tooltip" id="t2">Recarregar</span></div>
  <div class="tip-demo tip-demo--center"><button class="icon-btn icon-btn--muted" aria-label="Fechar"><span class="mi">close</span></button><span class="tip tip--plain" role="tooltip">Fechar</span></div>
  <div class="tip-demo tip-demo--center"><button class="icon-btn" aria-label="Sair"><span class="mi-r">logout</span></button><span class="tip tip--plain" role="tooltip">Sair</span></div>
</div>
```

## Anatomia
**Ajuda (`AjudaIdv`)**
1. **Gatilho**: ícone `help_outline_rounded`, 20px, `icon.muted`, cursor de ajuda. Fica 10px à direita do título.
2. **Balão**: fundo `bg.brand` (azul-escuro), raio 10px (`radius.md`), padding 10 × 14px, largura máxima 360px, abre **embaixo** do ícone.
3. **Texto**: Inter 13px, branco, altura de linha 1,4.

**Nome da ação (`Tooltip`)**
1. **Gatilho**: o próprio botão de ícone.
2. **Balão**: o padrão do Flutter (cinza-escuro translúcido, raio 4px, texto branco ~12px). Não há `TooltipTheme` no app, então ele não usa os tokens.

## Variações e tamanhos
| Variação | Visual | Texto | Onde |
|---|---|---|---|
| Ajuda | Azul-escuro, até 360px | Uma ou duas frases | Título de painel e do Novo projeto (muda com a aba) |
| Nome da ação | Cinza padrão | 1 a 6 palavras | Ordenar, recarregar, ver, editar, excluir, fechar, enviar, perfil, tema, sair |

## Estados
| Estado | Como aparece |
|---|---|
| Fechado | Só o "?" (ou o botão) |
| Mouse em cima | Ajuda abre depois de 150ms; nome da ação, no tempo padrão do Flutter |
| Toque longo (celular) | Abre o balão (comportamento do `Tooltip`) |
| Saiu o mouse | Fecha |

## Comportamento
- No Novo projeto, a ajuda é a da **aba aberta** (`ModalStep.ajuda`). O `AjudaIdv` ganha `key: ValueKey(aba)` para o balão trocar de texto junto com a aba.
- O nome da ação de "Ordenar" muda com o estado: "Ordenar de A a Z" → "Ordenar de Z a A" → "Voltar à ordem padrão".
- `_comDica` (menu lateral): no desktop o menu fica fora do `Navigator`, sem `Overlay`, e o `Tooltip` quebraria. Ali o helper devolve o botão **sem** dica. Resultado: no desktop, "Perfil", "Tema de preferência" e "Sair" não têm dica.

## Acessibilidade
- O `Tooltip` do Flutter vira o nome do botão para o leitor de tela, então os botões de ícone da barra e das linhas têm nome.
- **Falta:** o "?" da ajuda é um `Icon` dentro de um `MouseRegion`. Não recebe foco pelo teclado, então quem não usa mouse não abre a explicação.
- **Falta:** no desktop, os `IconButton` de Tema e Sair do menu ficam **sem nome acessível** (sem `tooltip` e sem `Semantics`), porque `_comDica` remove o `Tooltip`. Ver [Achados](#/achados/achados).
- Contraste do balão de ajuda: branco sobre `#0F1030` = 18,5:1.

## Conteúdo
- **Ajuda**: explique o que a tela faz e a regra principal, em até duas frases. Comece pelo que a pessoa faz: "Marque as pessoas que vão participar do projeto (ao menos uma)…".
- **Nome da ação**: verbo no infinitivo, curto: "Recarregar", "Fechar", "Excluir". Diga o efeito quando o ícone é ambíguo: "Voltar à ordem padrão".
- Sem ponto final no nome da ação; com ponto final na ajuda.

## Faça e não faça

```do
Dar a todo botão só de ícone um nome que apareça na dica e que o leitor de tela leia ("Recarregar projetos").
```

```dont
Esconder na ajuda uma regra que impede salvar. "É preciso ter ao menos um requisito" também precisa aparecer no aviso quando a pessoa tenta criar.
```

```do-preview
<div class="tip-demo"><div class="row" style="gap:10px"><span class="sheet__title">Vincular recurso</span><span class="help"><span class="mi-r">help_outline</span></span></div><span class="tip">Os recursos são cadastrados em "Gestão de recursos", no menu.</span></div>
```

```dont-preview
<div class="tip-demo"><div class="row" style="gap:10px"><span class="sheet__title">Vincular recurso</span><span class="help"><span class="mi-r">help_outline</span></span></div><span class="tip">Clique aqui para obter mais informações sobre esta funcionalidade do sistema.</span></div>
```

## Tokens usados
`color.bg.brand` · `color.text.onBrand` · `color.icon.muted` · `radius.md` · `radius.xs` · `font.size.md` · `font.size.sm`

O balão padrão do Flutter não tem token próprio; o exemplo o aproxima com `color.text.muted`.

## Onde está no produto
- Ajuda: cabeçalho do `PainelIdv` (parâmetro `ajuda`: Vincular recurso, Gerar documento, Revisar com IA, Filtros de relatório) e do Novo projeto (`Modal_novo_projeto.dart`, uma por aba).
- Nome da ação: barra das telas de gestão (`_BotaoFerramenta`), ações das linhas (`_Acao`: Ver, Editar, Excluir), X dos painéis ("Fechar"), enviar no chat, aba "Abrir o assistente de IA", menu lateral (`_comDica`).
- Código: `AjudaIdv` em `idv_formulario.dart`; `_comDica` em `sidebar_flutuante.dart`.
