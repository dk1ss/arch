# Offene Punkte

## Laptop (Klon) – wichtig
- **Duplizierte Identität**: Klon hat gleiche `/etc/machine-id` (und ggf. SSH-Host-Keys)
  wie der ursprüngliche Desktop-Quellrechner. Beheben:
  `sudo rm /etc/machine-id && sudo systemd-machine-id-setup`
  (optional Hostname ändern: `sudo hostnamectl set-hostname david-laptop`)
- **WLAN-Interface**: Bar fragt fest `wlan0` ab. Mit `ip link` prüfen, ggf. in
  `quickshell/shell.qml` anpassen. iwd-WLAN auf dem Laptop neu verbinden.
- **dhcpcd `denyinterfaces wlp4s0`** ist veraltet (Interface heißt jetzt `wlan0`) →
  dhcpcd könnte mit iwd um WLAN konkurrieren. Auf `denyinterfaces wlan0` ändern
  (Konfig wurde beim Klonen mit übernommen, also auf dem Laptop selbst prüfen).
- **Hardware aktualisiert (erledigt/prüfen)**: Laptop läuft jetzt auf Intel-CPU mit
  integrierter Intel-Iris-Grafik (vorher AMD + NVIDIA-Treiber vom Quellrechner mitkopiert).
  NVIDIA-Pakete falls noch vorhanden entfernen: `pacman -Qs nvidia` prüfen, ggf.
  `sudo pacman -Rns nvidia nvidia-utils nvidia-settings` (Paketnamen anpassen).
  Intel-Grafiktreiber sicherstellen: `pacman -Qs mesa`, `pacman -Qs intel-media-driver`.
  Check: `lspci | grep -iE 'vga|3d'` sollte jetzt "Intel" statt "NVIDIA" zeigen.
- **Monitor-Config** in `hyprland.lua` evtl. noch an das alte Setup angepasst, für den
  Laptop-Bildschirm prüfen/anpassen.
- **BIOS-Passwort** gesperrt (Acer, Unlock-Key angezeigt). Freischalten via Acer-Support
  oder Master-Code-Generator. Nach Reset prüft/stellt sich die Boot-Reihenfolge ggf. zurück:
  `efibootmgr -v` → Geister-Eintrag löschen, `efibootmgr -o <Linux>,<Windows>,...`
- `/boot` world-readable Warnung von `bootctl` (Sicherheit, nicht kritisch): in fstab für
  die ESP `fmask=0077,dmask=0077` setzen.

## Themes
- **Dracula/Rose Pine löschen**: Ordner + GTK-Paket entfernen, Einträge in `theme-switch`.
- **colors.lua der Themes `dark`/`matugen`** liefert `active_border`/`inactive_border`,
  `hyprland.lua` nutzt aber evtl. `colors.primary`. Wegen `border_size = 0` unsichtbar,
  aber prüfen, ob `hyprctl reload` Fehler wirft.
- **btop-Theme für matugen** fehlt (bleibt beim letzten Theme).
- **dunst bei `dark`/`matugen`**: im Repo an Glas-Stil angeglichen (`#00000059` /
  `#ffffff2e`); deine Systemversion kann noch die alten Werte haben.
- Workspace-Punkte: primary/secondary bei manchen Themes schwer unterscheidbar (bewusst gelassen).

## Kleinkram
- `~/go` (Go-Modulcache, schreibgeschützt): löschbar mit `go clean -modcache`.
- `~/.qylock-src` bewusst versteckt behalten.
- Arduino IDE (`arduino-ide-bin`) Installation abgebrochen (AUR-Git-Fehler), nicht installiert.
- dunst-Warnung „Progress bar corner radius clamped" ist harmlos.
- Sicherheit: dein WLAN-Passwort war in einem Chat-Screenshot sichtbar – nie ins Repo,
  ggf. am Router ändern.
