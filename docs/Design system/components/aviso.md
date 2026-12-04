---
title: Aviso
summary: Mensagem curta no canto superior direito para erro, sucesso ou informação, com X para fechar.
status: estável
order: 60
code: lib/Widgets/Modal_de_criacao/components/idv_formulario.dart (AvisosIdv, avisar, avisarApp)
---

# Aviso

## O que é
Uma mensagem passageira que confirma o resultado de uma ação ("Projeto criado.") ou explica um problema ("Não foi possível falar com o servidor."). Aparece no **canto superior direito** do painel aberto ou, fora dele, da tela inteira, e tem um X para fechar. No código: `avisar(context, texto, tipo:)` e, sem contexto (depois de fechar um painel), `avisarApp(texto)`.

## Quando usar
- Resultado de salvar, excluir, vincular.
- Erros que não são de um campo específico: servidor fora, IA sem resposta, falha ao buscar o endereço.
- Dicas rápidas durante o preenchimento ("Preencha o endereço do cliente.").

## Quando não usar
- Erro de um campo: mostre embaixo do [Campo de texto](#/componentes/campo-texto).
- Quando a pessoa precisa decidir algo: use a [Confirmação](#/componentes/confirmacao).
- Lista sem itens: use o [Estado vazio](#/componentes/estado-vazio).

## Exemplo

```preview Tipos (AvisosIdv)
<div class="stack" style="gap:10px">
<div class="toast toast--erro" role="alert"><span class="mi-r" aria-hidden="true">error_outline</span><span>Não foi possível falar com o servidor. Confira se o back-end está rodando.</span><button class="toast__close" aria-label="Fechar aviso"><span class="mi-r" style="font-size:18px">close</span></button></div>
<div class="toast toast--sucesso" role="status"><span class="mi-r" aria-hidden="true">check_circle_outline</span><span>Cliente salvo.</span><button class="toast__close" aria-label="Fechar aviso"><span class="mi-r" style="font-size:18px">close</span></button></div>
<div class="toast toast--info" role="status"><span class="mi-r" aria-hidden="true">info_outline</span><span>Preencha o endereço do cliente.</span><button class="toast__close" aria-label="Fechar aviso"><span class="mi-r" style="font-size:18px">close</span></button></div>
</div>
```

```preview Reserva sem a camada de avisos (SnackBar do Material)
<div class="snack snack--erro">Erro ao salvar cliente.</div>
```

## Anatomia
1. **Contêiner**: cartão branco (`bg.panel`) de 360px, raio 14px, borda `border.input`, sombra `shadow.overlay`. É a única sombra dentro do painel.
2. **Ícone por tipo** (20px): erro `error_outline_rounded` vermelho, sucesso `check_circle_outline_rounded` verde, informação `info_outline_rounded` azul-escuro.
3. **Texto**: Inter 13px, altura de linha 1.45, `text.default`.
4. **X**: `close_rounded` 18px em `icon.muted`, fecha antes do tempo.
5. **Entrada**: desliza 24px da direita e aparece em 220ms (ease-out-cubic).

## Variações
| Tipo | `TipoAviso` | Quando |
|---|---|---|
| Erro | `erro` (padrão) | Algo não aconteceu |
| Sucesso | `sucesso` | Ação concluída |
| Informação | `info` | Orientação, sem erro |

## Comportamento
- Some sozinho depois de 8s (erro) ou 5s (sucesso e informação), ou no X.
- Dentro de um [Painel lateral](#/componentes/painel-lateral), fica no canto do painel; fora dele, no canto da tela (`AvisosIdv.global`, no `LayoutPrincipal`).
- Sem a camada de avisos, cai no `SnackBar` do Material, com fundo sólido na cor do tipo.
- Vários avisos se empilham, com 10px entre eles.
- Erros da IA passam por `mensagemErroIa`, que troca a mensagem técnica por uma frase clara (limite de uso, sem créditos, servidor fora).

## Acessibilidade
- Os avisos não são anunciados para leitores de tela (não há `liveRegion` nem `SemanticsService.announce` em `AvisosIdv`). Ver [Achados](#/achados/achados).
- O tipo não depende só da cor: cada tipo tem um ícone próprio e o texto diz o que houve.
- O X é um `InkWell` sem rótulo; adicione `tooltip`/`Semantics(label: 'Fechar aviso')`.

## Conteúdo
- Erro: o que houve + o que fazer ("Não foi possível falar com o servidor. Confira se o back-end está rodando.").
- Sucesso: curto, no passado ("Projeto criado.").
- Nunca mostre a exceção crua (`Exception: XMLHttpRequest error`).

## Faça e não faça

```do
Traduzir o erro técnico numa frase que a pessoa entende e consegue resolver.
```

```dont
Mostrar "Erro ao salvar cliente: Exception: …" com o texto da exceção.
```

## Tokens usados
`color.bg.panel` · `color.border.input` · `color.bg.danger` · `color.bg.success` · `color.icon.default` · `color.icon.muted` · `color.text.default` · `radius.button` · `shadow.overlay` · `font.size.md` · `duration.enter`

## Onde está no produto
- Todos os painéis e telas; erros da IA no Novo projeto.
- Código: `AvisosIdv`, `avisar`, `avisarApp`, `mensagemErroIa` em `idv_formulario.dart`.
