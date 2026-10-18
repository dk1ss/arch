# dotfiles – Arch + Hyprland + Quickshell

Acer-Laptop (Intel-CPU, Intel-Iris-Grafik), Dual-Boot mit Windows 11.
Glas-Look im Apple-Stil: dunkle, halbdurchsichtige Flächen mit Blur, Inter als Schrift, Lucide-Icons.

## Aufbau

| Pfad im Repo | Ziel auf dem System |
|---|---|
| `config/*` | `~/.config/*` |
| `local/bin/*` | `~/.local/bin/*` |
| `fonts/lucide.ttf` | `~/.local/share/fonts/` |
| `system/*` | `/` – nur von Hand und einzeln übernehmen (UUIDs/Interfaces sind maschinenspezifisch) |
| `sddm/glass/` + `sddm/install.sh` | SDDM-Theme, einmalig installieren (Hintergrund = aktuelles Wallpaper, weichgezeichnet) |
| `docs/` | Pakete, Entscheidungen, gelöste Probleme, offene Punkte |

## Aktualisieren

```
cd ~/dotfiles
./collect.sh          # kopiert die echten Dateien ins Repo + erzeugt Paketlisten
git status && git diff
git add -A && git commit -m "…" && git push
```

`collect.sh` erfasst alle `~/.config/quickshell*`-Instanzen, alle `toggle-*`-Scripts sowie
hypridle, fontconfig, qt6ct, Portal- und WirePlumber-Config. Neue Scripts in `~/.local/bin`
in die Liste im Script eintragen. Gelöschte Dateien entfernt es nicht – die mit `git rm` löschen.

## Komponenten

| Zweck | Tool | Aufruf |
|---|---|---|
| Compositor | Hyprland (Config in Lua) | – |
| Bar | Quickshell (`quickshell`), durchgehend mit gewölbten Ecken | Autostart, SUPER+Shift+Leertaste blendet sie aus/ein |
| Lautstärke-/Helligkeits-Popup | Quickshell (`quickshell-osd`) | Autostart; Helligkeit per `qs ipc` von den Tasten |
| Benachrichtigungen | Quickshell (`quickshell-notify`, ersetzt dunst) | Autostart |
| App-Launcher | Schublade der Bar (`quickshell/shell.qml`) | SUPER+R |
| Theme-Picker | Schublade der Bar + `theme-switch` | SUPER+T |
| Wallpaper-Picker | Quickshell (`quickshell-wallpaper`) + `set-wallpaper` (awww für Bilder, mpvpaper für Videos) | SUPER+W |
| Power-Menü | Reihe im Kontrollzentrum (Power-Knopf) | – |
| Zwischenablage | cliphist + Schublade der Bar | SUPER+V |
| Tastenkürzel-Übersicht | Quickshell (`quickshell-keybinds`) | SUPER+H |
| Workspace-Übersicht | Quickshell (`quickshell-overview`) | SUPER+Tab |
| Lockscreen | hyprlock (`config/hypr/hyprlock.conf`) | SUPER+L (`loginctl lock-session`), automatisch über hypridle |
| Leerlauf | hypridle: 5 min dimmen, 6 min sperren, 6,5 min Bildschirm aus, 15 min Standby (nur im Akkubetrieb) | Autostart |
| Login | SDDM, eigenes Theme `glass` im Stil von hyprlock (`sddm/`) | `sddm/install.sh` |
| Terminal | kitty + starship, Schrift Maple Mono NF | – |
| Dateimanager | yazi (Thunar als GUI-Fallback) | SUPER+E |
| Systemmonitor | btop (Theme passend) | über den Launcher |
| Systeminfo | fastfetch (Kästen, Nerd-Icons, Theme-Farbe) | `fastfetch` |
| Kontrollzentrum | Quickshell (in der Bar): WLAN, Bluetooth, Nicht stören, Nachtlicht, Lautstärke, Helligkeit, Verlauf der Benachrichtigungen | Klick auf die Status-Icons |
| WLAN / Bluetooth Details | impala / bluetui | Pfeil in der Kachel |
| Dashboard | Kalender, Wetter, System, Musik (Quickshell, in der Bar) | Klick auf die Uhr (Rechtsklick: calcure) |
| Screenshots | grim + slurp + wl-copy, Bearbeiten mit satty (`local/bin/screenshot`) | Print (Bereich) / Shift+Print (ganz) |
| Netzwerk | iwd (WLAN) + dhcpcd (nur Ethernet) | – |
| Bootloader | GRUB (Dual-Boot mit Windows) | – |

Quickshell-Instanzen, die bei Bedarf starten, laufen über `toggle-*`-Wrapper in `local/bin/`.
Bar neu laden: `pkill -xf quickshell; quickshell &` (nicht `pkill -x`, das beendet auch OSD und Benachrichtigungen).

## Themes

`catppuccin-mocha`, `tokyo-night`, `gruvbox`, `nord`, `kanagawa`, `everforest` und `midnight`
(eigenes, Apple-Farben, GTK-Theme WhiteSur-Dark). Ordner: `~/.config/hypr/themes/<name>/`. Jedes Theme hat ein echtes
GTK-Theme (in `theme-switch` eingetragen) und ein btop-Theme.

Übergreifend: Icons **WhiteSur-dark** (für Qt/Quickshell über `qt6ct`), Cursor **Bibata-Modern-Classic**.
GRUB ohne Theme (Standard-Menü).

Jedes Theme enthält `colors.json` (Quickshell), `colors.lua` (Hyprland), `kitty-colors.conf`,
`cava-colors`, `gtk-colors.css`, ggf. ein btop-Theme. Umschalten: `theme-switch <name>`.

## Stil (überall gleich)

- Fläche: Glasfarbe des Themes (`colors.json` → `glass`, midnight Schwarz) mit 65 % – Bar, Schubladen,
  Launcher, Picker, Power, Keybinds, Benachrichtigungen, OSD und kitty
- Rand 1 px `Qt.rgba(1, 1, 1, 0.12)`, Radius 18 (Popups); Bar nur feine Kante unten, Ecken Radius 22
  Squircle (parallel zu den Fenstern: 14 + 8)
- hyprlock, SDDM und die Abdunklung im Wallpaper-Picker: 35 % Schwarz (nur über dem Wallpaper)
- Schrift `sans-serif` (= Inter über fontconfig); Uhr fett, Hover-Texte und Auswahl Medium, sonst Normal
- Zahlen mit `font.features: { "tnum": 1 }`, damit nichts springt
- Icons: Lucide (`fonts/lucide.ttf`, genau diese Version – die Codepoints ändern sich)
- Blur über Hyprland-Layer-Regeln pro Namespace; jede neue Quickshell-Instanz braucht eine eigene Regel

## Neues System aufsetzen

1. Pakete aus `docs/packages.md` bzw. `pkglist-repo.txt` / `pkglist-aur.txt` installieren
2. `config/` → `~/.config/`, `local/bin/` → `~/.local/bin/` (`chmod +x`), `fonts/lucide.ttf` → `~/.local/share/fonts/`, dann `fc-cache -f`
3. `system/`-Dateien einzeln prüfen und übernehmen
4. `theme-switch midnight`, in `qt6ct` Icon-Theme WhiteSur-dark und Schrift Inter setzen

Keine Passwörter, Schlüssel oder `.psk`-Dateien ins Repo – `.gitignore` schließt sie aus.
