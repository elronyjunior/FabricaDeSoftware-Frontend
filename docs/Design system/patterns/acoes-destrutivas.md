---
title: Ações destrutivas
summary: Excluir sempre passa pela ConfirmacaoIdv com botão vermelho e o nome do item; desvincular avisa que o cadastro continua; tirar alguém da equipe é direto, porque volta com um arrasto.
order: 60
---

# Ações destrutivas

## Problema
Excluir um cliente, um projeto ou um documento não tem volta no back-end. Ao mesmo tempo, nem toda remoção apaga algo: tirar um recurso de um projeto ou uma pessoa de uma equipe só desfaz um vínculo. Tratar tudo igual ou pede confirmação demais (a pessoa passa a clicar sem ler) ou de menos (perde dados).

## Solução
**A confirmação é proporcional ao que se perde.**

| Ação | O que se perde | Como o app faz |
|---|---|---|
| **Excluir** (cliente, recurso, usuário, tecnologia, projeto, documento, teste) | O registro, para sempre | [Confirmação](#/componentes/confirmacao) com botão de perigo |
| **Desvincular recurso do projeto** | O vínculo e o custo/período informados; o recurso continua cadastrado | Confirmação com botão de perigo e o texto dizendo que o cadastro fica |
| **Remover pessoa da equipe** | Só o vínculo, que volta arrastando a pessoa de novo | Sem confirmação: remove na hora e mostra [Aviso](#/componentes/aviso) de sucesso ("Ana saiu da equipe.") |
| **Remover seção do documento** | A seção (até salvar) | Confirmação "Remover seção" |

**Como montar a confirmação (`ConfirmacaoIdv`)**
1. Abre com `mostrarDialogo`, no centro, sobre o mesmo véu escuro dos painéis. Cartão branco de 460px, raio 28px, padding 28px.
2. Ícone de lixeira em círculo vermelho claro de 46px (com `perigo: false`, vira "?" laranja).
3. **Título** com verbo + objeto, 20px bold: "Excluir cliente", "Desvincular recurso".
4. **Mensagem** que nomeia o item e diz a consequência: "Mercado Bom Ltda. será excluído. Essa ação não pode ser desfeita."
5. Botões à direita, 26px abaixo do texto: "Cancelar" ([Botão](#/componentes/botao) secundário) e a ação com **o mesmo verbo do título** ("Excluir cliente", "Desvincular") no botão de perigo vermelho.
6. Ao confirmar: o botão mostra o carregamento e "Cancelar" trava. Deu certo, fecha e a lista recarrega. Deu erro, mostra aviso de erro ("Não foi possível desvincular: …") e a confirmação continua aberta.

**De onde a ação sai**
- Na tabela, o ícone de lixeira vermelho é o último das ações da linha (depois de Ver e Editar). Nos cards, a lixeira fica entre as ações do card.
- Desvincular usa o ícone `link_off` em vermelho, para não ser confundido com excluir.
- O botão de perigo nunca é laranja e nunca aparece fora da confirmação.

```preview Excluir: nome do item, consequência e botão de perigo
<div class="pd-confirmacao" role="alertdialog" aria-labelledby="ad-t" aria-describedby="ad-m">
<span class="confirm__icon"><span class="mi-r">delete_outline</span></span>
<span class="confirm__title" id="ad-t">Excluir cliente</span>
<p class="confirm__text" id="ad-m">Mercado Bom Ltda. será excluído. Essa ação não pode ser desfeita.</p>
<div class="row"><button class="btn btn--secondary">Cancelar</button><button class="btn btn--danger">Excluir cliente</button></div>
</div>
```

```preview Desvincular: o cadastro continua
<div class="pd-confirmacao" role="alertdialog" aria-labelledby="ad-t2" aria-describedby="ad-m2">
<span class="confirm__icon"><span class="mi-r">delete_outline</span></span>
<span class="confirm__title" id="ad-t2">Desvincular recurso</span>
<p class="confirm__text" id="ad-m2">Notebook Dell sai do projeto "Sistema de estoque". O recurso continua no cadastro e pode ser vinculado de novo.</p>
<div class="row"><button class="btn btn--secondary" disabled>Cancelar</button><button class="btn btn--danger is-loading" aria-busy="true">Desvincular</button></div>
</div>
```

```preview Remover da equipe: direto, com aviso de sucesso
<div class="row" style="align-items:flex-start;gap:24px">
<span class="chip" style="height:34px;padding:0 4px 0 4px"><span class="avatar avatar--sm avatar--c5">AS</span>Ana Souza<button aria-label="Remover Ana Souza da equipe"><span class="mi-r sm">close</span></button></span>
<div class="pd-aviso pd-aviso--sucesso" role="status"><span class="mi-r">check_circle_outline</span><span class="pd-aviso__texto">Ana Souza saiu da equipe.</span><button class="pd-aviso__x" aria-label="Fechar aviso"><span class="mi-r sm">close</span></button></div>
</div>
```

## Variações
- **`perigo: false`**: a mesma confirmação para uma decisão que não apaga nada; ícone "?" e botão laranja.
- **Confirmação dentro de um painel**: aberta de dentro do painel de Recursos do projeto, aparece por cima dele (a camada de modais empilha). É o único caso aceito de diálogo sobre painel: uma pergunta curta, não um formulário.
- **Ações destrutivas no cliente**: o painel do cliente tem um modo `delete` que já abre direto na confirmação.

## Onde aparece no produto
- Componente: `lib/Widgets/Modal_de_criacao/components/painel_idv.dart` (`ConfirmacaoIdv`, `BotaoPrincipalIdv(perigo: true)`).
- Excluir: `lib/screens/Clientes/components/Cliente_modal.dart`, `lib/screens/Recursos/components/Recursos_modal.dart`, `lib/screens/Usuarios/components/usuario_modal.dart`, `lib/screens/Tecnologias/components/Tecnologia_modal.dart`, `lib/screens/Gerenciar_Projetos/components/Card_Projeto.dart` (`_excluir`), `lib/screens/Documento/Documentos_Projeto_Screen.dart`.
- Desvincular: `lib/screens/Recursos/recursos_do_projeto.dart` (`_desvincular`, `_ConfirmarDesvincular`).
- Remover da equipe: `lib/screens/Equipe/Gerenciar_Equipes_Screen.dart` (`_remover`, `_ChipMembro`).

## Erros comuns

```dont
"Tem certeza?" sem dizer o quê. A mensagem nomeia o item ("Mercado Bom Ltda. será excluído.") e a consequência.
```

```dont
Botão "OK" ou "Confirmar". O botão repete a ação do título: "Excluir cliente", "Desvincular".
```

```dont
Fechar a confirmação antes de a exclusão terminar. Se o servidor recusar, a pessoa não fica sabendo; espere o resultado com o botão carregando e mostre o erro.
```

```dont
Pedir confirmação para tirar alguém da equipe. Volta com um arrasto; confirmação ali só treina a pessoa a clicar sem ler.
```

```dont-preview
<div class="row"><button class="btn btn--primary">Excluir cliente</button></div>
```
