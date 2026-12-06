# Próximos passos do sistema

Ideias de novas funcionalidades, melhorias que podem ou precisam ser feitas e erros encontrados nos testes (QA) da Fábrica de Software, tanto no back-end quanto no front-end. O que já foi feito sai deste arquivo; o que ainda falta continua aqui. Última revisão contra o código: 05/12/2026.

---

# Back-end: recursos do projeto

O campo `custo_hora` de `recursos_projeto` significa **o preço de uma unidade na cobrança escolhida** (`tipo_cobranca`: `hora`, `mes` ou `unico`), multiplicado pela `quantidade`.

---

## 1. `controllers/recursos/recursosController.js`

### `projetos` (GET `/api/recursos/:id/projetos`)

A tela "Detalhes do recurso" mostra, por projeto, algo como "2 × R$ 35,00/mês". Basta incluir os dois campos no SELECT:

```js
"SELECT p.*, rp.data_alocacao, rp.custo_hora, rp.quantidade, rp.tipo_cobranca " +
"FROM projetos p " +
"INNER JOIN recursos_projeto rp ON p.id = rp.projeto_id " +
"WHERE rp.recurso_id = $1"
```

---

## 2. `controllers/Relatorios/relatoriosController.js` (opcional)

A tela de Relatórios do front-end **não usa** este endpoint: ela calcula tudo a partir das listas, já com a quantidade e a cobrança. Se o endpoint `/api/relatorios/dashboard` for continuar em uso, a consulta de custo de recursos precisa seguir a mesma regra do front-end:

```sql
SELECT
  p.nome_projeto,
  SUM(
    CASE rp.tipo_cobranca
      WHEN 'hora' THEN
        (COALESCE(rp.data_desalocacao, CURRENT_DATE) - rp.data_alocacao) * 8 * rp.custo_hora * rp.quantidade
      WHEN 'mes' THEN
        GREATEST(CEIL((COALESCE(rp.data_desalocacao, CURRENT_DATE) - rp.data_alocacao) / 30.0), 1)
          * rp.custo_hora * rp.quantidade
      ELSE -- 'unico'
        rp.custo_hora * rp.quantidade
    END
  ) AS custo_recursos_atual
FROM projetos p
INNER JOIN recursos_projeto rp ON p.id = rp.projeto_id
GROUP BY p.nome_projeto
ORDER BY custo_recursos_atual DESC
LIMIT 5
```

---

## Regra de custo (igual no front-end e no back-end)

Para cada vínculo:

| Cobrança  | Custo estimado                                                          |
|-----------|-------------------------------------------------------------------------|
| `hora`    | dias do período × 8 h × `custo_hora` × `quantidade`                     |
| `mes`     | meses começados no período (dias ÷ 30, arredondado para cima, mínimo 1) × `custo_hora` × `quantidade` |
| `unico`   | `custo_hora` × `quantidade`                                             |

- **Período:** de `data_alocacao` até `data_desalocacao`, ou até hoje se estiver em aberto.

No front-end, essa regra está em `RecursoProjeto.custoEstimado()` (`lib/models/recurso_projeto.dart`).

---

## Observação: ids como texto

O Postgres devolve colunas `bigint` como texto (`"12"`) pelo driver `pg`. O front-end já aceita os dois formatos. Se quiser que a API devolva número, adicione no `db.js`:

```js
const { types } = require('pg');
types.setTypeParser(20, (v) => parseInt(v, 10)); // 20 = bigint
```

Isso é seguro enquanto os ids couberem em `Number.MAX_SAFE_INTEGER`.

---

# Equipes: usar os usuários (recomendado, não obrigatório)

## Como está hoje
- A equipe de um projeto é gravada em `contribuidores_projeto`, que aponta para a tabela `contribuidores`.
- Ela é separada de `usuarios` (Gestão de usuários).

## O que o front-end já faz (sem mudar o back-end)
1. A tela **Gestão de Equipes** mostra como "Pessoas" os **usuários** (`GET /api/usuarios`).
2. Ao arrastar um usuário para um projeto, o app procura em `contribuidores` o registro com o **mesmo e-mail**.
3. Se não existir, cria um contribuidor (`POST /api/contribuidores`) com nome, e-mail e nível do usuário como cargo.
4. Por fim, vincula esse contribuidor ao projeto (`POST /api/contribuidores-projeto`).

Funciona porque o e-mail é `UNIQUE` nas duas tabelas. O ponto fraco é que, se o e-mail do usuário mudar, o vínculo com o contribuidor antigo se perde.

## Forma mais limpa (quando quiserem mexer no banco)

Opção A: ligar contribuidor a usuário.

```sql
ALTER TABLE contribuidores
  ADD COLUMN IF NOT EXISTS usuario_id bigint UNIQUE
    REFERENCES usuarios(id) ON DELETE SET NULL;

-- Preenche os que já existem, pelo e-mail
UPDATE contribuidores c
   SET usuario_id = u.id
  FROM usuarios u
 WHERE lower(c.email) = lower(u.email)
   AND c.usuario_id IS NULL;
```

Com isso, o app passaria a procurar o contribuidor por `usuario_id`, em vez do e-mail.

Opção B: a equipe aponta direto para `usuarios`.
- **O que muda:** criar `usuarios_projeto (usuario_id, projeto_id, data_inicio, data_fim)` e migrar os dados de `contribuidores_projeto`.
- **Custo:** é uma mudança maior. Também afeta a etapa "Equipe & recursos" do Novo projeto e os avatares dos cards de projeto, que hoje leem `contribuidores`.

---

# Níveis de usuário (opcional)

## Situação atual
- O banco aceita só os valores do tipo `nivel_usuario`: `USUARIO`, `MASTER` e `ADMINISTRADOR` (`db/schema.sql`).
- O front-end tinha um campo de texto livre com o padrão `colaborador`. Esse valor não existe no tipo, então criar usuário com ele falhava.
- Agora o cadastro de usuário mostra uma lista com os três valores: Usuário, Master e Administrador.
- Essa lista está fixa no front-end, em `niveisUsuario` (`lib/screens/Usuarios/components/usuario_modal.dart`), igual ao tipo do banco.

## Se quiserem que a lista venha do banco
Assim, um nível novo aparece no app sem mudar o front-end. Criar a rota:

```js
// GET /api/usuarios/niveis  (antes de /api/usuarios/:id no app.js)
app.get("/api/usuarios/niveis", authenticateToken, async (req, res) => {
  const r = await pool.query("SELECT unnest(enum_range(NULL::nivel_usuario)) AS nivel");
  res.json(r.rows.map((x) => x.nivel)); // ["USUARIO","MASTER","ADMINISTRADOR"]
});
```

Para adicionar um nível novo no banco:

```sql
ALTER TYPE nivel_usuario ADD VALUE IF NOT EXISTS 'NOVO_NIVEL';
```

Depois de criada a rota, é só avisar que o front-end passa a buscá-la.

---

# Novo projeto: equipe com usuários

- **O que mudou:** a etapa "Equipe & recursos" do Novo projeto agora lista os **usuários** (`GET /api/usuarios`).
- **Ao criar o projeto:** cada usuário escolhido vira o contribuidor de mesmo e-mail (é criado se não existir) e então é vinculado, igual à tela Gestão de Equipes.
- **Back-end:** nenhuma mudança obrigatória. A mesma recomendação da seção "Equipes" (coluna `contribuidores.usuario_id`) vale aqui.

---

# Perfil do usuário

A tela **Perfil do usuário** (menu lateral → avatar) foi refeita no front-end. Ela usa só as rotas que já existem:

| O que a tela faz | Rota usada hoje |
|---|---|
| Carregar nome, e-mail e nível | `GET /api/usuarios/:id` |
| Editar nome, e-mail e telefone | `PUT /api/usuarios/:id` (manda o `nivel` atual junto, porque a coluna é `NOT NULL`) |
| Conferir a senha atual antes de trocar | `POST /api/auth/login` (só para validar; o token devolvido é descartado) |
| Trocar a senha | `PUT /api/usuarios/:id` com `senha` |
| Excluir a própria conta | `DELETE /api/usuarios/:id` e depois sai do sistema |

## 1. Telefone some ao salvar (prioridade alta)

O `update` grava `telefone = req.body.telefone || null`, então um `PUT` sem o telefone apaga o que estava salvo. No `update`, mexer só no que veio no corpo:

```js
const campos = [];
const valores = [];
for (const c of ['nome', 'email', 'nivel', 'telefone', 'senha']) {
  if (req.body[c] !== undefined) {
    valores.push(req.body[c] === '' ? null : req.body[c]);
    campos.push(`${c} = $${valores.length}`);
  }
}
if (!campos.length) return res.status(400).json({ message: 'Nada para atualizar' });
valores.push(id);
const result = await pool.query(
  `UPDATE usuarios SET ${campos.join(', ')} WHERE id = $${valores.length}
   RETURNING id, nome, email, nivel, telefone`,
  valores
);
```

## 2. Troca de senha com a senha atual (recomendado)

Hoje o front confere a senha atual chamando o login. Fica mais seguro e mais claro com uma rota própria:

```js
// app.js
app.put('/api/usuarios/:id/senha', authenticateToken, usuariosController.trocarSenha);

// usuariosController.js
exports.trocarSenha = async (req, res) => {
  const { id } = req.params;
  const { senhaAtual, novaSenha } = req.body;
  if (String(req.user.id) !== String(id)) {
    return res.status(403).json({ message: 'Só o próprio usuário troca a senha.' });
  }
  if (!novaSenha || novaSenha.length < 6) {
    return res.status(400).json({ message: 'A nova senha precisa de pelo menos 6 caracteres.' });
  }
  const r = await pool.query('SELECT 1 FROM usuarios WHERE id = $1 AND senha = $2', [id, senhaAtual]);
  if (!r.rows.length) return res.status(400).json({ message: 'A senha atual não confere.' });
  await pool.query('UPDATE usuarios SET senha = $1 WHERE id = $2', [novaSenha, id]);
  res.json({ message: 'Senha alterada.' });
};
```

Conferir o nome do campo do usuário no token (`req.user.id`) no `authenticateToken`. Depois de criada, é só avisar que o front passa a usá-la.

**Segurança:** as senhas estão em texto puro no banco (há um comentário sobre isso no próprio controller). Vale trocar para hash (`bcrypt`) no `store`, no `update`, no login e nesta rota.

## 3. Permissões (recomendado)

Pela API, qualquer usuário logado consegue hoje mudar o `nivel` de qualquer conta (`PUT`) e excluir qualquer conta (`DELETE`). Sugestão: no `update` e no `delete`, permitir só se `req.user.id == :id` **ou** se o usuário logado for `ADMINISTRADOR`; e só o `ADMINISTRADOR` pode mudar `nivel`.

## 4. Excluir a própria conta

O front chama `DELETE /api/usuarios/:id`. Se o usuário estiver ligado a outras tabelas (projetos, equipes), o banco pode recusar e devolver 500; o front mostra um aviso pedindo ajuda a um administrador. Se quiserem, o `delete` pode devolver `409` com uma mensagem clara nesse caso.

## 5. Foto de perfil (necessário para a foto ir para o servidor)

**O front já está pronto.** No perfil há **Enviar foto / Trocar foto** e **Remover**; a foto aparece no cartão do perfil e no avatar do menu lateral. A imagem é reduzida para no máximo 512×512 px antes de enviar (limite de 2 MB).

**Já existe no back:** a coluna `usuarios.foto_url`, que volta no login e na listagem, e o `PUT /api/usuarios/:id` já aceita um link de foto (http/https). **Falta só o envio do arquivo**, pelas rotas abaixo, e a regra de quem pode trocar a foto.

**Como o front se comporta hoje:** ele tenta `PUT /api/usuarios/:id/foto`. Como essa rota ainda não existe (404), a foto fica guardada **só naquele navegador** e a tela avisa isso. Quando a rota existir, o mesmo botão passa a gravar no servidor, sem mudar nada no front.


### Rotas que o front chama

| Rota | Corpo | Resposta esperada |
|---|---|---|
| `PUT /api/usuarios/:id/foto` | `multipart/form-data` com o arquivo no campo **`foto`** (png/jpg) | `200` com `{ "foto_url": "https://..." }` |
| `DELETE /api/usuarios/:id/foto` | — | `200` ou `204` (apaga o arquivo e põe `foto_url = NULL`) |

Ambas com `authenticateToken`, e só o próprio usuário (ou um `ADMINISTRADOR`) pode mudar a foto.

### Onde guardar o arquivo

O banco guarda só o link. Sugestão: **Firebase Storage**, já que o back-end usa `firebase-admin` (`firebaseAdmin.js`). Exemplo com `multer` (memória) + Storage:

