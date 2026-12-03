# Fábrica de Software · Design System

> Fonte de verdade visual e de interface do front-end da Fábrica de Software (Flutter web). Tokens em `tokens/tokens.json`; saídas geradas em `build/`; documentação navegável em `build/docs.html`.

**Versão:** 0.1.0 · **Última atualização:** 23/11/2026

## Status

| Fase | Status | Observações |
|---|---|---|
| 1. Descoberta | ✅ | Brief deduzido do código e da reformulação em andamento |
| 2. Identidade visual | ✅ | IDV já definida (azul-escuro + laranja, Inter); documentada, sem direções alternativas |
| 3. Tokens | ✅ | 193 tokens, tema claro + escuro (proposta); contraste validado |
| 4. Componentes | ✅ | Uma página por elemento de interface, com exemplos ao vivo |
| 5. Padrões | ✅ | Formulários, listas, filtros, feedback, estados, ações destrutivas, layout |
| 6. Documentação | ✅ | `build/docs.html` + achados |

## Brief
- **Produto:** sistema de gestão de uma fábrica de software: projetos, clientes, usuários, equipes, tecnologias, recursos e relatórios, com um assistente de IA para criar projetos.
- **Público:** coordenação e equipe da fábrica (alunos e professores do Projeto Integrador), no desktop, por longos períodos.
- **Tipo / plataformas:** app web (Flutter web), desktop primeiro; responsivo até telas médias.
- **Telas-chave:** Gestão de Projetos (grade de cards), Novo projeto (assistente com IA), telas de gestão em tabela (Clientes, Usuários, Tecnologias, Recursos), Equipes (arrastar e soltar), Relatórios (KPIs, gráficos, PDF).
- **Personalidade:** organizado, confiável, moderno, leve · eixos: sério 3/5, moderno 4/5, acessível 4/5, minimalista 4/5, arejado 3/5.
- **Restrições de marca:** azul-escuro `#0F1030` e laranja `#FF5F00` são intocáveis; fonte Inter.
- **Stack:** Flutter (Material 3 com tema próprio `temaIdv`), `google_fonts`, `fl_chart`, `flutter_map`. Este sistema exporta CSS/TS para documentação; no Flutter, os tokens vivem em `StyleProjetos` e `CoresIdv` (ver "Mapa para o código").
- **Requisitos:** WCAG 2.1 AA como meta · tema escuro estruturado nos tokens (o app ainda não troca de tema) · densidade média.
- **Escopo v1:** tokens completos, todos os componentes em uso nas telas reformuladas, padrões dos fluxos de gestão.

## Objetivo deste sistema
**Organizar e evoluir.** A IDV nova já está sendo aplicada tela a tela; o sistema registra essa IDV como regra, para as próximas telas saírem iguais sem depender de copiar código. Os poucos valores que o sistema muda (por contraste) estão em "Ajustes" abaixo e em [Achados](findings.md).

## Princípios de design
1. **Laranja só para agir.** A cor da marca marca a ação principal e o foco. Custa ter telas "mais sóbrias", mas a pessoa sempre sabe onde clicar.
2. **Uma superfície, um painel.** Todo conteúdo fica na mesma superfície clara (`bg.surface`); listas ficam num painel único com divisórias, não em blocos com sombra. Custa menos "profundidade", ganha calma e nenhum bloco destoa.
3. **Contexto não some.** Criar e editar acontece num painel que desliza da direita sobre a tela atual, nunca numa página nova nem num modal em cima de modal. Mais grupos de campos viram abas.
4. **Escolher em vez de digitar.** Valores conhecidos (níveis, tipos, clientes, pessoas) vêm em listas pesquisáveis, nunca em texto livre nem em dezenas de pílulas.
5. **Explicar em vez de culpar.** Erros dizem o que houve e o que fazer, em português claro, inclusive os da IA e do servidor.

## Identidade visual
- **Personalidade:** organizada e leve, com um toque de energia (o laranja).
- **Cor:** azul-escuro `#0F1030` (marca, texto forte, aba escolhida) · laranja `#FF5F00 → #FF8A1F` (ação principal, foco) · neutros frios tingidos de azul (`#F5F6FA` superfícies, `#E1E4EE → #F3F4FA` fundo) · feedback: vermelho `#D64545`, verde `#2E8B57`.
- **Tipografia:** Inter em tudo; base 14px; títulos de página 34px bold.
- **Forma:** cantos macios que crescem com a peça (12 campo · 14 botão/card · 18 painel · 28 painel lateral · 35 menu); bordas translúcidas finas; sombras azuladas e quase invisíveis.
- **Iconografia:** Material Icons (Flutter), preferindo `_rounded`; 22px no menu.
- **Movimento:** curto e com desaceleração (150–280ms, ease-out); painel entra pela direita.

