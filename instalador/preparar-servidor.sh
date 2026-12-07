#!/usr/bin/env bash
# Copia o back-end para o pacote, sem segredos nem lixo de desenvolvimento.
#   preparar-servidor.sh <pasta do back-end> <destino>
set -euo pipefail
ORIGEM="$1"
DESTINO="$2"
mkdir -p "$DESTINO"
tar -C "$ORIGEM" \
  --exclude=.git --exclude=.github --exclude=node_modules --exclude=coverage \
  --exclude=tests --exclude='.env' --exclude='.env.test' --exclude='*.log' \
  -cf - . | tar -C "$DESTINO" -xf -
# Nunca deixar um .env passar (o repositório é público).
if find "$DESTINO" -name '.env' -o -name '.env.test' | grep -q .; then
  echo "::error::Encontrei um .env no pacote do servidor." >&2
  exit 1
fi
test -f "$DESTINO/Dockerfile" && test -f "$DESTINO/infra/cloudformation/01-rede.yml"
echo "Servidor preparado em $DESTINO"
