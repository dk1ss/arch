# dotfiles – Arch + Hyprland + Quickshell

My Arch Linux setup on an Acer laptop (Intel CPU, Intel Iris graphics), dual-booting with Windows 11.
Apple-style glass look: dark, translucent surfaces with blur, Inter as the font, Material Symbols as icons.
The bar, launcher, notifications, pickers and menus are all custom Quickshell (QML) components.

<!-- Screenshots go here, e.g.: ![Desktop](docs/screenshots/desktop.png) -->

More details: [decisions](docs/decisions.md) · [solved problems](docs/fixes.md) · [packages](docs/packages.md) · [open issues](docs/open-issues.md)

## Layout

| Path in repo | Target on the system |
|---|---|
| `config/*` | `~/.config/*` |
| `local/bin/*` | `~/.local/bin/*` |
| `system/*` | `/` – apply by hand, one file at a time (UUIDs/interfaces are machine-specific) |
| `sddm/glass/` + `sddm/install.sh` | SDDM theme, install once (background = current wallpaper, blurred) |
| `docs/` | Packages, decisions, solved problems, open issues |

## Updating

```
cd ~/dotfiles
./collect.sh          # copies the live files into the repo + generates package lists
git status && git diff
git add -A && git commit -m "…" && git push
```

`collect.sh` picks up every `~/.config/quickshell*` instance, all `toggle-*` scripts, plus
the hypridle, fontconfig, qt6ct, portal and WirePlumber configs. New scripts in `~/.local/bin`
need to be added to the list in the script. It doesn't remove deleted files – delete those with `git rm`.

## Components

| Purpose | Tool | How to open |
|---|---|---|
| Compositor | Hyprland (config in Lua) | – |
| Bar | Quickshell (`quickshell`), full width with curved corners | Autostart; SUPER+Shift+Space toggles it |
| Notifications | Quickshell (`quickshell-notify`, replaces dunst) | Autostart |
| App launcher | Bar drawer (`quickshell/shell.qml`) | SUPER+R |
| Theme picker | Bar drawer + `theme-switch` | SUPER+T |
| Wallpaper picker | Quickshell (`quickshell-wallpaper`) + `set-wallpaper` (awww for images, mpvpaper for videos) | SUPER+W |
| Power menu | Row in the control center (power button) | – |
| Clipboard | cliphist + bar drawer | SUPER+V |
| Keybind overview | Quickshell (`quickshell-keybinds`) | SUPER+H |
| Lock screen | hyprlock (`config/hypr/hyprlock.conf`) | SUPER+L (`loginctl lock-session`), automatically via hypridle |
| Idle | hypridle: dim after 5 min, lock after 6 min, screen off after 6.5 min, suspend after 15 min (on battery only) | Autostart |
| Login | SDDM, custom `glass` theme matching hyprlock (`sddm/`) | `sddm/install.sh` |
| Terminal | kitty + starship, font Maple Mono NF | – |
| File manager | yazi (Thunar as GUI fallback) | SUPER+E |
| System monitor | btop (matching theme) | via the launcher |
| System info | fastfetch (boxes, Nerd icons, theme color) | `fastfetch` |
| Control center | Quickshell (in the bar): Wi-Fi, Bluetooth, Do Not Disturb, night light, volume, brightness, notification history | Click the status icons |
| Wi-Fi / Bluetooth details | impala / bluetui | Arrow in the tile |
| Dashboard | Calendar, weather, system, music (Quickshell, in the bar) | Click the clock (right-click: calcure) |
| Screenshots | grim + slurp + wl-copy, editing with satty (`local/bin/screenshot`) | Print (area) / Shift+Print (full screen) |
| Network | iwd (Wi-Fi) + dhcpcd (Ethernet only) | – |
| Bootloader | GRUB (dual boot with Windows) | – |

Quickshell instances that start on demand run through `toggle-*` wrappers in `local/bin/`.
Reload the bar: `pkill -xf quickshell; quickshell &` (not `pkill -x`, which also kills the overlays and notifications).

## Themes

`catppuccin-mocha`, `tokyo-night`, `gruvbox`, `nord`, `kanagawa`, `everforest` and `midnight`
(custom, Apple colors, GTK theme WhiteSur-Dark). Folder: `~/.config/hypr/themes/<name>/`. Every theme has a real
GTK theme (registered in `theme-switch`) and a btop theme.