## Como usar os tokens
- **Documentação e protótipos web:** importe `build/tokens.css` e use as variáveis semânticas (`var(--color-bg-surface)`).
- **Tailwind v4:** `@import "tailwindcss"; @import "build/tailwind.v4.css";`.
- **Flutter (o app):** os valores já existem em `StyleProjetos` e `CoresIdv`; use a tabela "Mapa para o código" para escolher o nome certo. Próximo passo sugerido: gerar `lib/theme/tokens.dart` a partir do `tokens.json`.
- **Regra:** componentes usam **somente tokens semânticos** (`bg.*`, `text.*`, `border.*`, `icon.*`), nunca primitivos nem hex.
- **Tema:** `data-theme="dark"` no `<html>` ativa a proposta de tema escuro.

### Semânticos principais
| Token | Quando usar |
|---|---|
| `color.bg.canvas` / `canvasStart` | Degradê de fundo da página |
| `color.bg.surface` | Cards, painéis de tabela, KPIs |
| `color.bg.panel` | Painel lateral, confirmações, menus suspensos |
| `color.bg.field` | Campos de formulário |
| `color.bg.subtle` | Hover de linha, cabeçalho de tabela |
| `color.bg.brand` | Aba escolhida, chip ativo, ícone do tipo de projeto |
| `color.bg.primary` → `primaryEnd` | Degradê do botão principal |
| `color.text.default` / `muted` | Texto principal / secundário |
| `color.text.accent` | Texto laranja pequeno (link, obrigatório) |
| `color.border.subtle` / `input` / `strong` / `focus` | Divisória / campo / botão de contorno / foco |

## Mapa para o código (Flutter)
| Token | No app |
|---|---|
| `color.bg.canvasStart` / `canvas` | `StyleProjetos.fundoInicio` / `fundoFim` (`gradienteFundo`) |
| `color.bg.surface` | `StyleProjetos.fundoCard`, `superficie()`, `painel()` |
| `color.bg.subtle` | `StyleProjetos.linhaHover`, `cabecalhoTabela` |
| `color.bg.field` / `border.input` | `CoresIdv.campo` / `CoresIdv.borda` (`fundoCampo`, `bordaCampo`) |
| `color.bg.selected` | `CoresIdv.azulSuave` |
| `color.bg.primarySubtle` | `CoresIdv.laranjaSuave` |
| `color.bg.brand`, `icon.default` | `StyleProjetos.azulEscuro` / `CoresIdv.azul` |
| `color.bg.primary` / `primaryEnd` | `StyleProjetos.laranja` / `laranjaClaro` (`gradienteLaranja`) |
| `color.text.default` / `muted` | `StyleProjetos.texto` / `textoSecundario` |
| `color.bg.danger`, `border.danger` | `CoresIdv.vermelho` |
| `color.bg.success` | `CoresIdv.verde` |
| `color.border.subtle` | `StyleProjetos.divisoria` |
| `color.status.*` | `EstiloStatus.de(status)` |
| `radius.card` / `button` / `panel` / `sheet` | `cardRaio` / `botaoRaio` / `painel(raio: 18)` / `sidebarAbertaRaio` |
| `size.toolbar` / `railWidth` | `controleAltura` / `sidebarLargura` |
| `font.sans` | `GoogleFonts.inter`, `fonteIdv()` |

## Tipografia: estilos
| Estilo | Tamanho | Peso | Line-height | Uso |
|---|---|---|---|---|
| Título de página | 34 | 700 | 1.2 | Topo das telas |
| Título de painel | 22 | 700 | 1.2 | Cabeçalho do painel lateral |
| Título de seção | 18 | 600 | 1.3 | Relatórios, confirmação |
| Título de card | 16 | 600 | 1.3 | Nome do projeto |
| Botão / aba | 15 | 600 | 1 | Botões, abas |
| Corpo | 14 | 400 | 1.5 | Campos, tabelas, menus |
| Descrição | 13 | 400 | 1.3 | Card, legendas longas |
| Legenda | 12 | 400–600 | 1.3 | Erros, cabeçalho de tabela |
| Etiqueta | 11 | 600 | 1 | Status |

