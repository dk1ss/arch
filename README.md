# dotfiles – Arch + Hyprland (Quickshell, Glasmorphism)

Läuft auf: Acer Laptop, Arch auf interner NVMe (Dual-Boot mit Windows 11),
Intel-CPU mit integrierter Intel-Iris-Grafik (ursprünglich als Klon eines AMD/NVIDIA-Systems
aufgesetzt, siehe docs/decisions.md und docs/open-issues.md).

## Aufbau

| Pfad im Repo | Ziel auf dem System |
|---|---|
| `config/*` | `~/.config/*` |
| `local/bin/*` | `~/.local/bin/*` |
| `system/*` | `/` (mit sudo, nur manuell übernehmen!) |
| `docs/` | Doku: Pakete, Entscheidungen, offene Punkte, gelöste Probleme |

## Wichtig

Die Dateien hier sind der letzte **bekannte** Stand aus dem Chat. Du hast einiges selbst
nachjustiert. **Zuerst `./collect.sh` ausführen** – das überschreibt die Referenzen mit
deinen echten Dateien und erzeugt Paketlisten. Danach mit `git diff` prüfen.

`local/bin/theme-switch.reference` ist eine bereinigte Rekonstruktion des Theme-Scripts
mit allen Fixes. Deine echte Version landet per `collect.sh` in `local/bin/theme-switch`.

## Komponenten

| Zweck | Tool | Aufruf |
|---|---|---|
| Bar | Quickshell (`~/.config/quickshell`) | Autostart |
| App-Launcher | Quickshell (`quickshell-launcher`) | SUPER+R |
| Theme-Switcher | Quickshell (`quickshell-theme`) + `theme-switch` | SUPER+T |
| Wallpaper-Picker | Quickshell (`quickshell-wallpaper`) + awww | SUPER+W |
| Power-Menü | Quickshell (`quickshell-power`) | Power-Icon in Bar |
| Lockscreen | Qylock (Quickshell, Theme clockwork/orbital) | SUPER+L |
| Login | SDDM, Theme `orbital` (Qylock) | – |
| Notifications | dunst | – |
| Terminal | kitty + starship | – |
| Dateimanager | yazi (Thunar als GUI-Fallback) | SUPER+E |
| WLAN / BT / Audio | impala / bluetui / wiremix (TUIs) | Klick auf Bar-Icons |
| Kalender | calcure | Klick auf Uhrzeit |
| Screenshots | grim + slurp + wl-copy | Print / Shift+Print |
| Bootloader | systemd-boot (UKI) | – |

## Themes

`catppuccin-mocha`, `tokyo-night`, `gruvbox`, `nord`, `dark` (eigenes, Apple-Farben),
`matugen` (dynamisch aus Wallpaper). Ordner: `~/.config/hypr/themes/<name>/`
(`matugen/` ist nur ein leerer Marker-Ordner für die Picker-Liste).

Jedes Theme enthält: `colors.json`, `colors.lua`, `kitty-colors.conf`, `dunst-colors.rc`,
`cava-colors`, `gtk-colors.css` (+ ggf. btop-Theme unter `~/.config/btop/themes/`).

## Glas-Stil (überall gleich)

- Hintergrund `Qt.rgba(0, 0, 0, 0.35)`, Rand 1px `Qt.rgba(1, 1, 1, 0.18)`, Radius 18
- Schrift `Maple Mono NF`, 13px bold (Picker), Bar-Icons 12px, Uhr/Prozent 14px bold
- dunst: `background "#00000059"`, `frame_color "#ffffff2e"`, `corner_radius 18`,
  `frame_width 1`, `gap_size 10`, `width 340`, Font `Maple Mono NF 11`
- Blur via Hyprland-Layer-Regeln (siehe `config/hypr/snippets/`)

## Neues System aufsetzen

1. Pakete aus `docs/packages.md` installieren
2. `config/` → `~/.config/`, `local/bin/` → `~/.local/bin/` (chmod +x)
3. Qylock (Lockscreen + SDDM) separat installieren, siehe `docs/packages.md`
4. `system/`-Dateien **einzeln** prüfen und übernehmen (UUIDs/Interfaces sind maschinenspezifisch!)
5. `theme-switch dark`