Shared across themes: **WhiteSur-dark** icons (for Qt/Quickshell via `qt6ct`), **Bibata-Modern-Classic** cursor.
GRUB without a theme (default menu).

Each theme contains `colors.json` (Quickshell), `colors.lua` (Hyprland), `kitty-colors.conf`,
`cava-colors`, `gtk-colors.css`, and a btop theme where needed. Switch with `theme-switch <name>`.

## Style (consistent everywhere)

- Surface: the theme's glass color (`colors.json` → `glass`, black for midnight) at 65 % – bar, drawers,
  launcher, pickers, power, keybinds, notifications and kitty
- Border 1 px `Qt.rgba(1, 1, 1, 0.12)`, radius 18 (popups); the bar only has a thin bottom edge, corners radius 22
  squircle (parallel to the windows: 14 + 8)
- hyprlock, SDDM and the dimming in the wallpaper picker: 35 % black (only over the wallpaper)
- Font `sans-serif` (= Inter via fontconfig); clock bold, hover text and selection medium, everything else regular
- Numbers use `font.features: { "tnum": 1 }` so nothing jumps around
- Icons: Material Symbols Rounded (AUR: `ttf-material-symbols-variable-git`), app icons: Papirus
- Blur via Hyprland layer rules per namespace; every new Quickshell instance needs its own rule

## Setting up a new system

1. Install the packages from `docs/packages.md` or `pkglist-repo.txt` / `pkglist-aur.txt`
2. `config/` → `~/.config/`, `local/bin/` → `~/.local/bin/` (`chmod +x`)
3. Review and apply the `system/` files one by one
4. `theme-switch midnight`, then set the icon theme Papirus-Dark and the font Inter in `qt6ct`

No passwords, keys or `.psk` files in the repo – `.gitignore` excludes them.

## How it was made

