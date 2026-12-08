# Open issues

## Laptop (clone) – important
- **Fingerprint**: EgisTec EH575 (`1c7a:0575`) isn't supported by libfprint.
  Check occasionally (`fprintd-list $USER`) whether that changes.
- **Wi-Fi interface**: the bar queries `wlan0` directly. Check with `ip link` and adjust in
  `quickshell/shell.qml` if needed.
- **Check for NVIDIA leftovers**: `lspci | grep -iE 'vga|3d'` should only show Intel,
  `pacman -Qs nvidia` should be empty, otherwise remove the packages.
- **Monitor config** in `hyprland.lua` may still be tuned for the old setup; check/adjust it for the
  laptop screen.
- **BIOS password** locked (Acer, unlock key shown). Unlock via Acer support
  or a master code generator. After a reset the boot order may need checking/restoring:
  `efibootmgr -v` → delete the ghost entry, `efibootmgr -o <Linux>,<Windows>,...`

## Themes
- **Delete Dracula/Rose Pine**: remove the folder + GTK package, and the entries in `theme-switch`.
- **colors.lua of the `midnight` theme** provides `active_border`/`inactive_border`,
  but `hyprland.lua` may use `colors.primary`. Invisible because of `border_size = 0`,
  but check whether `hyprctl reload` throws errors.
- Workspace dots: primary/secondary are hard to tell apart in some themes (left as is on purpose).

## Quickshell
- **README with screenshots** (later).
- **Workspaces above 10** aren't shown in the bar.

## System
- **Wi-Fi keeps getting "soft blocked"**: systemd-rfkill restores the saved state at
  boot. If it keeps happening:
  `sudo systemctl mask systemd-rfkill.service systemd-rfkill.socket`, then `rfkill unblock wifi`.
- **Wrong time after Windows** (dual boot): in Windows as admin run
  `reg add "HKLM\System\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /t REG_DWORD /d 1 /f`
  and turn off Fast Startup.
- **File dialogs (portal) without a theme**: Zen/Electron downloads show Adwaita icons despite
  `hyprland-portals.conf` (`FileChooser=gtk`). Accepted.
- **Check the GTK theme names for kanagawa/everforest**:
  `ls /usr/share/themes ~/.themes 2>/dev/null | grep -iE "kanagawa|everforest"`, otherwise fall back to WhiteSur-Dark.

## Small stuff
- **Spotify stutters briefly when skipping/playing**: also happens with `playerctl` in the terminal,
  so it's not the keys. Disabling WirePlumber suspend didn't help. Probably Spotify itself
  or a slow network (school Wi-Fi) – test at home, otherwise enable crossfade in Spotify.
- `~/go` (Go module cache, read-only): can be deleted with `go clean -modcache`.
- Arduino IDE (`arduino-ide-bin`) installation aborted (AUR git error), not installed.
- Security: my Wi-Fi password was visible in a chat screenshot – never put it in the repo,
  change it on the router if needed.

## Done (September 2026)
- New `machine-id` for the laptop clone
- dhcpcd `denyinterfaces wlan0`
- `/boot` readable by root only (`fmask=0077,dmask=0077`)
- Removed dunst leftovers (theme files, matugen template)
- Launcher and power menu aligned with the theme picker
- Removed the old systemd-boot entry from UEFI
- Lock before suspend (Qylock), power button = suspend
- Brightness popup no longer appears when dimming
- Screenshots with satty, keybind overview (SUPER+H), fullscreen on SUPER+F
- Bar can be hidden with SUPER+Shift+Space
- Wallpaper picker in the new glass style
- Live wallpapers with mpvpaper, paused while windows are open
- Disabled the split-lock slowdown for Steam games
- Closing the lid shortly after waking up did nothing → `HoldoffTimeoutSec=5s`
- Removed matugen, `dark` → `midnight` with WhiteSur GTK, WhiteSur icons via qt6ct
- Tried the WhiteSur GRUB theme and removed it again
- New themes kanagawa and everforest (October 2026)
- Fixed DNS outage caused by a hanging tailscaled, removed ProtonVPN/WireGuard again
- Sorted out wallpapers, new ones from dharmx/walls
- Removed Qylock, hyprlock as the lock screen; cleaned up the home folder (old app configs, caches, Rust/Go, Brave)
- Suspend/wake with hyprlock following the wiki; freeze after waking and the sleep key no longer an issue
- New bar (full width, curved corners), custom SDDM theme `glass`, unified Quickshell style (35 % / 12 %)
- **Bring the OSD back** – removed because it felt laggy. Next time use the fast approach (trigger file instead of qs ipc) with mic mute and Caps Lock; old version in ~/rice-trash-osd or in the Git history.
- **Rebuild the OSD** – old one removed (felt laggy). For the rebuild: keys trigger via a file instead of qs ipc, plus mic mute and Caps Lock.
