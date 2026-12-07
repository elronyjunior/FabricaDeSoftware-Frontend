#!/usr/bin/env bash
# Desinstala a Fábrica de Software. Primeiro o app apaga o que o assistente
# criou (AWS, contêineres, banco, imagens) e pergunta sobre o Docker e o
# AWS CLI; só se a pessoa concluir é que os arquivos do app são removidos.
AQUI="$(cd "$(dirname "$0")" && pwd)"
if ! "$AQUI/fabrica_software_app" --desinstalar; then
  echo "Desinstalação cancelada; nada foi removido do app."
  exit 1
fi
rm -f "$HOME/.local/share/applications/fabrica-software.desktop" \
      "$HOME/.local/bin/fabrica-software"
rm -rf "$AQUI"
echo "Fábrica de Software removida."
