# Decisions and why

## System

**Linux only on the laptop** – the desktop and the external SSD don't matter anymore. Laptop: Acer,
Intel CPU with Intel Iris graphics, dual boot with Windows 11.

**GRUB as the bootloader** – originally systemd-boot (UKI via mkinitcpio, Windows boot files copied into
the Arch ESP, see fixes.md). The laptop now boots via GRUB 2.14; the old
UEFI entry "Linux Boot Manager" (systemd-boot) was removed.

**Separate EFI partition for Arch on the laptop** – the Windows ESP only has 200 MB, too small for
UKIs; filling it up could block Windows updates.

**Laptop as a clone instead of a fresh install** – `rsync` from the external system to a new partition,
then fstab, `/etc/kernel/cmdline`, `bootctl install`, `efibootmgr`. Saves a complete rebuild.

**iwd + impala instead of NetworkManager + nmtui** – impala is the most popular Wi-Fi TUI and needs iwd.
dhcpcd only for Ethernet.

**awww instead of swww** – swww is discontinued, awww is the official successor.

## Quickshell

**Quickshell instead of Waybar/Rofi/Fuzzel/dunst** – one style for everything, live theme switching via
`colors.json` (FileView with `watchChanges` + `onFileChanged: reload()`).
Separate instances: the bar (`quickshell`), the volume/brightness popup (`quickshell-osd`) and
notifications (`quickshell-notify`) run permanently; the launcher, theme picker, wallpaper
picker and power menu start on demand via `toggle-*` wrappers.

**Toggle wrappers** – without them every key press opens another Quickshell instance.

**Reload the bar with `pkill -xf quickshell`** – `pkill -x quickshell` also kills the OSD and
notifications, because all instances are called `quickshell`.

**Glassmorphism, dark, colorless** – background `Qt.rgba(0,0,0,0.35)`, border 1px white 18 %,
radius 18, theme color only for text/accents. Blur comes from Hyprland layer rules per
namespace; every new instance needs its own rule.

**Control center as a drawer** – clicking Wi-Fi, Bluetooth, volume or battery in the bar slides
a drawer out of the bar on the right (same shape as the calendar, only one is open at a time). Layout
like macOS/GNOME/caelestia: header with battery, lock, power off; tiles for Wi-Fi (iwd
`Powered`), Bluetooth (Quickshell), Do Not Disturb (file `~/.local/state/dnd`, watched by
quickshell-notify), night light (`hyprsunset -t 4500`); sliders for volume (PipeWire) and brightness
(same curve as keys/OSD); music lives in the dashboard. The arrow in the
tiles opens impala or bluetui. wiremix is no longer opened from the bar. Flush with the right
screen edge (like caelestia; `pal.ccFlush`), bottom-right with the same curved corner as the bar.
Power icon removed from the bar – powering off lives in the control center (like macOS/GNOME).

## Bar

**Layout** – full-width bar at the top (like the macOS menu bar), with corners curving outward at the bottom
that blend into the screen edge. Workspaces as numbers on the left, only the time in the middle (the date slides out on hover,
like most Hyprland rices; date + time permanently looked too busy), Wi-Fi, Bluetooth,
volume, battery, power on the right. Switch `pal.clockRight` = true: date + time on the far right like macOS. Height 28 px. Previously separate islands (workspaces, clock,
status, power circle) – they looked lost and unbalanced in the corners.
Corners parallel to the windows: radius 22 = window rounding 14 + `gaps_out` 8, same
squircle shape (`rounding_power` 3) – 8 px gap everywhere. Surface black glass 35 % with blur (like all surfaces; briefly tried 40 %). Tried the theme color `surface` (gray, 78 %)
– it stood out against dark wallpapers but I didn't like it; that the bar barely stands out on very dark
wallpapers is intended. Thin edge
at the bottom. The bar window is 50 px tall (strip + rounding) but only reserves 28 px; clicks only on
the strip (`mask`). All colors in the `pal` object – the basis for a later light mode.

**Workspaces up to the highest used one** – showing only used ones loses the position
(1–3 occupied + 9 active looked like 4). So dots from 1 to the highest used/current one,
empty ones in between faint. 10 fixed slots that only expand/collapse (no rebuild → no
stutter). Urgent workspaces pulse orange. No scrolling to switch
(three-finger swipe is enough).

