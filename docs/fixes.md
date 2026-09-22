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
| dunst-Transparenz wirkungslos | `transparency` nur X11 | Alpha im Farbwert `#RRGGBBAA` |
| dunst-Trennlinie | `separator_height` | `gap_size = 10` |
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