## Componentes
Veja a lista completa, por categoria, em `build/docs.html` → Componentes. Cada página traz o que é, quando usar e não usar, exemplo ao vivo, estados, acessibilidade e onde está no código.

## Conteúdo e voz
- Tom: direto, cordial, em português do Brasil, sem jargão técnico.
- Botões: verbo + objeto ("Criar projeto", "Salvar alterações").
- Erros: o que aconteceu + como resolver; nunca a exceção crua.
- Rótulos curtos, sem dois-pontos; placeholders com exemplo ("Ex.: Sistema de estoque").

## Acessibilidade
- Meta: WCAG 2.1 AA. Contraste validado por `check_contrast.py` nos dois temas.
- Exceções conhecidas e aceitas por ora (ver Achados): texto branco sobre o laranja da marca (3,05:1) e borda dos campos (1,35:1).
- Foco visível laranja em todo elemento interativo; ações não podem depender só de hover.

## Ajustes em relação ao app
| Papel | App | Sistema | Motivo |
|---|---|---|---|
| `text.muted` | `#6E7183` | `#5F6274` | AA sobre o card |
| `bg.danger` | `#D64545` | `#C73A3A` | AA com texto branco |
| `bg.success` | `#2E8B57` | `#2A7F4F` | AA com texto branco |
| `text.accent` | `#FF5F00` | `#C24A00` | laranja em texto pequeno |
| `border.control` | navy 35% | navy 55% | checkbox desmarcado visível (3:1) |

## Governança
- **Novo componente:** existe uma necessidade real em ≥ 2 telas e não dá para compor com os existentes? Escreva a página em `components/`, revise e implemente.
- **Novo token:** é um papel novo? Adicione na camada `semantic` do `tokens.json` com `$description`, rode `check_contrast.py` e `build_tokens.py`, e registre aqui.
- **Rebuild da documentação:** `python <skill>/scripts/build_docs.py .` nesta pasta.
- **Versionamento:** SemVer. Mudança de token que quebra = major; componente novo = minor; correção = patch.

## Registro de decisões
| Data | Decisão | Motivo | Alternativas descartadas |
|---|---|---|---|
| 23/11/2026 | Documentar a IDV já reformulada, sem direções alternativas | A identidade foi decidida e está sendo aplicada; o sistema organiza | Propor 2–3 novas direções |
| 23/11/2026 | Primitivos com os valores reais (navy, slate, orange…) em vez de escalas 50–950 geradas | Escalas inventadas seriam ficção; o app usa poucos tons | `palette.py` para todas as cores |
| 23/11/2026 | Uma superfície única (`bg.surface`) para cards, tabelas e KPIs | Cards translúcidos pegavam tons diferentes do degradê | Cards brancos com sombra forte |
| 23/11/2026 | Tabelas num painel único com divisórias e `shadow.panel` | Sombras por linha formavam faixas escuras | Sombra por linha / por card |
| 23/11/2026 | Painel lateral com abas em vez de modal sobre modal | Contexto preservado; endereço do cliente virou aba | Modal de endereço por cima |
| 23/11/2026 | Listas grandes com busca (BuscaSelecaoIdv) em vez de pílulas | 100 clientes em pílulas é impraticável | Chips de filtro |
| 23/11/2026 | Tons de texto, vermelho e verde levemente escurecidos | WCAG AA | Manter os valores com falha |
| 23/11/2026 | Manter o branco sobre o laranja da marca (3,05:1) como exceção registrada | Laranja é intocável; botão usa 15px semibold | Texto azul-escuro no botão; laranja mais escuro |
| 23/11/2026 | Tema escuro só como proposta nos tokens | O botão de tema ainda está pendente (sem implementação) no app | Não estruturar o escuro |

## Changelog
- **0.1.0** (23/11/2026): versão inicial: tokens, fundamentos, componentes, padrões e achados.

## Próximos passos
- Gerar `lib/theme/tokens.dart` a partir do `tokens.json` e trocar `StyleProjetos`/`CoresIdv` por ele aos poucos.
- Aplicar os ajustes de contraste no app.
- Implementar o tema escuro (o botão já existe no menu).
- Resolver os itens de alto impacto em [Achados](findings.md).
