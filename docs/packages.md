# Pakete

Maßgeblich sind die von `collect.sh` erzeugten `pkglist-repo.txt` / `pkglist-aur.txt`.
Hier die in der Session bewusst installierten Pakete mit Zweck.

## Offizielle Repos (pacman)

| Paket | Zweck |
|---|---|
| hyprland, quickshell | Compositor, Bar/Picker |
| kitty, starship | Terminal, Prompt |
| btop, cava, fastfetch, cmatrix, figlet | CLI-Tools / Banner |
| dunst | Notifications (ersetzt mako → swaync → dunst) |
| awww | Wallpaper-Daemon (Nachfolger von swww, `awww-daemon`/`awww img`) |
| grim, slurp, wl-clipboard, jq | Screenshots |
| iwd, dhcpcd | WLAN (iwd) + Ethernet-DHCP (dhcpcd), ersetzt NetworkManager |
| bluetui | Bluetooth-TUI |
| yazi, ffmpeg, 7zip, jq, poppler, fd, ripgrep, fzf, zoxide, resvg, imagemagick | Dateimanager + Vorschau-Deps |
| ttf-nerd-fonts-symbols-mono | Icon-Fallback-Font |
| matugen | Farbschema aus Wallpaper |
| sddm, qt6-declarative, qt6-5compat, qt6-svg, qt6-multimedia, qt6-multimedia-ffmpeg, gst-plugins-{base,good,bad,ugly} | Login + Qylock-Deps |
| thunar | GUI-Dateimanager (Fallback) |
| reflector | Mirrorliste bei Download-Fehlern |
| dosfstools, rsync, arch-install-scripts | Laptop-Klon (mkfs.fat, Kopie, genfstab/arch-chroot) |
playerctl
brightnessctl
## AUR (yay)

| Paket | Zweck |
|---|---|
| impala | WLAN-TUI für iwd |
| wiremix | Pipewire-Mixer-TUI |
| calcure | Kalender-TUI |
| visual-studio-code-bin | VS Code (Microsoft-Build, voller Marketplace) |
| catppuccin/Nordic/Tokyonight/Gruvbox GTK-Themes | echte GTK-Themes pro Farbschema |

Schriftart: **Maple Mono NF** (liegt unter `/usr/share/fonts/MapleMono-NF-unhinted/`).

## Qylock (nicht über Paketmanager)

```bash
git clone https://github.com/Darkkal44/qylock.git ~/.qylock-src
cd ~/.qylock-src && ./sddm.sh && ./quickshell.sh
```
Genutzt: SDDM-Theme `orbital`, Lockscreen `clockwork/orbital`.

## Bewusst entfernt

waybar, wlogout, rofi, fuzzel, mako, swaync, swappy, pipes.sh, hyprlock, blueman,
network-manager-applet, nm-connection-editor, matugen (zwischenzeitlich, später wieder rein),
orchis-theme-git, Discord-Mods (vesktop, equibop, legcord, BetterDiscord, Vencord, Equicord),
Dracula- und Rose-Pine-Theme (Löschung geplant, siehe open-issues).
NetworkManager ist deaktiviert (`systemctl disable NetworkManager`).

Aktive Dienste: `iwd`, `dhcpcd`, `bluetooth`, `sddm`.
