---
title: Feedback
summary: Erro de digitação fica embaixo do campo; resultado de uma ação vira aviso no canto superior direito; ação sem volta pede confirmação. Erros da IA passam por mensagemErroIa.
order: 40
---

# Feedback

## Problema
O app avisa coisas muito diferentes: um CNPJ vazio, um projeto criado, o servidor fora do ar, a IA sem créditos, uma exclusão prestes a acontecer. Se tudo vira o mesmo tipo de mensagem, o aviso importante some no meio dos outros e o erro de campo aparece longe do campo.

## Solução
Escolha o canal pelo **escopo** da mensagem:

| Situação | Canal | Exemplo |
|---|---|---|
| Um campo está errado ou vazio | Erro embaixo do [Campo de texto](#/componentes/campo-texto), borda vermelha | "Preencha o campo e-mail" |
| Falta algo que não é um campo só, ou o erro está em outra aba | [Aviso](#/componentes/aviso) **info** + o painel abre a aba certa | "Preencha o endereço do cliente." |
| A ação deu certo | Aviso **sucesso** | "Projeto criado!", "Ana entrou na equipe." |
| O servidor ou a IA falhou | Aviso **erro**, com o motivo | "Erro ao salvar cliente: …" |
| A ação apaga algo ou não tem volta | [Confirmação](#/componentes/confirmacao) antes de executar | "Excluir cliente" (ver [Ações destrutivas](#/padroes/acoes-destrutivas)) |
| A lista não carregou | Mensagem no lugar da lista, com "Tentar novamente" | ver [Estados de dados](#/padroes/estados-de-dados) |

**Avisos (`AvisosIdv`)**
- Aparecem no **canto superior direito**, 16px das bordas, empilhados de cima para baixo com 10px entre eles. Cartão de 360px que entra deslizando da direita (220ms).
- Três tipos, pela cor do ícone: **erro** (vermelho, `error_outline`), **sucesso** (verde, `check_circle_outline`) e **info** (azul-escuro, `info_outline`).
- Somem sozinhos: erro depois de 8s, sucesso e info depois de 5s. Sempre há um X para fechar antes.
- No máximo 3 ao mesmo tempo (o mais antigo sai). O mesmo texto não empilha duas vezes.
- Dentro de um painel lateral, o aviso aparece no canto **do painel**; fora dele, no canto do app. Depois de fechar um painel (ex.: "Projeto criado!"), use `avisarApp` para o aviso aparecer na tela de trás.
- Não existe aviso de sucesso para tudo: salvar um cliente, recurso ou usuário só fecha o painel e a lista recarrega. O sucesso aparece quando o resultado não é visível na hora (projeto criado, documento salvo, membro adicionado).

**Erros da IA**
- Todo erro de chamada à IA passa por `mensagemErroIa(erro)`, que troca a mensagem técnica por uma frase curta com o que fazer:
  - limite de uso → "A IA atingiu o limite de uso da conta. Ela volta a funcionar em DD/MM/AAAA. Enquanto isso, preencha manualmente."
  - sem créditos → "A conta da IA está sem créditos. Enquanto isso, preencha manualmente."
  - sem conexão → "Não foi possível falar com o servidor. Confira se o back-end está rodando."
  - qualquer outro → "A IA não respondeu agora. Tente novamente em instantes."
- Onde a IA responde num [Chat com IA](#/componentes/chat-ia), a mensagem entra como resposta do assistente, no próprio chat. Onde a IA preenche campos (requisitos, orçamento), vira aviso de erro.

```preview Os três tipos de aviso, empilhados no canto
<div class="pd-avisos">
<div class="pd-aviso pd-aviso--erro" role="alert"><span class="mi-r">error_outline</span><span class="pd-aviso__texto">A conta da IA está sem créditos. Enquanto isso, preencha manualmente.</span><button class="pd-aviso__x" aria-label="Fechar aviso"><span class="mi-r sm">close</span></button></div>
<div class="pd-aviso pd-aviso--sucesso" role="status"><span class="mi-r">check_circle_outline</span><span class="pd-aviso__texto">Projeto criado!</span><button class="pd-aviso__x" aria-label="Fechar aviso"><span class="mi-r sm">close</span></button></div>
<div class="pd-aviso pd-aviso--info" role="status"><span class="mi-r">info_outline</span><span class="pd-aviso__texto">Preencha o endereço do cliente.</span><button class="pd-aviso__x" aria-label="Fechar aviso"><span class="mi-r sm">close</span></button></div>
</div>
```

```preview Erro de campo: fica junto do campo, não em aviso
<div class="stack" style="max-width:460px">
<label class="field"><span class="field__label">E-mail <span class="field__req">*</span></span><input class="input" aria-invalid="true" aria-describedby="fb-e" value=""><span class="field__error" id="fb-e">Preencha o campo e-mail</span></label>
</div>
```

## Variações
- **Aviso fora do painel, sem `AvisosIdv` por perto**: `avisar` cai num SnackBar comum com a cor do tipo. É um caminho de reserva; as telas do app têm o `AvisosIdv` global do `LayoutPrincipal`.
- **Erro dentro de uma etapa com IA**: no Diagrama de caso de uso, o erro aparece no próprio painel da etapa (texto de `mensagemErroIa`), não em aviso.

## Onde aparece no produto
- Avisos: `lib/Widgets/Modal_de_criacao/components/idv_formulario.dart` (`TipoAviso`, `avisar`, `avisarApp`, `AvisosIdv`, `_CartaoAviso`, `mensagemErroIa`); o global fica em `lib/Widgets/Layout_principal/layout_principal.dart`.
- Info que leva à aba: `lib/screens/Clientes/components/Cliente_modal.dart` (`_submitClienteForm`) e `lib/Widgets/Modal_de_criacao/Modal_novo_projeto.dart` (`_criar`: "Preencha a aba … para continuar.").
- Sucesso: Novo projeto ("Projeto criado!"), Equipe ("… entrou na equipe.", "… saiu da equipe."), Documentos ("Documento salvo!").
- Erros da IA: etapas Levantamento de requisitos, Planejamento e orçamento e Diagrama de caso de uso em `lib/Widgets/Modal_de_criacao/components/Steps/`.

## Erros comuns

```dont
Mostrar "Exception: XMLHttpRequest error" para a pessoa. Erros da IA passam por mensagemErroIa; os outros dizem o que não deu certo ("Erro ao salvar cliente: …").
```

```dont
Usar aviso para dizer que um campo está vazio quando o campo está visível. O erro vai embaixo do campo; o aviso é para o que não tem um campo à vista.
```

```dont
Confirmar com aviso de sucesso uma ação que a pessoa acabou de ver acontecer (a linha já apareceu na lista). Aviso demais faz os importantes passarem despercebidos.
```

```dont
Usar o laranja para avisos. Laranja é da ação principal e do foco; os avisos usam vermelho, verde e azul-escuro.
```
