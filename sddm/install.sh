#!/usr/bin/env bash
# Installs the SDDM theme "glass" and makes it active.
# Usage: ./install.sh [image]   (without an argument: the current wallpaper)
set -euo pipefail
cd "$(dirname "$0")"

src="${1:-$(cat ~/.local/state/current-wallpaper 2>/dev/null || true)}"
# Live wallpaper: use the saved first frame
case "${src,,}" in
  *.mp4|*.webm|*.mkv|*.mov) src="$HOME/.cache/wallpaper-picker/frames/$(basename "$src").png" ;;
esac
[ -f "$src" ] || { echo "No image found: '$src' – usage: ./install.sh /path/to/image.jpg"; exit 1; }

tmp=$(mktemp --suffix=.jpg)
# like hyprlock: blurred, dimmed to 70 %
magick "$src[0]" -resize '1920x1080^' -gravity center -extent 1920x1080 \
  -blur 0x18 -modulate 70 -quality 90 "$tmp"

sudo install -d /usr/share/sddm/themes/glass
sudo install -m644 glass/Main.qml glass/metadata.desktop glass/theme.conf /usr/share/sddm/themes/glass/
sudo install -o root -g "$(id -gn)" -m664 "$tmp" /usr/share/sddm/themes/glass/background.jpg   # 664: set-wallpaper aktualisiert es ohne sudo
rm -f "$tmp"

sudo install -d /etc/sddm.conf.d
printf '[General]\nInputMethod=\n\n[Theme]\nCurrent=glass\n' | sudo tee /etc/sddm.conf.d/theme.conf >/dev/null
echo "Done. Preview: sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/glass"
