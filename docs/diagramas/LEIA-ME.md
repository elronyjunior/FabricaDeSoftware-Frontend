# Diagramas do projeto (editáveis)

Cada pasta tem, em primeiro lugar, o **arquivo original da figura**, no mesmo programa em que a imagem do trabalho foi feita (draw.io ou brModelo). Abrindo esse arquivo, o desenho é igual ao do documento e já tem todas as alterações da revisão da banca. Dentro de cada pasta, a subpasta `Outras_versoes_texto` guarda versões em texto (PlantUML, Mermaid, DBML e SQL). Elas têm o mesmo conteúdo, mas o programa organiza o desenho sozinho, então a aparência é outra.

As imagens atualizadas de cada figura (PNG, as mesmas da monografia) ficam em [`imagens/`](imagens/). As capturas das telas do sistema ficam em [`../telas/`](../telas/).

## Arquivos originais (iguais às figuras do trabalho)

| Pasta | Arquivo | Programa | Onde abrir |
|---|---|---|---|
| Figura01_Casos_de_Uso | `Figura01_Casos_de_Uso.drawio` | draw.io | https://app.diagrams.net |
| Figura02_Arquitetura | `Figura02_Arquitetura.drawio` | draw.io | https://app.diagrams.net |
| Figura03_Modelo_Conceitual | `Figura03_Modelo_Conceitual_brModelo.xml` | brModelo | brModelo (programa para computador) |
| Figura04_Modelo_Logico (e Apêndice A) | `Figura04_Modelo_Logico_brModelo.xml` | brModelo | brModelo (programa para computador) |
| Figura05_Diagrama_de_Classes (e Apêndice B) | `Figura05_Diagrama_de_Classes.drawio` | draw.io | https://app.diagrams.net |
| Figura06_Diagrama_de_Atividades | `Figura06_Diagrama_de_Atividades.drawio` | draw.io | https://app.diagrams.net |
| ApendiceC_Classes_Codigo_Fonte | `ApendiceC_Classes_do_Codigo_Fonte.drawio` | draw.io | https://app.diagrams.net |

O Apêndice A é a Figura 4 em tamanho maior, e o Apêndice B é um recorte da Figura 5. Por isso eles usam o mesmo arquivo.

### draw.io (`.drawio`)

1. Entre em https://app.diagrams.net (não precisa de conta). Se perguntar onde salvar, escolha **Dispositivo**.
2. Menu **Arquivo > Abrir de > Dispositivo** e selecione o arquivo `.drawio`. Também dá para arrastar o arquivo para dentro da página.
3. Para salvar: **Arquivo > Salvar** (continua `.drawio`). Para gerar a imagem: **Arquivo > Exportar como > PNG**.

Também existe o draw.io para computador (https://www.drawio.com) e a extensão "Draw.io Integration" do VS Code. Os dois abrem o arquivo com dois cliques.

### brModelo (`_brModelo.xml`)

1. Baixe o brModelo em https://github.com/chcandido/brModelo/releases (arquivo `brModelo.jar`; precisa do Java instalado).
2. No brModelo, use **Arquivo > Abrir**, mude o tipo de arquivo para XML se for preciso e escolha o `.xml`.
3. Depois de abrir, use **Arquivo > Salvar** para gravar no formato próprio do brModelo (`.brM3`). Para gerar a imagem, use a opção de exportar como imagem.

Os arquivos estão em XML, o formato de exportação do próprio brModelo. O `.brM3` antigo ficou de fora porque é da versão anterior à banca, sem as alterações.

## Alterações da revisão da banca que já estão nos arquivos

- **Figura 2:** plataformas "Web · Android"; Node.js 20; texto do login com Google ("firebase_auth (login Google, só Web) — token trocado por JWT na API").
- **Figura 3 (modelo conceitual):**
  - foi removido o relacionamento "possui" entre PROJETO e TREINAMENTO, como o professor pediu;
  - entrou o atributo foto_url em USUÁRIO;
  - entraram quantidade e tipo_cobranca no relacionamento aloca.
- **Figura 4 / Apêndice A (modelo lógico):** foto_url em `usuarios`; quantidade e tipo_cobranca em `recursos_projeto`. A ligação `treinamentos.projeto_id` continua no modelo lógico, porque ela existe no banco de dados real e no texto do trabalho. A alteração do professor foi só no modelo conceitual.
- **Figura 5 / Apêndice B (classes):** fotoUrl em Usuario; quantidade e cobranca em RecursoProjeto; a enumeração CobrancaRecurso (hora, mes, unico).
- **Figuras 1 e 6:** não mudaram.
- **Apêndice C:** a imagem do trabalho não tinha arquivo de origem. Este `.drawio` foi montado com as mesmas posições, cores e textos da figura.

## Página de prévias

Abra `_Previas/index.html` (dois cliques). A página mostra cada figura como está no trabalho, a partir do arquivo original:

- nos arquivos draw.io, o botão **Abrir e editar no draw.io** abre o diagrama já carregado no site, pronto para editar. Para guardar a edição, use **Arquivo > Salvar como**;
- nos do brModelo, a página mostra a imagem do trabalho e o link para baixar o programa.

As versões em texto não aparecem na página. Elas ficam só nas pastas `Outras_versoes_texto`.

As imagens da página são da versão de 05/12/2026 e não se atualizam sozinhas se você editar um arquivo.

## Versões em texto (`Outras_versoes_texto`)

| Formato | Onde abrir |
|---|---|
| Mermaid (`.mmd`) | https://mermaid.live: apague o exemplo e cole o conteúdo |
| PlantUML (`.puml`) | https://www.plantuml.com/plantuml/uml ou https://www.planttext.com |
| DBML (`.dbml`) | https://dbdiagram.io: apague o exemplo e cole o conteúdo |
| SQL (`.sql`) | dbdiagram.io, em **Import > From PostgreSQL** |

- Na Figura 3, o `.puml` usa a notação de Chen (`@startchen`). Ela só funciona no site oficial do PlantUML, que tem a versão mais nova.
- Na Figura 6, o Mermaid não tem raias, então o `.puml` fica mais fiel.

## Testes feitos em 05/12/2026

- **draw.io:** os cinco arquivos foram abertos no visualizador oficial do draw.io e comparados com as figuras do trabalho. A Figura 5 também foi aberta no editor do app.diagrams.net.
- **brModelo:** os dois XML foram conferidos por leitura do arquivo. Eles abrem como XML válido, nenhum ID se repete e todas as ligações apontam para elementos que existem. Neles não há mais o "possui" entre PROJETO e TREINAMENTO, e os campos novos estão presentes. Eles ainda não foram abertos dentro do próprio brModelo; vale abrir uma vez para conferir.
- **Versões em texto:** todas foram desenhadas sem erro com o PlantUML 1.2026.10, o Mermaid CLI e o leitor de DBML do dbdiagram.io.
