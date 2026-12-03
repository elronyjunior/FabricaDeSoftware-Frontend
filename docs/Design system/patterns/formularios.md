---
title: Formulários no painel lateral
summary: Todo cadastro e edição abre num painel branco à direita, com campos em uma coluna, abas quando há mais de um grupo e o rodapé fixo Cancelar + ação laranja.
order: 10
---

# Formulários no painel lateral

## Problema
Quase tudo no app é cadastro: projeto, cliente (com endereço), usuário, tecnologia, recurso, vínculo de recurso, treinamento, teste. Sem um formato único, cada tela inventava o seu (modal no centro, modal de endereço por cima do modal do cliente, botões em lugares diferentes). A pessoa precisa saber onde estão os campos, o que é obrigatório e onde fica o botão de salvar, sem perder o contexto da lista que está atrás.

## Solução
Um formulário é sempre um [Painel lateral](#/componentes/painel-lateral) (`PainelIdv`) aberto com `mostrarDialogo`. Ele entra pela direita sobre o véu escuro e a lista continua visível atrás.

**Ordem, de cima para baixo:**
1. **Cabeçalho**: título com verbo e objeto ("Novo cliente", "Editar recurso", "Detalhes do cliente"), o "?" opcional de [Dica](#/componentes/dica) e o X à direita. Padding 22px em cima, 28px nas laterais.
2. **[Abas](#/componentes/abas)** (só quando há mais de um grupo de campos): ficam fora da rolagem, 24px abaixo da divisória.
3. **Corpo com rolagem**: [Seção](#/componentes/secao) (`SecaoIdv`) para nomear cada grupo, depois os campos. Padding de 28px (16px em cima quando há abas).
4. **Rodapé fixo**: divisória, ações extras à esquerda (ex.: "Limpar filtros"), depois [Botão](#/componentes/botao) secundário "Cancelar" e o principal laranja à direita, 12px entre eles.

**Campos**
- Uma coluna por padrão. [Campo de texto](#/componentes/campo-texto) (`CampoIdv`) com rótulo em cima, 8px entre rótulo e caixa e 18px entre um campo e o próximo.
- Campos curtos e relacionados ficam lado a lado com `LinhaCamposIdv`: 16px entre eles, até 3 por linha (Cidade · UF · País). Abaixo de 440px de largura o painel volta a empilhar.
- Obrigatório leva `*` laranja no rótulo. O app marca o obrigatório, que é a minoria em quase todos os painéis.
- Escolha numa lista conhecida: [Seleção](#/componentes/selecao). Poucas opções lado a lado: [Opções](#/componentes/opcoes). Lista grande (clientes, tecnologias, pessoas): [Busca com seleção](#/componentes/busca-selecao). Datas: [Período](#/componentes/periodo). Endereço: [Mapa de endereço](#/componentes/mapa-endereco) acima dos campos.
- O placeholder é um exemplo real ("Ex.: Notebook Dell", "00.000.000/0000-00"), nunca a repetição do rótulo.

**Validação**
- Cada campo mostra o erro embaixo da caixa, em vermelho. O obrigatório vazio diz "Preencha o campo …". Depois que a pessoa mexe no campo, o erro aparece e some enquanto ela digita (`AutovalidateMode.onUserInteraction`).
- No envio, todos os campos são validados. Com abas, **cada aba tem o seu `Form`** e o painel abre a primeira aba que tem erro. Quando o motivo não fica claro só pelo campo, aparece também um [Aviso](#/componentes/aviso) info ("Preencha o endereço do cliente.").
- As abas ficam montadas (`Visibility(maintainState: true)`): trocar de aba não apaga o que foi digitado.

**Carregando**
- Ao salvar, o botão principal troca o rótulo por um indicador branco, "Cancelar" e o X ficam desativados e as abas param de responder. O painel só fecha quando a operação termina.
- Erro do servidor vira um aviso de erro no canto do painel; o painel continua aberto com tudo preenchido.

```preview Novo cliente: duas abas, campos lado a lado, rodapé fixo
<div class="sheet" style="max-width:600px">
<div class="sheet__head"><span class="sheet__title">Novo cliente</span><button class="icon-btn icon-btn--muted" aria-label="Fechar"><span class="mi">close</span></button></div>
<div class="sheet__tabs"><div class="tabs" role="tablist"><button class="tabs__tab" role="tab" aria-selected="true">Dados da empresa</button><button class="tabs__tab" role="tab" aria-selected="false">Endereço</button></div></div>
<div class="sheet__body">
<h3 class="section-title">Dados da empresa</h3>
<label class="field"><span class="field__label">Razão social <span class="field__req">*</span></span><input class="input" value="Mercado Bom Ltda."></label>
<div class="fields-row"><label class="field"><span class="field__label">CNPJ <span class="field__req">*</span></span><input class="input" aria-invalid="true" aria-describedby="pf-cnpj" value=""><span class="field__error" id="pf-cnpj">Preencha o campo cnpj</span></label><label class="field"><span class="field__label">Setor</span><input class="input" placeholder="Ex.: Varejo"></label></div>
<h3 class="section-title pd-grupo">Contato</h3>
<label class="field"><span class="field__label">E-mail <span class="field__req">*</span></span><input class="input" placeholder="contato@empresa.com"></label>
<div class="fields-row"><label class="field"><span class="field__label">Telefone</span><input class="input" placeholder="(00) 00000-0000"></label><label class="field"><span class="field__label">Pessoa de contato</span><input class="input" placeholder="Nome de quem atende"></label></div>
</div>
<div class="sheet__foot"><button class="btn btn--secondary">Cancelar</button><button class="btn btn--primary">Criar cliente</button></div>
</div>
```

```preview Salvando: ação em carregamento, resto travado
<div class="sheet" style="max-width:600px">
<div class="sheet__head"><span class="sheet__title">Editar recurso</span><button class="icon-btn icon-btn--muted" aria-label="Fechar" disabled><span class="mi">close</span></button></div>
<div class="sheet__body">
<label class="field"><span class="field__label">Nome <span class="field__req">*</span></span><input class="input" value="Notebook Dell Latitude"></label>
<label class="field"><span class="field__label">Descrição</span><textarea class="textarea">Máquina da equipe de testes.</textarea></label>
</div>
<div class="sheet__foot"><button class="btn btn--secondary" disabled>Cancelar</button><button class="btn btn--primary is-loading" aria-busy="true">Salvar alterações</button></div>
</div>
```

## Variações
| Variação | Como fica | Exemplo |
|---|---|---|
| Criar | Título "Novo …", ação "Criar …" | Novo cliente, Novo recurso |
| Editar | Título "Editar …", ação "Salvar alterações" | Editar cliente |
| Ver | Título "Detalhes do …", campos somente leitura com "Não informado" no vazio, rodapé só com "Fechar" (sem `rotuloAcao`) | Detalhes do cliente |
| Com abas | `abas`, `abaAtual`, `aoTrocarAba`; um `Form` por aba | Cliente (Dados da empresa · Endereço), Novo projeto (etapas como abas) |
| Com ações extras | Botão de texto à esquerda do rodapé | Filtros do relatório ("Limpar filtros") |
| Largo | `largura` 640 para formulários com mapa ou lista de vínculos; o padrão é 600 | Cliente, Recursos do projeto |
| Novo projeto | Painel próprio (58% da tela, entre 720 e 1180px), abas abertas em qualquer ordem, [Assistente](#/componentes/assistente) de IA num painel filho ao lado | Novo projeto |

## Onde aparece no produto
- Gestão de Clientes › Novo/Editar/Detalhes do cliente: `lib/screens/Clientes/components/Cliente_modal.dart` (abas e validação por aba) e `endereco_modal.dart` (`FormularioEndereco`).
- Gestão de Recursos › Novo recurso: `lib/screens/Recursos/components/Recursos_modal.dart`.
- Gestão de Usuários: `lib/screens/Usuarios/components/usuario_modal.dart`. Gestão de Tecnologias: `lib/screens/Tecnologias/components/Tecnologia_modal.dart`.
- Projetos › Novo projeto: `lib/Widgets/Modal_de_criacao/Modal_novo_projeto.dart` (validação que leva à aba em `_criar`).
- Peças: `lib/Widgets/Modal_de_criacao/components/painel_idv.dart` (`PainelIdv`, `CampoIdv`, `LinhaCamposIdv`, `SecaoIdv`, `AbasIdv`).

## Erros comuns

```dont
Abrir um segundo modal por cima do painel para um grupo de campos (o endereço do cliente já foi assim). Use uma aba no mesmo painel.
```

```dont
Validar só a aba aberta e salvar: o erro fica escondido na outra aba. Valide todas e abra a aba com problema.
```

```dont
Fechar o painel quando o servidor recusa o envio. A pessoa perde o que digitou; mantenha aberto e mostre o aviso de erro.
```

```dont-preview
<div class="sheet" style="max-width:420px"><div class="sheet__foot" style="justify-content:flex-start"><button class="btn btn--primary">Salvar</button><button class="btn btn--primary">Cancelar</button></div></div>
```
