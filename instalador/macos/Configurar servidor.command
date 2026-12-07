#!/bin/bash
# Abre de novo o assistente de instalação (trocar de servidor).
APP="/Applications/Fábrica de Software.app"
[ -d "$APP" ] || APP="$(cd "$(dirname "$0")" && pwd)/Fábrica de Software.app"
FABRICA_MODO=configurar "$APP/Contents/MacOS/fabrica_software_app" &
