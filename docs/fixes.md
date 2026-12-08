# Solved problems

| Problem | Cause | Fix |
|---|---|---|
| Bar doesn't pick up the theme live | `FileView` without reload | `watchChanges: true` + `onFileChanged: reload()` |
| Rofi: `colors.rasi` not found | `@import` relative to the CWD | absolute path (Rofi removed later) |
| Rofi: beige rows/text | more specific selectors (`element normal.normal`, `alternate.normal`, `selected.normal`) | all set explicitly, found via `rofi -dump-theme` |
| fuzzel doesn't start | `radius=20include=…` glued together | line break |
| Wallpaper doesn't change | `swww` not installed/configured | `awww` + symlinks, later `awww img` directly |
| Wallpaper gone after reboot | autostart set a fixed image | state file `~/.local/state/current-wallpaper` |
| Picker doesn't set the wallpaper | `Process` dies with `Qt.quit()` | `Quickshell.execDetached` |
| Picker loads slowly / blurry | 4K originals / thumbnails too small | thumbnail cache 560x840 |
| Picker stutters / "zooms" | width/height animation, image scales along | `scale` animation only |
| Keybind scripts do nothing | Hyprland exec doesn't have `~/.local/bin` in PATH | full paths |
| Print does nothing | pipe to the deleted `swappy` | custom `screenshot-*` scripts |
| Wi-Fi icon flickers | status set to "disconnected" before every query | `StdioCollector`, atomic update |
| Two launchers on SUPER+R | duplicate `hl.bind` line without a line break | line removed |
| Pickers open multiple times | every call = new instance | `toggle-*` wrappers |
| Power menu: arrow keys dead | `ReferenceError: actions` | `root.actions` |
| Theme picker opens fuzzel | `theme-switch` ignored its argument | evaluate `$1` |
| swaync doesn't start | an orphaned mako process held the D-Bus name | `pkill mako` |
| dunst transparency has no effect | `transparency` is X11 only | alpha in the color value `#RRGGBBAA` (dunst removed later) |
| dunst separator line | `separator_height` | `gap_size = 10` (dunst removed later) |
| SDDM: virtual keyboard | `GreeterEnvironment=QT_IM_MODULE=qtvirtualkeyboard` | line deleted, `InputMethod=` empty |
| GTK apps suddenly light | invalid name `Adwaita:dark` | `Adwaita` + `prefer-dark` separately |
| Orchis doesn't apply | a second `GTK_NAME=` line overwrote the value | duplicate deleted |
| matugen hangs | interactive color selection | `--source-color-index 0` |
| matugen doesn't set GTK | branch ended before the GTK code | set GTK inside the matugen branch |
| Kitty selection yellow | no `selection_*` set | `selection_background/foreground` per theme |
| systemd-boot doesn't show Windows | only reads its own ESP | copied `EFI/Microsoft` into the Arch ESP |
| Boots straight into Windows | Windows before Linux in BootOrder | `efibootmgr -o` |
| Duplicate Windows entry (laptop) | firmware creates an entry for the copied `bootmgfw.efi` | `efibootmgr -b XXXX -B` |
| Laptop clone doesn't boot correctly | old PARTUUID + `subvol=@` in cmdline, new partition without a subvolume | cmdline adjusted, `mkinitcpio -P` |
| AUR/mirror errors (404 .sig) | broken mirror | `pacman -Syy` / reflector |
| SUPER+L → black screen instead of Qylock | `themes_link` symlink pointed to `qylock-src` instead of `.qylock-src` (missing dot) | symlink recreated: `ln -s ~/.qylock-src/themes ~/.local/share/quickshell-lockscreen/themes_link` |
| `git diff` aborts | pager `less` missing | `sudo pacman -S less` |
| No sound, only "Dummy Output" | Intel audio needs SOF firmware (after switching to Intel) | `sof-firmware` + `alsa-ucm-conf`, reboot |
| No battery in the bar | UPower service missing | `sudo pacman -S upower`, `systemctl enable --now upower` |
| Mute icon shows a broken character | Font Awesome glyph `` missing in Maple Mono | dim the icon instead of swapping it, later Lucide `volume-x` |
| Bar items shift with volume/battery | width depended on the number and icon | fixed icon width, padded digits, later `tnum` |
| `quickshell: undefined symbol … Qt_6_PRIVATE_API` | Quickshell built against an older Qt version (after a Qt update/Steam install) | rebuild/reinstall Quickshell |
| OSD popup suddenly gone | `pkill -x quickshell` killed all instances | reload the bar with `pkill -xf quickshell` |
| Brightness keys dead | `brightnessctl` removed during cleanup, Hyprland binds need it | reinstalled `brightnessctl` |
| Media keys (play/next/previous) dead | `playerctl` missing, binds were there | `sudo pacman -S playerctl` |
| Brightness uneven, dead steps at the bottom | linear raw value; values < ~150 of 19200 invisible | `brightnessctl -e4 -n150`, popup with the same curve and minimum |
| OSD without blur | no layer rule for the namespace `quickshell-osd` | `hl.layer_rule` for the namespace |
| Theme picker: animation differs from the launcher | `positionViewAtIndex` jumped instead of scrolling smoothly | line removed |
| Workspace dots "merge" | two animations with different durations on top of each other, row centered | slot follows the dot directly, only expand/collapse animated, row anchored left |
| Workspaces stutter when added | Repeater rebuilt all dots | 10 fixed slots |
| Clock hover: text ahead of the box | the pill had its own animation and lagged behind the content | pill follows the content directly, text fades in once there's room |
| Blur leftover after a notification disappears | window shrank with a delay | window with fixed size + `mask: Region` |
| Theme picker: check mark on the wrong theme | `theme-switch` aborted at `pkill -9 dunst` (`set -e`) before the theme was saved | dunst lines removed, save the theme first |
| Theme picker: selection jumps on open | the mouse over an entry set the selection via `onEntered` | only on mouse movement (`onPositionChanged`) |
| Notifications looked generic | no system font installed (FreeSans) | `inter-font` + `fonts.conf` |
| Not locked after suspend | `pgrep -f lock_shell.qml` matched its own shell command line → `lock.sh` never ran | pattern `"[l]ock_shell.qml"` |
| Qylock flashes briefly before suspend | the lock screen starts slower than hyprlock | `before_sleep_cmd` turns `dpms off` first |
| `hyprctl dispatch dpms off` → Lua error | the Lua config expects Lua expressions | `hyprctl dispatch 'hl.dsp.dpms("off")'` |
| Screen never turns off after 5.5 min | same Lua syntax error in the hypridle listener | Lua syntax |
| Brightness popup when dimming | the OSD polled the brightness constantly | OSD only via `qs ipc` from the keys |
| Brightness display wrong at the bottom | binds with `-n100`, OSD calculates with 150 | `-n150` everywhere |
| Opening windows stutters (custom curves) | probably: popin scales windows including shadow/blur every frame (Intel graphics) | kept Hyprland's default animations |
| Hard edge below the bar in the wallpaper picker | the overlay respected the bar's reserved space (`exclusiveZone: 0`) | `exclusionMode: ExclusionMode.Ignore` |
| Wallpaper transition stutters slightly | awww uses 30 fps by default | `--transition-fps 60` |
| Closing the lid sometimes does nothing, unlocked afterwards | logind ignores the lid for 30 s after waking up (`HoldoffTimeoutSec`) | `HoldoffTimeoutSec=5s` in a logind drop-in |
| Launcher shows no theme icons | Qt doesn't know the icon theme without a platform theme | `qt6ct` + `QT_QPA_PLATFORMTHEME=qt6ct` |
| Pages don't load, `ping 1.1.1.1` works | `tailscaled` hung, Tailscale manages `/etc/resolv.conf` | `sudo systemctl restart tailscaled` |
| DNS broken after trying ProtonVPN | WireGuard config + resolvconf clashed with Tailscale | removed WireGuard/Proton completely, restarted `tailscaled` |
| GRUB font pixelated | WhiteSur GRUB theme with a bitmap font | theme removed (`GRUB_THEME` commented out), `grub-mkconfig -o /boot/grub/grub.cfg` |
| GRUB command can't find the theme path | variable `$T` was empty in a new shell | use the full path |
| After waking up ~1 s of hyprlock, then black until touched | `after_sleep_cmd = hyprctl dispatch dpms on` re-switched the already running screen | `after_sleep_cmd` removed (disabling PSR didn't help) |
| Laptop reboots instead of waking up | sleep mode `deep` (S3) isn't supported | stay on `s2idle` |
| `style.fg` undefined in text fields | `Text` has its own `style` property | the color object is called `pal` |
| Colors undefined in `component StatusItem` | inline components can't see the file's IDs | pass the colors in as properties |
| Bar surface breaks into triangles | `PathPolyline` starts a new subpath | outline as one `PathSvg` path |
| SDDM placeholder "Password" invisible | the Qt Basic style hides it with centered text + focus | custom placeholder text |
| Brightness popup when dimming (again) | the OSD polled `/sys/class/backlight` every 0.05 s; the IPC switch hadn't landed | `IpcHandler` + a single read when the keys call |
| Whole bar wobbles when the calendar slides out | the bar window grew on open, Hyprland briefly stretches the old content | window always at full height, only the shape is animated |
| Battery warning at every percent below 15 % | the warning was reset on the "charging" status, which flips back and forth briefly | only re-armed above 20 % |
| Notifications hang too low | `margins.top: 52` still for the old 44 px bar | 36 (28 + 8) |
| Control center unreadable over white windows | 35 % black over white = light gray | open drawers 65 % |
| Brightness slider doesn't follow the keys | value only read on open | re-read every 0.5 s while open |

## Bar appears over fullscreen after SUPER+SHIFT+Space
- Cause: the toggle hid and re-showed the bar window. Hyprland places a newly shown panel above a fullscreen window.
- Fix: the bar hides itself while the active workspace has a fullscreen window (`Hyprland.focusedWorkspace.hasFullscreen`). The toggle only sets `userHidden` now.

## Hyprland 0.56 (Lua config): old dispatch commands and an empty workspace list
- `hyprctl dispatch workspace 1` → error; with the Lua config it's `hyprctl dispatch 'hl.dsp.focus({ workspace = "1" })'`.
  This also affected clicking the workspace numbers in the bar (Hyprland.dispatch("workspace N")) → switched to Lua syntax.
- Quickshell 0.3.2 gets no workspace list at startup (`Hyprland.workspaces` empty, `focusedWorkspace` missing).
  So the overview fetches everything via `hyprctl -j activeworkspace` / `hyprctl -j clients`.

## Overview: mouse stutters / frame jumps over cards with windows
- Cause 1: the window MouseAreas caught the hover → the card didn't see the mouse. Fix: HoverHandler on the card.
- Cause 2: live capture of all windows (ScreencopyView live) costs performance. Fix: `live: false` – one image on open (like hyprexpo).

## Overview: frame doesn't match the rounding, wallpaper loads slowly
- The frame sat inside the ClippingRectangle and was clipped too → now its own layer on top (card = Item with
  clipped content + frame + number).
- The original wallpaper was decoded 9× at full size on every open → now a 640×360 thumbnail is made once with ffmpeg
  in ~/.cache/overview, instant after that (also for video wallpapers).
