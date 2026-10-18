# Gelöste Probleme

| Problem | Ursache | Lösung |
|---|---|---|
| Bar übernimmt Theme nicht live | `FileView` ohne Reload | `watchChanges: true` + `onFileChanged: reload()` |
| Rofi: `colors.rasi` nicht gefunden | `@import` relativ zum CWD | absoluter Pfad (Rofi später entfernt) |
| Rofi: beige Zeilen/Schrift | spezifischere Selektoren (`element normal.normal`, `alternate.normal`, `selected.normal`) | alle explizit gesetzt, per `rofi -dump-theme` gefunden |
| fuzzel startet nicht | `radius=20include=…` zusammengeklebt | Zeilenumbruch |
| Wallpaper ändert sich nicht | `swww` nicht installiert/eingestellt | `awww` + Symlinks, später direkt `awww img` |
| Wallpaper nach Reboot weg | Autostart setzte festes Bild | State-Datei `~/.local/state/current-wallpaper` |
| Picker setzt Wallpaper nicht | `Process` stirbt mit `Qt.quit()` | `Quickshell.execDetached` |
| Picker lädt langsam / unscharf | 4K-Originale / zu kleine Thumbs | Thumb-Cache 560x840 |
| Picker ruckelt / „zoomt“ | width/height-Animation, Bild skaliert mit | nur `scale`-Animation |
| Keybind-Scripts tun nichts | Hyprland-Exec liest kein `~/.local/bin` im PATH | volle Pfade |
| Print tut nichts | Pipe an gelöschtes `swappy` | eigene `screenshot-*`-Scripts |
| WLAN-Icon flackert | Status vor jeder Abfrage auf „getrennt“ gesetzt | `StdioCollector`, atomares Setzen |
| Zwei Launcher auf SUPER+R | doppelte `hl.bind`-Zeile ohne Umbruch | Zeile entfernt |
| Mehrfach-Öffnen der Picker | jeder Aufruf = neue Instanz | `toggle-*`-Wrapper |
| Power-Menü: Pfeiltasten tot | `ReferenceError: actions` | `root.actions` |
| Theme-Picker öffnet fuzzel | `theme-switch` ignorierte Argument | `$1` auswerten |
| swaync startet nicht | verwaister mako-Prozess hielt DBus-Namen | `pkill mako` |
| dunst-Transparenz wirkungslos | `transparency` nur X11 | Alpha im Farbwert `#RRGGBBAA` (dunst später entfernt) |
| dunst-Trennlinie | `separator_height` | `gap_size = 10` (dunst später entfernt) |
| SDDM: virtuelle Tastatur | `GreeterEnvironment=QT_IM_MODULE=qtvirtualkeyboard` | Zeile gelöscht, `InputMethod=` leer |
| GTK-Apps plötzlich hell | ungültiger Name `Adwaita:dark` | `Adwaita` + `prefer-dark` separat |
| Orchis greift nicht | zweite `GTK_NAME=`-Zeile überschrieb Wert | Duplikat gelöscht |
| matugen hängt | interaktive Farbauswahl | `--source-color-index 0` |
| matugen setzt GTK nicht | Zweig endete vor GTK-Code | GTK-Setzen im matugen-Zweig |
| Kitty-Auswahl gelb | kein `selection_*` gesetzt | `selection_background/foreground` pro Theme |
| systemd-boot zeigt kein Windows | liest nur eigene ESP | `EFI/Microsoft` in Arch-ESP kopiert |
| Boot direkt in Windows | Windows vor Linux in BootOrder | `efibootmgr -o` |
| Doppelter Windows-Eintrag (Laptop) | Firmware legt Eintrag für kopierte `bootmgfw.efi` an | `efibootmgr -b XXXX -B` |
| Laptop-Klon bootet nicht korrekt | alte PARTUUID + `subvol=@` in cmdline, neue Partition ohne Subvolume | cmdline angepasst, `mkinitcpio -P` |
| AUR/Mirror-Fehler (404 .sig) | fehlerhafter Mirror | `pacman -Syy` / reflector |
| SUPER+L → schwarzer Screen statt Qylock | `themes_link`-Symlink zeigte auf `qylock-src` statt `.qylock-src` (Punkt fehlte) | Symlink neu gesetzt: `ln -s ~/.qylock-src/themes ~/.local/share/quickshell-lockscreen/themes_link` |
| `git diff` bricht ab | Pager `less` fehlt | `sudo pacman -S less` |
| Kein Ton, nur „Dummy Output“ | Intel-Audio braucht SOF-Firmware (nach Wechsel auf Intel) | `sof-firmware` + `alsa-ucm-conf`, Neustart |
| Kein Akku in der Bar | UPower-Dienst fehlte | `sudo pacman -S upower`, `systemctl enable --now upower` |
| Mute-Icon zeigt kaputtes Zeichen | Font-Awesome-Glyphe `` fehlt in Maple Mono | Icon abdunkeln statt tauschen, später Lucide `volume-x` |
| Bar-Elemente verschieben sich bei Lautstärke/Akku | Breite hing an Zahl und Icon | feste Breite für Icon, Ziffern aufgefüllt, später `tnum` |
| `quickshell: undefined symbol … Qt_6_PRIVATE_API` | Quickshell gegen ältere Qt-Version gebaut (nach Qt-Update/Steam-Installation) | Quickshell neu bauen/installieren |
| OSD-Popup plötzlich weg | `pkill -x quickshell` beendete alle Instanzen | Bar mit `pkill -xf quickshell` neu laden |
| Helligkeitstasten tot | `brightnessctl` beim Aufräumen entfernt, Hyprland-Binds brauchen es | `brightnessctl` wieder installiert |
| Medientasten (Play/Weiter/Zurück) tot | `playerctl` fehlte, Binds waren da | `sudo pacman -S playerctl` |
| Helligkeit ungleichmäßig, unten tote Schritte | linearer Rohwert; Werte < ~150 von 19200 unsichtbar | `brightnessctl -e4 -n150`, Popup mit gleicher Kurve und Untergrenze |
| OSD ohne Blur | keine Layer-Regel für Namespace `quickshell-osd` | `hl.layer_rule` für den Namespace |
| Theme-Picker: Animation anders als Launcher | `positionViewAtIndex` sprang hart statt weich zu scrollen | Zeile entfernt |
| Workspace-Punkte „verschmelzen“ | zwei Animationen mit unterschiedlicher Dauer übereinander, Reihe zentriert | Slot folgt Punkt direkt, nur Auf-/Zuklappen animiert, Reihe links verankert |
| Workspaces ruckeln beim Hinzufügen | Repeater baute alle Punkte neu auf | 10 feste Slots |
| Uhr-Hover: Text vor der Box | Pille hatte eigene Animation und lief dem Inhalt hinterher | Pille folgt Inhalt direkt, Text blendet nach Platz ein |
| Blur-Rest nach verschwundener Benachrichtigung | Fenster wurde verzögert kleiner | Fenster fest groß + `mask: Region` |
| Theme-Picker: Häkchen beim falschen Theme | `theme-switch` brach bei `pkill -9 dunst` ab (`set -e`), bevor das Theme gespeichert wurde | dunst-Zeilen raus, Theme zuerst speichern |
| Theme-Picker: Auswahl springt beim Öffnen | Maus über einem Eintrag setzte Auswahl per `onEntered` | nur bei Mausbewegung (`onPositionChanged`) |
| Benachrichtigungen wirkten generisch | keine Systemschrift installiert (FreeSans) | `inter-font` + `fonts.conf` |
| Nach Standby nicht gesperrt | `pgrep -f lock_shell.qml` fand die eigene Shell-Befehlszeile → `lock.sh` lief nie | Muster `"[l]ock_shell.qml"` |
| Qylock blitzt vor dem Standby kurz auf | Lockscreen startet langsamer als hyprlock | `before_sleep_cmd` schaltet vorher `dpms off` |
| `hyprctl dispatch dpms off` → Lua-Fehler | Lua-Config erwartet Lua-Ausdrücke | `hyprctl dispatch 'hl.dsp.dpms("off")'` |
| Bildschirm geht nach 5,5 min nie aus | gleicher Lua-Syntaxfehler im hypridle-Listener | Lua-Schreibweise |
| Helligkeits-Popup beim Dimmen | OSD fragte Helligkeit dauerhaft ab | OSD nur noch per `qs ipc` von den Tasten |
| Helligkeitsanzeige stimmte unten nicht | Binds mit `-n100`, OSD rechnet mit 150 | überall `-n150` |
| Fenster öffnen ruckelt (eigene Kurven) | vermutlich: popin skaliert Fenster samt Schatten/Blur pro Frame (Intel-Grafik) | Hyprland-Standard-Animationen belassen |
| Harte Kante unter der Bar beim Wallpaper-Picker | Overlay respektierte den reservierten Platz der Bar (`exclusiveZone: 0`) | `exclusionMode: ExclusionMode.Ignore` |
| Wallpaper-Übergang ruckelt leicht | awww nutzt standardmäßig 30 fps | `--transition-fps 60` |
| Zuklappen tut manchmal nichts, danach entsperrt | logind ignoriert den Deckel 30 s nach dem Aufwachen (`HoldoffTimeoutSec`) | `HoldoffTimeoutSec=5s` im logind-Drop-in |
| Launcher zeigt keine Theme-Icons | Qt kennt das Icon-Theme ohne Platform-Theme nicht | `qt6ct` + `QT_QPA_PLATFORMTHEME=qt6ct` |
| Seiten laden nicht, `ping 1.1.1.1` geht | `tailscaled` hing, Tailscale verwaltet `/etc/resolv.conf` | `sudo systemctl restart tailscaled` |
| DNS kaputt nach ProtonVPN-Versuch | WireGuard-Config + resolvconf kollidierte mit Tailscale | WireGuard/Proton komplett entfernt, `tailscaled` neu gestartet |
| GRUB-Schrift pixelig | WhiteSur-GRUB-Theme mit Bitmap-Schrift | Theme entfernt (`GRUB_THEME` auskommentiert), `grub-mkconfig -o /boot/grub/grub.cfg` |
| GRUB-Befehl findet Theme-Pfad nicht | Variable `$T` war in einer neuen Shell leer | vollen Pfad verwenden |
| Nach dem Aufwachen ~1 s hyprlock, dann schwarz, erst nach Berühren wieder da | `after_sleep_cmd = hyprctl dispatch dpms on` schaltete den schon laufenden Bildschirm neu | `after_sleep_cmd` entfernt (PSR abschalten half nicht) |
| Laptop startet neu statt aufzuwachen | Schlafmodus `deep` (S3) wird nicht unterstützt | bei `s2idle` bleiben |
| `style.fg` in Textfeldern undefiniert | `Text` hat eine eigene Eigenschaft `style` | Farb-Objekt heißt `pal` |
| Farben in `component StatusItem` undefiniert | Inline-Komponenten sehen die IDs der Datei nicht | Farben als Eigenschaften hineingeben |
| Bar-Fläche zerfällt in Dreiecke | `PathPolyline` beginnt einen neuen Teilpfad | Umriss als ein `PathSvg`-Pfad |
| SDDM-Platzhalter „Password“ unsichtbar | Qt-Basic-Stil blendet ihn bei zentriertem Text + Fokus aus | eigener Platzhalter-Text |
| Helligkeits-Popup beim Dimmen (wieder) | OSD fragte `/sys/class/backlight` alle 0,05 s ab; IPC-Umstellung war nicht angekommen | `IpcHandler` + einmaliges Auslesen auf Zuruf der Tasten |
| Ganze Bar wackelt beim Ausfahren des Kalenders | Bar-Fenster wurde beim Öffnen größer, Hyprland streckt den alten Inhalt kurz | Fenster immer in voller Höhe, nur die Form wird animiert |
| Akku-Warnung bei jedem Prozent unter 15 % | Warnung wurde beim Status „lädt“ zurückgesetzt, der Status springt kurz hin und her | erst ab 20 % wieder scharf |
| Benachrichtigungen hängen zu tief | `margins.top: 52` noch für die alte 44-px-Bar | 36 (28 + 8) |
| Kontrollzentrum über weißen Fenstern unlesbar | 35 % Schwarz über Weiß = Hellgrau | offene Schubladen 65 % |
| Helligkeitsregler folgt den Tasten nicht | Wert nur beim Öffnen gelesen | alle 0,5 s nachlesen, solange offen |