```js
// npm i multer
const multer = require('multer');
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 2 * 1024 * 1024 },
  fileFilter: (req, file, cb) => cb(null, /^image\/(png|jpe?g)$/.test(file.mimetype)),
});

// app.js
app.put('/api/usuarios/:id/foto', authenticateToken, upload.single('foto'), usuariosController.salvarFoto);
app.delete('/api/usuarios/:id/foto', authenticateToken, usuariosController.removerFoto);

// usuariosController.js
const admin = require('../../firebaseAdmin.js'); // conferir como o projeto exporta o admin
exports.salvarFoto = async (req, res) => {
  const { id } = req.params;
  if (String(req.user.id) !== String(id) && req.user.nivel !== 'ADMINISTRADOR') {
    return res.status(403).json({ message: 'Sem permissão.' });
  }
  if (!req.file) return res.status(400).json({ message: 'Envie uma imagem PNG ou JPG de até 2 MB.' });
  const bucket = admin.storage().bucket();
  const arquivo = bucket.file(`fotos-perfil/${id}.jpg`);
  await arquivo.save(req.file.buffer, { contentType: req.file.mimetype, public: true });
  const url = `${arquivo.publicUrl()}?v=${Date.now()}`; // ?v= evita cache da foto antiga
  await pool.query('UPDATE usuarios SET foto_url = $1 WHERE id = $2', [url, id]);
  res.json({ foto_url: url });
};
exports.removerFoto = async (req, res) => {
  const { id } = req.params;
  if (String(req.user.id) !== String(id) && req.user.nivel !== 'ADMINISTRADOR') {
    return res.status(403).json({ message: 'Sem permissão.' });
  }
  await admin.storage().bucket().file(`fotos-perfil/${id}.jpg`).delete({ ignoreNotFound: true });
  await pool.query('UPDATE usuarios SET foto_url = NULL WHERE id = $1', [id]);
  res.status(204).end();
};
```

Precisa do bucket do Storage configurado no projeto Firebase (`storageBucket` na inicialização do `firebase-admin`). Se preferirem outro serviço (S3, Cloudinary) ou salvar em disco servindo por `express.static`, o contrato das rotas acima continua o mesmo.

**Web:** se a foto for servida de outro domínio, o bucket precisa liberar CORS para o endereço do front (senão a imagem não carrega no navegador).

## 6. Campo "função" do Figma (opcional)

O protótipo do Figma tinha **função** (ex.: "Product Designer"). A tabela `usuarios` não tem essa coluna, então o front não mostra esse campo. Se quiserem:

```sql
ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS funcao varchar(120);
```

Incluir `funcao` no `SELECT` do `index`/`show` e no `update`. Avisem quando existir, que o front passa a mostrar e editar.

---

# Controle de presença: carregamento lento

Abrir a lista de presença, adicionar um aluno, um dia ou uma lista importada demora alguns segundos a cada ação. No front, a tela já não some mais (a lista fica visível com uma barra de andamento, e as marcações são salvas sozinhas pouco depois de cada clique). Mas o tempo de cada chamada vem do back, que fala com o Google Sheets várias vezes em cada rota. Arquivos: `service/googleSheetsService.js` e `controllers/treinamentos/treinamentosController.js`.

## Por que demora

1. **Um cliente do Google novo em cada chamada.** `getSheetsClient()` chama `createGoogleAuthClient()` (`google.auth.fromJSON`) toda vez. Cada cliente novo pede um token de acesso ao Google antes da primeira requisição, o que soma uma ida e volta extra em toda rota.
2. **Busca a aba toda vez.** `_getAbaInfo` faz `spreadsheets.get` em toda operação só para saber o nome e o id da primeira aba, que nunca mudam.
3. **Várias chamadas por ação.** Por exemplo, adicionar um aluno faz: token + `spreadsheets.get` (aba) + `values.get` (cabeçalho) + `values.append`. Depois o front ainda precisa chamar `GET /treinamentos/:id/presenca` de novo, que faz: SELECT no banco + token + `spreadsheets.get` + `values.get`. São cerca de 7 chamadas ao Google para adicionar uma pessoa.
4. **Lista importada vai um por um.** Sem rota em lote, importar 15 nomes faz 15 × 4 chamadas ao Google e esbarra no limite de requisições por minuto da API do Sheets.

## O que fazer (em ordem de ganho)

1. **Reaproveitar o cliente:** criar o cliente do Sheets uma vez e guardar em uma variável do módulo. A biblioteca renova o token sozinha.
   ```js
   let _sheets;
   const getSheetsClient = () =>
     (_sheets ??= google.sheets({ version: 'v4', auth: createGoogleAuthClient() }));
   ```
2. **Guardar a aba em cache** por planilha (`Map` de `spreadsheetId` → `{ title, sheetId }`). A aba é criada junto com a planilha e não muda. Outra opção: gravar o nome da aba ao criar a planilha e usar sempre o mesmo, por exemplo `'Presença'`.
3. **Devolver a planilha atualizada nas rotas que alteram** (`POST /treinamentos/aluno`, `POST /treinamentos/dia`, `DELETE /treinamentos/aluno`, `DELETE /treinamentos/dia`): responder no mesmo formato do `GET /treinamentos/:id/presenca` (`{ sheetId, headers, alunos }`). Assim o front não precisa fazer o GET de novo depois de cada ação. Avisem quando mudar, que o front passa a usar a resposta direto.
4. **Rota em lote para a importação** (item A.14 da revisão): um único `values.append` com todas as linhas.
5. **Ler só o que precisa:** o `GET` faz `values.get` com `A:Z`, e dá para pedir o intervalo exato. **Atenção, isso também é um bug:** `A:Z` tem 26 colunas, e duas são nome e e-mail, então **a partir do 25º dia de aula os dias somem da lista**. Usar `'${aba.title}'` sem intervalo (lê a aba inteira) ou calcular a última coluna.
   - **Outro bug no mesmo caminho (encontrado em 05/12/2026):** `getColumnLetter` (`service/googleSheetsService.js:30`) divide por `2` em vez de `26`. Até a coluna Z funciona, mas a partir da 27ª coluna devolve uma letra errada (a coluna `AA` sai como `MA`), então o dia de aula novo é gravado no lugar errado. Corrigir para `colIndex = (colIndex - temp - 1) / 26`, ou para `Math.floor(colIndex / 26) - 1`.
6. **Mais para frente:** guardar as presenças no Postgres (tabelas `treinamento_participantes` e `treinamento_presencas`) e usar o Sheets só para exportar. Ler do banco leva milissegundos, contra segundos no Google, e tira o limite de requisições do caminho.

---

# Novo projeto: rascunhos salvos no banco

Hoje o formulário de "Novo projeto" fica só na memória do navegador (`projetoDraft`, em `lib/config/projeto_dto.dart`). Se a pessoa fechar o painel, recarregar a página ou trocar de computador, perde tudo o que preencheu. A ideia é poder **salvar como rascunho** em qualquer etapa e continuar depois, de qualquer computador. Por isso o rascunho precisa ficar no banco.

## Por que uma tabela à parte (e não um status em `projetos`)

A tabela `projetos` exige `cliente_id` e `criado_por_id` (`NOT NULL`), e um rascunho pode ainda não ter cliente. Além disso, tecnologias, equipe, recursos e requisitos ficam em tabelas de vínculo que pedem o projeto já criado. Um rascunho em `projetos` apareceria nos relatórios, nos cards e nas contagens, e cada tela teria que filtrar. Uma tabela separada, com o formulário inteiro em JSON, guarda qualquer etapa incompleta sem mexer no que já existe.

## Banco

```sql
CREATE TABLE IF NOT EXISTS "projetos_rascunhos" (
  "id" bigserial PRIMARY KEY,
  "usuario_id" bigint NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
  "titulo" varchar(255),                  -- nome do projeto, se já preenchido
  "etapa" varchar(50),                    -- última aba aberta: informacoes, requisitos, equipe_recursos, planejamento, casos_de_uso
  "dados" jsonb NOT NULL DEFAULT '{}',    -- o formulário inteiro (ver abaixo)
  "criado_em" timestamptz NOT NULL DEFAULT now(),
  "atualizado_em" timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_projetos_rascunhos_usuario
  ON projetos_rascunhos (usuario_id, atualizado_em DESC);
```

Formato de `dados`, que é o que o front já guarda no `ProjetoDTO`:

```json
{
  "nome": "Portal do Cliente",
  "descricao": "...",
  "tipo": "Web",
  "modelo": "SaaS",
  "metodologia": "Scrum",
  "escopo": "...",
  "cliente": { "id": 3, "razao_social": "Mercado Bom Preço" },
  "responsavel": { "id": 7, "nome": "Mike" },
  "requisitos": [ { "codigo": "RF01", "descricao": "...", "prioridade": "alta" } ],
  "tecnologias": [ { "id": 2, "nome": "Flutter" } ],
  "equipe": [ { "id": 11, "nome": "Ana Souza" } ],
  "recursos": [ { "id": 5, "quantidade": 2, "tipo_cobranca": "mes", "custo_hora": 85 } ],
  "data_inicio": "2026-12-01",
  "data_final_previsto": "2027-03-30",
  "orcamento_estimado": 185000,
  "complexidade": "media",
  "diagrama_caso_uso": { "titulo": "...", "mermaid": "...", "atores": ["Cliente"] }
}
```

O back não precisa validar o conteúdo de `dados`, porque é um rascunho e pode estar incompleto. A validação continua no `POST /api/projetos` na hora de criar de verdade. Sugestão: limitar o tamanho do corpo (por exemplo, 1 MB) e **não** guardar a imagem do diagrama em base64. O front gera a imagem de novo a partir do código Mermaid.

## Rotas

Todas com `authenticateToken`. O `usuario_id` sempre vem do token (`req.user.id`), nunca do corpo.

**Os rascunhos são privados do dono da conta.** Ninguém mais vê, abre, altera ou apaga o rascunho de outra pessoa, **nem ADMINISTRADOR nem MASTER**. Todas as consultas filtram por `usuario_id = req.user.id`, sem exceção por nível. Um rascunho de outro usuário responde **404**, e não 403, para não revelar que ele existe. Também não deve haver rota de admin que liste os rascunhos de todos.

| Método | Rota | O que faz |
|---|---|---|
| GET | `/api/projetos-rascunhos` | Rascunhos do usuário logado, do mais recente ao mais antigo. Só `id`, `titulo`, `etapa`, `atualizado_em` e o nome do cliente (`dados->'cliente'->>'razao_social'`), sem o `dados` inteiro. |
| GET | `/api/projetos-rascunhos/:id` | Um rascunho completo, com `dados`. 404 se não existir ou for de outro usuário. |
| POST | `/api/projetos-rascunhos` | Cria `{ titulo, etapa, dados }` e devolve o registro com `id` (201). |
| PUT | `/api/projetos-rascunhos/:id` | Atualiza `titulo`, `etapa` e `dados`, e grava `atualizado_em = now()`. 404 se for de outro usuário. |
| DELETE | `/api/projetos-rascunhos/:id` | Apaga o rascunho (204). Também é chamado pelo front depois que o projeto é criado a partir dele. |

Exemplo do `PUT`:

```js
const { rows } = await pool.query(
  `UPDATE projetos_rascunhos
      SET titulo = $1, etapa = $2, dados = $3, atualizado_em = now()
    WHERE id = $4 AND usuario_id = $5
    RETURNING id, titulo, etapa, atualizado_em`,
  [titulo ?? null, etapa ?? null, dados ?? {}, req.params.id, req.user.id]
);
if (rows.length === 0) return res.status(404).json({ message: 'Rascunho não encontrado.' });
```

## Decidir antes

- **Validade:** se quiserem, apagar rascunhos sem alteração há mais de 90 dias, com um job ou na própria listagem.
- **Conflito entre computadores:** se o mesmo rascunho estiver aberto em dois lugares, o último a salvar ganha. Para avisar o conflito, o front pode mandar o `atualizado_em` que tinha, e o back responde 409 se o registro mudou desde então.

## O que o front faz quando as rotas existirem

Avisem quando as rotas estiverem no ar, que o front passa a:
- mostrar "Salvar rascunho" no painel de novo projeto, e salvar sozinho a cada troca de aba;
- mostrar uma lista "Rascunhos" na Gestão de projetos, com nome, cliente, etapa e "editado há X";
- reabrir o painel na etapa em que parou;
- apagar o rascunho depois de criar o projeto.

---

# Documentos e artefatos: tabelas e Google Docs

O editor de documentos agora funciona como o Google Docs:
- edição direto no texto;
- salvamento automático;
- criar, editar e excluir **tabelas**: título, cabeçalhos, células, linhas e colunas.

Tudo isso já funciona **sem mudar o back**: o `PUT /api/documentos/:id/conteudo` grava o `conteudo_json` inteiro, inclusive `tabelas`. Os itens abaixo são melhorias, não bloqueios.

1. **Validar o formato das tabelas.** Em `service/documentos/validarConteudoDocumento.js`, `tabelas` só é conferido como lista. Sugestão: cada tabela com `titulo` texto ou null, `cabecalhos` lista de textos (no mínimo 1) e `linhas` lista de listas de textos, com o mesmo número de colunas do cabeçalho (o front já manda assim).
2. **O arquivo do Google Docs não acompanha as edições.** O "Abrir no Google Docs" abre a versão gerada na criação: nem as seções nem as tabelas editadas no app vão para lá, porque o `salvarConteudo` só grava no banco. Opções:
   - regravar o Google Doc a partir do `conteudo_json` ao salvar, de preferência num job, sem travar o salvamento automático, que roda a cada 1,5 s de pausa na digitação;
   - ou deixar claro na tela que o Google Docs é só a versão original.

   Avisem qual for a escolha, que o front ajusta o texto do menu.
