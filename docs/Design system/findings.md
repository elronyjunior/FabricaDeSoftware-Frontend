---
title: Achados
summary: Problemas de acessibilidade, inconsistências e dívidas encontrados no código do app, com arquivo, impacto e sugestão. Nada foi alterado no app.
---

# Achados

O app não foi alterado. Cada item traz onde está (caminho a partir de `lib/`), o impacto e uma sugestão para quando a tela for mexida. Os ajustes de cor que o sistema já propõe estão em [Cores](#/fundamentos/cores).

## Acessibilidade

| O quê | Onde | Impacto | Sugestão |
|---|---|---|---|
| Texto branco sobre o laranja da marca: 3,05:1 (rótulo de 15px) | `Widgets/Modal_de_criacao/components/painel_idv.dart` (`BotaoPrincipalIdv`) | médio | Exceção aceita por ora (marca). Se precisar de AA: rótulo 18,66px bold ou laranja `#C24A00` no início do degradê |
| Texto secundário `#6E7183` com 4,47:1 sobre o card, 4,16:1 no hover | `screens/Gerenciar_Projetos/Styles/style_projetos.dart:13` | médio | Usar `#5F6274` (`text.muted`) |
| Branco sobre o vermelho `#D64545` (4,38:1) e o verde `#2E8B57` (4,25:1) | `idv_formulario.dart:27-28` (`CoresIdv`) | médio | `#C73A3A` e `#2A7F4F` |
| Borda dos campos com 1,35:1 | `Steps/Configuracao_Inicial_Projeto_step/components.dart:9` | baixo | O fundo e o rótulo identificam o campo; para AA, borda de 35% ou mais |
| Branco sobre o degradê Atrasado/Cancelado: 2:1 a 3,8:1 | `style_projetos.dart:144-147` | médio | Texto azul-escuro, ou o fim do degradê mais escuro |
| Iniciais brancas nos avatares rosa, laranja e índigo abaixo de 4,5:1 | `Widgets/Gestao/pagina_gestao.dart:732-734` | baixo | Iniciais azul-escuras (`text.onLight`) nesses tons |
| Item atual do menu em laranja `#FF5F00` (~3:1) | `sidebar_flutuante.dart:250,257` | baixo | `text.accent` para o nome |
| Nenhum `Semantics` no app: tabela, títulos, gráficos e marcadores não são anunciados | geral | alto | Começar por `Semantics(label/selected/header)` nos componentes IDV |
| Ações de card só no hover, como `GestureDetector`, fora do teclado e do toque | `Card_Projeto.dart`, `Tecnologias.dart:183-206` | alto | Botões focáveis sempre presentes (ou menu "⋯") |
| Opções, período, chips de filtro e linhas da busca com seleção não funcionam pelo teclado | `idv_formulario.dart:704,1003,1189`, `filtros_relatorio.dart:189`, `filtro.dart:651`, `pagina_gestao.dart:1224` | alto | `FocusableActionDetector`/`InkWell` com `onTap` e atalhos |
| O marcador (checkbox) não anuncia "marcado" | `idv_formulario.dart:238` | médio | `Semantics(checked:)` |
| Avisos não são anunciados e o X não tem rótulo | `idv_formulario.dart` (`AvisosIdv`) | médio | `liveRegion: true` e `tooltip` no X |
| Busca sem rótulo acessível e sem botão de limpar | `pagina_gestao.dart:935-975` | médio | `Semantics(label:)`, botão X com o texto preenchido |
| Painel lateral sem foco inicial | `painel_idv.dart` | baixo | `autofocus` no primeiro campo |
| Tema e Sair sem dica no desktop; botão de menu do celular sem tooltip | `sidebar_flutuante.dart:486-490`; `pagina_gestao.dart:237`, `Gerenciar_projetos.dart:126`, `Gerenciar_Equipes_Screen.dart:103` | baixo | `tooltip` sempre |
| X do membro de equipe sem rótulo e sem confirmação | `Gerenciar_Equipes_Screen.dart:384,421` | baixo | Rótulo "Remover <nome>" e desfazer no aviso |
| Indicadores de carregamento azuis: o tema usa `ColorScheme.fromSeed(Colors.blue)` | `main.dart:85`; `Documento/*`, `Tests/Teste_screen.dart:93`, `Treinamentos/*`, Steps do Novo projeto | médio | Semente azul-escuro + laranja no `ColorScheme`, ou `color:` explícito |
| Texto de lista vazia em `Colors.grey[400]` (1,9:1) | `Documentos_Projeto_Screen.dart:174`, `Teste_screen.dart:136`, `ListaTreinamentosScreen.dart:193` | médio | [Estado vazio](#/componentes/estado-vazio) com `text.muted` |
| Abas sublinhadas e seletor de período sem foco de teclado | `painel_idv.dart:680`, `Relatorio_Screen.dart:755` | médio | `InkWell`/`FocusableActionDetector` |
| Ações por linha com alvo de ~30×28px | `pagina_gestao.dart:671-697` | baixo | Alvo de 36px |

## Inconsistências

| O quê | Onde | Impacto | Sugestão |
|---|---|---|---|
| Duas bibliotecas de ícones (Material + Font Awesome) e três estilos do Material | `Card_Projeto.dart:236`, `Relatorio_Screen.dart:333…`, `filtro.dart` | médio | Material `_rounded` em tudo ([Ícones](#/fundamentos/icones)) |
| Três vermelhos: `#D64545`, `#D62A1E`, `#DC2626` | `CoresIdv`, `pagina_gestao.dart:634`, `Tecnologias.dart:200`, `Card_Projeto.dart:405`, `Treinamentos/ControlePresencaScreen.dart` | médio | `bg.danger`/`text.danger` |
| Hover de linha `#ECEEF6` quase igual ao cabeçalho `#ECEEF5`; card `#F5F6FA`, campo `#F4F5FA` e fundo `#F3F4FA` quase iguais | `style_projetos.dart:63-66`, `components.dart:8` | baixo | Manter os papéis; se unificar, usar `bg.subtle` e `bg.surface` |
| Quatro implementações de avatar (cores, iniciais e tamanhos diferentes) | `pagina_gestao.dart:725`, `Gerenciar_Equipes_Screen.dart:574`, `Card_Projeto.dart:356`, `idv_formulario.dart:262`, `sidebar_flutuante.dart:360` | médio | Um `AvatarIdv` com a sequência `chart.*` |
| Botão Filtro copiado três vezes, com diferenças; três painéis de filtro distintos | `filtro.dart:30,102`, `pagina_gestao.dart:859,1059`, `Relatorio_Screen.dart:811`, `filtros_relatorio.dart:52` | alto | Um `FiltroIdv` + `PainelIdv` com [Busca com seleção](#/componentes/busca-selecao) |
| Chip escolhido laranja em um filtro e azul-escuro em outro; "Filtrar" azul-escuro contra "Aplicar filtros" laranja | `filtro.dart:494,638`, `pagina_gestao.dart:1187,1221`, `filtros_relatorio.dart:195` | médio | Chip ativo `bg.brand`; botão principal laranja |
| Contador de filtros conta critérios numa tela e valores em outra | `projetos_provider.dart:37`, `dados_relatorio.dart:79` | baixo | Contar critérios ativos |
| Foco azul-escuro em vez de laranja | `idv_formulario.dart:430,1011`, `Chat_IA_Panel.dart:317-319` | baixo | `border.focus` |
| Laranja fora de ação e foco ("Limpar filtros", X de popover) | `filtros_relatorio.dart:68`, `filtro.dart:268` | baixo | `text.default` ou botão secundário |
| Painel sobre painel ao vincular recurso | `screens/Recursos/recursos_do_projeto.dart:93,438` | médio | Vínculo como aba ou passo dentro do mesmo painel |
| `_BotaoFerramenta` e `_IconeAZ` duplicados; duas regras de grade | `Gerenciar_projetos.dart:230,441,480,557`, `pagina_gestao.dart:473,511,983,1020` | médio | Migrar Projetos para `PaginaGestao` |
| Tamanhos de fonte fora da escala: 9,5 · 12,5 · 17 · 26 · 36 | `Card_Projeto.dart:395`, `Gerenciar_Equipes_Screen.dart:464`, `Relatorio_Screen.dart:691`, `style_projetos.dart:94`, `Documento/*`, `Login/*` | baixo | Passo mais próximo da [escala](#/fundamentos/tipografia) |
| Telas ainda não migradas para a IDV usam cores de outra paleta (slate, azul, violeta) | `Treinamentos/*`, `Documento/*`, `Tests/Teste_screen.dart`, `visualizador_Projetos_Screen.dart` | médio | Migrar com os componentes deste sistema |
| Abas de Relatórios sublinhadas em laranja, diferentes da `AbasIdv` | `screens/Relatorio/Relatorio_Screen.dart:700` | baixo | Usar [Abas](#/componentes/abas) |
| Rodapé do Novo projeto refaz os botões em vez de usar `BotaoPrincipalIdv` | `Modal_novo_projeto.dart:407` | baixo | Usar [Botão](#/componentes/botao) |
| Textos variam: "Criar Usuário" × "Novo Cliente"; "Limpar filtro(s)"; "Filtrar" × "Aplicar filtros"; "Tentar de novo" × "Tentar novamente"; "Projeto(s)" com e sem maiúscula | `usuarios.dart:49`, `Relatorio_Screen.dart:225`, `Clientes.dart:85` | baixo | "Novo cliente", "Aplicar filtros", "Tentar novamente", minúsculas |
| Erro de campo com sigla em minúsculas ("Preencha o campo cnpj") | `painel_idv.dart:554` | baixo | Mensagem por campo ("Informe o CNPJ.") |
| Coluna "Contato" mostra o e-mail | `screens/Clientes/Clientes.dart:83` | baixo | Mostrar o contato ou renomear a coluna |
| Erro do mapa mostra a exceção técnica | `screens/Clientes/components/mapa_endereco.dart:337,367` | baixo | Mensagem clara, como `mensagemErroIa` |
| Checkbox padrão do Material fora da IDV | `screens/Documento/components/Secao_Widget.dart:367` | baixo | Marcador da IDV |

## Dívidas técnicas

| O quê | Onde | Impacto | Sugestão |
|---|---|---|---|
| Botão de tema sem efeito (pendente) | `Widgets/Layout_principal/layout_principal.dart:166` | médio | Implementar com os valores `dark` dos tokens |
| Tokens espalhados em `StyleProjetos`, `CoresIdv`, `ComponentsConfiguracaoInicalProjeto` e cores literais | geral | médio | Gerar `lib/theme/tokens.dart` do `tokens.json` |
| No Novo projeto, Cancelar e o X descartam tudo sem confirmar | `Widgets/Modal_de_criacao/Modal_novo_projeto.dart` | médio | Confirmar quando houver dados preenchidos |
| `ModalDeCriacao` (código morto, com barra azul) e `StyleProjetos.paginacao` sem uso | `Modal_de_criacao.dart:6,112`, `style_projetos.dart:123` | baixo | Remover |
| `vidroEscuro` definido e nunca usado | `style_projetos.dart` | baixo | Remover |
| `ClienteRow`, `UsuarioRow`, `TecnologiaRow`, `RecursosRow` definidos e não usados | telas de gestão | baixo | Remover |
| Excluir projeto fecha a confirmação antes de excluir, sem carregamento nem erro | `Card_Projeto.dart:79` | médio | Manter a confirmação com o botão carregando até a resposta |
| Projetos troca os cards por um indicador a cada recarga; ícone de erro com `Colors.red` | `Gerenciar_projetos.dart:187,197` | baixo | Recarregar mantendo a lista, como `PaginaGestao` |
| Não há como adicionar pessoa à equipe sem arrastar | `Gerenciar_Equipes_Screen.dart:559` | médio | Botão "Adicionar" com [Busca com seleção](#/componentes/busca-selecao) |
