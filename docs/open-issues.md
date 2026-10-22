# Offene Punkte

## Laptop (Klon) – wichtig
- **Fingerabdruck**: EgisTec EH575 (`1c7a:0575`) wird von libfprint nicht unterstützt.
  Gelegentlich prüfen (`fprintd-list $USER`), ob sich das ändert.
- **WLAN-Interface**: Bar fragt fest `wlan0` ab. Mit `ip link` prüfen, ggf. in
  `quickshell/shell.qml` anpassen.
- **NVIDIA-Reste prüfen**: `lspci | grep -iE 'vga|3d'` sollte nur Intel zeigen,
  `pacman -Qs nvidia` sollte leer sein, sonst die Pakete entfernen.
- **Monitor-Config** in `hyprland.lua` evtl. noch an das alte Setup angepasst, für den
  Laptop-Bildschirm prüfen/anpassen.
- **BIOS-Passwort** gesperrt (Acer, Unlock-Key angezeigt). Freischalten via Acer-Support
  oder Master-Code-Generator. Nach Reset prüft/stellt sich die Boot-Reihenfolge ggf. zurück:
  `efibootmgr -v` → Geister-Eintrag löschen, `efibootmgr -o <Linux>,<Windows>,...`

## Themes
- **Dracula/Rose Pine löschen**: Ordner + GTK-Paket entfernen, Einträge in `theme-switch`.
- **colors.lua des Themes `midnight`** liefert `active_border`/`inactive_border`,
  `hyprland.lua` nutzt aber evtl. `colors.primary`. Wegen `border_size = 0` unsichtbar,
  aber prüfen, ob `hyprctl reload` Fehler wirft.
- Workspace-Punkte: primary/secondary bei manchen Themes schwer unterscheidbar (bewusst gelassen).

## Quickshell
- **README mit Screenshots** (später).
- **Workspaces über 10** werden in der Bar nicht angezeigt.

## System
- **WLAN immer wieder „soft blocked“**: systemd-rfkill stellt den gespeicherten Zustand beim
  Start wieder her. Falls es weiter passiert:
  `sudo systemctl mask systemd-rfkill.service systemd-rfkill.socket`, dann `rfkill unblock wifi`.
- **Uhrzeit nach Windows falsch** (Dual-Boot): in Windows als Admin
  `reg add "HKLM\System\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /t REG_DWORD /d 1 /f`
  und Schnellstart abschalten.
- **Datei-Dialoge (Portal) ohne Theme**: Zen/Electron-Downloads zeigen Adwaita-Icons trotz
  `hyprland-portals.conf` (`FileChooser=gtk`). Akzeptiert.
- **GTK-Theme-Namen für kanagawa/everforest prüfen**:
  `ls /usr/share/themes ~/.themes 2>/dev/null | grep -iE "kanagawa|everforest"`, sonst Rückfall WhiteSur-Dark.

## Kleinkram
- **Spotify stockt kurz beim Weiterspringen/Play**: passiert auch mit `playerctl` im Terminal,
  also nicht die Tasten. WirePlumber-Suspend abschalten half nicht. Vermutlich Spotify selbst
  bzw. langsames Netz (Schul-WLAN) – zuhause testen, sonst Überblenden in Spotify aktivieren.
- `~/go` (Go-Modulcache, schreibgeschützt): löschbar mit `go clean -modcache`.
- Arduino IDE (`arduino-ide-bin`) Installation abgebrochen (AUR-Git-Fehler), nicht installiert.
- Sicherheit: dein WLAN-Passwort war in einem Chat-Screenshot sichtbar – nie ins Repo,
  ggf. am Router ändern.

## Erledigt (September 2026)
- Neue `machine-id` für den Laptop-Klon
- dhcpcd `denyinterfaces wlan0`
- `/boot` nur noch für root lesbar (`fmask=0077,dmask=0077`)
- dunst-Reste entfernt (Theme-Dateien, matugen-Template)
- Launcher und Power-Menü an den Theme-Picker angeglichen
- Alter systemd-boot-Eintrag im UEFI entfernt
- Sperren vor dem Standby (Qylock), Power-Knopf = Standby
- Helligkeits-Popup erscheint nicht mehr beim Dimmen
- Screenshots mit satty, Tastenkürzel-Übersicht (SUPER+H), Vollbild auf SUPER+F
- Bar per SUPER+Shift+Leertaste ausblendbar
- Wallpaper-Picker im neuen Glas-Stil
- Live-Wallpaper mit mpvpaper, pausiert bei offenen Fenstern
- Split-Lock-Bremse für Steam-Spiele abgeschaltet
- Zuklappen kurz nach dem Aufwachen tat nichts → `HoldoffTimeoutSec=5s`
- matugen entfernt, `dark` → `midnight` mit WhiteSur-GTK, WhiteSur-Icons über qt6ct
- GRUB-Theme WhiteSur ausprobiert und wieder entfernt
- Neue Themes kanagawa und everforest (Oktober 2026)
- DNS-Ausfall durch hängendes tailscaled behoben, ProtonVPN/WireGuard wieder entfernt
- Wallpaper aussortiert, neue aus dharmx/walls
- Qylock entfernt, hyprlock als Lockscreen; Home-Ordner aufgeräumt (alte App-Configs, Caches, Rust/Go, Brave)
- Standby/Aufwachen mit hyprlock nach Wiki; Freeze nach dem Aufwachen und Sleep-Taste unauffällig
- Neue Bar (durchgehend, gewölbte Ecken), eigenes SDDM-Theme `glass`, Quickshell-Stil vereinheitlicht (35 % / 12 %)
- **OSD wieder einbauen** – entfernt, weil es zu verzögert erschien. Beim nächsten Mal die schnelle Variante (Trigger-Datei statt qs ipc) mit Mikrofon stumm und Caps Lock nehmen; alter Stand in ~/rice-trash-osd bzw. im Git-Verlauf.
- **OSD neu bauen** – altes entfernt (erschien zu verzögert). Beim Neubau: Tasten lösen über eine Trigger-Datei aus statt qs ipc, dazu Mikrofon stumm und Caps Lock.