3. **Retrabalhar com IA não mexe em tabelas.** O `POST /api/ai/retrabalhar-secoes` recebe e devolve só seções. Se quiserem que a IA também reescreva ou crie tabelas, a rota precisaria aceitar caminhos de tabela (ex.: `{ "tabela": 0 }`) e devolver a tabela nova no mesmo formato.
4. **Salvamento automático e tráfego.** Cada salvamento manda o documento inteiro. Para documentos grandes, um `PATCH` só com o que mudou reduziria o tráfego, mas não é urgente.
5. **Referências a tabelas no texto.** O editor numera as tabelas ("Tabela 1 — Título") e deixa citar uma tabela no texto. No `conteudo_json`, a citação fica como `{{tabela:ID}}`, e cada tabela ganhou um campo `id` estável (o número muda quando uma tabela é removida; o id, não). Na tela e no PDF, o front troca o token por "[Tabela N]". O que o back precisa saber:
   - **Validação:** aceitar `tabelas[i].id` (texto curto) e não remover campos desconhecidos. Hoje o JSON é gravado inteiro, então já funciona.
   - **Retrabalhar com IA:** o texto das seções vai com os tokens `{{tabela:ID}}`. Incluir no prompt de `aiController.retrabalharSecoes` que esses tokens devem ser mantidos exatamente como estão (a IA pode reescrever a frase em volta, mas não o token).
   - **Gerar documento com IA:** se quiserem que a IA já crie as citações, o schema (`aiPrompts.js`, DOCUMENTO_SCHEMA) precisa de `id` em cada tabela e da regra de citar como `{{tabela:ID}}`.
   - **Google Docs:** se o item 2 for feito (regravar o Google Doc), trocar `{{tabela:ID}}` por "Tabela N" e pôr a legenda numerada nas tabelas, como faz o PDF do front (`lib/services/documento_pdf_builder.dart`).

---

# Revisão do código (24/11/2026)

Revisão feita **só lendo o código** do front e do back, sem testar contra a API. Os itens marcados ✔ foram conferidos linha a linha. A parte do front foi corrigida em seguida (seção B).

## A. O que o back-end precisa resolver

### Alta
1. ✔ **`/auth/refresh` sempre dá 500.** `authController.js:216` faz `SELECT id, nome, email, cargo FROM usuarios`, mas a tabela não tem a coluna `cargo`. O token novo também sairia sem `nivel`. Trocar `cargo` por `nivel` e incluir `nivel` no `jwt.sign` do refresh.
2. ✔ **Token expirado volta 403, não 401.** O `authenticateToken` (`authController.js:265`) responde 403 para token expirado ou inválido, mas o front só tenta renovar no 401, então quem fica 24h logado passa a ver "Sem permissão" em vez de voltar ao login. Devolver **401** para token expirado ou inválido e deixar o 403 para falta de permissão. Além disso, o `/auth/refresh` usa `jwt.verify` e recusa o token já expirado: aceitar com `ignoreExpiration` por uma janela curta, ou usar um refresh token próprio.
3. **Permissão por nível.** `usuariosController` (`store`, `update`, `delete`) não confere quem chama: qualquer `USUARIO` pode se promover a `ADMINISTRADOR` ou apagar contas. Isso já está na seção "Perfil do usuário" › Permissões, e aqui reforço a prioridade.
4. **Complexidade da IA fora do enum.** `aiController.js:302` devolve a complexidade como veio do modelo ("Média", "Alta" ou até o texto "baixa, media ou alta"). O enum `complexidade_projeto` só aceita `baixa`, `media` e `alta`. Normalizar no back (minúsculas e sem acento) antes de devolver.

### Média
5. **Orçamento sem teto.** O total de Relatórios apareceu como R$ 10.002.012.720.000,00. A soma do front está certa, então o problema está no dado gravado: pelo menos um projeto tem cerca de R$ 10 trilhões. Esse valor entra pela estimativa da IA (`aiController.js:298`, sem limite) ou direto no banco. Validar no `POST`/`PUT` de projetos (> 0 e ≤ 99.999.999.999,99) e na IA. Para achar o registro:
   ```sql
   SELECT id, nome_projeto, orcamento_estimado FROM projetos ORDER BY orcamento_estimado DESC LIMIT 5;
   ```
6. **Erros de UNIQUE como 500.** CNPJ ou e-mail duplicado chega como 500 com o texto do Postgres. Devolver **409** com `{ message: "Já existe um cliente com esse CNPJ." }`. Em geral, usar sempre `message` nas respostas de erro: o front lê `message`, e cerca de 124 respostas usam `error`.
7. **Recuperar senha.** Não existe rota. A tela de "Esqueci a senha" só mostra um aviso (há um TODO em `recuperar_senha_screen.dart:195`).
8. **Conta do Google sem senha.** `googleLogin` cria o usuário com `senha` null, então "Alterar senha" nunca confere. Criar uma rota para **definir** a senha quando ainda não existe, ou explicar isso na tela.
9. **`googleLogin`** busca o e-mail sem `LOWER` (login e cadastro usam), e se `decodedToken.name` vier vazio o INSERT viola o `NOT NULL` de `nome`.

### Baixa
10. Faltam rotas por projeto: `GET /api/treinamentos/projeto/:id`. Hoje o front baixa todos e filtra.
11. `treinamentosController.js:26,92`: o `PUT` ignora `documento_id`, e o `POST` não grava `criado_por_id` (tirar do token, `req.user.id`).
12. Uma rota transacional para criar o projeto completo (projeto, tecnologias, equipe, recursos e requisitos de uma vez). Hoje o front faz várias chamadas: se uma falha no meio, o projeto fica pela metade, e clicar "Criar" de novo duplica.
13. Regra de custo "por hora": hoje conta dias corridos × 8h, incluindo fins de semana e sem o último dia, igual no front e no back. Confirmar se é essa a regra.
14. **Importar lista de participantes (controle de presença).** O front lê o .csv, .txt ou .docx no navegador e chama `POST /api/treinamentos/aluno` uma vez por nome. Com listas grandes isso vira dezenas de chamadas, e cada uma escreve na planilha do Google, que tem limite de requisições por minuto. Sugestão: uma rota em lote que grava todos de uma vez (`values.append` com várias linhas):
    ```
    POST /api/treinamentos/alunos/lote
    { "sheetId": "...", "alunos": [ { "nome": "Ana Souza", "email": "ana@x.com" }, ... ] }
    → 201 { "adicionados": 12 }
    ```
    Avisem quando existir, que o front troca o laço pela rota em lote.

## B. O que ainda falta no front-end

Os itens de front da revisão foram corrigidos em 24/11/2026, na branch local `feat/revisao-front` (ainda sem commit). Ficaram de fora os itens abaixo.

### Sobras pequenas
- A lista `_tipos` do `Criar_Doc_Modal` ainda tem a chave `color` (azul, roxo, rosa...), que a tela não usa mais. Pode ser apagada.
- Métodos sem uso depois de apagar o `Modal_de_criacao.dart`: `returnFooter`, `returnBody` e `returnColors` do provider do modal, e os `buildFooter`/`cores` dos steps.
- CNPJs que já estão gravados sem máscara continuam assim até o cliente ser editado: o front agora sempre envia `00.000.000/0000-00`. Para não duplicar, o ideal é o back normalizar ou validar (ver A.6).
- Sessão expirada: o front agora faz logout no 401 ou 403 "Token inválido ou expirado". A renovação do token só funciona depois de corrigir o back (A.1 e A.2).

# Usuários: título (função na empresa)

Hoje o usuário só tem o **nível de acesso** (`nivel`: USUARIO, MASTER, ADMINISTRADOR). Falta um **título**, a função da pessoa na empresa: CEO, UX Designer PL, QA, Data Engineer, Product Design, CX de Sucesso etc.

O título é texto livre, porque cada empresa tem os seus. Ele **não** muda o que a pessoa pode fazer: as permissões continuam vindo do `nivel`.

## Banco
```sql
ALTER TABLE usuarios ADD COLUMN titulo varchar(100);
```
- Pode ser nulo, para os usuários que já existem.
- Opcional: índice para a pesquisa por título.
  ```sql
  CREATE INDEX usuarios_titulo_idx ON usuarios (LOWER(titulo));
  ```

## Rotas (`usuariosController.js` e `authController.js`)
1. `GET /api/usuarios` e `GET /api/usuarios/:id` devolvem `titulo` junto com `id, nome, email, nivel`. Hoje o `SELECT` lista as colunas uma a uma, então ela precisa entrar na lista.
2. `POST /api/usuarios` e `PUT /api/usuarios/:id` aceitam e gravam `titulo`, e o `RETURNING` também devolve `titulo`.
   - Validação: no máximo 100 caracteres, sem espaços nas pontas.
   - `""` vira `NULL`.
3. Cadastro (`POST /auth/register`) e login com Google: aceitam `titulo` (opcional) e devolvem o campo no usuário do login.
4. Opcional: `GET /api/usuarios/titulos` devolve os títulos já usados (distintos, em ordem alfabética). O front usa a lista como sugestões no campo, o que evita "QA" e "Qa" como dois títulos diferentes.
5. **Bug encontrado:** `authController.js:216` (renovar token) faz `SELECT id, nome, email, cargo FROM usuarios`, mas a coluna `cargo` não existe em `usuarios`. Essa consulta dá erro e a renovação do token falha.
   - Trocar `cargo` por `nivel`, que é o que o token usa.
   - Se o título for entrar no token, incluir `titulo` também.

## O que o front faz quando existir
- **Gestão de Usuários:**
  - campo **Título** no cadastro e na edição, com sugestões dos títulos já usados e texto livre;
  - o título aparece na lista e no card, e dá para filtrar por ele.
- **Gestão de Equipes:**
  - o filtro de pessoas passa a ser por **título**, e não mais por cargo;
  - hoje o "cargo" desse filtro é o nível de acesso (Usuário, Master, Administrador). Ele vem de `equipes_provider.dart:133` (`cargo: usuario.nivel`).
- **Novo projeto, aba Equipe & recursos:**
  - cada pessoa aparece com o **título**, e não com o cargo/nível;
  - a pesquisa de pessoas também procura pelo título (ex.: digitar "QA" mostra todos os QAs).
- **Sem título:** quem ainda não tem título aparece como "Sem título" e fica num grupo "Sem título" no filtro.


# Código com IA (estúdio) e requisitos editáveis (01/12/2026)

O front já faz isto com as rotas que existem:
- **Aba Código no projeto:** fica entre Artefatos e Treinamentos e lista as versões de "Código-Fonte".
- **Estúdio de código:**
  - chat à esquerda;
  - à direita, conforme o tipo do projeto: prévia (Web/Mobile/Desktop), rotas da API (API) ou visão geral (IA/Dados/outros), além da aba Código.
- **Requisitos:** dá para criar, ver, editar e remover, com `/requisitos` e `/requisitos-projeto`.
- **Diagrama de casos de uso:** é gerado de novo a partir dos requisitos atuais, com `/ai/gerar-diagrama-caso-uso` e `/documentos/diagrama-mermaid`.

Para ficar completo, o back precisa do que está abaixo.

## 3. Requisitos
1. **Código único por projeto.** Hoje `requisitos_projeto.codigo_requisito` é UNIQUE no banco inteiro, então dois projetos não podem ter "RF-01". O certo é:
   ```sql
   ALTER TABLE requisitos_projeto DROP CONSTRAINT requisitos_projeto_codigo_requisito_key;
   ALTER TABLE requisitos_projeto ADD CONSTRAINT requisitos_projeto_codigo_unico UNIQUE (projeto_id, codigo_requisito);
   ```
   Até lá, o front avisa "Esse código já é usado por outro requisito".
2. **Mensagem do erro de código repetido.** Hoje o erro 23505 volta como 500, com o texto do Postgres. Devolver 409 com `{ "message": "Código já usado neste projeto" }`.
3. **Observações na listagem.** `GET /requisitos-projeto/projeto/:id` não devolve `observacoes`, e o front precisa buscar `/requisitos/:id` para cada um. Incluir `r.observacoes` no SELECT.
4. **`PUT /requisitos-projeto/:p/:r` parcial.** Hoje ele grava todos os campos; se a aprovação não vier no corpo, ela é apagada. Mexer só no que vier no corpo.
5. **`atualizado_em`.** Colocar `atualizado_em timestamptz DEFAULT now()` em `requisitos` e `requisitos_projeto`, atualizado no PUT. Hoje o aviso "os requisitos mudaram depois do diagrama" fica guardado só no navegador de quem editou; com esse campo, o front compara com a `data_criacao` do diagrama e o aviso aparece para todos.
6. **Ordem do DELETE.** Hoje o front apaga o vínculo e depois o requisito, que pode dar 409 se ele estiver em outro projeto; nesse caso fica só desvinculado. Uma rota `DELETE /requisitos-projeto/:p/:r?apagarRequisito=true` faria as duas coisas numa transação.

## 4. Diagrama de casos de uso
- **Quando ele é salvo hoje:** só no fim do Novo projeto, e só se a pessoa gerou o diagrama na aba "Casos de uso". Projetos criados sem gerar, ou antes dessa função, ficam sem diagrama em Artefatos (provavelmente é o caso do Sistema Veterinário). Agora a aba Requisitos oferece "Gerar diagrama".
- **Atualizar sem apagar:** hoje o front salva um documento novo e apaga o antigo, então o id muda. Uma rota `PUT /api/documentos/:id/diagrama-mermaid` (mesmo corpo do POST) manteria o mesmo documento e o histórico.
- **Opcional:** guardar no documento os `requisito_id` usados (ex.: `conteudo_json.requisitos_ids`) para dizer exatamente quais requisitos mudaram.

