---
title: Assistente de IA
summary: Conversa com a IA para ajustar requisitos e diagramas do projeto: bolhas azul-escuras da pessoa, bolhas brancas da IA, sugestões prontas e envio com Enter.
status: beta
order: 58
code: lib/Widgets/Modal_de_criacao/components/Chat_IA_Panel.dart (ChatIAPanel) · idv_formulario.dart (mensagemErroIa, AssistenteIdv)
---

# Assistente de IA

## O que é
Um painel de conversa (`ChatIAPanel`) em que a pessoa pede ajustes em linguagem natural e a IA responde. Ele **só exibe** a conversa: cada passo que o usa (Requisitos, Casos de uso) guarda as próprias mensagens e a sessão, e decide o que fazer com a resposta (atualizar a lista de requisitos, redesenhar o diagrama). A memória de verdade fica no back-end; a lista de bolhas é refeita quando o passo é montado de novo.

Tem três partes: **cabeçalho** (ícone de varinha, "Assistente IA" e uma frase do que ele faz), **conversa** (bolhas ou, vazia, a tela de boas-vindas com sugestões) e **campo de envio** (caixa de texto + botão de seta).

## Quando usar
- Para ajustar um conteúdo que a IA já gerou ou pode gerar: lista de requisitos, diagrama de casos de uso.
- Ao lado do conteúdo que ele altera, para a pessoa ver o efeito de cada pedido.

