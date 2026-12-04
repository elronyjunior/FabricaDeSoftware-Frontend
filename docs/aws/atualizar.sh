#!/bin/bash
# Atualização automática da Fábrica de Software na EC2 (roda pelo cron a cada 10 min).
#
# Backend: se a main do repositório andou, faz backup do banco, baixa o código,
#          reconstrói o container e confere se a API responde. Se não responder,
#          volta para a versão anterior sozinho.
# Site:    se o GitHub Actions publicou um build novo na branch deploy-web,
#          troca os arquivos do site e confere se ele abre. Se não abrir, volta.
#
# Só escreve no log quando algo acontece. Uma versão que falhou, ou que mexe no
# banco (pasta db/ do backend), não é tentada de novo: fica registrada em
# ~/.fabrica-atualizar e precisa de atualização manual.

set -uo pipefail

PASTA="${PASTA:-/home/ec2-user/fabrica-de-software}"
ESTADO="${ESTADO:-/home/ec2-user/.fabrica-atualizar}"
mkdir -p "$ESTADO"

# Impede duas execuções ao mesmo tempo (um build demorado não se sobrepõe ao próximo).
exec 9>"$ESTADO/trava"
flock -n 9 || exit 0

log() { echo "$(date '+%F %T') $*"; }

# O Nginx só atende quem envia o cabeçalho secreto do API Gateway (passo 20).
SEGREDO=$(grep -o 'secreta != "[^"]*"' "$PASTA/nginx/default.conf" 2>/dev/null | cut -d'"' -f2)

# Código HTTP de um caminho, passando pelo Nginx como o API Gateway faz.
status_http() {
  curl -s -o /dev/null -m 10 -w '%{http_code}' -H "x-origem-secreta: $SEGREDO" "http://localhost$1"
}

# Espera até ~90 s o caminho responder com o código esperado.
esperar() {
  local i
  for i in $(seq 1 "${TENTATIVAS:-30}"); do
    [ "$(status_http "$1")" = "$2" ] && return 0
    sleep 3
  done
  return 1
}

atualizar_backend() {
  cd "$PASTA/backend" || return
  git fetch -q origin main || { log "backend: falha ao consultar o GitHub"; return; }

  local atual novo
  atual=$(git rev-parse HEAD)
  novo=$(git rev-parse origin/main)
  [ "$atual" = "$novo" ] && return
  [ "$novo" = "$(cat "$ESTADO/backend-pulado" 2>/dev/null)" ] && return

  if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
    log "backend: há arquivos alterados à mão na EC2; atualização automática pausada (veja git status)"
    echo "$novo" > "$ESTADO/backend-pulado"
    return
  fi
  if ! git merge-base --is-ancestor HEAD origin/main; then
    log "backend: a versão da EC2 não é anterior à main; atualize manualmente"
    echo "$novo" > "$ESTADO/backend-pulado"
    return
  fi
  if git diff --name-only HEAD origin/main | grep -q '^db/'; then
    log "backend: ${novo:0:7} muda a pasta db/ (banco); aplique a migração e atualize manualmente"
    echo "$novo" > "$ESTADO/backend-pulado"
    return
  fi

  log "backend: atualizando ${atual:0:7} -> ${novo:0:7}"
  "$PASTA/backup.sh" || { log "backend: backup falhou, atualização adiada"; return; }
  git merge -q --ff-only origin/main || { log "backend: git merge falhou"; return; }

  cd "$PASTA" || return
  if docker compose up -d --build backend && esperar /api/usuarios 401; then
    log "backend: OK em ${novo:0:7}"
  else
    log "backend: ${novo:0:7} não respondeu; voltando para ${atual:0:7}"
    git -C "$PASTA/backend" reset -q --hard "$atual"
    docker compose up -d --build backend
    if esperar /api/usuarios 401; then log "backend: rollback OK"; else log "backend: ATENÇÃO, rollback também não respondeu"; fi
    echo "$novo" > "$ESTADO/backend-pulado"
  fi
}

atualizar_site() {
  cd "$PASTA/frontend" || return
  # Antes do primeiro build publicado a branch não existe: não é erro.
  git fetch -q --depth 1 origin +deploy-web:refs/remotes/origin/deploy-web 2>/dev/null || return

  local novo web anterior tmp
  novo=$(git rev-parse origin/deploy-web)
  [ "$novo" = "$(cat "$ESTADO/site-atual" 2>/dev/null)" ] && return
  [ "$novo" = "$(cat "$ESTADO/site-pulado" 2>/dev/null)" ] && return

  web="$PASTA/frontend/build/web"
  anterior="$PASTA/frontend/build/web.anterior"
  tmp=$(mktemp -d)
  git archive origin/deploy-web | tar -x -C "$tmp"
  if [ ! -f "$tmp/index.html" ] || [ ! -f "$tmp/main.dart.js" ]; then
    log "site: build ${novo:0:7} incompleto, ignorado"
    echo "$novo" > "$ESTADO/site-pulado"
    rm -rf "$tmp"
    return
  fi

  log "site: publicando o build de $(cut -c1-7 "$tmp/VERSAO" 2>/dev/null)"
  # rsync copia por cima da mesma pasta: o Nginx continua servindo sem reiniciar.
  mkdir -p "$anterior"
  rsync -a --delete "$web/" "$anterior/"
  rsync -a --delete "$tmp/" "$web/"
  chmod -R a+rX "$web"
  rm -rf "$tmp"

  if esperar / 200; then
    echo "$novo" > "$ESTADO/site-atual"
    log "site: OK"
  else
    log "site: não abriu; voltando para o anterior"
    rsync -a --delete "$anterior/" "$web/"
    echo "$novo" > "$ESTADO/site-pulado"
  fi
}

command -v rsync >/dev/null || { log "instale o rsync: sudo dnf install -y rsync"; exit 1; }
atualizar_backend
atualizar_site
