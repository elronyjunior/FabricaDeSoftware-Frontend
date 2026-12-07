#!/bin/bash
# Desinstala a Fábrica de Software. Primeiro o app apaga o que o assistente
# criou (AWS, contêineres, banco, imagens) e pergunta sobre o Docker e o
# AWS CLI; só se a pessoa concluir é que o app é removido de Aplicativos.
APP="/Applications/Fábrica de Software.app"
[ -d "$APP" ] || APP="$(cd "$(dirname "$0")" && pwd)/Fábrica de Software.app"
if [ ! -d "$APP" ]; then
  echo "Não encontrei o app em /Applications."
  exit 1
fi
if ! FABRICA_MODO=desinstalar "$APP/Contents/MacOS/fabrica_software_app"; then
  echo "Desinstalação cancelada; nada foi removido do app."
  exit 1
fi
if [ "$APP" = "/Applications/Fábrica de Software.app" ]; then
  rm -rf "$APP" && echo "App removido de Aplicativos."
fi
echo "Fábrica de Software removida. Pode fechar esta janela."
