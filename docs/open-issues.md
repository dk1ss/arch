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
- **Icon-Theme auswählen**: MoreWaita (GNOME-Stil, plastisch) oder Colloid (flach, modern).
  WhiteSur verworfen (zu sehr 1:1 macOS). Für Qt/Quickshell zusätzlich qt6ct nötig.
- **Dracula/Rose Pine löschen**: Ordner + GTK-Paket entfernen, Einträge in `theme-switch`.
- **colors.lua der Themes `dark`/`matugen`** liefert `active_border`/`inactive_border`,
  `hyprland.lua` nutzt aber evtl. `colors.primary`. Wegen `border_size = 0` unsichtbar,
  aber prüfen, ob `hyprctl reload` Fehler wirft.
- **btop-Theme für matugen** fehlt (bleibt beim letzten Theme).
- Workspace-Punkte: primary/secondary bei manchen Themes schwer unterscheidbar (bewusst gelassen).

## Quickshell
- **Zuklappen sperrt nicht immer**: manchmal Standby + Qylock, manchmal passiert nichts und
  der Laptop ist danach entsperrt. Verdacht: hängender Qylock-Prozess, sodass
  `pgrep -f "[l]ock_shell.qml"` „schon gesperrt“ meldet. Prüfen mit `pgrep -af lock_shell.qml`
  im entsperrten Zustand, sonst `journalctl` und `systemd-inhibit --list`.
- **Kurzer Freeze nach dem Aufwachen** (~2 s): s2idle aktiv. Test offen, ob die Tastatur sofort
  reagiert (dann Touchpad/I²C) oder alles hängt (dann Qylock).
- **Kontrollzentrum** (nächstes Projekt): Klick auf die Status-Pille → WLAN, Bluetooth,
  Regler für Lautstärke/Helligkeit, Medien, Mitteilungs-Verlauf und „Nicht stören“.
- **README mit Screenshots** (später).
- **Workspaces über 10** werden in der Bar nicht angezeigt.

## Kleinkram
- **Spotify stockt kurz beim Weiterspringen/Play**: passiert auch mit `playerctl` im Terminal,
  also nicht die Tasten. WirePlumber-Suspend abschalten half nicht. Vermutlich Spotify selbst
  bzw. langsames Netz (Schul-WLAN) – zuhause testen, sonst Überblenden in Spotify aktivieren.
- `~/go` (Go-Modulcache, schreibgeschützt): löschbar mit `go clean -modcache`.
- `~/.qylock-src` bewusst versteckt behalten.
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
