# App de desktop com instalador e desinstalador

Cada release (do front **ou** do back) traz o sistema inteiro para Windows,
macOS e Linux. Quem baixa não precisa baixar os dois repositórios:

| Arquivo | O que é |
|---|---|
| `FabricaDeSoftware-Windows-Setup-<versão>.exe` | Instalador do Windows |
| `FabricaDeSoftware-macOS-<versão>.dmg` | App do macOS + `Desinstalar.command` |
| `FabricaDeSoftware-Linux-x64-<versão>.tar.gz` | App do Linux + `instalar.sh` / `desinstalar.sh` |
| `FabricaDeSoftware-Servidor-<versão>.zip` | Só o back-end (código + `infra/cloudformation`, sem `.env`) |
| `.apk` e `fabrica-software-web-*.zip` | Android e site (como antes) |

O app de desktop leva dentro o servidor (`servidor/`) e a versão web
(`site/`).

## Como as releases se cruzam

- **Release do front** (`release.yml` daqui): gera o APK e o site e chama
  `pacote-desktop.yml` com esta tag e a **última release do back** (ou a
  `main` do back, se ainda não houver release).
- **Release do back** (`release.yml` de lá): gera o `.zip` do servidor, traz
  o APK e o site da última release do front e chama o
  `pacote-desktop.yml@main` **deste** repositório com a tag do back e a
  **última release do front**.

O `pacote-desktop.yml` também roda à mão (Actions → Pacote desktop → Run
workflow). Com a tag em branco, só gera os artefatos para teste.

> O back usa o workflow que está na `main` do front: o PR do front precisa
> entrar antes do primeiro release do back.

## Primeira abertura: assistente de instalação

O app abre um assistente com três opções:

1. **Na nuvem AWS (recomendado):** cria, na ordem e mostrando cada etapa, as
   stacks de `infra/cloudformation`:
   - rede;
   - banco RDS;
   - segredos;
   - ECR (repositório de imagens);
   - a imagem da API (construída e enviada);
   - API no ECS Fargate + load balancer;
   - tabelas (`db/apply-schema.js`);
   - bucket do site (com o `configuracao.json` apontando para a API).

   Opcionalmente cria também a fila de IA e o CI/CD. Tem um modo **AWS
   Academy** (LabRole, banco menor, sem CloudFront).
2. **Neste computador (Docker):** API + PostgreSQL com Docker Compose.
3. **Servidor que já existe:** só pede o endereço da API.

O Docker e o AWS CLI são instalados **pela pessoa**, pelos sites oficiais: o
assistente confere se existem e mostra o link.

As chaves pedidas no assistente vão para lugares diferentes conforme o modo:

| Chave | Onde fica |
|---|---|
| Firebase, Claude, Google e GitHub | Secrets Manager (AWS) ou o compose da pasta do usuário (local) |
| Credenciais da AWS | Só na memória. Nunca são gravadas |
| Senha do banco e JWT | Gerados automaticamente |

O que foi criado fica anotado (sem segredos) em `instalacao.json`, na pasta de
dados do usuário:

| Sistema | Pasta |
|---|---|
| Windows | `%APPDATA%\FabricaDeSoftware` |
| macOS | `~/Library/Application Support/FabricaDeSoftware` |
| Linux | `~/.local/share/fabrica-software` |

## Desinstalador: apaga tudo

| Sistema | Como abrir |
|---|---|
| Windows | "Desinstalar Fábrica de Software" (menu Iniciar ou Configurações → Aplicativos) |
| macOS | `Desinstalar.command` |
| Linux | `desinstalar.sh` |

O desinstalador apaga, na ordem inversa da criação:

- **Na AWS:**
  - todas as stacks;
  - o bucket, com todas as versões dos arquivos;
  - o repositório e as imagens do ECR;
  - os segredos;
  - o snapshot final do RDS.
- **No computador:**
  - os contêineres;
  - o volume do banco;
  - as imagens;
  - a pasta de dados e as preferências do app.

Ao final, **pergunta** se a pessoa quer desinstalar também o Docker Desktop
e o AWS CLI. O próprio sistema pede a senha de administrador (UAC, senha do
Mac ou pkexec). Só depois disso o desinstalador do sistema remove os arquivos
do app.

Se cancelar no meio, nada do app é removido. Rodar de novo continua de onde
parou.

## Atalhos de linha de comando

| Comando | O que faz |
|---|---|
| `fabrica_software_app --configurar` (ou `FABRICA_MODO=configurar`) | Abre o assistente de novo (trocar de servidor) |
| `fabrica_software_app --desinstalar` (ou `FABRICA_MODO=desinstalar`) | Abre o desinstalador |
| `flutter run` (debug) | Pula o assistente, a não ser que seja pedido |

## Avisos

- **Sem assinatura paga:**
  - Windows: o SmartScreen avisa; é só clicar em "Mais informações" → "Executar assim mesmo".
  - macOS: clique com o botão direito → **Abrir**. Se não abrir, use Ajustes → Privacidade → "Abrir mesmo assim".
- **Linux:** não há Firebase no Linux, então o login com Google fica
  indisponível. O login com e-mail funciona normalmente.
- **Learner Lab:** as credenciais expiram com a sessão, por volta de 4 h.
  Para desinstalar, inicie o lab e cole o bloco novo.
- **Custos:** NAT, ALB e RDS cobram por hora enquanto existirem. Use o
  desinstalador quando terminar.
