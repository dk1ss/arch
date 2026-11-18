#!/usr/bin/env bash
# Installiert das SDDM-Theme "glass" und setzt es aktiv.
# Aufruf: ./install.sh [bild]   (ohne Argument: aktuelles Wallpaper)
set -euo pipefail
cd "$(dirname "$0")"

src="${1:-$(cat ~/.local/state/current-wallpaper 2>/dev/null || true)}"
# Live-Wallpaper: das gespeicherte erste Bild nehmen
case "${src,,}" in
  *.mp4|*.webm|*.mkv|*.mov) src="$HOME/.cache/wallpaper-picker/frames/$(basename "$src").png" ;;
esac
[ -f "$src" ] || { echo "Kein Bild gefunden: '$src' – Aufruf: ./install.sh /pfad/zum/bild.jpg"; exit 1; }

tmp=$(mktemp --suffix=.jpg)
# wie hyprlock: weichgezeichnet, auf 70 % abgedunkelt
magick "$src[0]" -resize '1920x1080^' -gravity center -extent 1920x1080 \
  -blur 0x18 -modulate 70 -quality 90 "$tmp"

sudo install -d /usr/share/sddm/themes/glass
sudo install -m644 glass/Main.qml glass/metadata.desktop glass/theme.conf /usr/share/sddm/themes/glass/
sudo install -o root -g "$(id -gn)" -m664 "$tmp" /usr/share/sddm/themes/glass/background.jpg   # 664: set-wallpaper aktualisiert es ohne sudo
rm -f "$tmp"

sudo install -d /etc/sddm.conf.d
printf '[General]\nInputMethod=\n\n[Theme]\nCurrent=glass\n' | sudo tee /etc/sddm.conf.d/theme.conf >/dev/null
echo "Fertig. Vorschau: sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/glass"