Built and iterated together with [Claude](https://claude.ai) as a pair: I decided on the look and behavior,
tested every change on the laptop and debugged issues (keyboard events, idle/lock, dual boot), and documented
the decisions and fixes in `docs/`.
# dotfiles – Arch + Hyprland + Quickshell

My Arch Linux setup on an Acer laptop (Intel CPU, Intel Iris graphics), dual-booting with Windows 11.
Apple-style glass look: dark, translucent surfaces with blur, Inter as the font, Material Symbols as icons.
The bar, launcher, notifications, pickers and menus are all custom Quickshell (QML) components.

<!-- Screenshots go here, e.g.: ![Desktop](docs/screenshots/desktop.png) -->

## Layout

| Path in repo | Target on the system |
|---|---|
| `config/*` | `~/.config/*` |
| `local/bin/*` | `~/.local/bin/*` |
| `system/*` | `/` – apply by hand, one file at a time (UUIDs/interfaces are machine-specific) |
| `sddm/glass/` + `sddm/install.sh` | SDDM theme, install once (background = current wallpaper, blurred) |
| `docs/` | Packages, decisions, solved problems, open issues |

## Updating

```
cd ~/dotfiles
./collect.sh          # copies the live files into the repo + generates package lists
git status && git diff
git add -A && git commit -m "…" && git push
```

`collect.sh` picks up every `~/.config/quickshell*` instance, all `toggle-*` scripts, plus
the hypridle, fontconfig, qt6ct, portal and WirePlumber configs. New scripts in `~/.local/bin`
need to be added to the list in the script. It doesn't remove deleted files – delete those with `git rm`.

## Components

| Purpose | Tool | How to open |
|---|---|---|
| Compositor | Hyprland (config in Lua) | – |
| Bar | Quickshell (`quickshell`), full width with curved corners | Autostart; SUPER+Shift+Space toggles it |
| Volume/brightness popup | Quickshell (`quickshell-osd`) | Autostart; brightness via `qs ipc` from the keys |
| Notifications | Quickshell (`quickshell-notify`, replaces dunst) | Autostart |
| App launcher | Quickshell (`quickshell-launcher`) | SUPER+R |
| Theme picker | Quickshell (`quickshell-theme`) + `theme-switch` | SUPER+T |
| Wallpaper picker | Quickshell (`quickshell-wallpaper`) + `set-wallpaper` (awww for images, mpvpaper for videos) | SUPER+W |
| Power menu | Quickshell (`quickshell-power`) | Power button in the control center |
| Keybind overview | Quickshell (`quickshell-keybinds`) | SUPER+H |
| Lock screen | hyprlock (`config/hypr/hyprlock.conf`) | SUPER+L (`loginctl lock-session`), automatically via hypridle |
| Idle | hypridle: dim after 5 min, lock after 6 min, screen off after 6.5 min, suspend after 15 min (on battery only) | Autostart |
| Login | SDDM, custom `glass` theme matching hyprlock (`sddm/`) | `sddm/install.sh` |
| Terminal | kitty + starship, font Maple Mono NF | – |
| File manager | yazi (Thunar as GUI fallback) | SUPER+E |
| Control center | Quickshell (in the bar): Wi-Fi, Bluetooth, Do Not Disturb, night light, volume, brightness | Click the status icons |
| Wi-Fi / Bluetooth details | impala / bluetui | Arrow in the tile |
| Dashboard | Calendar, weather, system, music (Quickshell, in the bar) | Click the clock (right-click: calcure) |
| Screenshots | grim + slurp + wl-copy, editing with satty (`local/bin/screenshot`) | Print (area) / Shift+Print (full screen) |
| Network | iwd (Wi-Fi) + dhcpcd (Ethernet only) | – |
| Bootloader | GRUB (dual boot with Windows) | – |

Quickshell instances that start on demand run through `toggle-*` wrappers in `local/bin/`.
Reload the bar: `pkill -xf quickshell; quickshell &` (not `pkill -x`, which also kills the OSD and notifications).

## Themes

`catppuccin-mocha`, `tokyo-night`, `gruvbox`, `nord`, `kanagawa`, `everforest` and `whitesur`
(custom, Apple colors, GTK theme WhiteSur-Dark). Folder: `~/.config/hypr/themes/<name>/`. Every theme has a real
GTK theme (registered in `theme-switch`) and a btop theme.

Shared across themes: **WhiteSur-dark** icons (for Qt/Quickshell via `qt6ct`), **Bibata-Modern-Classic** cursor.
GRUB without a theme (default menu).

Each theme contains `colors.json` (Quickshell), `colors.lua` (Hyprland), `kitty-colors.conf`,
`cava-colors`, `gtk-colors.css`, and a btop theme where needed. Switch with `theme-switch <name>`.

## Style (consistent everywhere)

- Surface: the theme's glass color (`colors.json` → `glass`, black for whitesur) at 65 % – bar, drawers,
  launcher, pickers, power menu, keybinds, notifications, OSD and kitty
- Border 1 px `Qt.rgba(1, 1, 1, 0.12)`, radius 18 (popups); the bar only has a thin bottom edge, corners radius 22
  squircle (parallel to the windows: 14 + 8)
- hyprlock, SDDM and the dimming in the wallpaper picker: 35 % black (only over the wallpaper)
- Font `sans-serif` (= Inter via fontconfig); clock bold, hover text and selection medium, everything else regular
- Numbers use `font.features: { "tnum": 1 }` so nothing jumps around
- Icons: Material Symbols Rounded (AUR: `ttf-material-symbols-variable-git`), app icons: Papirus
- Blur via Hyprland layer rules per namespace; every new Quickshell instance needs its own rule

## Setting up a new system

1. Install the packages from `docs/packages.md` or `pkglist-repo.txt` / `pkglist-aur.txt`
2. `config/` → `~/.config/`, `local/bin/` → `~/.local/bin/` (`chmod +x`)
3. Review and apply the `system/` files one by one
4. `theme-switch whitesur`, then set the icon theme WhiteSur-dark and the font Inter in `qt6ct`

No passwords, keys or `.psk` files in the repo – `.gitignore` excludes them.

## How it was made

Built and iterated together with [Claude](https://claude.ai) as a pair: I decided on the look and behavior,
tested every change on the laptop and debugged issues (keyboard events, idle/lock, dual boot), and documented
the decisions and fixes in `docs/`.