## 5. Contexto do "Gerar código"
`GET /api/ai/gerar-codigo/contexto/:projetoId` devolve só `requisitos_total`. Se devolver também a lista (`requisitos: [{ codigo, tipo, prioridade, descricao }]`), o painel "Ver requisitos" funciona mesmo quando o modal é aberto fora da tela do projeto. Hoje o front passa a lista que já tem na tela.

# Artefatos: Design System, arquivos externos (documentos e imagens); Registro de alterações (01/12/2026)

## 1. Documento de Design System (artefato novo)
Hoje os tipos que a IA gera são: Arquitetura, Requisitos, Casos de Uso, API, Modelagem, Testes e Código. Não existe "Design System", e por isso os sites gerados não têm uma base visual para seguir.

**O que o documento deve ter:**
- **Princípios:** consistência, acessibilidade (WCAG 2.1 AA), clareza, escalabilidade, reaproveitamento, e "mobile first" quando fizer sentido.
- **IDV do cliente:**
  - logo e as variações dela, com área de respiro;
  - cores: primária, secundária, neutras, de estado (sucesso, aviso, erro, info) e de fundo, com o contraste de cada combinação;
  - tipografia: família, pesos e a escala de tamanhos (títulos, texto, legenda);
  - iconografia, ilustração e fotografia.
- **Fundamentos (tokens):**
  - espaçamento (escala 4/8), grid e breakpoints (celular, tablet, computador);
  - raios, bordas, sombras/elevação, opacidades, z-index;
  - movimento: durações e curvas, com respeito a "reduzir movimento".
- **Componentes, com estados** (normal, hover, foco, desativado, erro, carregando):
  - botões, campos, selects, checkbox/radio/switch;
  - cards, tabelas, abas, menus, modais/painéis, avisos/toasts;
  - estado vazio e paginação.
- **Padrões:** formulários, mensagens de erro, navegação, listas e filtros, confirmações.
- **Modo escuro:** a paleta equivalente.
- **Voz e tom:** como escrever rótulos, botões e mensagens.
- **Tokens em JSON** (formato Design Tokens / Style Dictionary), no `conteudo_json`, para o "Gerar código" usar diretamente.

**Back-end:**
- Incluir o tipo `Design System` no `POST /api/ai/gerar-documento`, com um prompt próprio.
- Entrada: dados do projeto e do cliente, e, opcionalmente, o logo (das imagens do projeto, item 2) e cores/fontes informadas.
  - Hoje o cadastro de cliente não guarda a IDV. Sugestão: campos ou tabela `cliente_identidade`, com logo_url, cores (json), fontes (json) e observações.
- Saída: o `conteudo_json` de sempre (seções, que o editor do app já abre) mais `tokens` (json).
- No `GET /api/ai/gerar-codigo/contexto/:projetoId`, o Design System do projeto deve vir como fonte marcada por padrão nos projetos Web, Mobile, Desktop e Híbrido. O prompt da geração de código deve mandar seguir os tokens e os componentes descritos.

**Front (quando o back existir):** o tipo "Design System" aparece em "Novo documento", e o estúdio de código mostra os tokens na Visão geral.

## 2. Adicionar arquivos externos ao projeto: documentos e imagens (upload)
Hoje todo artefato precisa ser gerado pela IA. Não dá para colocar no projeto um arquivo que já existe, como:
- um documento pronto: o manual de marca do cliente, um contrato de API, uma especificação;
- uma imagem do cliente: logo, ícone, favicon, fotos, ilustrações, banners.

**Rota sugerida:**
```
POST /api/documentos/upload   (multipart/form-data)
  arquivo: .pdf, .docx, .md, .txt, .png, .jpg, .svg, .webp (até 20 MB)
  projetoId, tipo (Arquitetura, API, Design System, Imagem...), titulo, descricao, funcao e alt (só imagens)
→ 201 { id, tipo, nome_do_arquivo, arquivo_url, ... }
```
- Guardar o arquivo em armazenamento próprio (S3 ou Drive) e devolver o `arquivo_url`.
- Extrair o texto (PDF/DOCX/MD) para uma coluna nova, `documentos.conteudo_texto`, para que ele sirva de fonte no "Gerar código" e nos outros documentos da IA.
- Validar o tipo real do arquivo (não só a extensão) e o tamanho.
- Opcional: converter DOCX/MD para o `conteudo_json` de seções, para editar no app.

### Imagens do projeto (logos, ícones e outros arquivos visuais)
O mesmo upload serve para imagens, mas elas não são documentos para ler: são **arquivos que o código do projeto usa**.

**Como guardar:**
- Imagens enviadas ficam como **arquivos do projeto** (`documentos.tipo = 'Imagem'`, ou uma tabela própria `projeto_arquivos`).
- Cada imagem tem:
  - uma **função**: logo principal, logo alternativo (claro/escuro), ícone do app, favicon, foto, ilustração, banner ou outro;
  - um texto alternativo (`alt`), para acessibilidade;
  - largura, altura e formato, lidos pelo back no upload.
- Aceitar PNG, JPG, SVG e WebP. No SVG, limpar scripts e links externos antes de salvar, porque SVG pode carregar código.
- Opcional: gerar versões menores (miniatura, ícone 192/512 px, favicon) a partir do logo.

**Rotas sugeridas:**
```
POST   /api/documentos/upload        (o mesmo; com tipo = "Imagem" e funcao = "logo" | "icone" | ...)
GET    /api/projetos/:id/imagens      → [ { id, funcao, titulo, alt, arquivo_url, largura, altura, formato } ]
PATCH  /api/documentos/:id            { funcao, alt, titulo }   (trocar a função ou o texto alternativo)
DELETE /api/documentos/:id
```

**Uso no Design System:** no documento de Design System (item 1), o logo e as variações vêm das imagens do projeto com essa função. Assim a pessoa escolhe o logo enviado em vez de só descrever.

**Uso no "Gerar código" e no estúdio:**
- O contexto da geração (`GET /api/ai/gerar-codigo/contexto/:projetoId`) lista as imagens do projeto, com função e `alt`. Elas vêm marcadas por padrão.
- Na geração, o back copia as imagens para a pasta de assets do código, conforme a stack:
  - Flutter: `assets/images/`, declaradas no `pubspec.yaml`;
  - React/Vite: `public/` ou `src/assets/`;
  - HTML: `img/`.
- O prompt diz à IA quais arquivos existem e onde usar cada um: o logo no cabeçalho e na tela de login, o ícone como ícone do app e favicon. Assim a IA não inventa logo nem usa imagem de exemplo.
- No chat do estúdio, dá para pedir "use o logo novo" ou "troque a imagem do banner". Uma imagem nova enviada em Artefatos aparece no aviso de conhecimento (item 2 do estúdio): "A imagem **X** não faz parte do código. Adicionar?".
- Uma imagem trocada em Artefatos (novo upload com a mesma função) gera uma versão nova do código com o arquivo trocado, sem chamar a IA.

**Diferença dos anexos do chat:** os anexos do chat do estúdio (item 5 do estúdio) são só referência para a conversa (um print, uma tela de outro sistema) e ficam em "Referências das conversas". As imagens enviadas aqui fazem parte do projeto e entram no código.

**Front (quando o back existir):**
- Em Artefatos, um botão **"Adicionar arquivo"** ao lado de "Novo documento", com arrastar e soltar, que aceita documentos e imagens.
- Documentos aparecem na lista e como fonte no "Gerar código".
- Imagens aparecem numa seção **"Imagens do projeto"**, em miniaturas, com a função de cada uma ("Logo", "Ícone"...), e com as opções de trocar, editar o texto alternativo e excluir.
- Ao enviar uma imagem, o front pergunta a função dela. Se for o primeiro logo do projeto, sugere "Logo principal".
- No "Gerar código", as imagens aparecem na lista de fontes, com miniatura.

## 3. Registro de alterações: painel central de tudo o que acontece no site
**Hoje:**
- o banco tem a tabela `logs` (`nome_tabela`, `nome_campo`, `chave_primaria_registro`, `tipo_acao`, `valor_antigo`, `valor_novo`, `data_hora`, `modificado_por_id`) e as rotas `GET/POST /api/logs`, `/logs/usuario/:id` e `/logs/tipo/:tipo`;
- **nada grava nela** (nenhum controller chama `POST /logs` e não há trigger), e o front não tem tela para ela;
- o "Ver alterações" do editor de documento só compara com a versão de quando o documento foi aberto.

**Pedido:** um **painel central "Registro de alterações"**, numa aba da barra lateral, que mostra **tudo o que acontece no site**, não só dentro dos projetos. Com ele dá para rastrear todas as ações de um projeto, de uma seção ou de um usuário, e **desfazer** uma alteração.

**Exemplos do que aparece:**
- "Maria criou o projeto XYZ";
- "João editou o requisito RF-03 do projeto XYZ: de 'ABC' para 'CBA'";
- "Ana criou o documento Arquitetura do projeto XYZ";
- "Ana editou o documento Arquitetura do projeto XYZ, seção 123: texto 'WASD' para 'DSAW'";
- "Pedro excluiu o teste T-12 do projeto XYZ";
- "Pedro conversou com a IA do código do projeto XYZ" (com o link para a conversa);
- "Pedro aceitou as mudanças da IA no projeto XYZ: 3 arquivos";
- "Carla criou o usuário Lucas";
- "Carla elevou Lucas de USUARIO para ADMINISTRADOR" e "rebaixou de ADMINISTRADOR para USUARIO";
- "Carla criou a tecnologia Supabase";
- "Bruno tirou Lucas da equipe do projeto XYZ".

**Back-end:**
1. **Gravar sempre**, em toda criação, edição e exclusão, **em qualquer parte do site**:
   - **dentro dos projetos:** projeto, requisitos, tecnologias do projeto, recursos, equipe, testes, treinamentos, documentos (com a seção alterada, o texto de antes e o de depois), código (conversas com a IA, mudanças aceitas ou recusadas, versões, publicação no GitHub);
   - **fora dos projetos:** usuários (criação, edição, exclusão, **mudança de nível**: elevação e rebaixamento), clientes, tecnologias do catálogo, recursos do catálogo, contribuidores e equipes, treinamentos, login e saída (opcional);
   - pode ser um middleware/helper `registrarLog(req, {...})` em cada controller ou um trigger no Postgres;
   - o usuário vem do token (`req.user.id`).
2. **Colunas a mais em `logs`:**
   - `projeto_id` (para filtrar por projeto; nulo quando a ação é fora de um projeto, como criar um usuário);
   - `area` (a seção do site: Projetos, Requisitos, Documentos, Código, Testes, Usuários, Clientes, Tecnologias, Equipes, Treinamentos...);
   - `entidade_id` e `entidade_nome` (o requisito, documento ou usuário afetado), e `secao` quando a alteração é dentro de um documento (id e título da seção);
   - `descricao` (texto pronto, ex.: "Alterou a prioridade de RF-03 de Média para Alta");
   - `dados_antes` e `dados_depois` (jsonb com o registro inteiro antes e depois), que permitem **desfazer**;
   - `conversa_id` quando a ação veio do chat com a IA;
   - `desfeito_por_log_id`, preenchido quando a alteração foi desfeita.
3. **Rota de busca paginada:**
```
GET /api/logs?busca=&projetoId=&usuarioId=&area=&entidadeId=&secao=&tabela=&tipoAcao=&de=2026-11-01&ate=2026-11-30&pagina=1&porPagina=50
→ { "itens": [ { id, data_hora, tipo_acao, nome_tabela, nome_campo, valor_antigo, valor_novo,
                 projeto_id, projeto_nome, area, entidade_id, entidade_nome, secao,
                 usuario_id, usuario_nome, descricao, pode_desfazer, desfeito } ],
    "total": 1234 }
```
   - `busca` procura em `descricao`, `projeto_nome` e `usuario_nome` (sem diferenciar acentos);
   - ordem: mais recente primeiro;
   - índices em `(data_hora DESC)`, `projeto_id`, `modificado_por_id` e `nome_tabela`.
   - **Linha do tempo:** os mesmos filtros servem para rastrear tudo de um projeto (`projetoId`), de uma seção do site ou de um documento (`area`, `entidadeId`, `secao`) ou de um usuário (`usuarioId`).
4. **Permissão:** o painel é **só para ADMINISTRADOR e MASTER**. As rotas de `logs` devolvem 403 para os outros níveis. O histórico de conversas da IA continua visível para a equipe do projeto, no estúdio.
5. **Desfazer (retroceder):**
   ```
   POST /api/logs/:id/desfazer
   → 200 { "log_id": 987, "descricao": "Desfeito: João editou o requisito RF-03..." }
   → 409 { "message": "...", "alteracoes_posteriores": [ ... ] }
   ```
   - **Edição:** o back volta o registro para `dados_antes`. **Criação:** apaga o que foi criado. **Exclusão:** recria com `dados_antes`. **Mudança de nível:** volta o nível anterior.
   - **Documento:** volta só a seção alterada para o texto de antes.
   - **Código:** usa o "desfazer" das versões do código (seção "Estúdio de código", item 3.1).
   - O desfazer **também é registrado** no painel, como uma alteração nova. A original fica marcada como desfeita e nada some do histórico.
   - **Conflito:** se o mesmo registro foi alterado depois, o back devolve 409 com as alterações posteriores. O front pergunta se quer desfazer mesmo assim (o que sobrescreve as alterações posteriores) ou cancelar.
   - **Sem desfazer:** o que não tem como voltar fica com `pode_desfazer: false`, como mensagens já enviadas, commits já publicados no GitHub e logins.
