#!/usr/bin/env bash
# Kopiert die ECHTEN, aktuellen Configs von diesem System ins Repo.
# Die echten Dateien sind maßgeblich (enthalten deine manuellen Anpassungen).
# Aufruf aus dem Repo-Root: ./collect.sh
set -u
REPO="$(cd "$(dirname "$0")" && pwd)"

copy() {  # copy <quelle> <ziel-relativ-im-repo>
  local src="$1" dst="$REPO/$2"
  if [ -e "$src" ]; then
    mkdir -p "$(dirname "$dst")"
    cp -r "$src" "$dst" && echo "  ok   $src"
  else
    echo "  --   fehlt: $src"
  fi
}

echo "== ~/.config =="
# alle Quickshell-Instanzen (Bar, OSD, Benachrichtigungen, Launcher, Picker, Keybinds …)
for d in "$HOME"/.config/quickshell*; do
  copy "$d" "config/"
done
for d in figlet calcure yazi fastfetch; do
  copy "$HOME/.config/$d" "config/"
done
copy "$HOME/.config/hypr/hyprland.lua"      "config/hypr/hyprland.lua"
copy "$HOME/.config/hypr/hypridle.conf"     "config/hypr/hypridle.conf"
copy "$HOME/.config/hypr/hyprlock.conf"     "config/hypr/hyprlock.conf"
copy "$HOME/.config/hypr/themes"            "config/hypr/"
copy "$HOME/.config/kitty/kitty.conf"       "config/kitty/kitty.conf"
copy "$HOME/.config/btop/btop.conf"         "config/btop/btop.conf"
copy "$HOME/.config/btop/themes"            "config/btop/"
copy "$HOME/.config/cava/config"            "config/cava/config"
copy "$HOME/.config/starship.toml"          "config/starship.toml"
copy "$HOME/.config/brave-flags.conf"       "config/brave-flags.conf"
copy "$HOME/.config/gtk-3.0/settings.ini"   "config/gtk-3.0/settings.ini"
copy "$HOME/.config/gtk-4.0/settings.ini"   "config/gtk-4.0/settings.ini"
copy "$HOME/.config/fontconfig/fonts.conf"  "config/fontconfig/fonts.conf"
copy "$HOME/.config/qt6ct/qt6ct.conf"       "config/qt6ct/qt6ct.conf"
copy "$HOME/.config/Code/User/settings.json" "config/Code/User/settings.json"
for n in init.lua lazy-lock.json lazyvim.json; do copy "$HOME/.config/nvim/$n" "config/nvim/$n"; done
rm -rf "$REPO/config/nvim/lua"; copy "$HOME/.config/nvim/lua" "config/nvim/"   # nach init.lua, damit config/nvim schon existiert
copy "$HOME/.config/xdg-desktop-portal/hyprland-portals.conf" "config/xdg-desktop-portal/hyprland-portals.conf"
copy "$HOME/.config/wireplumber"            "config/"

echo "== ~/.local/bin =="
for f in theme-switch set-wallpaper wallpaper-thumbs screenshot record lock-media matrix overlay "$HOME"/.local/bin/toggle-*; do
  case "$f" in *.bak*) continue;; esac
  f=$(basename "$f")
  copy "$HOME/.local/bin/$f" "local/bin/$f"
done

echo "== Shell =="
copy "$HOME/.bashrc" "home/.bashrc"
copy "$HOME/.zshrc"  "home/.zshrc"

echo "== System (sudo, nur lesen) =="
for f in /etc/iwd/main.conf /etc/sddm.conf.d/theme.conf /etc/default/grub \
         /etc/systemd/logind.conf.d/power-key.conf /etc/sysctl.d/99-split-lock.conf; do
  if sudo test -e "$f"; then
    mkdir -p "$REPO/system$(dirname "$f")"
    sudo cat "$f" > "$REPO/system$f" && echo "  ok   $f"
  fi
done
sudo grep -v '^#' /etc/dhcpcd.conf | grep -E 'denyinterfaces' > "$REPO/system/etc/dhcpcd.denyinterfaces" 2>/dev/null

# SDDM-Theme "glass" (ohne background.jpg – das erzeugt set-wallpaper aus dem Wallpaper)
mkdir -p "$REPO/sddm/glass"
for f in Main.qml theme.conf metadata.desktop; do
    cp "/usr/share/sddm/themes/glass/$f" "$REPO/sddm/glass/" && echo "  ok   /usr/share/sddm/themes/glass/$f"
done

echo "== Paketlisten =="
pacman -Qqen > "$REPO/pkglist-repo.txt"
pacman -Qqem > "$REPO/pkglist-aur.txt"

echo
echo "NICHT committen: /var/lib/iwd/*.psk (WLAN-Passwoerter), WireGuard-.conf, SSH-Keys, Tokens."
echo "Fertig. Mit 'git status' und 'git diff' pruefen."