**Glass color per theme, 65 % everywhere** – the bar, drawers, floating windows (launcher, pickers, power,
keybinds, notifications, OSD) and kitty all use the same surface: the darkest color of the theme
(`colors.json` → `glass`; midnight 000000, catppuccin 11111b, tokyo-night 16161e, gruvbox 1d2021,
nord 242933, kanagawa 16161d, everforest 1e2326) at 65 %. Previously 35 % black – unreadable over white
windows; the theme color `surface` (gray) didn't look good, the darkest tones stay almost black.
kitty: `background_opacity 0.65` + `include glass.conf`, which `theme-switch` writes (SIGUSR1 reloads
open windows). Exceptions with 35 % black: the dimming in the wallpaper picker, hyprlock, SDDM.

**Open drawers are darker** – while the dashboard or control center is open, the whole
surface darkens smoothly from 35 to 65 % (`pal.glassOpen`): over bright windows white text on
35 % was hard to read. The bar on its own stays airy. With the control center open the brightness slider
re-reads every 0.5 s so it follows the keys and hypridle.

**Dashboard slides out of the bar** (click on the clock, like caelestia) – a 640 px wide drawer below
the clock: a month calendar on the left (navigate with arrows, mouse wheel, arrow keys; click on the month = today;
today in the accent color), on the right a greeting with uptime, weather for Vienna (Open-Meteo, no account,
every 15 min via curl), CPU/RAM/storage (every 2 s, only while open) and large music with cover,
progress and controls (MPRIS). Part of the bar shape, same glass surface, outward-curving
joints; the bar window is always full height (otherwise the bar wobbles). Esc or a click outside closes it.
Right-clicking the clock opens calcure. Split: center = info to look at, right
(control center) = toggles and sliders; that's why music moved from the control center to the dashboard.

**Date always visible** – previously only on hover; a lone clock looked like a placeholder.
Tried a music display in the middle and dropped it.

**Status pill: details only on hover** – network name, Bluetooth device, volume,
battery percentage slide out. Normally only icons. The volume value is shown in the OSD popup,
so no number in the bar.

**Battery drawn by hand** – outline + fill by charge level. Fixed colors, independent of the theme:
green while charging, orange ≤ 30 %, red ≤ 15 %. While charging the fill "breathes" instead of a lightning bolt
(the bolt was too fiddly on the small battery).

**Wi-Fi signal strength from `iwctl` RSSI** – 0–4 bars, conversion `2 * (RSSI + 100)`.

## Icons and font

**Lucide as the icon set (replaced → Material Symbols, see below)** – thin lines matching the hand-drawn battery. Previously Font Awesome
(clunky, missing glyphs like the mute icon), then Material Symbols (too Android-looking).
SF Symbols may not be used on Linux. Lucide isn't available as an Arch package →
`fonts/lucide.ttf` (v1.48.0) is in the repo; the code points change between versions,
so use exactly this file.

**Inter as the system font** – via `~/.config/fontconfig/fonts.conf` as `sans-serif`.
All Quickshell UIs use `font.family: "sans-serif"` so the font can be changed in one
place. Maple Mono NF only in the terminal now.

**Tabular digits** – Inter has proportional digits. For the clock and the OSD number
`font.features: { "tnum": 1 }`, padded with figure spaces ` `.

**Font weights** – clock bold; hover text, search field and selected list entries medium;
normal list entries regular.

## Popups