6. **Limpeza do histórico (para desocupar espaço):**
   - **Rota:**
     ```
     GET    /api/logs/limpeza                 → { "mais_antigo": "2026-01-10", "total": 120000, "tamanho_mb": 85,
                                                  "ultima_limpeza": "2026-06-01", "lembrar_em": null }
     DELETE /api/logs?antesDe=2026-06-01      → 200 { "apagados": 98000 }
     PUT    /api/logs/limpeza/lembrete         { "adiarDias": 7 | 15 | 30 }
     ```
   - **Apagar manualmente:** ADMINISTRADOR e MASTER podem apagar os registros anteriores a uma data escolhida. O back registra a própria limpeza ("Carla apagou 98.000 registros anteriores a 01/06/2026"), e esse registro não é apagado.
   - **Lembrete a cada 6 meses:** quando há registros com mais de 6 meses, o painel mostra um pop-up **sempre que a pessoa entra na aba**: "Há dados salvos no histórico com mais de 6 meses. Deseja fazer a limpeza para desocupar espaço?". As opções são:
     - **Limpar agora:** abre a limpeza já com a data de 6 meses atrás, que a pessoa pode mudar;
     - **Lembrar daqui a 7 dias**, **15 dias** ou **1 mês:** o pop-up para de aparecer até essa data;
     - **Fechar:** o pop-up some só daquela vez e volta na próxima entrada.
   - **Onde guardar o lembrete:** no back, numa tabela de configurações do sistema (`configuracoes`: `logs_ultima_limpeza`, `logs_lembrete_ate`). Assim o adiamento vale para todos os administradores, e não só para o navegador de quem clicou. Depois de uma limpeza, o próximo lembrete é 6 meses depois.

**Front (quando o back existir):**
- Item "Registro de alterações" no menu lateral, **visível só para ADMINISTRADOR e MASTER**.
- Lista no padrão das gestões: data/hora, pessoa, projeto (ou "—" fora de projetos), seção do site, tipo de alteração e o "antes → depois".
- Barra de pesquisa e filtros por data/período, pessoa, projeto, seção do site, entidade (requisito, documento, seção do documento, teste, usuário...) e tipo de alteração (criou, editou, excluiu, conversou com a IA, aceitou mudanças, mudou nível...).
- Ordenação e paginação.
- Ao abrir uma alteração: o detalhe com o antes e o depois lado a lado e o botão **"Desfazer"**, com confirmação. Alterações desfeitas aparecem riscadas, com o link para quem desfez.
- Conversas com a IA abrem a conversa salva (seção "Estúdio de código", item 4).
- Atalhos que abrem o painel já filtrado: "Ver registro" dentro de um projeto, de um documento ou no cadastro de um usuário.
- Botão **"Limpar histórico"** (apagar registros anteriores a uma data) e o pop-up de lembrete a cada 6 meses, com "Lembrar daqui a 7 dias / 15 dias / 1 mês".

## Prévia ao vivo: build em Docker (01/12/2026)
Complementa o item "2. Prévia ao vivo" da seção "Código com IA (estúdio)".

### Situação hoje (revisado em 05/12/2026)
- **Como funciona:** a prévia de apps que precisam de build usa o **GitHub Pages**: o código é enviado ao GitHub, um workflow do Actions compila e o sistema mostra o site do Pages. Foi escolhido por ser o caminho mais simples. Só um site **HTML, CSS e JS** puro é mostrado direto no navegador, sem passar pelo Pages.
- **Problema 1: mostra o que está no GitHub, não o que está no projeto.** A prévia exibe o que foi publicado por último no Pages. Uma alteração salva no sistema e ainda não enviada ao GitHub não aparece.
- **Problema 2: o histórico não mostra a versão escolhida.** Ao selecionar uma versão antiga no histórico, a prévia continua mostrando o que está no Pages. Só os projetos HTML, CSS e JS mostram a versão selecionada corretamente.
- **O que precisa:** a prévia deve funcionar para **todo projeto que tenha front-end**, montada a partir do **código que está dentro do projeto** e **na versão selecionada** (a atual ou uma do histórico), sem depender do GitHub Pages.

**Stacks que a prévia cobre hoje (pelo Pages):** site estático (HTML, CSS e JS), React com Vite, React com Create React App e Flutter Web. Apps Vue, Svelte ou Preact que usem Vite passam pelo mesmo caminho do Vite, mas não foram testados.

**Stacks com front-end que a prévia não cobre:**
- **Frameworks web com build próprio:**
  - Next.js (só funcionaria com exportação estática);
  - Angular;
  - Vue com Vue CLI, Nuxt;
  - SvelteKit;
  - Astro, Remix, Gatsby;
  - Ember, SolidStart, Qwik;
  - Ionic.
- **Front gerado pelo servidor:** precisa do back rodando para existir tela.
  - Django (templates) e Flask (Jinja);
  - Ruby on Rails;
  - Laravel (Blade) e PHP puro;
  - ASP.NET (Razor, MVC e Blazor);
  - Spring (Thymeleaf);
  - Express com EJS, Pug ou Handlebars.
- **Mobile:**
  - Android nativo (Kotlin/Java) e iOS nativo (Swift): precisam de emulador ou de um serviço de espelhamento, como o Appetize;
  - React Native e Expo: a versão web exige o Expo Web;
  - Ionic com Capacitor, Kotlin Multiplatform, .NET MAUI e Xamarin;
  - Flutter: só a versão web (o app mobile não é emulado).
- **Desktop:** Electron, Tauri, WPF e WinForms, JavaFX, Qt.
- **Front que depende da API:** projetos com back-end e front-end em que a tela precisa da API rodando para funcionar. O Pages não roda o back, então hoje a tela só abre com dados de exemplo.

A solução abaixo (build em Docker no nosso back) resolve os dois problemas: o build usa o código do projeto na versão pedida, e o container pode rodar qualquer stack, inclusive o back junto.

**Decisão:**
- **O front não manda o código para serviços de fora** (nada de abrir no StackBlitz, Firebase Studio ou Codespaces a partir da tela). A prévia é pedida ao nosso back.
- **Dentro do Docker, serviços externos são permitidos** sempre que facilitarem o processo:
  - imagens prontas do Docker Hub ou de outros registros (ex.: `ghcr.io/cirruslabs/flutter`, `node:lts`, `python`);
  - registros de pacotes (pub.dev, npm, PyPI);
  - build em nuvem (AWS CodeBuild, Google Cloud Build, GitHub Actions) em vez de compilar na nossa máquina;
  - hospedagem de estáticos/CDN (S3 + CloudFront, Cloudflare Pages, Firebase Hosting) para servir a prévia pronta;
  - bancos descartáveis gerenciados (ex.: Neon, Supabase) para APIs que precisam de banco.
- O back escolhe o que for mais simples e barato. Credenciais desses serviços ficam nos segredos do back, nunca no front.

### Por que o front não consegue sozinho
- **Só o navegador** consegue abrir um site estático (HTML, CSS e JS prontos). O front já faz isso, num iframe isolado.
- **Projetos que precisam de build:**
  - **Flutter/Dart:** `flutter build web` precisa do SDK do Flutter (cerca de 1,5 GB), baixar os pacotes (`flutter pub get`) e compilar o Dart para JS/WASM. Leva de 1 a 3 minutos e usa bastante CPU e memória.
  - **React/Vite/Angular/Next:** `npm install` (centenas de MB em `node_modules`) e `npm run build`.
  - **APIs** (Node/Express, Dart/shelf, Python): é preciso subir um servidor rodando, com banco quando houver.
- **Por que não rodar no navegador:** fazer isso no navegador de cada pessoa (WebAssembly e afins) deixaria a máquina dela pesada, gastaria muita memória e bateria e não funcionaria bem no celular. Para Flutter, nem existe um jeito prático. Por isso o build fica no servidor.

### Como fazer com Docker
1. **Imagens base por stack**, prontas e com cache de dependências:
   - `previa-flutter` (Flutter SDK estável + cache do pub);
   - `previa-node` (Node LTS + cache do npm/pnpm);
   - `previa-python`.
   - Atualizadas por um job, para o build não baixar tudo a cada vez.
2. **Rotas:**
   ```
   POST /api/documentos/:id/previa  → 202 { jobId }
   GET  /api/documentos/:id/previa  → { status: "na_fila|compilando|pronta|erro", url, log, expira_em }
   DELETE /api/documentos/:id/previa → derruba a prévia
   ```
3. **Fluxo do build:**
   - o worker pega os arquivos do `conteudo_json`, monta a pasta e escolhe a imagem pelo projeto: `pubspec.yaml` usa a de Flutter, `package.json` a de Node, `requirements.txt`/`pyproject.toml` a de Python;
   - roda o build num container descartável, que é apagado no fim;
   - o resultado estático (`build/web` do Flutter, `dist` do Vite...) vai para um armazenamento nosso ou para um serviço de hospedagem externo (S3/CloudFront, Cloudflare Pages, Firebase Hosting), sempre num **domínio separado do sistema** (ex.: `previa-<id>.dominio-de-previa`). Assim o código gerado não lê o token nem os cookies do app.
4. **APIs e projetos com servidor:** sobem num container temporário com tempo de vida curto (ex.: 30 min) e um banco descartável quando o projeto pede. O front mostra as rotas e permite testá-las pela URL devolvida.
5. **Limites de segurança e de custo:**
   - por container: CPU e memória limitadas (ex.: 2 vCPU / 4 GB no build), tempo máximo (ex.: 10 min no build, 30 min no ar) e disco limitado;
   - acesso à internet liberado para os serviços externos usados no build (registros de imagens e de pacotes, build em nuvem, hospedagem); **sem acesso à rede interna, ao banco do sistema ou aos segredos do sistema**;
   - usuário sem privilégios no container, sem `--privileged`, com sistema de arquivos só leitura fora da pasta de trabalho;
   - fila com limite de builds simultâneos e no máximo uma prévia ativa por documento;
   - reaproveitar a prévia se o código não mudou (hash dos arquivos);
   - limpeza automática das prévias vencidas.
6. **Infra:**
   - O repositório do back já tem `infra/cloudformation/08-workers-ia.yml` (workers) e `docker.yml`. A prévia pode usar a mesma estrutura de workers, com uma fila própria.
   - Também vale mandar o build para um serviço externo de build (CodeBuild, Cloud Build, Actions) e só guardar o resultado.
   - Em desenvolvimento, dá para rodar com `docker compose` na máquina.
7. **Log do build:** devolver o log (resumido) quando der erro. O front mostra o log na aba Prévia e oferece "Pedir correção à IA" com esse log (como um pedido da refatoração).

### O que o front faz quando existir
- Na aba Prévia: o botão "Gerar prévia", o andamento (na fila, compilando), o log em caso de erro e, quando estiver pronta, a URL na barra de endereço.
- A prévia abre dentro da moldura de computador, tablet ou celular, e também numa aba nova.
- A prévia pede o build **da versão aberta** (a atual ou a escolhida no histórico), não a do GitHub Pages.
- Enquanto isso não existe, continua a situação descrita em "Situação hoje" acima.

# Aprovação de artefatos, requisitos e tecnologias (01/12/2026)

**Situação hoje:**
- **Artefatos** mostram "Em revisão" ou "Aprovado" conforme `documentos.data_aprovacao`.
- **Requisitos e tecnologias do projeto** mostram a coluna "Aprovação" com `requisitos_projeto.data_aprovacao` e `tecnologias_projeto.data_aprovacao`.
- **O problema:** não existe nenhum fluxo de aprovação.
  - `PUT /api/documentos/:id` grava `aprovado_por_id`, mas **não grava `data_aprovacao`**. E, como grava todos os campos, um PUT parcial apaga os outros (`tipo`, `descricao`, `arquivo_url`...).
  - `PUT /api/requisitos-projeto/:p/:r` aceita `data_aprovacao` e `aprovado_por_id`, mas grava tudo junto (código e prioridade também). Sem regra de quem pode aprovar.
  - `PUT /api/tecnologias-projeto/:p/:t` grava `aprovado_por_id` e `data_aprovacao`, mas também sem regra de quem pode aprovar.
  - Resultado: tudo fica "Em revisão" ou "Pendente" para sempre, a não ser o que já veio aprovado direto no banco.

## Rotas pedidas
Uma rota de aprovar e outra de desaprovar para cada tipo. O back preenche a data e quem aprovou; o front não manda esses valores.
```
POST   /api/documentos/:id/aprovacao                          → 200 { ...documento, data_aprovacao, aprovado_por_id }
DELETE /api/documentos/:id/aprovacao                          → 200 (volta para "Em revisão")

POST   /api/requisitos-projeto/:projetoId/:requisitoId/aprovacao
DELETE /api/requisitos-projeto/:projetoId/:requisitoId/aprovacao

POST   /api/tecnologias-projeto/:projetoId/:tecnologiaId/aprovacao
DELETE /api/tecnologias-projeto/:projetoId/:tecnologiaId/aprovacao
```
- `data_aprovacao = now()` e `aprovado_por_id = req.user.id`, tirados do token. No DELETE, os dois voltam para `NULL`.
- **Quem pode aprovar:** sugestão de ADMINISTRADOR e MASTER, ou o responsável pelo projeto (`projetos.responsavel_id`). Os outros recebem 403 com `{ "message": "Só o responsável pelo projeto, um administrador ou master podem aprovar." }`.
- **Devolver o nome de quem aprovou** (`aprovado_por_nome`, via JOIN em usuarios) nas listagens:
  - `GET /documentos/projeto/:id`;
  - `GET /requisitos-projeto/projeto/:id`;
  - `GET /tecnologias-projeto/projeto/:id`.
  Assim a tela mostra "Aprovado por Ana em 20/11".
