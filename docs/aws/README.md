# Fábrica de Software na AWS

Implantação da plataforma **Fábrica de Software** (frontend Flutter Web, API Node.js e banco PostgreSQL) na AWS, feita no **AWS Academy Learner Lab** para o PI de Computação em Nuvem.

O passo a passo completo, com todos os comandos validados, está no [Tutorial de implantação (PDF)](Tutorial_Implantacao_AWS_Fabrica_de_Software.pdf).

---

## Sumário

1. [Projeto](#1-projeto)
2. [Arquitetura](#2-arquitetura)
3. [Deploy](#3-deploy)
4. [CI/CD](#4-cicd)
5. [Segurança](#5-segurança)
6. [Monitoramento](#6-monitoramento)
7. [Backup e recuperação](#7-backup-e-recuperação)
8. [Ambientes (DEV, HML e PROD)](#8-ambientes-dev-hml-e-prod)
9. [Rollback](#9-rollback)
10. [Escalabilidade](#10-escalabilidade)
11. [Custos](#11-custos)
12. [Organização dos recursos](#12-organização-dos-recursos)
13. [AWS Academy x Produção](#13-aws-academy-x-produção)

---

## 1. Projeto

**Descrição.** A Fábrica de Software centraliza o ciclo de um projeto de software (clientes, requisitos, casos de uso, equipe, recursos, orçamento, documentação, código-fonte, treinamentos e testes) numa única plataforma, e usa IA generativa (Claude, da Anthropic) para acelerar as etapas mais trabalhosas.

**Objetivo da implantação.** Deixar a aplicação acessível pela internet, com HTTPS, sem depender do computador de nenhum integrante, aplicando práticas próximas de produção: segurança, logs, monitoramento, backup e recuperação.

**Integrantes.**

- Mike Willy Franguelli
- Ronaldo Araujo Silva Junior
- Isabella Ferreira Gomes da Silva
- Thomas Lourenço Lopes de Castro

**Repositórios.**

| Repositório | Conteúdo |
| --- | --- |
| [FabricaDeSoftware-Frontend](https://github.com/elronyjunior/FabricaDeSoftware-Frontend) | Aplicativo Flutter (web, Android, Windows) e esta documentação de implantação |
| [FabricaDeSoftware-Backend](https://github.com/elronyjunior/FabricaDeSoftware-Backend) | API Node.js/Express, schema do banco e Dockerfile |

---

## 2. Arquitetura

### Diagrama

```mermaid
flowchart LR
    U[Navegador] -- HTTPS --> APIGW[Amazon API Gateway<br/>HTTP API]
    APIGW -- "HTTP + cabeçalho secreto" --> EIP[Elastic IP]
    subgraph EC2["Amazon EC2 t3.micro · Amazon Linux 2023 · Docker Compose"]
        EIP --> NGINX[web · Nginx<br/>Flutter Web]
        NGINX -- "/api/*" --> API[backend · Node.js 20]
        API --> DB[(db · PostgreSQL 16<br/>volume postgres_data)]
    end
    EC2 -- "logs (awslogs)" --> CWL[CloudWatch Logs]
    EC2 -- "métricas" --> CWM[CloudWatch Metrics / Alarms]
    APIGW -- "métricas" --> CWM
    EC2 -- "pg_dump a cada hora" --> S3[(Amazon S3<br/>backups versionados)]
    EC2 -. "LabRole (instance profile)" .- IAM[IAM]
```

Somente a porta 80 do Nginx fica exposta, e ela só responde a requisições que chegam pelo API Gateway. O backend (3000) e o banco (5432) ficam apenas na rede interna do Docker.

### Serviços utilizados e justificativas

| Serviço | Uso | Justificativa técnica |
| --- | --- | --- |
| **Amazon EC2** (t3.micro, Amazon Linux 2023) | Hospeda os três containers | A aplicação já tem Dockerfile e precisa de um banco PostgreSQL e de um proxy reverso. Uma única instância com Docker Compose roda tudo com custo baixo e sem reescrever a aplicação. O t3.micro é suficiente para o volume de uma fábrica de software pequena e entra no Free Tier. |
| **Elastic IP** | IP público fixo da EC2 | No Learner Lab a instância é desligada a cada sessão, e o IP público mudaria. O API Gateway aponta para esse IP, então ele precisa ser fixo. |
| **Docker / Docker Compose** | Orquestra Nginx, API e banco | Reproduz o mesmo ambiente em qualquer máquina, isola os serviços numa rede interna e reinicia os containers sozinho (`restart: unless-stopped`). |
| **Nginx** | Serve o Flutter Web e faz proxy de `/api` | Um único ponto de entrada, mesma origem para site e API (sem problemas de CORS) e controle de tamanho de corpo e timeout. |
| **PostgreSQL 16** (container com volume) | Banco relacional da aplicação | O modelo de dados é relacional (17 tabelas com chaves estrangeiras e ENUMs) e o backend já usa o driver `pg`. O volume mantém os dados quando os containers são recriados. |
| **Amazon API Gateway** (HTTP API) | Endpoint HTTPS público | O requisito exige HTTPS, e o CloudFront é bloqueado no Academy. O HTTP API entrega um endpoint HTTPS da AWS, com certificado gerenciado, sem domínio próprio, e cobra só por requisição. |
| **Amazon CloudWatch** | Logs, métricas e alarmes | Centraliza os logs dos containers fora da EC2 (sobrevivem à perda da instância), oferece métricas da EC2 e do API Gateway sem configuração e permite alarmes. |
| **Amazon S3** | Armazena os backups do banco | Armazenamento durável fora da EC2, com versionamento, criptografia padrão e regra de ciclo de vida para apagar backups antigos. |
| **IAM** (LabRole via instance profile) | Permissões da EC2 | A EC2 acessa CloudWatch e S3 com credenciais temporárias da role, sem nenhuma chave gravada na instância. |

---

## 3. Deploy

**URL da aplicação:** https://i2sklcuomj.execute-api.us-east-1.amazonaws.com

> No AWS Academy a EC2 só fica ligada durante as sessões do lab. Fora delas, a URL não responde. Ver [AWS Academy x Produção](#13-aws-academy-x-produção).

### Processo de implantação (resumo)

O detalhamento, com todos os comandos e resultados esperados, está no [tutorial em PDF](Tutorial_Implantacao_AWS_Fabrica_de_Software.pdf).

1. Criar a EC2 `FabricaSoftware-AWS` (t3.micro, 20 GiB gp3, LabInstanceProfile) e associar um Elastic IP.
2. Liberar o EC2 Instance Connect no Security Group e conectar à instância.
3. Instalar Git, Docker, Docker Compose e Buildx.
4. Clonar os repositórios em `~/fabrica-de-software` (HTTPS se públicos, Deploy Keys se privados).
5. Criar `backend/.env` a partir do `.env.example` e o `.env` da raiz (senhas geradas com `openssl rand`, permissão 600).
6. Criar o `docker-compose.yml` (db, backend e web, com logs `awslogs`), subir o banco e aplicar `backend/db/schema.sql`.
7. Subir o backend (`docker compose up -d --build backend`), com swap de 2 GiB para o build.
8. Primeira publicação do site: gerar `flutter build web --release --dart-define=API_URL=/api` a partir da `main` e enviar `build/web` para a EC2 com `scp`. Depois disso, o site é publicado automaticamente (item 12).
9. Criar `nginx/default.conf` e subir tudo com `docker compose up -d`.
10. Criar o API Gateway (HTTP API com integração HTTP_PROXY para o Elastic IP) e exigir no Nginx o cabeçalho secreto enviado por ele.
11. Configurar o backup (`backup.sh` + cron + bucket S3) e testar o restore.
12. Ativar a atualização automática (`atualizar.sh` no cron a cada 10 minutos, ver [CI/CD](#4-cicd)). A partir daí, todo merge na `main` entra no ar sozinho.

### Arquivos de configuração na EC2

| Arquivo | Conteúdo |
| --- | --- |
| `~/fabrica-de-software/docker-compose.yml` | Serviços db, backend e web, volume e logs no CloudWatch |
| `~/fabrica-de-software/nginx/default.conf` | Servidor do Flutter Web, proxy de `/api` e verificação do cabeçalho secreto |
| `~/fabrica-de-software/.env` e `backend/.env` | Variáveis de ambiente e segredos (fora do Git, permissão 600) |
| `~/fabrica-de-software/backup.sh` | Backup do banco para o S3 |
| `~/fabrica-de-software/atualizar.sh` | Atualização automática do backend e do site (cópia de `docs/aws/atualizar.sh`) |

O conteúdo de cada arquivo (sem os segredos) está no tutorial.

### Infraestrutura como código

Nesta implantação a infraestrutura foi criada pelo console e pela CLI, com todos os passos registrados no tutorial, para poder ser recriada do zero. O repositório do backend já tem templates **CloudFormation** em [`infra/cloudformation/`](https://github.com/elronyjunior/FabricaDeSoftware-Backend/tree/main/infra/cloudformation) para a arquitetura de produção (VPC, RDS PostgreSQL, Secrets Manager, ECR, ECS Fargate com ALB e auto-scaling, S3 + CloudFront, OIDC do GitHub Actions e SQS). Eles não foram aplicados no AWS Academy porque dependem de recursos bloqueados ou limitados no laboratório (CloudFront, criação de roles e provedor OIDC).

---

## 4. CI/CD

### Integração contínua (GitHub Actions)

| Repositório | Workflow | Quando roda | O que faz |
| --- | --- | --- | --- |
| Frontend | `frontend-test.yml` | push e PR em `main`/`develop` | `flutter analyze` e `flutter test --coverage` |
| Frontend | `build.yml` | push e PR em `main`/`develop` | `flutter build web --release` e `flutter build apk --release` |
| Frontend | `release.yml` | tag `v*` | Testes e publicação da release |
| Frontend | `deploy-web.yml` | push em `main` | Testes, `flutter build web --dart-define=API_URL=/api` e publicação do site na branch `deploy-web` |
| Backend | `backend-test.yml` | push e PR em `main`/`develop` | `npm ci`, schema num Postgres de teste e testes Jest com cobertura |
| Backend | `docker.yml` | push e PR em `main`/`develop` | Monta a imagem Docker e testa se a API sobe |
| Backend | `qualidade.yml` | push e PR em `main`/`develop` | `npm run check` |
| Backend | `seguranca.yml` | push em `main` e PRs | `npm audit` das dependências de produção |

Fluxo: **commit → GitHub Actions (análise, testes, build) → merge na `main`**. Um PR com teste ou build quebrado é identificado antes de chegar à `main`, e portanto antes de ir para a EC2.

### Entrega contínua (CD)

**Situação atual: deploy automático por *pull*.** A própria EC2 verifica o GitHub a cada 10 minutos (cron) com o script [`atualizar.sh`](atualizar.sh):

```mermaid
flowchart LR
  A[Merge na main] --> B[GitHub Actions]
  B -->|frontend: deploy-web.yml| C[Branch deploy-web<br/>site compilado]
  C --> D
  A -->|backend: código novo| D[EC2: atualizar.sh<br/>cron a cada 10 min]
  D --> E{Responde?}
  E -->|sim| F[Nova versão no ar]
  E -->|não| G[Rollback automático]
```

| Parte | O que o script faz |
| --- | --- |
| Backend | `git fetch`; se a `main` andou: **backup do banco no S3**, `git merge --ff-only`, `docker compose up -d --build backend` e teste de `/api/usuarios` (espera 401). Se falhar, volta ao commit anterior e não tenta aquela versão de novo. |
| Site | Baixa a branch `deploy-web` (gerada pelo `deploy-web.yml`), confere se tem `index.html` e `main.dart.js`, guarda o site atual em `build/web.anterior` e troca os arquivos. Se o site não abrir, volta ao anterior. |
| Banco | Se o commit novo mexe na pasta `db/` do backend, **não atualiza**: registra no log para alguém aplicar a migração manualmente. |

O log fica em `~/atualizar.log`, e o arquivo `/VERSAO` do site mostra de qual commit o build publicado veio. Não há credencial da AWS no GitHub nem porta aberta para o GitHub: quem busca as novidades é a EC2. Quando os repositórios forem privados, basta a deploy key (somente leitura) que a EC2 já usa no `git clone`.

**Limitação do Academy:** as credenciais do Learner Lab são temporárias (expiram a cada sessão) e não é possível criar usuários IAM nem roles para OIDC do GitHub. Por isso, um workflow não consegue se autenticar na conta de forma permanente.

**Como seria em produção:** em vez da EC2 consultar o GitHub, um job `deploy` disparado após o CI na `main`, autenticado na AWS por **OIDC** (role com permissão mínima), que (1) publica a imagem do backend no **Amazon ECR**, (2) envia o `build/web` do Flutter, e (3) executa a atualização na EC2 via **SSM Run Command** (`docker compose pull && docker compose up -d`), sem abrir a porta 22.

---

## 5. Segurança

### Gerenciamento de secrets

- Nenhum segredo está no código ou no Git. Os `.env` são criados direto na EC2 a partir do `.env.example` e ficam com permissão `600`. O `.gitignore` e o `.dockerignore` do backend excluem `.env*` e credenciais.
- A senha do banco e o `JWT_SECRET` são gerados com `openssl rand` na própria EC2. O `docker-compose.yml` não contém a senha: ele lê `${DB_PASSWORD}` do `.env` na hora de subir.
- A EC2 não guarda Access Keys: ela usa as credenciais temporárias da **LabRole**.
- O Firebase usa credenciais de teste (`.env.test.example`), o que desativa apenas o login com Google.
- A chave `.pem` de acesso SSH fica fora de qualquer repositório.

### Rede

| Porta | Origem | Motivo |
| --- | --- | --- |
| 22 | Prefix list do EC2 Instance Connect e o IPv4 `/32` do administrador | Administração |
| 80 | `0.0.0.0/0` | Entrada do API Gateway. Requisições sem o cabeçalho secreto recebem 403 no Nginx. |
| 3000, 5432 | Fechadas | Backend e banco só na rede interna do Docker |

### IAM e Least Privilege

**AWS Academy:** a EC2 usa a **LabRole** (instance profile `LabInstanceProfile`), fornecida pelo laboratório.
**Limitação:** não é possível criar roles nem policies próprias, e a LabRole tem permissões muito mais amplas que o necessário.
**Produção:** uma role exclusiva da EC2, só com o que a aplicação usa:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "LogsDosContainers",
      "Effect": "Allow",
      "Action": ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogStreams"],
      "Resource": "arn:aws:logs:us-east-1:CONTA:log-group:/fabrica-software/*"
    },
    {
      "Sid": "BackupNoS3",
      "Effect": "Allow",
      "Action": ["s3:PutObject", "s3:GetObject", "s3:ListBucket"],
      "Resource": [
        "arn:aws:s3:::fabrica-software-backups-CONTA",
        "arn:aws:s3:::fabrica-software-backups-CONTA/postgres/*"
      ]
    },
    {
      "Sid": "SegredosDaAplicacao",
      "Effect": "Allow",
      "Action": "secretsmanager:GetSecretValue",
      "Resource": "arn:aws:secretsmanager:us-east-1:CONTA:secret:fabrica-software/*"
    }
  ]
}
```

A role não teria `s3:DeleteObject` (um invasor na EC2 não conseguiria apagar backups) nem nenhuma permissão de EC2 ou IAM. Para o pipeline de CD, haveria outra role, assumida por OIDC, restrita ao ECR e ao SSM.

### Pontos a melhorar no código (documentados para a equipe do backend)

O detalhamento de cada item (problema, pedido e exemplo) está em [`docs/backend/backend-recursos-quantidade-cobranca.md`](../backend/backend-recursos-quantidade-cobranca.md#aws-ajustes-do-back-pedidos-no-pi-de-computação-em-nuvem-04122026).

- **O token JWT é gravado no log a cada login** (`controllers/auth/authController.js`). Como os logs vão para o CloudWatch, a linha precisa ser removida; registrar só o id do usuário.
- Os logs não têm nível: o backend usa `console.log` / `console.error` soltos. A proposta é um logger simples que escreve uma linha JSON com `nivel` (`INFO`, `WARN`, `ERROR`), para filtrar no CloudWatch Logs Insights com `filter nivel = "ERROR"`.
- Senhas de usuários são gravadas sem hash: devem passar a usar `bcrypt` ou `argon2`.
- Não há rota de health check: criar `GET /api/health`, sem autenticação, respondendo `{ "status": "UP", "version": "...", "banco": "UP" }` (ou 503 com `DOWN`). Enquanto ela não existe, o teste de saúde é `GET /api/usuarios` respondendo 401.

---

## 6. Monitoramento

### Logs (CloudWatch Logs)

Os três containers usam o driver `awslogs` do Docker. Cada serviço tem seu grupo:

| Log group | Conteúdo |
| --- | --- |
| `/fabrica-software/web` | Acessos do Nginx: data, método, caminho, status, tamanho e user-agent |
| `/fabrica-software/backend` | Saída da API: inicialização, erros e exceções |
| `/fabrica-software/db` | Mensagens do PostgreSQL |

Busca de erros no **CloudWatch Logs Insights**:

```
fields @timestamp, @message
| filter @message like /(?i)error/
| sort @timestamp desc
| limit 20
```

Os logs não devem registrar senhas, tokens nem o conteúdo dos `.env`. Hoje há uma exceção no backend, o token gerado no login, já apontada em [Pontos a melhorar](#pontos-a-melhorar-no-código-documentados-para-a-equipe-do-backend). O deploy automático também registra cada atualização, rollback ou versão pulada em `~/atualizar.log` na EC2.

### Métricas e saúde da aplicação

| Indicador | Onde | Métrica |
| --- | --- | --- |
| Quantidade de requisições | API Gateway | `Count` |
| Erros | API Gateway | `4xx`, `5xx` |
| Latência | API Gateway | `Latency`, `IntegrationLatency` |
| Consumo de recursos | EC2 | `CPUUtilization`, `NetworkIn/Out` |
| Falhas da instância | EC2 | `StatusCheckFailed` |
| Saúde dos containers | EC2 | `docker compose ps` (healthcheck do banco) |
| Teste funcional da API | Terminal | `curl -i https://.../api/usuarios` deve responder 401 |

### Alarmes

| Alarme | Condição |
| --- | --- |
| `fabrica-ec2-cpu-alta` | CPU média acima de 80% por 10 minutos |
| `fabrica-api-erros-5xx` | 5 ou mais respostas 5xx no API Gateway em 5 minutos |

---

## 7. Backup e recuperação

### Estratégia

- O script `backup.sh` roda `pg_dump` do banco, compacta com gzip e envia para `s3://fabrica-software-backups-CONTA/postgres/`.
- O **cron** executa o backup a cada hora cheia, enquanto a EC2 estiver ligada.
- O bucket é privado e criptografado, tem **versionamento** e uma **regra de ciclo de vida** que apaga backups com mais de 7 dias.
- O volume `postgres_data` mantém os dados quando os containers são recriados, mas não substitui o backup: ele se perde junto com a instância.

### Se os dados forem perdidos, como recuperar?

1. Listar os backups: `aws s3 ls s3://BUCKET/postgres/`.
2. Baixar o mais recente (ou o anterior ao problema).
3. Recriar o banco (`dropdb` e `createdb` dentro do container `db`).
4. Restaurar: `gunzip -c backup.sql.gz | docker compose exec -T db psql -v ON_ERROR_STOP=1 -U fabrica_user -d fabrica_software`.
5. Reiniciar o backend e validar.

### Teste de restore realizado

O backup mais recente foi restaurado num banco separado (`fabrica_restore_teste`) e comparado com o original:

```
fabrica_software -> tabelas | usuarios: 17 | 1
fabrica_restore_teste -> tabelas | usuarios: 17 | 1
```

Os números iguais confirmam que o backup contém toda a estrutura e os dados. O banco de teste foi apagado em seguida.

### Recuperação de desastre (se a EC2 inteira for perdida)

| Peça | Onde está a cópia | Como volta |
| --- | --- | --- |
| Código | GitHub (frontend e backend) | `git clone` |
| Site compilado | Branch `deploy-web` no GitHub | Baixado pelo `atualizar.sh` |
| Banco | S3, um `pg_dump` por hora, guardado por 7 dias | Restore da seção acima |
| Configuração | Tutorial em PDF (compose, Nginx, scripts) | Recriar os arquivos |
| Segredos | Somente na EC2 | Gerar novos (`openssl rand`) e atualizar o cabeçalho no API Gateway |
| HTTPS | API Gateway, que não depende da EC2 | Apontar a integração para o novo Elastic IP (ou reassociar o mesmo) |

- **RPO (perda máxima de dados):** até 1 hora, o intervalo do backup.
- **RTO (tempo para voltar):** cerca de 1 hora, seguindo o tutorial numa EC2 nova.
- **Produção:** RDS Multi-AZ com point-in-time recovery, AWS Backup com cópia para outra região e a infraestrutura recriada pelos templates CloudFormation, o que reduz o RTO para minutos.

---

## 8. Ambientes (DEV, HML e PROD)

A configuração fica fora do código e muda por ambiente:

| Configuração | DEV (local) | PROD (AWS) |
| --- | --- | --- |
| Banco | `DB_HOST=localhost` | `DB_HOST=db` (serviço do Compose) |
| Segredos | `.env` local de cada desenvolvedor | `.env` na EC2, gerado com `openssl rand` |
| Firebase | Credenciais de teste | Credenciais de teste (no Academy) |
| URL da API no Flutter | `http://localhost:3000/api` | `/api` (mesma origem, via Nginx) |

**Em produção poderiam existir:**

| Ambiente | Infraestrutura | Origem do deploy |
| --- | --- | --- |
| DEV | Local (Docker Compose) | Qualquer branch |
| HML | Stack separada (outra EC2, banco e API Gateway com stage `hml`) | Branch `develop` |
| PROD | Stack atual | Tags `vX.Y.Z` na `main` |

A URL da API do Flutter não fica fixa no código: `lib/config/api_config.dart` lê `API_URL` no build (`--dart-define=API_URL=/api`) e, sem ela, usa `http://localhost:3000/api`. O workflow `deploy-web.yml` gera o build de produção com `/api`, e um ambiente de homologação usaria outro valor, sem alterar código.

---

## 9. Rollback

| Componente | O que fazer se uma nova versão quebrar |
| --- | --- |
| Backend | **Automático:** se a API não responder após a atualização, o `atualizar.sh` volta ao commit anterior e reconstrói. Manual: `git checkout vX.Y.Z` e `docker compose up -d --build backend`. |
| Frontend | **Automático:** o `atualizar.sh` guarda o site atual em `frontend/build/web.anterior` antes de trocar e volta se o site não abrir. Manual: `rsync -a --delete frontend/build/web.anterior/ frontend/build/web/`. |
| Banco | Restaurar o último backup anterior ao problema (seção 7). |
| API Gateway | A configuração não muda entre versões da aplicação. Uma alteração de integração errada pode ser desfeita com `update-integration`. |

Os repositórios usam versionamento semântico com tags `vX.Y.Z`, que servem como pontos de retorno. Em produção, as imagens do backend seriam publicadas no ECR com a tag da versão, e o rollback seria trocar a tag da imagem.

---

## 10. Escalabilidade

**Como a arquitetura atual responde ao crescimento:**

| Componente | Escala sozinho? | Observação |
| --- | --- | --- |
| API Gateway | Sim | Gerenciado. Absorve picos de requisições sem configuração. |
| S3 e CloudWatch | Sim | Gerenciados. |
| EC2 (t3.micro, 1 GiB) | Não | **Principal gargalo:** uma única instância roda Nginx, API e banco. Também é ponto único de falha. |
| PostgreSQL em container | Não | Divide CPU e memória com a API. Não tem réplica nem failover. |
| Funções de IA | — | Limitadas pelo timeout de 30 s do API Gateway e pelos limites da API da Anthropic. |

**O que mudaria com mais usuários:**

1. **Curto prazo:** aumentar o tipo da instância (t3.small/medium) e servir o Flutter Web pelo **S3 + CloudFront**, tirando os arquivos estáticos da EC2.
2. **Banco:** migrar para o **Amazon RDS for PostgreSQL**, com backups automáticos, Multi-AZ e réplicas de leitura.
3. **API:** rodar o backend em várias instâncias atrás de um **Application Load Balancer** com **Auto Scaling Group** (ou no ECS Fargate), escalando por CPU ou número de requisições.
4. **IA:** processar gerações longas de forma assíncrona (fila **SQS** + worker), respondendo ao usuário sem ficar preso ao timeout.

---

## 11. Custos

Estimativa **fora do AWS Academy**, região us-east-1, preços sob demanda. Os valores são aproximados e devem ser confirmados no [AWS Pricing Calculator](https://calculator.aws/).

**Cenário:** 1 fábrica de software, cerca de 50 usuários ativos, 300 mil requisições por mês, banco de até 1 GB, aplicação ligada 24 horas por dia.

| Serviço | Uso estimado | Custo mensal (USD) |
| --- | --- | --- |
| EC2 t3.micro | 730 h | ~ 7,60 |
| EBS gp3 | 20 GB | ~ 1,60 |
| IPv4 público (Elastic IP) | 730 h | ~ 3,65 |
| API Gateway (HTTP API) | 300 mil requisições | ~ 0,30 |
| CloudWatch Logs | ~ 1 GB ingerido e armazenado | ~ 0,55 |
| CloudWatch Alarms | 2 alarmes | ~ 0,20 |
| S3 (backups) | ~ 1 GB com versionamento | ~ 0,05 |
| Transferência de dados | < 100 GB | 0,00 (franquia mensal) |
| **Total** | | **~ 14 USD/mês** |

**Maior custo:** a **EC2**, seguida do IPv4 público. Os serviços cobrados por uso (API Gateway, S3, CloudWatch) ficam abaixo de 1 USD nesse volume.

**Cenário maior:** 10.000 usuários por mês, 100 mil chamadas de API, 500 mil operações no banco e 10 GB de armazenamento, ainda com a arquitetura atual.

| Serviço | Uso estimado | Custo mensal (USD) |
| --- | --- | --- |
| EC2 t3.small (2 GiB, para Nginx + API + banco com mais acessos) | 730 h | ~ 15,20 |
| EBS gp3 | 30 GB | ~ 2,40 |
| IPv4 público (Elastic IP) | 730 h | ~ 3,65 |
| API Gateway (HTTP API) | 100 mil requisições | ~ 0,10 |
| CloudWatch Logs | ~ 5 GB ingeridos e armazenados | ~ 2,70 |
| CloudWatch Alarms | 2 alarmes | ~ 0,20 |
| S3 (backups) | ~ 10 GB com versionamento | ~ 0,25 |
| Transferência de dados | < 100 GB (o site tem poucos MB e fica em cache no navegador) | 0,00 (franquia mensal) |
| **Total** | | **~ 25 USD/mês** |

As 500 mil operações no banco não geram custo extra, porque o PostgreSQL roda dentro da EC2. Na arquitetura de produção da seção 10, o custo sobe principalmente por **RDS** (db.t4g.micro, ~ 12 USD), **Application Load Balancer** (~ 16 USD) e **NAT Gateway** (~ 33 USD), em troca de alta disponibilidade e escala automática.

A API da Anthropic (Claude) é cobrada à parte, por tokens, e pode superar o custo da infraestrutura conforme o uso das funções de IA.

---

## 12. Organização dos recursos

| Recurso | Nome |
| --- | --- |
| Instância EC2 | `FabricaSoftware-AWS` |
| Key pair | `FabricaSoftware-key` |
| API Gateway | `fabrica-software` |
| Containers | `fabrica-postgres`, `fabrica-backend`, `fabrica-web` |
| Log groups | `/fabrica-software/db`, `/fabrica-software/backend`, `/fabrica-software/web` |
| Bucket S3 | `fabrica-software-backups-CONTA` |
| Alarmes | `fabrica-ec2-cpu-alta`, `fabrica-api-erros-5xx` |

Os nomes seguem o padrão `fabrica-software` / `fabrica-<função>`. Tags recomendadas para todos os recursos (não aplicadas no laboratório): `Project=FabricaSoftware`, `Environment=prod`, `Team=<equipe>`. Em produção, elas permitem filtrar custos por projeto e ambiente no Cost Explorer.

---

## 13. AWS Academy x Produção

| Tema | AWS Academy | Limitação | Produção |
| --- | --- | --- | --- |
| **IAM** | LabRole via `LabInstanceProfile` | Não é possível criar roles nem policies, e a LabRole é ampla demais | Role exclusiva da EC2 com Least Privilege (seção 5) e role de CD via OIDC |
| **HTTPS / CDN** | API Gateway (HTTP API) na frente da EC2 | `cloudfront:CreateDistribution` retorna AccessDenied | CloudFront + certificado ACM em domínio próprio, com cache dos arquivos estáticos e WAF |
| **Acesso direto à EC2** | Porta 80 aberta, protegida por cabeçalho secreto | O API Gateway não tem prefix list para restringir o Security Group | Security Group liberado só para a prefix list `origin-facing` do CloudFront |
| **Disponibilidade** | EC2 desligada ao fim de cada sessão (~4 h) | Site fora do ar até o próximo Start Lab | Instância 24/7, ou Auto Scaling Group com health check e recuperação automática |
| **Timeout** | API Gateway espera no máximo 30 s | Gerações de IA longas falham | CloudFront (até 180 s) ou processamento assíncrono com SQS |
| **Credenciais da CLI** | Credenciais temporárias copiadas de AWS Details | Expiram a cada sessão, e o arquivo padrão do terminal do lab é somente leitura | Login por SSO/OIDC, sem credenciais copiadas |
| **CD** | Automático por *pull*: o GitHub Actions publica o site na branch `deploy-web`, e a EC2 busca as novidades a cada 10 min (`atualizar.sh`), com backup antes e rollback automático | Sem credenciais permanentes nem OIDC, o GitHub não consegue acessar a AWS | GitHub Actions + OIDC + ECR + SSM Run Command (ou ECS), disparado no merge |
| **Infraestrutura como código** | Criada pelo console e pela CLI, com os passos no tutorial | CloudFront, roles e provedor OIDC, usados pelos templates, são bloqueados | Templates CloudFormation do backend (`infra/cloudformation/`) |
| **Health check** | Teste de `GET /api/usuarios` (espera 401) | O backend ainda não tem rota própria | `GET /api/health`, usado pelo ALB e pelo deploy |
| **Acesso administrativo** | SSH (porta 22) para o IPv4 do administrador e EC2 Instance Connect | — | AWS Systems Manager Session Manager, sem porta 22 aberta |
| **Segredos** | `.env` com permissão 600 na EC2 | — | AWS Secrets Manager ou SSM Parameter Store, com rotação |
| **Banco** | PostgreSQL em container na mesma EC2 | — | Amazon RDS (Multi-AZ, backups automáticos, point-in-time recovery) |
| **Backup** | `pg_dump` a cada hora via cron, quando a EC2 está ligada | Fora das sessões, nenhum backup é feito | Backups automáticos do RDS + AWS Backup, e cópia para outra região |
| **Login com Google** | Credenciais de teste do Firebase | Login com Google indisponível | Projeto Firebase real, com o domínio HTTPS autorizado |