## Bar erscheint über Vollbild nach SUPER+SHIFT+Leertaste
- Ursache: Der Toggle hat das Bar-Fenster aus- und wieder eingeblendet. Ein neu eingeblendetes Panel legt Hyprland über ein Vollbildfenster.
- Fix: Die Bar blendet sich selbst aus, solange auf dem aktiven Workspace ein Fenster im Vollbild ist (`Hyprland.focusedWorkspace.hasFullscreen`). Der Toggle setzt nur noch `userHidden`.

## Hyprland 0.56 (Lua-Config): alte Dispatch-Befehle und leere Workspace-Liste
- `hyprctl dispatch workspace 1` → Fehler; mit Lua-Config heißt es `hyprctl dispatch 'hl.dsp.focus({ workspace = "1" })'`.
  Betraf auch den Klick auf die Workspace-Nummern in der Bar (Hyprland.dispatch("workspace N")) → auf Lua-Schreibweise umgestellt.
- Quickshell 0.3.2 bekommt beim Start keine Workspace-Liste (`Hyprland.workspaces` leer, `focusedWorkspace` fehlt).
  Die Übersicht holt deshalb alles per `hyprctl -j activeworkspace` / `hyprctl -j clients`.

## Übersicht: Maus ruckelt / Rahmen springt über Karten mit Fenstern
- Ursache 1: Die Fenster-MouseAreas haben das Hover abgefangen → Karte bekam die Maus nicht mit. Fix: HoverHandler auf der Karte.
- Ursache 2: Live-Aufnahme aller Fenster (ScreencopyView live) kostet Leistung. Fix: `live: false` – ein Bild beim Öffnen (wie hyprexpo).

## Übersicht: Rahmen passt nicht zur Rundung, Wallpaper lädt langsam
- Rahmen lag im ClippingRectangle und wurde mit abgeschnitten → jetzt eigene Ebene darüber (Karte = Item mit
  abgeschnittenem Inhalt + Rahmen + Nummer).
- Das Original-Wallpaper wurde bei jedem Öffnen 9× groß dekodiert → einmal ein 640×360-Vorschaubild per ffmpeg
  in ~/.cache/overview, danach sofort da (auch für Video-Wallpaper).