- **Reprovar com motivo (opcional):** `POST .../aprovacao` com `{ "aprovado": false, "motivo": "..." }`, guardando o motivo num campo `observacao_aprovacao`.

## Regras sugeridas
- **Documento editado depois de aprovado** (`PUT /documentos/:id/conteudo`, chat ou retrabalho com IA): volta para "Em revisão", limpando `data_aprovacao`, para ninguém achar que a versão nova foi aprovada. O mesmo para requisito editado (texto, tipo ou prioridade).
- **Registro de alterações:** toda aprovação e desaprovação entra em `logs` (ver a seção "Registro de alterações").
- Consertar `PUT /api/documentos/:id` e `PUT /api/requisitos-projeto/:p/:r` para **atualizar só os campos enviados** (hoje um PUT sem um campo apaga o valor dele).

## O que o front faz quando existir
- **Artefatos, Requisitos e Tecnologias:** um botão Aprovar / Desaprovar nas ações de cada linha (só para quem pode). A pílula muda na hora, e o "Aprovado" ganha dica com quem aprovou e quando.
- **Filtro** "Só pendentes de aprovação" nessas abas.
- **Aviso** no editor de documento quando ele já estiver aprovado: "Editar vai voltar o documento para revisão."


# Testes do projeto: plano de testes ligado a requisitos, código e CI/CD (01/12/2026)

**Hoje:** a tabela `testes` tem só `nome`, `descricao`, `projeto_id` e `situacao` (pendente, em_progresso, concluido, falha). O teste é solto: não se liga a requisito, não tem passos, não guarda histórico e não conversa com o código gerado. Por isso ele parece "não servir para nada" dentro do projeto.

**Ideia:** a aba Testes vira o plano de testes do projeto.
- O requisito é a regra; o teste é a prova de que a regra funciona.
- Testes manuais acompanham o que as pessoas verificam.
- Testes automatizados rodam sozinhos no CI/CD a cada mudança no código.

## 1. Caso de teste completo
Colunas novas em `testes`:
```sql
ALTER TABLE testes
  ADD COLUMN tipo varchar(20) DEFAULT 'manual',          -- manual | automatizado
  ADD COLUMN nivel varchar(20),                          -- unitario | integracao | e2e | aceitacao
  ADD COLUMN prioridade prioridade_requisito,            -- baixa | media | alta | critica
  ADD COLUMN pre_condicoes text,
  ADD COLUMN passos jsonb,                               -- [{ "ordem": 1, "acao": "...", "esperado": "..." }]
  ADD COLUMN resultado_esperado text,
  ADD COLUMN arquivo_teste varchar(500),                 -- caminho no código (automatizado), ex.: test/agenda_test.dart
  ADD COLUMN criado_por_id bigint,
  ADD COLUMN atualizado_em timestamptz DEFAULT now();
```
- `POST` e `PUT /api/testes` aceitam esses campos. O PUT deve **atualizar só o que vier no corpo**.
- `GET /api/testes/projeto/:id` devolve tudo, com os requisitos ligados e a última execução.

## 2. Ligação com os requisitos (rastreabilidade)
```sql
CREATE TABLE testes_requisitos (
  teste_id bigint REFERENCES testes(id) ON DELETE CASCADE,
  requisito_id bigint REFERENCES requisitos(id) ON DELETE CASCADE,
  PRIMARY KEY (teste_id, requisito_id)
);
```
- `PUT /api/testes/:id/requisitos` com `{ "requisitos": [30, 31] }` substitui a lista.
- `GET /api/projetos/:id/cobertura-requisitos` devolve, por requisito: os testes ligados, quantos passaram, falharam ou estão pendentes, e se o requisito está **sem teste**.
- **Uso no front:**
  - a aba Requisitos mostra uma coluna "Testes" (passaram 3/3, 1 falhando, sem teste);
  - a aba Testes ganha filtro por requisito;
  - os Relatórios passam a ter "Requisitos cobertos por testes".

## 3. Histórico de execuções
```sql
CREATE TABLE testes_execucoes (
  id bigserial PRIMARY KEY,
  teste_id bigint REFERENCES testes(id) ON DELETE CASCADE,
  resultado varchar(20) NOT NULL,        -- passou | falhou | bloqueado | ignorado
  origem varchar(20) NOT NULL,           -- manual | ci
  executado_por_id bigint,               -- pessoa (manual)
  pipeline varchar(50),                  -- github_actions | jenkins | gitlab_ci | azure_devops | outro
  execucao_url text,                     -- link da execução no CI
  commit_sha varchar(64),
  branch varchar(255),
  duracao_ms integer,
  observacao text,                       -- motivo da falha, passos para reproduzir
  evidencia_url text,                    -- print, vídeo, log
  executado_em timestamptz DEFAULT now()
);
```
- **Rotas:**
  - `POST /api/testes/:id/execucoes` registra a execução;
  - `GET /api/testes/:id/execucoes` lista o histórico.
- **A situação do teste vira consequência da última execução:**
  - passou → concluído;
  - falhou → falha;
  - nenhuma → pendente.
  - "Em execução" continua manual, ou vem do CI enquanto o pipeline roda.
- **Evidência (print, log):** upload pelo mesmo serviço de arquivos pedido na seção "Adicionar arquivos externos ao projeto".

## 4. IA gera os casos de teste a partir dos requisitos
- **Rota:** `POST /api/ai/gerar-testes` com `{ projetoId, requisitosIds?, niveis? }` devolve os casos sugeridos (nome, passos, resultado esperado, requisitos ligados, nível). A pessoa revisa e salva os que quiser, como no "Gerar requisitos" do Novo projeto.
- **Contexto para a IA:** requisitos, casos de uso (diagrama), a API documentada e, se existir, o código gerado.

## 5. Testes automatizados no código gerado
> **Já feito:** a geração de código já cria de 1 a 3 arquivos de teste automatizado no framework padrão da stack, que precisam passar no CI. O que falta é ligar esses testes aos casos de teste do projeto:

- A geração de código (`/api/ai/gerar-codigo`) passa a receber os casos de teste do projeto e a gerar os testes automatizados correspondentes:
  - Flutter: flutter_test;
  - Node: Jest/Vitest;
  - Python: pytest;
  - Java: JUnit.
- Cada teste do código carrega o **id do caso de teste** no nome ou numa tag (ex.: "[T-12] agenda sem conflito"). Assim o resultado do CI volta para o caso certo.
- O código gerado já vem com o **arquivo do pipeline**, conforme a escolha do projeto (item 6).

## 6. CI/CD à escolha do projeto
> **Já feito:** o código gerado vem com o workflow do GitHub Actions (`.github/workflows/fabrica-ci.yml`), que instala as dependências, compila e roda os testes. Falta escolher outros serviços, gerar o relatório e devolver o resultado ao sistema.

**Configuração no projeto:**
- Campo `projetos.ci_cd` com `github_actions | jenkins | gitlab_ci | azure_devops | bitbucket | nenhum` (texto livre para "outro"), e opcionalmente `ci_cd_config jsonb` (URL do Jenkins, nome do job...).
- No Novo projeto e no Editar projeto, o front mostra "Integração contínua (CI/CD)" com essas opções.

**Arquivo gerado junto com o código:**
- GitHub Actions: já existe (`.github/workflows/fabrica-ci.yml`);
- Jenkins: `Jenkinsfile`;
- GitLab: `.gitlab-ci.yml`;
- Azure: `azure-pipelines.yml`.

O que o pipeline faz:
- roda build e testes;
- gera o relatório (JUnit XML, que todos esses serviços entendem);
- envia o resultado ao sistema.

**Retorno do resultado para o sistema:**
```
POST /api/ci/resultados
Authorization: Bearer <token do projeto para o CI>      (token próprio, só para isso; não é o login de um usuário)
{
  "projetoId": 7, "pipeline": "github_actions", "execucao_url": "...", "commit_sha": "...", "branch": "main",
  "resultados": [ { "testeId": 12, "resultado": "passou", "duracao_ms": 340 } ],
  "junit_xml": "<testsuites>...</testsuites>"            (alternativa: o back lê o XML e casa pelo [T-id])
}
```
- **Token do CI:**
  - gerado por projeto (`POST /api/projetos/:id/token-ci`), guardado com hash e revogável;
  - o front mostra uma vez só, para colocar nos segredos do repositório ou do Jenkins.
- **Webhooks (alternativa sem mexer no pipeline):** o back recebe os eventos do serviço e busca o relatório:
  - GitHub (`workflow_run` + artifacts);
  - Jenkins (Notification plugin);
  - GitLab (pipeline events).
  - Com o GitHub já conectado (OAuth), dá para reaproveitar a conexão.
- **Testes sem caso cadastrado:** o resultado do CI que não casar com nenhum teste cria um teste automatizado novo, marcado "veio do CI", para a pessoa revisar.

**Deploy (CD), opcional:** o mesmo pipeline pode publicar o sistema (ou a prévia da seção "Prévia ao vivo") quando os testes passam. Configuração por projeto.

## 7. Ordem natural (e a resposta para "precisa do código?")
- **O plano de testes e os testes manuais não precisam de código para serem escritos.** Eles podem nascer logo depois dos requisitos, antes de programar (é até o ideal: o teste diz como a regra vai ser conferida). Para **rodar** um teste manual, precisa do sistema funcionando, mesmo que em parte.
- **Testes automatizados precisam do código:** eles fazem parte do código. Por isso entram na geração de código e rodam no CI a cada mudança.
- **Fluxo sugerido:**
  1. requisitos → casos de uso → casos de teste (IA + revisão);
  2. código gerado já com os testes automatizados e o pipeline;
  3. CI roda os testes e devolve o resultado;
  4. a aba Testes e os Relatórios mostram a cobertura e as falhas;
  5. testes manuais complementam o que não é automatizável.

## O que o front faz quando existir
- **Aba Testes:**
  - formulário completo (tipo, nível, prioridade, pré-condições, passos, resultado esperado, requisitos ligados);
  - "Registrar execução" (passou/falhou com observação e evidência);
  - histórico de execuções, com link para o pipeline;
  - filtros por requisito, tipo e situação;
  - "Gerar casos de teste com IA".
- **Aba Requisitos:** coluna de cobertura (testes ligados e situação).
- **Projeto:**
  - escolha do CI/CD no Novo e no Editar projeto;
  - tela para gerar o token do CI;
  - instrução de onde colocar o token.
- **Relatórios:** cobertura de requisitos, taxa de sucesso por execução e testes que mais falham.


# Estúdio de código: fluxo completo (reescrito em 01/12/2026)

> A parte de Docker da seção "Prévia ao vivo: build em Docker" continua valendo e é usada no item 7.

## O problema de hoje
- **Versões:** cada versão nova vira outro documento "Código-Fonte" no mesmo projeto, ligado à anterior só por `origem.documento_base_id`. Não há histórico de versões numerado.
- **Conhecimento e versões:** não dá para ver o histórico de versões, saber quais documentos o código usou nem ver a prévia de projetos que precisam de build fora do GitHub Pages.

## Visão do fluxo certo
1. **Gerar** o código uma vez (como já é hoje: escolhe as fontes e onde salvar, no projeto ou no GitHub).
2. Daí em diante, tudo acontece **no mesmo código**, em **versões**:
   - conversar com a IA (alterações pequenas ou grandes);
   - editar à mão;
   - ver a prévia, o banco e as conexões;
   - publicar.
3. **Gerar do zero de novo** fica como opção avançada ("Recomeçar o código"), com aviso de custo.

## 1. Geração inicial (já existe, com dois acréscimos)
- **Já feito:** o documento do código guarda os documentos usados (`documentos_usados: [{ id, tipo, titulo }]`).
- Falta guardar também **os requisitos usados** e a data, no formato `conteudo_json.conhecimento = { documentos_ids: [...], requisitos_ids: [...], gerado_em }`. Isso é a base do item 2.
- Guardar a **versão 1** na tabela de versões (item 3).

## 2. Conhecimento do código (documentos novos no projeto)
Quando um documento novo aparece no projeto, ou um requisito muda, depois da geração, o estúdio avisa: "O documento **X** não faz parte do conhecimento deste código. Adicionar?".
```
GET  /api/codigo/:documentoId/conhecimento
→ { "usados": [ { id, titulo, tipo } ],
    "pendentes": [ { id, titulo, tipo, motivo: "novo" | "atualizado" } ],
    "requisitos_alterados": [ ... ] }

POST /api/codigo/:documentoId/conhecimento   { "adicionar": [12, 15], "ignorar": [18] }
```
- **Adicionar** não gera o código de novo. O documento só passa a fazer parte do contexto das próximas alterações pelo chat.
- O documento ignorado não aparece de novo, a não ser que mude.
- Com um documento adicionado, a IA pode sugerir: "Quer que eu aplique o que mudou no código?". Se a pessoa aceitar, isso vira um pedido do chat (item 4).