**OSD only via keys** (like macOS and swayosd) – after `wpctl` or `brightnessctl`, the volume and brightness keys call
`qs ipc -p ~/.config/quickshell-osd call osd volume|brightness`.
Changes made by apps, wiremix or hypridle don't show a popup. Brightness: after `brightnessctl` the Hyprland binds call `qs ipc -p ~/.config/quickshell-osd
call osd brightness` (like most setups). Previously `/sys/class/backlight` was polled every
50 ms – then the popup also appeared when hypridle dimmed the screen.

**Perceptual brightness** – `brightnessctl -e4 -n150`: evenly perceived steps,
minimum 150 (below that the panel shows no difference). The popup uses the same
curve and minimum (`minRaw` has to match `-n`).

**The OSD stays at the bottom center** – like GNOME and swayosd (the most common choice); a drawer out of the bar
was considered, no real gain, and this way it never gets in the way of the control center and notifications.

**Notification history in the control center** – like swaync and end-4 (on the right, where they
also appear). quickshell-notify writes every notification to `~/.local/state/notifications.json`
(newest first, at most 50) – including the ones suppressed by "Do Not Disturb". The bar shows them below
the sliders (4 visible, the rest via mouse wheel), × removes an entry, "Clear all" removes all. A dot in the
accent color in front of the status icons = unread, disappears on open. No "click opens the app": after
it disappears there's no connection to the app anymore (like swaync). The bar window is a fixed 680 px tall
(room for the largest control center) so it doesn't wobble on open.

**Notifications move out of the control center's way** – while it's open, the cards glide
356 px to the left next to it (the bar writes `$XDG_RUNTIME_DIR/cc-open`, quickshell-notify watches it).
The window is permanently wider for this (it never changes, otherwise it stutters), clicks only on the cards.

**Do Not Disturb** – the tile in the control center writes `~/.local/state/dnd` (1/0); quickshell-notify
watches the file and discards normal notifications, critical ones (battery) still come through. No history.

**Custom notifications instead of dunst** – layout like macOS (icon, title + time, text),
plus a countdown bar in the theme color (red and full for critical ones). No X,
right-click closes. Fixed-size window with a mask (`mask: Region`) so no blur leftovers
remain when one disappears. Cards slide out and collapse.

## Themes

**Theme selection** – only popular schemes with official GTK and btop themes. The custom
Apple-colors theme is called `midnight` (formerly `dark`, then `whitesur`) and uses the GTK theme WhiteSur-Dark instead of
Adwaita (didn't like Adwaita; tested Orchis, dropped it).

**Kanagawa and Everforest added** – picked from the Omarchy themes. Condition: there has to be a
ready-made GTK theme (`Kanagawa-Dark`, `Everforest-Dark`), nothing gets built by hand. If the
GTK theme is missing, `theme-switch` uses WhiteSur-Dark as a neutral fallback.

**The cursor stays the same for all themes** – built and tried Bibata in the themes' accent colors,
didn't like it in the preview. Staying with the black Bibata-Modern-Classic.

**No more matugen** – tried colors from the wallpaper and removed it: often barely
distinguishable colors, no btop/GTK theme to go with it. Most ricers use fixed schemes with
ready-made themes for every program.

**yazi without theme flavors** – tried flavors per theme (catppuccin, tokyo-night, gruvbox, nord, kanagawa,
everforest), liked the default colors better.

**TUIs before GTK programs** – wherever possible, a TUI in kitty (impala, bluetui, wiremix, calcure, yazi, btop).

**Theme picker without search** – unnecessary with 5–6 themes. Same style as the launcher,
nice names ("Tokyo Night"), starts on the active theme.

**`theme-switch` saves the theme first** – because of `set -euo pipefail` the script aborts
at the first error; that's why saving comes before all the copies.

## Idle

**hypridle based on the wiki example** – dim to 1 % after 5 min, lock after 6 min (hyprlock), screen off after 6.5 min,
suspend after 15 min (wiki: 2.5 / 5 / 5.5 – too early on the laptop). `general` block as in the wiki, but **without `after_sleep_cmd`**:
the recommended `dpms on` after waking up re-switched the (already running) screen, after which
it stayed black until the next input. The earlier workaround (`dpms off` before suspend,
`inhibit_sleep = 3`) was only needed for the slow Qylock. Briefly seeing hyprlock before suspend is left as is on purpose (normal
with the wiki setup). `s2idle` stays – the laptop doesn't wake up from `deep`
(it reboots). `key_press_enables_dpms`/`mouse_move_enables_dpms` in Hyprland as a safety net. Suspend only on battery: `grep -qsx 1
/sys/class/power_supply/*/online || systemctl suspend` checks all power sources (`ACAD` and
USB-C), so charging via USB-C counts too.

**Battery warning in the bar** – a notification at 15 % and a critical one at 5 %, each only
once; re-armed only when the battery is above 20 %.

**Power button = suspend** – like on Windows. `/etc/systemd/logind.conf.d/power-key.conf`:
`HandlePowerKey=suspend`, `HandlePowerKeyLongPress=poweroff` (copy under `system/`).

**Lua config: `hyprctl dispatch` needs Lua** – guides on the web mostly use the
old syntax (`hyprctl dispatch dpms off`). With the Lua config:
`hyprctl dispatch 'hl.dsp.dpms("off")'`. Test options live with `hyprctl eval '<lua>'`.

## Look & feel (Hyprland)

**Squircle corners, shadows, frosted glass** – `rounding = 14`, `rounding_power = 3` (macOS-like
corners), shadow `range = 24`, blur with 3 passes and `xray = false` (the bar/popups show the
windows behind them blurred). Animations deliberately left at the Hyprland defaults –
custom curves (popin with bezier, slide) didn't look better when opening windows.

**Trackpad** – `natural_scroll`, `clickfinger_behavior` (2-finger click = right-click),
`scroll_factor = 0.5` for slower scrolling. `ELECTRON_OZONE_PLATFORM_HINT=auto`
so Electron apps run natively on Wayland and scroll pixel-precisely. In Zen:
`general.smoothScroll.msdPhysics.enabled = true` for macOS-like scroll physics.

## Keybinds

**Close to the Hyprland defaults** – based on the official example config (SUPER+Q terminal,
SUPER+C close, SUPER+V floating, SUPER+R launcher). Added where ricers have a clear majority:
SUPER+F fullscreen, Print for screenshots. Chosen freely where there's no standard: SUPER+H
keybind overview (H for help, SUPER+/ is awkward on a German keyboard),
SUPER+Shift+Space bar on/off (like Omarchy).

**Keybind overview maintained by hand** – `quickshell-keybinds/shell.qml` contains a fixed
list; add new binds from `hyprland.lua` there. Texts in English like the bar and
notifications.

**No clipboard history** – tried cliphist and removed it again: a permanent
background process, and everything copied (including passwords) ends up on disk.

**No dropdown terminal, no workspace overview** – the scratchpad (SUPER+S) is enough;
an overview would need the hyprexpo plugin, and plugins often break with Hyprland updates.

**Bar via shortcut instead of auto-hide** – auto-hide dropped because the bar would keep sliding in when reaching for the
browser tabs. Hide via `qs ipc call bar toggle`; visible again after
restarting the bar.

## Screenshots

**grim + slurp + satty** – `local/bin/screenshot` (`--full` for the whole screen):
saves to `~/Pictures/screenshots`, copies to the clipboard, notification with a
preview. Clicking it opens satty (arrows, text, blur, crop), saving
overwrites the file.

## Wallpaper picker

**Carousel like most Quickshell setups** – portrait cards (on purpose, they show a
crop), the selection is larger, the others dimmed, rounded corners like everything else. The background is
dimmed and blurred across the whole screen including the bar
(`exclusionMode: ExclusionMode.Ignore`, layer rule `glass-wallpaper`). `grow` transition from the
center at 60 fps.

## Live wallpapers

**Images and videos in one picker** – `~/Pictures/wallpapers` may contain `.mp4/.webm/.mkv/.mov`;
cards with a "Live" badge. `local/bin/set-wallpaper` sets images with awww
("grow" transition) and videos with mpvpaper (no sound, endless loop, `hwdec=auto`). For videos
the first frame is placed below right away as a normal wallpaper (no black flash) and
cached under `~/.cache/wallpaper-picker/frames/`. Video thumbnails are called
`<name>.mp4.jpg`. Mostly a still image (battery), videos every now and then.

**Pausing via the bar** – `mpvpaper -p` doesn't help, because the background always stays visible through gaps and
transparent windows. The bar listens to Hyprland events and pauses
mpvpaper with `SIGSTOP` as soon as a window is open on the active workspace (`SIGCONT`
on an empty workspace). hypridle also pauses it while the screen is off.

**1080p instead of 4K** – the screen is 1080p; 4K videos slow down the start and cost battery.
Convert: `ffmpeg -i in.mp4 -vf scale=1920:-2 -c:v libx264 -crf 20 -preset slow -an out.mp4`.

## Lock screen

**Custom SDDM theme `glass`** – same layout as hyprlock (blurred wallpaper,
date, large clock, glass password field), so login and lock look the same again. Plus what most
themes have: profile picture + name, session picker and keyboard layout at the bottom left,
caps lock warning, Sleep/Restart/Shut Down at the bottom right. Profile picture drawn round via Canvas (no
shader). Image: `/usr/share/sddm/faces/<user>.face.icon` (SDDM isn't allowed into home). The background is generated from the current wallpaper at install time (SDDM isn't allowed
into home); run `sddm/install.sh` again after changing the wallpaper.

**hyprlock instead of Qylock** – removed Qylock (same theme for SDDM and the lock screen) again:
I didn't like the design anymore, and it started slowly. hyprlock is the standard on Hyprland and
instant. Design like the bar/popups: blurred screen capture, date above a large clock
(Inter), password field as a glass surface – deliberately independent of the theme. SDDM without a theme for now
(built-in default design); TTY login or autologin dropped (no encryption).

## Games

**Split-lock slowdown off** – the kernel deliberately slows down programs that use "split locks"
(visible as `split_lock trap` from Steam in `dmesg`), which can cause stutter in games.
`/etc/sysctl.d/99-split-lock.conf`: `kernel.split_lock_mitigate=0` (like on the Steam Deck).

## Icons, GTK, GRUB

**Icons: Papirus-Dark** (previously WhiteSur – too much macOS, e.g. the Finder icon for Thunar). Papirus is the most common
choice among ricers (Caelestia uses it). Like in Caelestia, the folder color changes with the theme (`papirus-folders`
in theme-switch, without a password via /etc/sudoers.d/papirus-folders): midnight blue, catppuccin violet,
tokyo-night indigo, gruvbox paleorange, nord nordic, kanagawa bluegrey, everforest green.
GTK theme for `midnight`: adw-gtk3-dark (like end-4) with the colors from gtk-colors.css – a neutral GNOME look instead of
macOS, GTK3 and GTK4 programs look the same. The fallback for a missing GTK theme is also adw-gtk3-dark. Qt apps and Quickshell get the icons via
`QT_QPA_PLATFORMTHEME=qt6ct`. Newer libadwaita apps ignore GTK themes.

**GRUB without a theme** – the WhiteSur GRUB theme was installed, but the font looked
pixelated; Inter via `grub-mkfont` was too much effort for something you only see while booting.
Back to the default menu: `GRUB_THEME` commented out in `/etc/default/grub`,
`GRUB_GFXMODE=1920x1080,auto` stays.

## Lid

**`HoldoffTimeoutSec=5s`** – by default systemd ignores the lid for 30 s after boot/wake-up.
So briefly opening and closing it again did nothing (no suspend, no lock). Lives in
`/etc/systemd/logind.conf.d/power-key.conf`.

## Network and VPN

**Tailscale manages `/etc/resolv.conf`** – if `tailscaled` hangs, DNS stops working
(pages don't load, but `ping 1.1.1.1` works). Then `sudo systemctl restart tailscaled`.

**No ProtonVPN** – the official app needs NetworkManager and a keyring;
WireGuard with a Proton config clashed with Tailscale over DNS (resolvconf). Removed everything
again. WireGuard configs contain the private key and never go into the repo.

## Wallpapers

**Sources** – images from dharmx/walls (dark, calm: water, fog, cities at night),
videos from moewalls. Large images scaled down to 2560 px when downloading.

## History in the control center: click removes, no ×
- A click (left or right) on an entry removes it – like the notification popups. No separate × button.
- Empty history: no separate field, just "None" on the right of the header.
- When open, the content stays fixed at the top; when the history gets shorter, only the bottom edge glides up (list height animated). While sliding out, the content still glides out with it.

## No notification on theme change
- You see the change immediately; most ricers (Omarchy too) switch silently. Removed `notify-send "Theme changed"` from theme-switch.

## No TUI workspace, no system monitor shortcut
- Showcase layouts (btop/cava/fastfetch tiled) are something most people only arrange by hand for screenshots – no dedicated layout.
- btop without a shortcut, opened via the launcher (removed SUPER+SHIFT+T again).
- SUPER+S / SUPER+SHIFT+S stay the "magic" scratchpad from the default config: SUPER+SHIFT+S moves the window to the hidden workspace, SUPER+S shows/hides it, SUPER+SHIFT+number brings it back out.

## fastfetch
- The most common unixporn style: Arch logo on the left, boxes "System" and "Hardware" with Nerd icons on the right, color dots.
- Everything in ANSI blue → changes with the theme (kitty colors). CPU name shortened via /proc/cpuinfo so nothing wraps.

## Neovim (LazyVim): color scheme changes with the theme, opaque background
- Ricer standard: editor colors = system theme. `~/.config/nvim/lua/plugins/theme.lua` reads
  `~/.local/state/current-theme` and watches the folder → open Neovim windows switch live.
- Schemes: midnight/tokyo-night → tokyonight-night, catppuccin → catppuccin-mocha, gruvbox (hard),
  nord (gbprod), kanagawa-wave, everforest (medium).
- No transparent background: kitty stays glass, Neovim is opaque in the theme color – easier to read
  while coding (a common compromise). Spell checking in Markdown stays on (English).
- gruvbox with default contrast: with "hard" the background is exactly kitty's glass color (#1d2021) –
  kitty treats that color like the default background and makes it transparent.
- No rounded corners for the Neovim surface: terminals only draw square cells (padding trick via kitty remote control dropped).

## Control center: power profile + updates
- Power profile as a three-way switch (Saver / Balanced / Performance) via power-profiles-daemon
  (Quickshell `PowerProfiles`). No tlp – the two don't get along.
- Updates not in the bar (the notification dot is already there), but as a pill in the header of the
  control center, only when there are any. Counts `checkupdates` (pacman-contrib) + `yay -Qua`, 90 s after
  startup and then hourly; a click opens yay in kitty, then it recounts.

## Animations
- Custom block at the end of hyprland.lua: windows pop in with a slight overshoot, workspaces
  slide sideways (matches the 3-finger gesture), the scratchpad slides in from the top. To undo: delete the block.

## Screenshots
- Flow like most setups: selection → file + clipboard → notification (6 s) with "Edit" → satty.
  Stays like this; the notification ends up in the history afterwards.

## Launcher (SUPER+R) and theme picker (SUPER+T) as bar drawers
- Like Caelestia/end-4: they slide out of the bar centered below the clock, with the same curved joints as
  the dashboard and control center (center drawer, the width glides between dashboard 640 and launcher 460).
- Launcher: search field + apps (at most 7 rows, then scroll). Theme picker: the same drawer, each row with the
  glass color and the six terminal colors (color1–6 from kitty-colors.conf), active theme with a check mark; typing filters.
- Controlled via `qs ipc call bar launcher|theme`; `overlay` closes the drawers first (`closeDrawers`),
  the toggle scripts close open overlays first → only one thing is ever open.
- Apps only, no `/` commands or calculator (tried it, didn't like it).

## Overlays in one Quickshell instance (fast)
- Like end-4/Caelestia: the wallpaper picker, keybinds, power menu and overview run as
  modules in **one** Quickshell instance (`~/.config/quickshell-overlays`, autostart in hyprland.lua). The toggle scripts
  only call `overlay <name>` → `qs ipc … overlay toggle <name>`. No more program start per key press.
- At most one is open at a time; another shortcut switches directly. When closed, a module is unloaded
  (LazyLoader) → fresh the next time it opens (empty search, new overview, picker at the current wallpaper).
- The modules were generated from the old separate configs (`convert.py`: ShellRoot removed, Qt.quit() → closeRequested).
  Changes from now on go into `quickshell-overlays/*.qml`; the old folders `quickshell-launcher` etc. are only a backup.
- To undo: `undo.sh` (restores the toggle scripts from `*.bak-overlays`).

## Notifications
- Normal notifications are visible for at most 8 s (screenshots etc.), then they go to the history.
- Tried "raise above overlays" (briefly hide/show) – flickers, removed again.

## Power menu in the control center
- No separate overlay anymore: the power button in the header expands a row below it
  (Sleep, Restart, Shut down, Log out) – like GNOME; lock has its own button next to it.
- The control center only animates its height on open/close; if something changes inside (power row,
  history), the edge follows directly – otherwise two animations chase each other and it stutters.
  `toggle-power` → `qs ipc call bar power` opens the control center with the row expanded.

## Clipboard (SUPER+V)
- cliphist like most setups: persistent, up to 750 entries (default), duplicates move to the top.
  Kept manageable by searching (searches everything), newest first, "Clear" deletes everything. Thumbnails only for the 30 newest images.
- Third mode of the center drawer (like launcher/theme): the search field filters, images as small previews.
  Enter/click puts the entry on the clipboard (then Ctrl+V), right-click or Delete removes it.
- SUPER+V like most setups (end-4, Caelestia, Windows); floating moved to SUPER+SHIFT+V for that.

## Screen recording
- gpu-screen-recorder (like end-4/Caelestia): records on the GPU (Intel Iris Xe, VA-API) → hardly any CPU load.
- `~/.local/bin/record`: SUPER+Print = area (slurp), SUPER+SHIFT+Print = full screen; press again
  or click the red dot in the bar = stop. 60 fps, system audio (no microphone), ~/Videos/recordings.
- Bar: a red, pulsing dot with the elapsed time on the right before the status icons (via `qs ipc call bar recStart/recStop`).
- Afterwards a "Recording saved" notification with "Open" (like for screenshots).

## Consistent fonts
- UI everywhere Inter (bar, overlays, GTK 11 pt, Qt 10 pt), monospace everywhere Maple Mono NF (kitty, Neovim,
  GTK/Qt mono, fontconfig alias `monospace`). Previously: GTK Adwaita Sans/Mono, Qt mono = Inter, monospace = FreeMono.
- Bar: Wi-Fi glyph slightly larger (17 instead of 15) and 1 px higher – otherwise it looks smaller next to Bluetooth/sound.

## No OSD
- Removed the volume/brightness OSD (quickshell-osd): it appeared too late. Also tried and dropped the faster variant
  (trigger file instead of qs ipc) and mic/caps lock indicators. Volume and
  brightness are visible in the control center; many setups skip an OSD too.

## UI icons: Material Symbols Rounded
- Instead of Lucide, like end-4 and Caelestia (the most common choice among Quickshell ricers). Font from the AUR:
  ttf-material-symbols-variable-git. Icons by name (ligature), e.g. `text: "wifi"`, stroke weight 400.
- Active tiles (Wi-Fi, Bluetooth, Do Not Disturb, night light) and the selected power profile show the icon
  filled (`font.variableAxes: { "FILL": 1 }`), inactive ones only as an outline.
- Material glyphs have more internal padding → icon sizes about 25 % larger than before with Lucide.
  The special treatment for Wi-Fi (larger, 1 px higher) is gone.
- App/folder icons stay Papirus-Dark.

## Lock screen: song with cover
- hyprlock shows the cover, title and artist at the bottom center (via `playerctl`), invisible when nothing is playing – like most hyprlock rices.
- Helper script `~/.local/bin/lock-media` (title | artist | cover). Online covers are stored in `~/.cache/lock-media/`.
- So the cover is there immediately when locking: the script remembers the current cover as `current`, hyprlock loads that file directly,
  and hypridle fetches the cover before locking (`timeout 1`, so locking never hangs).

## SDDM: custom "glass" theme updated
- Same layout as hyprlock (clock, date, password field), now without tabular digits (like the bar).
- Sleep / Restart / Shut Down with Material icons like in the control center's power row
  (Material Symbols is installed system-wide under /usr/share/fonts, so SDDM can see it).
- Background = the current wallpaper, blurred and dimmed like hyprlock: `set-wallpaper` writes
  `/usr/share/sddm/themes/glass/background.jpg` via ffmpeg (the first frame for videos).
  The file is owned by root:david with 664 → no sudo and no sudoers rule needed.
- Fresh install: after copying the theme, run once
  `sudo chown root:david …/background.jpg && sudo chmod 664 …/background.jpg`
