# Pakete

Maßgeblich sind die von `collect.sh` erzeugten `pkglist-repo.txt` / `pkglist-aur.txt`.
Hier die in der Session bewusst installierten Pakete mit Zweck.

## Offizielle Repos (pacman)

| Paket | Zweck |
|---|---|
| hyprland, quickshell | Compositor, Bar/Picker/OSD/Benachrichtigungen (Quickshell nach Qt-Updates ggf. neu installieren) |
| kitty, starship | Terminal, Prompt |
| btop, cava, fastfetch, cmatrix, figlet | CLI-Tools / Banner |
| cliphist | Zwischenablage-Verlauf (SUPER+V) |
| gpu-screen-recorder | Bildschirmaufnahme (SUPER+Print) |
| power-profiles-daemon | Energieprofile (Kontrollzentrum) |
| pacman-contrib | `checkupdates` für die Update-Anzeige |
| awww | Wallpaper-Daemon (Nachfolger von swww, `awww-daemon`/`awww img`) |
| grim, slurp, wl-clipboard, jq | Screenshots |
| satty | Screenshot bearbeiten (Klick auf die Benachrichtigung) |
| mpv, intel-media-driver, libva-utils | Live-Wallpaper: Wiedergabe, Hardware-Dekodierung (Intel), `vainfo` zum Prüfen |
| iwd, dhcpcd | WLAN (iwd) + Ethernet-DHCP (dhcpcd), ersetzt NetworkManager |
| bluetui | Bluetooth-TUI |
| upower | Akkustand für die Bar |
| hypridle | Leerlauf: dimmen, sperren, Bildschirm aus, Standby |
| hyprlock | Lockscreen |
| curl | Wetter im Dashboard (Open-Meteo) |
| hyprsunset | Nachtlicht (Kachel im Kontrollzentrum) |
| brightnessctl | Helligkeitstasten (Hyprland-Binds, `-e4 -n150`) |
| playerctl | Medientasten (Play/Pause, Weiter, Zurück, Stop) |
| libnotify | `notify-send` (Tests, Akku-Warnung) |
| sof-firmware, alsa-ucm-conf | Intel-Audio (sonst nur „Dummy Output“) |
| less | Pager für `git diff` |
| inter-font | Systemschrift (sans-serif) für alle Quickshell-Oberflächen |
| yazi, ffmpeg, 7zip, jq, poppler, fd, ripgrep, fzf, zoxide, resvg, imagemagick | Dateimanager + Vorschau-Deps |
| ttf-nerd-fonts-symbols-mono | Icon-Fallback-Font |
| sddm | Login |
| thunar | GUI-Dateimanager (Fallback) |
| reflector | Mirrorliste bei Download-Fehlern |
| dosfstools, rsync, arch-install-scripts | Laptop-Klon (mkfs.fat, Kopie, genfstab/arch-chroot) |

## AUR (yay)

| Paket | Zweck |
|---|---|
| impala | WLAN-TUI für iwd |
| mpvpaper | Videos als Wallpaper |
| wiremix | Pipewire-Mixer-TUI |
| calcure | Kalender-TUI |
| visual-studio-code-bin | VS Code (Microsoft-Build, voller Marketplace) |
| catppuccin/Nordic/Tokyonight/Gruvbox GTK-Themes | echte GTK-Themes pro Farbschema |

## Schriften

| Schrift | Wofür | Woher |
|---|---|---|
| Inter | Systemschrift, alle Quickshell-Oberflächen | `inter-font` + `config/fontconfig/fonts.conf` |
| Maple Mono NF | Terminal (kitty) | `/usr/share/fonts/MapleMono-NF-unhinted/` |
| Lucide (v1.48.0) | Icons in Bar, OSD | `fonts/lucide.ttf` aus dem Repo nach `~/.local/share/fonts/`, dann `fc-cache -f` |

## Bewusst entfernt

waybar, wlogout, rofi, fuzzel, mako, swaync, dunst (ersetzt durch eigene Quickshell-
Benachrichtigungen), swappy, pipes.sh, Qylock (Lockscreen + SDDM-Theme), blueman, network-manager-applet,
nm-connection-editor, ttf-material-symbols-variable-git (ersetzt durch Lucide),
orchis-theme-git, Discord-Mods (vesktop, equibop, legcord, BetterDiscord, Vencord, Equicord),
Dracula- und Rose-Pine-Theme (Löschung geplant, siehe open-issues), matugen,
WhiteSur-GRUB-Theme, ProtonVPN/WireGuard.
NetworkManager ist deaktiviert (`systemctl disable NetworkManager`).

Aktive Dienste: `iwd`, `dhcpcd`, `bluetooth`, `sddm`, `upower`.
Autostart (Hyprland): `awww-daemon`, `quickshell`, `quickshell -p ~/.config/quickshell-osd`,
`quickshell -p ~/.config/quickshell-notify`.

## Optik (nachträglich)

| Paket | Zweck |
|---|---|
| adw-gtk-theme | GTK-Theme adw-gtk3-dark für das Theme `midnight` (Farben per gtk-colors.css) |
| papirus-icon-theme, papirus-folders (AUR) | Icon-Theme Papirus-Dark, Ordnerfarbe pro Theme |
| qt6ct | Qt-Apps/Quickshell nutzen Icons und Schrift (`QT_QPA_PLATFORMTHEME=qt6ct`) |
| bibata-cursor-theme (AUR) | Cursor |
| os-prober | Windows im GRUB-Menü |
| Kanagawa-/Everforest-GTK-Theme (AUR) | GTK-Themes für `kanagawa` und `everforest` |

## Sonstiges

| Paket | Zweck |
|---|---|
| lazygit | Git-TUI |
| tailscale | VPN ins eigene Netz (`tailscaled`; verwaltet `/etc/resolv.conf`) |