## 3. Versões do código
```sql
CREATE TABLE codigo_versoes (
  id bigserial PRIMARY KEY,
  documento_id bigint REFERENCES documentos(id) ON DELETE CASCADE,
  numero integer NOT NULL,                 -- 1, 2, 3...
  origem varchar(20) NOT NULL,             -- geracao | chat | manual | correcao
  descricao text,                          -- pedido do chat ou "Editado à mão: lib/main.dart"
  arquivos_alterados jsonb,                -- [{ caminho, acao: criar|alterar|apagar }]
  conteudo_json jsonb NOT NULL,            -- o código completo nessa versão (ou só o diff + snapshot periódico)
  criado_por_id bigint,
  criado_em timestamptz DEFAULT now(),
  UNIQUE (documento_id, numero)
);
```
- `GET /api/codigo/:id/versoes`: lista.
- `GET /api/codigo/:id/versoes/:numero`: o código naquela versão.
- `GET /api/codigo/:id/versoes/:a/diff/:b`: arquivos e linhas que mudaram.
- `POST /api/codigo/:id/versoes/:numero/restaurar`: cria uma versão nova igual à antiga (nunca apaga histórico).
- **O documento sempre mostra a última versão.** Toda alteração (chat, manual ou correção) usa `versao_base`: se outra pessoa salvou antes, devolve **409** com o que mudou, para não sobrescrever o trabalho de ninguém.

### 3.1 Cópia da versão antiga e "desfazer" sem a IA
Toda alteração **guarda antes uma cópia do que existia**, seja pelo chat, à mão ou por correção de erro. Desfazer é só trazer essa cópia de volta: **não chama a IA e não gera nada de novo** (custo zero e na hora).

**Onde guardar (sugestão):** uma tabela com o antes e o depois de cada arquivo tocado em cada versão.
```sql
CREATE TABLE codigo_alteracoes (
  id bigserial PRIMARY KEY,
  versao_id bigint REFERENCES codigo_versoes(id) ON DELETE CASCADE,
  caminho varchar(500) NOT NULL,
  acao varchar(10) NOT NULL,            -- criar | alterar | apagar | renomear
  caminho_anterior varchar(500),        -- quando renomeou
  conteudo_antes text,                  -- NULL quando o arquivo foi criado nessa versão
  conteudo_depois text,                 -- NULL quando o arquivo foi apagado nessa versão
  hash_antes varchar(64),
  hash_depois varchar(64)
);
```
- Só entram os **arquivos que mudaram**, não o projeto inteiro. Assim o espaço fica pequeno.
- Para arquivos grandes ou muitas versões, dá para guardar o conteúdo num armazenamento de arquivos (S3) pelo hash e deixar só a referência na tabela, sem duplicar arquivos iguais.
- A cada 20 versões, guardar uma "foto" completa do código. Assim montar uma versão antiga é rápido.

**Desfazer (voltar uma alteração):**
```
POST /api/codigo/:documentoId/versoes/:numero/desfazer
→ 200 { "versao": 12, "restaurados": [ { caminho, acao } ] }
```
- O back pega a lista daquela versão e, para cada arquivo:
  - **alterado:** volta o `conteudo_antes`;
  - **criado:** apaga;
  - **apagado:** recria com o `conteudo_antes`;
  - **renomeado:** volta ao nome anterior.
- O resultado vira **uma versão nova** ("Desfeito: v11 — adicionar CAPTCHA"), em vez de apagar o histórico. Assim dá para "refazer" depois, desfazendo o desfazer.
- **Conflito:** se uma versão posterior mexeu nos mesmos arquivos, o back avisa (409, com a lista de arquivos) e oferece:
  - desfazer só os arquivos sem conflito;
  - voltar o projeto inteiro para a versão anterior (`restaurar`, item 3);
  - cancelar.
- No chat, "volte o que você fez", "desfaça a última alteração" ou "volte a cor do botão como estava" é entendido como **desfazer**: o back executa a rota acima em vez de pedir para a IA reescrever. A IA só entra se a pessoa pedir algo novo.
- **Prévia:** depois de desfazer, roda o build (item 7) com o código antigo de volta.

**No front:**
- cada mensagem do chat que alterou o código ganha um botão **"Desfazer esta alteração"**;
- o histórico de versões tem "Ver o que mudou" (antes e depois de cada arquivo), "Desfazer" e "Voltar o projeto para esta versão".

## 4. Chat que altera o código: o que falta
- **Conversas salvas (hoje elas se perdem):** a conversa com a IA fica só na memória do servidor e some quando a pessoa sai do estúdio ou depois de 2 horas sem uso (`service/refatoracao/sessaoStore.js`). Nada vai para o banco. Toda conversa precisa ficar salva, porque ela serve para três coisas:
  1. **Contexto da IA:** a IA lembra o que já foi pedido e feito naquele código. Assim dá para dizer "agora deixe esse botão maior" ou "volte como estava antes da última mudança", mesmo dias depois ou com outra pessoa continuando.
  2. **Histórico para a equipe:** todos da equipe do projeto podem ler as conversas anteriores: quem pediu, quando, o que a IA respondeu, as mudanças que ela propôs e quais foram aceitas ou recusadas.
  3. **Painel central de alterações:** cada conversa, e cada mudança aceita ou recusada, aparece no "Registro de alterações" (seção de Artefatos, item 3), com o link para abrir a conversa.
- **Banco (sugestão):**
  ```sql
  CREATE TABLE codigo_conversas (
    id bigserial PRIMARY KEY,
    documento_id bigint REFERENCES documentos(id) ON DELETE CASCADE,  -- o código
    projeto_id bigint REFERENCES projetos(id) ON DELETE CASCADE,
    titulo varchar(200),                    -- resumo gerado pela IA ou o primeiro pedido
    iniciada_por_id bigint REFERENCES usuarios(id),
    iniciada_em timestamptz DEFAULT now(),
    atualizada_em timestamptz DEFAULT now()
  );
  CREATE TABLE codigo_conversa_mensagens (
    id bigserial PRIMARY KEY,
    conversa_id bigint REFERENCES codigo_conversas(id) ON DELETE CASCADE,
    autor varchar(10) NOT NULL,             -- usuario | ia
    usuario_id bigint REFERENCES usuarios(id),
    texto text NOT NULL,
    anexos jsonb,                           -- [{ id, url, tipo }] (item 5)
    mudancas jsonb,                         -- mudanças propostas: [{ caminho, acao, resumo }]
    decisao varchar(10),                    -- aceita | recusada | parcial (para mensagens da IA com mudanças)
    versao_id bigint,                       -- versão do código gerada ao aceitar (item 3)
    uso_ia jsonb,                           -- tokens e custo
    criada_em timestamptz DEFAULT now()
  );
  ```
- **Rotas:**
  - `GET /api/codigo/:documentoId/conversas`: lista (título, quem iniciou, data, nº de mensagens, mudanças aceitas);
  - `GET /api/codigo/conversas/:id`: a conversa completa;
  - ao abrir o estúdio, o chat **continua a última conversa** ou começa uma nova. O contexto mandado à IA é a conversa atual mais um resumo das anteriores, para não estourar o limite.
- **Permissão:** quem está na equipe do projeto lê. ADMINISTRADOR e MASTER leem todas.
- **No front:**
  - no estúdio, um botão "Conversas anteriores" com a lista;
  - abrir uma conversa mostra as mensagens e as mudanças de cada resposta (aceitas, recusadas), com o link para a versão gerada;
  - "Continuar esta conversa" retoma o contexto.
- **Custo:** o custo (tokens) aparece no histórico da versão.
- **Banco:** pedidos que mexem no banco (roles, policies, tabelas) geram também as **migrations** (arquivos SQL) e atualizam o painel do item 9.

## 5. Anexos no chat (imagens e arquivos de referência)
- A pessoa anexa imagens (print de referência, logo, tela de outro sistema) e arquivos (PDF, DOCX, MD, TXT) na conversa.
- **Rota:** `POST /api/codigo/:documentoId/anexos` (multipart) devolve `{ id, url, tipo }`. O arquivo vai junto na mensagem do chat; imagem vai como imagem para a IA.
- **Onde ficam:** esses anexos aparecem em Artefatos numa **seção separada, "Referências das conversas"** (`documentos.origem = 'conversa'`, com o link para a conversa). Eles são diferentes dos documentos do projeto e dos arquivos enviados por "Adicionar arquivo" (seção "Adicionar arquivos externos ao projeto"), que fazem parte do projeto.
- **Na geração e no chat:** as referências só entram no contexto se a pessoa marcar.

## 7. Prévia navegável
Usa o build em Docker da seção "Prévia ao vivo: build em Docker", com estes acréscimos:
- **Telas e rotas:** junto com a prévia, o back devolve a lista de telas/rotas do projeto (lidas do router do código: GoRouter, React Router etc.):
  ```
  GET /api/documentos/:id/previa → { status, url, rotas: [ { caminho: "/login", nome: "Login" }, { caminho: "/dashboard" }, { caminho: "/clientes" }, { caminho: "/relatorios" }, { caminho: "/404" } ], ... }
  ```
  O front mostra essas rotas na barra de URL; escolher uma navega a prévia até ela.
- **Telas sem cadastro:** a prévia roda com **dados de exemplo** (seed gerado pela IA, ou o modo de prévia do próprio app) e um **usuário de prévia já logado**, para ver dashboard, clientes e relatórios mesmo sem nada cadastrado. Com um botão "ver como visitante" para ver o login.
- **Versão nova:** uma versão nova (chat ou manual) gera build novo, e a prévia atualiza quando fica pronta. Os tamanhos de tela (celular, tablet, computador) e o recarregar já existem no front.

## 8. Erros de build e de execução com "Corrigir?"
- **Erro de build:** o back devolve os erros estruturados, não só o log:
  ```
  { "erros": [ { "arquivo": "frontend/lib/screens/login.dart", "linha": 42, "coluna": 7,
                 "mensagem": "The method 'validar' isn't defined", "trecho": "..." } ] }
  ```
- **Erro de execução** (a tela quebra na prévia): a prévia manda o erro do console para o app (`postMessage`), com o arquivo e a linha quando houver source map.
- **No front:**
  - "Erro em `frontend/lib/screens/login.dart`, linha 42: ... Quer que eu corrija?";
  - **Sim:** vira um pedido do chat com o erro e o trecho (`origem: correcao`);
  - **Não:** abre a aba Código direto no arquivo e na linha, para a pessoa corrigir.

## 9. Banco de dados do projeto
Para projetos com banco, uma aba **Banco** no estúdio:
- **Tabelas e colunas:** tipos, chaves, índices e relações (pode mostrar como diagrama).
- **Políticas e permissões:** roles, policies e RLS, com quem pode ler e escrever o quê.
- **Rede:** IPs e endereços públicos e privados, e se o banco está exposto ou não.
- **Fonte:** as migrations e o schema do código gerado. Com a prévia rodando, também o banco de prévia (estado real).
- **Rota:** `GET /api/codigo/:documentoId/banco` devolve `{ tabelas: [...], policies: [...], roles: [...], rede: {...}, migrations: [...] }`.
- **Alterar:** pelo chat ("crie a tabela de vacinas", "restrinja a policy de clientes"), que gera a migration (item 4).

## 10. Conexões do projeto
Painel **Conexões** com as integrações que o código usa (GitHub, API do WhatsApp, Stack Overflow, gateways de pagamento, e-mail, armazenamento...):
- **Como são encontradas:** pelos SDKs e URLs no código e pelas variáveis do `.env.example`.
- **Para cada uma:**
  - estado: **ativa**, **inativa**, **expirada** ou **precisa atualizar**;
  - última verificação;
  - onde é usada (arquivos);
  - botão "testar conexão".
- **Rota:** `GET /api/codigo/:documentoId/conexoes`, e `POST .../conexoes/:id/testar`.
- **Credenciais:** ficam **cifradas no back** (como o token do GitHub), nunca no código nem no front. A prévia recebe as de teste.
- **Alertas** quando uma credencial vai vencer.

## 11. Publicação
**Hoje:** só dá para publicar no **GitHub** (repositório e GitHub Pages).

**Publicar em outros serviços (funcionalidade nova):** escolher onde publicar o projeto, conectando a conta do serviço como já é feito com o GitHub.
- **Vercel:** o mais interessante para começar. É gratuito para projetos pessoais e publica React, Next.js, Vue, Svelte, Astro e sites estáticos direto do repositório do GitHub.
- **Outros serviços conhecidos que hoje não conseguimos usar:**
  - **Sites e front-end:**
    - Netlify;
    - Cloudflare Pages;
    - Firebase Hosting;
    - GitLab Pages;
    - Surge;
    - Render (Static Sites);
    - AWS Amplify;
    - Azure Static Web Apps.
  - **Apps com servidor e APIs:**
    - Render;
    - Railway;
    - Fly.io;
    - Heroku;
    - Koyeb;
    - DigitalOcean App Platform;
    - Google Cloud Run e App Engine;
    - Azure App Service;
    - AWS Elastic Beanstalk e AWS App Runner;
    - Deno Deploy.
  - **Mobile:**
    - Google Play;
    - App Store (TestFlight);
    - Expo EAS;
    - Firebase App Distribution.
- O código gerado precisa vir com a configuração de cada serviço escolhido (ex.: `vercel.json`, `netlify.toml`, `Dockerfile`, `fly.toml`) e as variáveis de ambiente.

