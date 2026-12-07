#!/usr/bin/env bash
# Instala a Fábrica de Software para o usuário atual (sem sudo):
# copia o app para ~/.local/share/fabrica-software-app e cria o atalho no
# menu, com as ações "Configurar servidor" e "Desinstalar".
set -euo pipefail
AQUI="$(cd "$(dirname "$0")" && pwd)"
DESTINO="$HOME/.local/share/fabrica-software-app"

if [ "$AQUI" != "$DESTINO" ]; then
  rm -rf "$DESTINO"
  mkdir -p "$DESTINO"
  cp -a "$AQUI/." "$DESTINO/"
fi
chmod +x "$DESTINO/fabrica_software_app" "$DESTINO/desinstalar.sh"

mkdir -p "$HOME/.local/share/applications" "$HOME/.local/bin"
cat > "$HOME/.local/share/applications/fabrica-software.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Fábrica de Software
Comment=Gestão de projetos da Fábrica de Software
Exec="$DESTINO/fabrica_software_app"
Icon=$DESTINO/icone.png
Terminal=false
Categories=Development;Office;
Actions=configurar;desinstalar;

[Desktop Action configurar]
Name=Configurar servidor
Exec="$DESTINO/fabrica_software_app" --configurar

[Desktop Action desinstalar]
Name=Desinstalar
Exec="$DESTINO/desinstalar.sh"
DESKTOP
ln -sf "$DESTINO/fabrica_software_app" "$HOME/.local/bin/fabrica-software"

echo "Instalado em $DESTINO."
echo "Abra pelo menu (Fábrica de Software) ou rode: fabrica-software"
echo "Para remover tudo: $DESTINO/desinstalar.sh"
nohup "$DESTINO/fabrica_software_app" >/dev/null 2>&1 &