## Quando não usar
- Para perguntas de ajuda sobre um campo: use a [Dica](#/componentes/dica) ("?").
- Para gerar algo de uma vez, com um clique: use um [Botão](#/componentes/botao) ("Gerar requisitos com IA") e mostre o resultado; o chat entra depois, para ajustes.
- Para mensagens do sistema (salvou, falhou): use o [Aviso](#/componentes/aviso).

## Exemplo

```preview Conversa vazia com sugestões e conversa em andamento (IA digitando)
<div class="row" style="align-items:flex-start">
<section class="chat" aria-label="Assistente IA" style="max-width:360px">
<header class="chat__head"><span class="ai-ico" aria-hidden="true"><span class="mi-r">auto_fix_high</span></span><div class="chat__head-txt"><div class="chat__title">Assistente IA</div><div class="chat__sub">Crio e ajusto os requisitos do projeto.</div></div></header>
<div class="chat__body"><div class="chat__empty"><span class="ai-ico ai-ico--lg" aria-hidden="true"><span class="mi-r">auto_fix_high</span></span><div class="chat__empty-title">Como posso ajudar?</div><div class="chat__empty-text">Peça o que quiser ajustar e eu atualizo para você.</div>
<div class="chat__sugs"><button class="chat__sug"><span>Sugira requisitos a partir do escopo</span><span class="mi-r" aria-hidden="true">arrow_forward</span></button><button class="chat__sug"><span>Adicione requisitos de segurança</span><span class="mi-r" aria-hidden="true">arrow_forward</span></button><button class="chat__sug"><span>Revise as prioridades da lista</span><span class="mi-r" aria-hidden="true">arrow_forward</span></button></div></div></div>
<footer class="chat__foot"><textarea class="chat__input" rows="1" placeholder="Peça um ajuste nos requisitos..." aria-label="Mensagem para o assistente"></textarea><button class="chat__send" aria-label="Enviar" title="Enviar"><span class="mi-r" aria-hidden="true">arrow_upward</span></button></footer>
</section>
<section class="chat" aria-label="Assistente IA" style="max-width:360px">
<header class="chat__head"><span class="ai-ico" aria-hidden="true"><span class="mi-r">auto_fix_high</span></span><div class="chat__head-txt"><div class="chat__title">Assistente IA</div><div class="chat__sub">Crio e ajusto os requisitos do projeto.</div></div></header>
<div class="chat__body" aria-live="polite">
<div class="msg msg--user"><div class="bubble">Adicione 2 requisitos de segurança</div></div>
<div class="msg msg--ai"><span class="ai-ico ai-ico--sm" aria-hidden="true"><span class="mi-r">auto_fix_high</span></span><div class="bubble">Pronto! Adicionei "Senhas com no mínimo 8 caracteres" e "Sessão expira após 30 minutos".</div></div>
<div class="msg msg--user"><div class="bubble">Deixe o segundo com prioridade alta</div></div>
<div class="msg msg--ai"><span class="ai-ico ai-ico--sm" aria-hidden="true"><span class="mi-r">auto_fix_high</span></span><div class="bubble"><span class="typing" role="status" aria-label="Assistente digitando"><i></i><i></i><i></i></span></div></div>
</div>
<footer class="chat__foot"><textarea class="chat__input" rows="1" disabled placeholder="Peça um ajuste nos requisitos..." aria-label="Mensagem para o assistente"></textarea><button class="chat__send" disabled aria-label="Enviando"><span class="spinner spinner--sm" aria-hidden="true"></span></button></footer>
</section>
</div>
```

```preview Desabilitado (diagrama ainda não gerado), erro da IA e painel filho com X
<div class="row" style="align-items:flex-start">
<section class="chat" aria-label="Assistente IA" style="max-width:360px;height:420px">
<header class="chat__head"><span class="ai-ico" aria-hidden="true"><span class="mi-r">auto_fix_high</span></span><div class="chat__head-txt"><div class="chat__title">Assistente IA</div><div class="chat__sub">Ajusto o diagrama de casos de uso.</div></div></header>
<div class="chat__body"><div class="chat__empty"><span class="ai-ico ai-ico--lg" aria-hidden="true"><span class="mi-r">auto_fix_high</span></span><div class="chat__empty-title">Como posso ajudar?</div><div class="chat__empty-text">Gere o diagrama com o botão ao lado e depois peça os ajustes aqui.</div></div></div>
<footer class="chat__foot"><textarea class="chat__input" rows="1" disabled placeholder="Indisponível por enquanto" aria-label="Mensagem para o assistente"></textarea><button class="chat__send" disabled aria-label="Enviar"><span class="mi-r" aria-hidden="true">arrow_upward</span></button></footer>
</section>
<section class="chat chat--child" aria-label="Assistente IA" style="max-width:360px;height:420px">
<header class="chat__head"><span class="ai-ico" aria-hidden="true"><span class="mi-r">auto_fix_high</span></span><div class="chat__head-txt"><div class="chat__title">Assistente IA</div><div class="chat__sub">Crio e ajusto os requisitos do projeto.</div></div><button class="icon-btn icon-btn--muted" aria-label="Fechar assistente" title="Fechar assistente"><span class="mi-r" aria-hidden="true">close</span></button></header>
<div class="chat__body">
<div class="msg msg--user"><div class="bubble">Remova o requisito de login social</div></div>
<div class="msg msg--ai"><span class="ai-ico ai-ico--sm" aria-hidden="true"><span class="mi-r">auto_fix_high</span></span><div class="bubble">Não foi possível falar com o servidor. Confira se o back-end está rodando.</div></div>
</div>
<footer class="chat__foot"><textarea class="chat__input" rows="1" placeholder="Peça um ajuste nos requisitos..." aria-label="Mensagem para o assistente"></textarea><button class="chat__send" aria-label="Enviar" title="Enviar"><span class="mi-r" aria-hidden="true">arrow_upward</span></button></footer>
</section>
</div>
```

## Anatomia
1. **Contêiner**: fundo branco (`bg.panel`), raio 14px. Embutido na página, tem borda `border.input`; como painel filho do [Painel lateral](#/componentes/painel-lateral), não tem borda e usa raio 28px.
2. **Ícone da IA**: quadrado azul-escuro (`bg.brand`) com raio de 30% do tamanho e a varinha mágica em laranja claro (`bg.primary-end`). Três tamanhos: 40px no cabeçalho, 56px na conversa vazia e 28px ao lado de cada bolha da IA. No código é `FontAwesomeIcons.wandMagicSparkles`; nos exemplos usamos o Material `auto_fix_high`, o mais próximo.
3. **Cabeçalho**: "Assistente IA" (17px bold) e a frase do passo (13px, `text.muted`, até 2 linhas). X opcional à direita ([Botão de ícone](#/componentes/botao-icone) "Fechar assistente").
4. **Área da conversa**: fundo `bg.field`, separada por divisórias `border.input`.
5. **Bolha da pessoa**: à direita, `bg.brand` com texto branco. **Bolha da IA**: à esquerda, branca com borda `border.input`, ícone da IA ao lado. Ambas com raio 16px e uma ponta de 4px no canto de baixo do lado de quem fala; 14px, altura de linha 1,5; o texto pode ser selecionado.
6. **Sugestão**: linha branca com borda, raio 12px, texto 14px medium e seta `arrow_forward`.
7. **Campo de envio**: caixa `bg.field`, raio 14px, de 1 a 4 linhas; botão quadrado de 48px, `bg.brand`, raio 14px, com `arrow_upward`.

## Variações e tamanhos
| Variação | Como aparece | Onde |
|---|---|---|
| Embutido | Borda fina, raio 14px, altura fixa de 520px | Passo de Requisitos, ao lado da lista |
| Painel filho | Sem borda, raio 28px, com X | Aberto ao lado do painel "Novo projeto" (via `AssistenteIdv`) |
| Desabilitado | Texto de `avisoDesabilitado` na conversa vazia; campo "Indisponível por enquanto"; sem sugestões | Casos de uso, antes de gerar o diagrama |

## Estados
| Estado | Como aparece |
|---|---|
| Vazio | Ícone grande, "Como posso ajudar?", frase de apoio e as sugestões |
| Conversando | Bolhas em ordem; rola sozinho até a última (250ms) |
| IA respondendo | Bolha com três pontos que acendem em sequência (ciclo de 1,1s); campo e botão desativados; o botão mostra um indicador circular |
| Erro da IA | A própria IA "responde" com uma mensagem curta de `mensagemErroIa` |
| Desabilitado | Campo e botão desativados (botão a 35% de opacidade) |
| Foco no campo | Borda **azul-escura** (`CoresIdv.azul`), não laranja como nos outros campos. Ver [Achados](#/achados/achados) |

## Comportamento
- **Enter** envia (`onSubmitted`); o campo cresce até 4 linhas. Texto vazio ou só espaços não é enviado. Ao enviar, o campo é limpo.
- Tocar numa sugestão envia o texto dela na hora.
- Não dá para enviar enquanto a IA responde (`isLoading`) nem quando está desabilitado.
- Erros de chamada viram texto amigável (`mensagemErroIa`): limite de uso (com a data de volta, quando a API informa), conta sem créditos, servidor fora do ar, ou "A IA não respondeu agora. Tente novamente em instantes." Fora do chat, o mesmo texto vai para um [Aviso](#/componentes/aviso).
- A conversa só existe enquanto o passo está montado; ao voltar ao passo, as bolhas começam vazias, mas a sessão no back-end continua.

## Acessibilidade
- O botão de enviar e o X são `IconButton` com `tooltip` ("Enviar", "Fechar assistente"): têm nome acessível.
- **Mensagens novas não são anunciadas**: não há região viva (`Semantics(liveRegion: true)`). Quem usa leitor de tela não sabe que a IA respondeu. No exemplo, o `aria-live="polite"` mostra o que falta.
- Os três pontos de "digitando" não têm rótulo; precisam de `Semantics(label: 'Assistente digitando')`.
- As bolhas não dizem quem fala: o lado e a cor são a única pista. Falta prefixar "Você:" / "Assistente:" na semântica.
- O campo não tem rótulo, só o placeholder, que some ao digitar.
- Contraste: texto branco sobre `bg.brand` e texto `text.default` sobre branco passam com folga. A varinha laranja clara sobre azul-escuro é decorativa.
- A animação dos pontos não respeita "reduzir movimento".

## Conteúdo
- Subtítulo diz o que o assistente faz **nesta aba**, na primeira pessoa: "Crio e ajusto os requisitos do projeto.", "Ajusto o diagrama de casos de uso."
- Placeholder com um pedido de exemplo: "Peça um ajuste nos requisitos...".
- Sugestões são pedidos completos, no imperativo, de até ~6 palavras: "Adicione um ator Administrador".
- Erro diz o que aconteceu e o que fazer: "A conta da IA está sem créditos. Enquanto isso, preencha manualmente."
- O título no app é "Assistente IA"; nesta documentação o componente se chama "Assistente de IA".

## Faça e não faça

```do
Explicar no estado desabilitado o que destrava a conversa ("Gere o diagrama com o botão ao lado e depois peça os ajustes aqui.").
```

```dont
Mostrar o erro técnico da API na bolha ("XMLHttpRequest error", "usage limits"). Passe sempre por `mensagemErroIa`.
```

```do-preview
<div class="chat__sugs" style="max-width:320px"><button class="chat__sug"><span>Inclua um caso de uso de cancelamento</span><span class="mi-r" aria-hidden="true">arrow_forward</span></button></div>
```

```dont-preview
<div class="chat__sugs" style="max-width:320px"><button class="chat__sug" style="background:var(--color-bg-primary);color:var(--color-text-on-primary)"><span>Cancelamento?</span><span class="mi-r" aria-hidden="true">arrow_forward</span></button></div>
```

## Tokens usados
`color.bg.panel` · `color.bg.field` · `color.bg.brand` · `color.bg.primary-end` · `color.border.input` · `color.text.default` · `color.text.muted` · `color.text.on-brand` · `color.icon.muted` · `radius.card` · `radius.sheet` · `radius.button` · `radius.control` · `shadow.overlay` · `font.size.base` · `font.size.md` · `font.size.2xl` · `font.weight.bold`

## Onde está no produto
- Novo projeto → passo **Requisitos** (embutido, 520px de altura, e como painel filho).
- Novo projeto → passo **Casos de uso** (diagrama), desabilitado até o diagrama ser gerado.
- Código: `Chat_IA_Panel.dart` (`ChatIAPanel`, `_Sugestao`, `_Digitando`); usos em `Levantamentos_Requisitos_step.dart` e `Diagrama_Caso_Uso_step.dart`; erros em `idv_formulario.dart` (`mensagemErroIa`).