**Depois disso: rodar os projetos na AWS.** Com a publicação nos serviços acima funcionando, o passo seguinte é publicar os projetos na AWS em containers:
- imagem Docker do projeto;
- EC2 rodando os containers (ou ECS/Fargate);
- ECR para guardar as imagens;
- RDS para o banco;
- Load Balancer e certificado SSL.

A mesma estrutura serve para a prévia em Docker (seção "Prévia ao vivo").

- **Futuro (só planejamento, não fazer agora):** publicar direto num **domínio próprio**, no servidor da pessoa ou na AWS:
  - configurar o domínio e o DNS;
  - SSL;
  - build de produção;
  - deploy;
  - variáveis de produção.

## 12. Status do projeto ligado à publicação
- **Depois de publicar** (GitHub ou, no futuro, domínio): o front pergunta "Marcar o projeto como concluído?". **Sim:** grava `data_final = hoje`. Precisa de uma rota simples: `PATCH /api/projetos/:id/conclusao { "concluido": true }`, com o usuário do token. Hoje o front precisaria mandar o projeto inteiro no `PUT`.
- **Projeto publicado continua editável:** chat, edição manual e novas publicações continuam permitidos.
- **Projeto concluído** que recebe uma alteração no código: o front pergunta "Este projeto está concluído. Voltar para Em processo?". **Sim:** `PATCH .../conclusao { "concluido": false }`. **Não:** a alteração é feita e o projeto continua concluído.
- Registrar essas mudanças no registro de alterações.

## 12.1 Serviço de banco de dados à escolha do projeto
**Hoje** não dá para escolher em qual serviço o banco do projeto gerado vai rodar. O projeto só traz o schema e as migrations.

**Proposta:** no Novo projeto e no estúdio, escolher o serviço de banco, conectar a conta e deixar o código já configurado para ele (conexão, variáveis e migrations aplicadas).

**Serviços conhecidos:**
- **PostgreSQL gerenciado:**
  - Supabase;
  - Neon;
  - Amazon RDS e Aurora;
  - Google Cloud SQL;
  - Azure Database for PostgreSQL;
  - Render Postgres;
  - Railway;
  - Heroku Postgres;
  - CockroachDB;
  - Aiven.
- **MySQL e MariaDB:**
  - PlanetScale;
  - Amazon RDS (MySQL e MariaDB);
  - Google Cloud SQL (MySQL);
  - Azure Database for MySQL;
  - TiDB Cloud;
  - Aiven.
- **SQL Server e Oracle:** Azure SQL Database, Amazon RDS (SQL Server e Oracle), Oracle Autonomous Database.
- **NoSQL:**
  - MongoDB Atlas;
  - Firebase (Firestore e Realtime Database);
  - Amazon DynamoDB;
  - Azure Cosmos DB;
  - Couchbase Capella;
  - Fauna.
- **Cache e chave-valor:** Upstash (Redis), Redis Cloud.
- **SQLite na nuvem e edge:** Turso, Cloudflare D1.
- **Back-end como serviço com banco:** Appwrite, PocketBase, Xata, Convex, AWS Amplify (DataStore).

**Começar pelo Supabase:**
- é gratuito para começar;
- é PostgreSQL, o mesmo banco que já usamos;
- já vem com autenticação, armazenamento de arquivos, API automática, Realtime e Edge Functions;
- tem **roles e policies (RLS)**, que combinam com a aba Banco do estúdio (item 9) e com as migrations do chat (item 4).

Depois do Supabase, os próximos passos naturais são Neon, MongoDB Atlas, Firebase e, junto com a publicação na AWS, o Amazon RDS.

## 13. Ordem sugerida para o back
1. Versões do código (item 3) e "conhecimento" (itens 1 e 2).
2. O que falta no chat (item 4).
3. Prévia em Docker com rotas e dados de exemplo (item 7), e erros estruturados (item 8).
4. Banco (item 9) e conexões (item 10).
5. Anexos do chat (item 5) e status ligado à publicação (item 12).
6. Publicar na Vercel (item 11) e banco no Supabase (item 12.1).
7. Outros serviços de publicação e de banco, e depois os projetos rodando na AWS em Docker com EC2 (item 11).

## O que o front faz quando existir
- **Abas do estúdio:**
  - **Prévia** (navegável pelas rotas, nos tamanhos de tela);
  - **Código** (editável, com salvar e diff);
  - **Visão geral**;
  - **Banco**;
  - **Conexões**;
  - **Versões** (histórico, comparar, restaurar).
- **Chat ao lado:**
  - anexos;
  - "Conversas anteriores", com as conversas salvas da equipe (item 4).
- **Avisos:**
  - "Documento X não faz parte do conhecimento deste código. Adicionar?";
  - "Erro na linha N. Corrigir?";
  - "Marcar o projeto como concluído?" depois de publicar;
  - "Voltar para Em processo?" ao alterar um projeto concluído.
- **Aba Código do projeto:**
  - "Gerar Código com IA" só quando ainda não há código; depois, "Abrir no estúdio";
  - "Recomeçar o código do zero" como opção avançada, com aviso de custo.
- **Publicação e banco:**
  - escolha de onde publicar (GitHub, Vercel e os outros do item 11);
  - escolha do serviço de banco (Supabase primeiro, item 12.1).

# Excluir usuário ligado a projetos (03/12/2026)

**Sintoma:** um ADMINISTRADOR ou MASTER tenta excluir um usuário e recebe o erro do Postgres: `atualização ou exclusão em tabela "usuarios" viola restrição de chave estrangeira "projetos_responsavel_id_fkey" em "projetos"`. O `DELETE /api/usuarios/:id` não trata usuários que são responsáveis por projetos (nem quem criou projetos, `criado_por_id`, e outras tabelas que apontam para `usuarios`).

**O que o front faz hoje:** mostra "Não foi possível excluir: este usuário ainda é responsável por projetos (ou os criou). Troque o responsável desses projetos e tente de novo."

**Pedido (escolher um):**
1. **Recomendado:** no `delete`, numa transação, passar os projetos do usuário para quem está excluindo (`responsavel_id = req.user.id` e `criado_por_id = req.user.id` onde era o usuário excluído) e depois apagar o usuário. Registrar no log.
2. Ou trocar as chaves para `ON DELETE SET NULL` (precisa `responsavel_id` e `criado_por_id` aceitarem nulo):
   ```sql
   ALTER TABLE projetos DROP CONSTRAINT projetos_responsavel_id_fkey,
     ADD CONSTRAINT projetos_responsavel_id_fkey FOREIGN KEY (responsavel_id) REFERENCES usuarios(id) ON DELETE SET NULL;
   ```
- Conferir as outras chaves estrangeiras para `usuarios` (documentos, requisitos, logs, treinamentos, `usuario_github`) e dar a mesma solução.
- **Permissão:** só ADMINISTRADOR e MASTER podem excluir outro usuário (o front já esconde a tela de quem é USUARIO; o back deve conferir pelo token).
- Se ainda assim não der, devolver **409** com `{ "message": "..." }` claro, e não 500 com o texto do Postgres.

# Estúdio: "Salvar versão" sem enviar e enviar os commits depois (04/12/2026)

**Sintoma:** no estúdio, a pessoa aceita mudanças e usa **Salvar versão** com "Enviar os commits ao GitHub" desmarcado. `concluirSessao` (`service/refatoracao/concluir.js`) grava a versão nova com `repositorio.commit_sha = null` e `publicado_em = null`. A partir daí:
- a versão nova parece "não publicada": o `pode_publicar` da próxima sessão vem `false`, e só sobra "Salvar versão";
- as mudanças salvas não ficam guardadas uma a uma: `origem.mudancas` tem só título e caminhos, sem o conteúdo. Então não dá para enviá-las depois como commits separados; hoje a única saída é "Publicar novamente", que manda o código inteiro num commit só.

**A ideia do fluxo:** salvar várias vezes sem enviar e, quando quiser, enviar tudo de uma vez, **um commit por mudança**, em ordem.

**Pedido:**
1. **Salvar sem enviar mantém o repositório como publicado e guarda a fila.** Em `concluirSessao` com `publicar: false` e base com repositório, gravar na versão nova:
   - `commit_sha` e `publicado_em` **da base** (é o que de fato está no GitHub);
   - `commits_pendentes` = os pendentes da base + as mudanças desta sessão, em ordem. Cada item tem `{ titulo, descricao, arquivos: [{ caminho, acao, conteudo }] }`, no mesmo formato que `montarCommits` usa (remover = `acao: 'remover'`, sem conteúdo).
   - Assim `repositorioPublicado(base)` continua true e `pode_publicar` vem true na próxima sessão.
2. **Concluir com `publicar: true`** envia primeiro os `commits_pendentes` da base e depois as mudanças da sessão (um commit `vX.Y.Z` por item, a numeração continua). A versão nova fica com `commits_pendentes: []`. Se um commit falhar, os que não subiram continuam em `commits_pendentes`, e o erro volta em `github.erro`.
3. **Rota nova, sem sessão:** `POST /api/refatoracao/documento/:documentoId/enviar-pendentes`.
   - Envia os `commits_pendentes` daquela versão (mesmas regras de `enviarCommits`: conta conectada, dono do repositório, branch salvo).
   - Atualiza o `repositorio` do documento (`commit_sha` do último, `publicado_em`, `commits_pendentes` com o que sobrou).
   - Resposta no mesmo formato do concluir: `{ documento: { id }, github: { publicado, commits: [{ versao, sha, titulo }], erro, repositorio } }`.
   - Só quem pode editar o projeto.
4. O `GET /api/documentos/:id/conteudo` já devolve o `repositorio`: incluir `commits_pendentes` nele. O front mostra **"Enviar ao GitHub (n)"** com a quantidade.

**O que o front já faz:**
- lê `repositorio.commits_pendentes` (lista de objetos com `titulo`, ou de textos);
- com pendentes e sem mudança aberta, mostra "Enviar ao GitHub (n)" → `enviar-pendentes`, e pela seta "Enviar tudo num commit só";
- com mudanças na sessão, "Enviar ao GitHub (sessão + salvas)" → `concluir { publicar: true }`;
- "Ver site" aparece sempre que existe `pages_url`, mesmo numa versão salva sem enviar (o site no ar é o mesmo).

# AWS: ajustes do back pedidos no PI de Computação em Nuvem (04/12/2026)

Contexto: o projeto está publicado na AWS (EC2 + Docker + API Gateway HTTPS) e os logs dos containers vão para o **CloudWatch Logs** (grupo `/fabrica-software/backend`). O Notion do professor pede logs sem dados sensíveis, logs com nível e uma rota de health check. Estes itens também estão listados no [`docs/aws/README.md`](../aws/README.md) (seção 5, "Pontos a melhorar no código").

## 1. Token JWT sendo gravado no log (prioridade alta)

**Sintoma:** `controllers/auth/authController.js:42` faz `console.log('Token gerado:', token)`. A cada login o token completo vai para o CloudWatch, e quem lê os logs consegue se passar pelo usuário enquanto o token valer.

**Pedido:** remover essa linha. Se quiser registrar o login, logar só o id do usuário: `console.info('[INFO] Login realizado', { usuarioId: usuario.id })`. Procurar outros `console.log` com `token`, `senha`, `password`, `Authorization` ou o corpo inteiro da requisição (`req.body`) e tirar.

**Encontrado na revisão de 05/12/2026:**
- o token também vai para o log na linha 55 do `authController.js` (`console.log` da resposta inteira, que contém o `token`);
- `controllers/testes/testesController.js:19` grava o corpo inteiro da requisição no log;
- `controllers/Docs/setup_login.js:41` imprime o `GOOGLE_API_TOKEN_JSON`.

## 2. Logs com nível (INFO / WARN / ERROR)

**Hoje:** cerca de 30 arquivos usam `console.log` / `console.error` soltos, sem padrão. No CloudWatch fica difícil filtrar só os erros.

**Pedido (o mais simples):** criar `utils/logger.js` com três funções que escrevem uma linha JSON por evento:
```js
const log = (nivel) => (mensagem, dados = {}) =>
  console[nivel === 'ERROR' ? 'error' : 'log'](JSON.stringify({ nivel, mensagem, ...dados, data: new Date().toISOString() }));
module.exports = { info: log('INFO'), warn: log('WARN'), error: log('ERROR') };
```
e trocar os `console.*` por `logger.info(...)`, `logger.warn(...)`, `logger.error(...)`. Nunca passar senha, token ou credenciais em `dados`. Com JSON, o CloudWatch Logs Insights filtra direto: `filter nivel = "ERROR"`.

## 3. Rota de health check

**Hoje:** não existe. Para saber se a API está no ar, o deploy automático testa `GET /api/usuarios` esperando 401.

**Pedido:** `GET /api/health`, **sem autenticação**, que confere o banco com `SELECT 1`:
- tudo certo → **200** `{ "status": "UP", "version": "<version do package.json>", "banco": "UP" }`
- banco fora → **503** `{ "status": "DOWN", "banco": "DOWN" }`

Não devolver detalhes do erro nem variáveis de ambiente. Quando existir, o `atualizar.sh` da EC2 e o README passam a usar essa rota (é só texto, o front ajusta).

## 4. Senhas sem hash

**Hoje:** a senha do usuário é gravada como texto no banco.

**Pedido:** usar `bcrypt` (`bcrypt.hash(senha, 12)` no cadastro e na troca de senha, `bcrypt.compare` no login). Para as contas que já existem, migrar no próximo login: se a senha gravada não começar com `$2`, comparar em texto, e se bater, gravar o hash no lugar.
