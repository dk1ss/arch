# Offene Punkte

## Laptop (Klon) – wichtig
- **Duplizierte Identität**: Klon hat gleiche `/etc/machine-id` (und ggf. SSH-Host-Keys)
  wie der ursprüngliche Desktop-Quellrechner. Beheben:
  `sudo rm /etc/machine-id && sudo systemd-machine-id-setup`
  (optional Hostname ändern: `sudo hostnamectl set-hostname david-laptop`)
- **WLAN-Interface**: Bar fragt fest `wlan0` ab. Mit `ip link` prüfen, ggf. in
  `quickshell/shell.qml` anpassen.
- **dhcpcd `denyinterfaces wlp4s0`** ist veraltet (Interface heißt jetzt `wlan0`) →
  dhcpcd könnte mit iwd um WLAN konkurrieren. Auf `denyinterfaces wlan0` ändern.
- **NVIDIA-Reste prüfen**: `lspci | grep -iE 'vga|3d'` sollte nur Intel zeigen,
  `pacman -Qs nvidia` sollte leer sein, sonst die Pakete entfernen.
- **Monitor-Config** in `hyprland.lua` evtl. noch an das alte Setup angepasst, für den
  Laptop-Bildschirm prüfen/anpassen.
- **BIOS-Passwort** gesperrt (Acer, Unlock-Key angezeigt). Freischalten via Acer-Support
  oder Master-Code-Generator. Nach Reset prüft/stellt sich die Boot-Reihenfolge ggf. zurück:
  `efibootmgr -v` → Geister-Eintrag löschen, `efibootmgr -o <Linux>,<Windows>,...`
- `/boot` world-readable Warnung von `bootctl` (Sicherheit, nicht kritisch): in fstab für
  die ESP `fmask=0077,dmask=0077` setzen.

## Themes
- **Dracula/Rose Pine löschen**: Ordner + GTK-Paket entfernen, Einträge in `theme-switch`.
- **dunst-Reste**: `dunst-colors.rc` in allen Theme-Ordnern und der dunst-Eintrag in
  `matugen/config.toml` werden nicht mehr gebraucht.
- **colors.lua der Themes `dark`/`matugen`** liefert `active_border`/`inactive_border`,
  `hyprland.lua` nutzt aber evtl. `colors.primary`. Wegen `border_size = 0` unsichtbar,
  aber prüfen, ob `hyprctl reload` Fehler wirft.
- **btop-Theme für matugen** fehlt (bleibt beim letzten Theme).
- Workspace-Punkte: primary/secondary bei manchen Themes schwer unterscheidbar (bewusst gelassen).

## Quickshell
- **Benachrichtigungen**: noch kein Verlauf zum Nachschauen und kein „Nicht stören“-Modus.
- **Workspaces über 10** werden in der Bar nicht angezeigt.
- **App-Launcher** nutzt noch `>` und fette Einträge; Theme-Picker ist inzwischen auf
  Medium/Normal umgestellt – bei Bedarf angleichen.

## Kleinkram
- **Spotify stockt kurz beim Weiterspringen/Play**: passiert auch mit `playerctl` im Terminal,
  also nicht die Tasten. WirePlumber-Suspend abschalten half nicht. Vermutlich Spotify selbst
  bzw. langsames Netz (Schul-WLAN) – zuhause testen, sonst Überblenden in Spotify aktivieren.
- `~/go` (Go-Modulcache, schreibgeschützt): löschbar mit `go clean -modcache`.
- `~/.qylock-src` bewusst versteckt behalten.
- Arduino IDE (`arduino-ide-bin`) Installation abgebrochen (AUR-Git-Fehler), nicht installiert.
- Sicherheit: dein WLAN-Passwort war in einem Chat-Screenshot sichtbar – nie ins Repo,
  ggf. am Router ändern.
