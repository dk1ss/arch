# Entscheidungen und warum

## System

**Linux nur auf dem Laptop** – Desktop und externe SSD spielen keine Rolle mehr. Laptop: Acer,
Intel-CPU mit Intel-Iris-Grafik, Dual-Boot mit Windows 11.

**Bootloader GRUB** – ursprünglich systemd-boot (UKI via mkinitcpio, Windows-Bootdateien in
die Arch-ESP kopiert, siehe fixes.md). Inzwischen bootet der Laptop über GRUB 2.14; der alte
UEFI-Eintrag „Linux Boot Manager“ (systemd-boot) wurde entfernt.

**Eigene EFI-Partition für Arch auf dem Laptop** – Windows-ESP hat nur 200 MB, zu klein für
UKIs; Vollschreiben könnte Windows-Updates blockieren.

**Laptop als Klon statt Neuinstallation** – `rsync` vom externen System auf neue Partition,
danach fstab, `/etc/kernel/cmdline`, `bootctl install`, `efibootmgr`. Spart kompletten Neuaufbau.

**iwd + impala statt NetworkManager + nmtui** – impala ist die populärste WLAN-TUI, braucht iwd.
dhcpcd nur für Ethernet.

**awww statt swww** – swww ist eingestellt, awww ist der offizielle Nachfolger.

## Quickshell

**Quickshell statt Waybar/Rofi/Fuzzel/dunst** – ein Stil für alles, live Theme-Wechsel über
`colors.json` (FileView mit `watchChanges` + `onFileChanged: reload()`).
Eigene Instanzen: Bar (`quickshell`), Lautstärke/Helligkeit-Popup (`quickshell-osd`) und
Benachrichtigungen (`quickshell-notify`) laufen dauerhaft; Launcher, Theme-Picker, Wallpaper-
Picker und Power-Menü starten per `toggle-*`-Wrapper bei Bedarf.

**Toggle-Wrapper** – ohne sie öffnet jeder Tastendruck eine weitere Quickshell-Instanz.

**Bar neu laden mit `pkill -xf quickshell`** – `pkill -x quickshell` beendet auch OSD und
Benachrichtigungen, weil alle Instanzen `quickshell` heißen.

**Glasmorphism, dunkel, farblos** – Hintergrund `Qt.rgba(0,0,0,0.35)`, Rand 1px weiß 18 %,
Radius 18, Theme-Farbe nur für Text/Akzente. Blur kommt aus Hyprland-Layer-Regeln pro
Namespace; jede neue Instanz braucht ihre eigene Regel.

**Kontrollzentrum als Schublade** – Klick auf WLAN, Bluetooth, Lautstärke oder Akku in der Bar lässt
rechts eine Schublade aus der Bar fahren (gleiche Form wie der Kalender, nur eine ist offen). Aufbau
wie bei macOS/GNOME/caelestia: Kopfzeile mit Akku, Sperren, Ausschalten; Kacheln WLAN (iwd
`Powered`), Bluetooth (Quickshell), Nicht stören (Datei `~/.local/state/dnd`, beobachtet von
quickshell-notify), Nachtlicht (`hyprsunset -t 4500`); Regler Lautstärke (Pipewire) und Helligkeit
(gleiche Kurve wie Tasten/OSD); Musik liegt im Dashboard. Pfeil in den
Kacheln öffnet impala bzw. bluetui. wiremix wird nicht mehr aus der Bar geöffnet. Bündig am rechten
Bildschirmrand (wie caelestia; `pal.ccFlush`), unten-rechts mit derselben gewölbten Ecke wie die Bar.
Power-Icon aus der Bar entfernt – Ausschalten steckt im Kontrollzentrum (wie macOS/GNOME).

## Bar

**Layout** – durchgehende Bar oben (wie die macOS-Menüleiste), unten mit nach außen gewölbten
Ecken, die in den Bildschirmrand übergehen. Links Workspaces als Zahlen, Mitte nur die Uhrzeit (Datum klappt beim Drüberfahren aus,
wie bei den meisten Hyprland-Rices; Datum + Uhr dauerhaft wirkte zu voll), rechts WLAN, Bluetooth,
Lautstärke, Akku, Power. Schalter `pal.clockRight` = true: Datum + Uhr ganz rechts wie macOS. Höhe 28 px. Vorher einzelne Inseln (Workspaces, Uhr,
Status, Power-Kreis) – wirkten in den Ecken verloren und unausgewogen.
Ecken parallel zu den Fenstern: Radius 22 = Fenster-Rundung 14 + `gaps_out` 8, gleiche
Squircle-Form (`rounding_power` 3) – überall 8 px Abstand. Fläche schwarzes Glas 35 % mit Blur (wie alle Oberflächen; 40 % kurz ausprobiert). Theme-Farbe `surface` (grau, 78 %)
probiert – hob sich von dunklen Wallpapern ab, gefiel aber nicht; dass die Bar auf sehr dunklen
Wallpapern kaum auffällt, ist gewollt. Feine Kante
unten. Das Bar-Fenster ist 50 px hoch (Streifen + Rundung), reserviert aber nur 28 px; Klicks nur auf
dem Streifen (`mask`). Alle Farben im Objekt `pal` – Grundlage für einen späteren hellen Modus.

**Workspaces bis zum höchsten benutzten** – nur benutzte anzeigen verliert die Position
(1–3 belegt + 9 aktiv sah aus wie 4). Deshalb Punkte von 1 bis zum höchsten benutzten/aktuellen,
leere dazwischen schwach. 10 feste Slots, die nur auf-/zuklappen (kein Neuaufbau → kein
Ruckeln). Dringende Workspaces pulsieren orange. Kein Scrollen zum Wechseln
(Drei-Finger-Wischen reicht).

**Glasfarbe pro Theme, überall 65 %** – Bar, Schubladen, schwebende Fenster (Launcher, Picker, Power,
Keybinds, Benachrichtigungen, OSD) und kitty nutzen dieselbe Fläche: die dunkelste Farbe des Themes
(`colors.json` → `glass`; midnight 000000, catppuccin 11111b, tokyo-night 16161e, gruvbox 1d2021,
nord 242933, kanagawa 16161d, everforest 1e2326) mit 65 %. Vorher 35 % Schwarz – über weißen Fenstern
unlesbar; Theme-Farbe `surface` (grau) gefiel nicht, die dunkelsten Töne bleiben fast schwarz.
kitty: `background_opacity 0.65` + `include glass.conf`, die `theme-switch` schreibt (SIGUSR1 lädt
offene Fenster neu). Ausnahmen mit 35 % Schwarz: Abdunklung im Wallpaper-Picker, hyprlock, SDDM.

**Offene Schubladen dunkler** – solange Dashboard oder Kontrollzentrum offen ist, wird die ganze
Fläche weich von 35 auf 65 % abgedunkelt (`pal.glassOpen`): über hellen Fenstern war weiße Schrift auf
35 % kaum lesbar. Die Bar allein bleibt luftig. Helligkeitsregler liest bei offenem Kontrollzentrum
alle 0,5 s nach, damit er Tasten und hypridle folgt.

**Dashboard fährt aus der Bar** (Klick auf die Uhr, wie caelestia) – 640 px breite Schublade unter
der Uhr: links Monatskalender (blättern per Pfeil, Mausrad, Pfeiltasten; Klick auf den Monat = heute;
heute in der Akzentfarbe), rechts Begrüßung mit Laufzeit, Wetter für Wien (Open-Meteo, ohne Konto,
alle 15 min per curl), CPU/RAM/Speicher (alle 2 s, nur solange offen) und Musik groß mit Cover,
Fortschritt und Steuerung (MPRIS). Teil der Bar-Form, gleiche Glas-Fläche, nach außen gewölbte
Übergänge; Bar-Fenster immer in voller Höhe (sonst wackelt die Bar). Esc oder Klick außerhalb schließt.
Rechtsklick auf die Uhr öffnet calcure. Aufteilung: Mitte = Infos zum Anschauen, rechts
(Kontrollzentrum) = Schalter und Regler; Musik deshalb vom Kontrollzentrum ins Dashboard verschoben.

**Datum immer sichtbar** – früher nur beim Drüberfahren; allein stehende Uhr wirkte wie ein Platzhalter.
Musikanzeige in der Mitte ausprobiert und verworfen.

**Status-Pille: Details nur beim Drüberfahren** – Netzwerkname, Bluetooth-Gerät, Lautstärke,
Akku-Prozent klappen aus. Normalzustand nur Icons. Lautstärke-Wert steht im OSD-Popup,
deshalb keine Zahl in der Bar.

**Akku selbst gezeichnet** – Umriss + Füllung nach Ladestand. Farben fest und theme-unabhängig:
grün beim Laden, orange ≤ 30 %, rot ≤ 15 %. Beim Laden „atmet“ die Füllung statt Blitz-Symbol
(Blitz war auf dem kleinen Akku zu fummelig).

**WLAN-Signalstärke aus `iwctl`-RSSI** – 0–4 Balken, Umrechnung `2 * (RSSI + 100)`.

## Icons und Schrift

**Lucide als Icon-Set (abgelöst → Material Symbols, siehe unten)** – dünne Linien passend zum gezeichneten Akku. Vorher Font Awesome
(klobig, fehlende Glyphen wie das Mute-Icon), dann Material Symbols (zu Android-Look).
SF Symbols darf auf Linux nicht verwendet werden. Lucide gibt es nicht als Arch-Paket →
`fonts/lucide.ttf` (v1.48.0) liegt im Repo; die Codepoints ändern sich zwischen Versionen,
deshalb genau diese Datei verwenden.

**Inter als Systemschrift** – über `~/.config/fontconfig/fonts.conf` als `sans-serif`.
Alle Quickshell-Oberflächen nutzen `font.family: "sans-serif"`, damit die Schrift an einer
Stelle geändert werden kann. Maple Mono NF nur noch im Terminal.

**Gleich breite Ziffern** – Inter hat proportionale Ziffern. Bei Uhr und OSD-Zahl
`font.features: { "tnum": 1 }`, Auffüllen mit Ziffern-Leerzeichen ` `.

**Schriftstärken** – Uhr fett; Hover-Texte, Suchfeld und ausgewählte Listeneinträge Medium;
normale Listeneinträge Normal.

## Popups

**OSD nur per Taste** (wie macOS und swayosd) – Lautstärke- und Helligkeitstasten rufen nach
`wpctl` bzw. `brightnessctl` `qs ipc -p ~/.config/quickshell-osd call osd volume|brightness`.
Änderungen durch Apps, wiremix oder hypridle zeigen kein Popup. Helligkeit: die Hyprland-Binds rufen nach `brightnessctl` `qs ipc -p ~/.config/quickshell-osd
call osd brightness` auf (wie bei den meisten Setups). Vorher wurde `/sys/class/backlight` alle
50 ms abgefragt – dann erschien das Popup auch beim Dimmen durch hypridle.

**Helligkeit wahrnehmungsgerecht** – `brightnessctl -e4 -n150`: gleichmäßig wirkende Schritte,
Untergrenze 150 (darunter zeigt das Panel keinen Unterschied). Das Popup rechnet mit derselben
Kurve und Untergrenze (`minRaw` muss zu `-n` passen).

**OSD bleibt unten mittig** – wie GNOME und swayosd (am häufigsten); als Schublade aus der Bar
überlegt, kein echter Gewinn, und so kommt es Kontrollzentrum und Benachrichtigungen nie in die Quere.

**Verlauf der Benachrichtigungen im Kontrollzentrum** – wie bei swaync und end-4 (rechts, wo sie
auch erscheinen). quickshell-notify schreibt jede Meldung nach `~/.local/state/notifications.json`
(neueste zuerst, höchstens 50) – auch die von „Nicht stören“ unterdrückten. Die Bar zeigt sie unter
den Reglern (4 sichtbar, Rest per Mausrad), × entfernt einen Eintrag, „Clear all“ alle. Punkt in der
Akzentfarbe vor den Status-Icons = ungelesen, verschwindet beim Öffnen. Kein „Klick öffnet App“: nach
dem Verschwinden gibt es keine Verbindung zur App mehr (wie bei swaync). Bar-Fenster fest 680 px hoch
(Platz für das größte Kontrollzentrum), damit es beim Öffnen nicht wackelt.

**Benachrichtigungen weichen dem Kontrollzentrum aus** – solange es offen ist, gleiten die Karten
356 px nach links daneben (Bar schreibt `$XDG_RUNTIME_DIR/cc-open`, quickshell-notify beobachtet es).
Das Fenster ist dafür fest breiter (ändert sich nie, sonst ruckelt es), Klicks nur auf den Karten.

**Nicht stören** – Kachel im Kontrollzentrum schreibt `~/.local/state/dnd` (1/0); quickshell-notify
beobachtet die Datei und verwirft normale Meldungen, kritische (Akku) kommen trotzdem. Kein Verlauf.

**Eigene Benachrichtigungen statt dunst** – Aufbau wie macOS (Icon, Titel + Zeit, Text),
dazu eine ablaufende Leiste in der Theme-Farbe (rot und voll bei kritischen). Kein X,
Rechtsklick schließt. Fenster fest groß mit Maske (`mask: Region`), damit beim Verschwinden
keine Blur-Reste bleiben. Karten gleiten raus und klappen zusammen.

## Themes

**Theme-Auswahl** – nur populäre Schemata mit offiziellen GTK- und btop-Themes. Das eigene
Apple-Farben-Theme heißt `midnight` (früher `dark`, dann `whitesur`) und nutzt das GTK-Theme WhiteSur-Dark statt
Adwaita (Adwaita gefiel nicht; Orchis getestet, verworfen).

**Kanagawa und Everforest dazu** – aus den Omarchy-Themes ausgesucht. Bedingung: es gibt ein
fertiges GTK-Theme (`Kanagawa-Dark`, `Everforest-Dark`), selbst gebaut wird nichts. Fehlt das
GTK-Theme, nimmt `theme-switch` WhiteSur-Dark als neutralen Rückfall.

**Cursor bleibt für alle Themes gleich** – Bibata in den Akzentfarben der Themes gebaut und
ausprobiert, gefiel in der Vorschau nicht. Bleibt beim schwarzen Bibata-Modern-Classic.

**Kein matugen mehr** – Farben aus dem Wallpaper ausprobiert und entfernt: oft kaum
unterscheidbare Farben, kein btop-/GTK-Theme dazu. Die meisten Ricer nutzen feste Schemata mit
fertigen Themes für jedes Programm.

**yazi ohne Theme-Flavors** – Flavors pro Theme (catppuccin, tokyo-night, gruvbox, nord, kanagawa,
everforest) ausprobiert, die Standardfarben gefielen besser.

**TUIs vor GTK-Programmen** – wo es geht, TUI im kitty (impala, bluetui, wiremix, calcure, yazi, btop).

**Theme-Picker ohne Suche** – bei 5–6 Themes unnötig. Gleicher Stil wie der Launcher,
schöne Namen („Tokyo Night“), startet auf dem aktiven Theme.

**`theme-switch` merkt sich das Theme zuerst** – wegen `set -euo pipefail` bricht das Script
beim ersten Fehler ab; das Merken steht deshalb vor allen Kopien.

## Leerlauf

**hypridle nach dem Wiki-Beispiel** – 5 min auf 1 % dimmen, 6 min sperren (hyprlock), 6,5 min
Bildschirm aus, 15 min Standby (Wiki: 2,5 / 5 / 5,5 – auf dem Laptop zu früh). `general`-Block wie im Wiki, aber **ohne `after_sleep_cmd`**:
das empfohlene `dpms on` nach dem Aufwachen schaltete den (schon laufenden) Bildschirm neu, danach
blieb er schwarz bis zur nächsten Eingabe. Die frühere Sonderlösung (`dpms off` vor dem Standby,
`inhibit_sleep = 3`) war nur fürs langsame Qylock nötig. Dass man hyprlock vor dem Standby kurz sieht, ist bewusst so gelassen (normal
beim Wiki-Setup). `s2idle` bleibt – aus `deep` wacht der Laptop nicht
auf (Neustart). `key_press_enables_dpms`/`mouse_move_enables_dpms` in Hyprland als Absicherung. Standby nur im Akkubetrieb: `grep -qsx 1
/sys/class/power_supply/*/online || systemctl suspend` prüft alle Stromquellen (`ACAD` und
USB-C), damit Laden per USB-C auch zählt.

**Akku-Warnung in der Bar** – Benachrichtigung bei 15 % und kritisch bei 5 %, jeweils nur
einmal; wieder scharf erst, wenn der Akku über 20 % ist.

**Power-Knopf = Standby** – wie bei Windows. `/etc/systemd/logind.conf.d/power-key.conf`:
`HandlePowerKey=suspend`, `HandlePowerKeyLongPress=poweroff` (Kopie unter `system/`).

**Lua-Config: `hyprctl dispatch` braucht Lua** – Anleitungen aus dem Netz nutzen meist die
alte Schreibweise (`hyprctl dispatch dpms off`). Bei der Lua-Config:
`hyprctl dispatch 'hl.dsp.dpms("off")'`. Optionen live testen mit `hyprctl eval '<lua>'`.

## Look & Feel (Hyprland)

**Squircle-Ecken, Schatten, Milchglas** – `rounding = 14`, `rounding_power = 3` (macOS-artige
Ecken), Schatten `range = 24`, Blur 3 Durchgänge mit `xray = false` (Bar/Popups zeigen die
Fenster dahinter verschwommen). Animationen bewusst auf dem Hyprland-Standard gelassen –
eigene Kurven (popin mit Bezier, slide) wirkten beim Öffnen von Fenstern nicht besser.

**Trackpad** – `natural_scroll`, `clickfinger_behavior` (2-Finger-Klick = Rechtsklick),
`scroll_factor = 0.5` für langsameres Scrollen. `ELECTRON_OZONE_PLATFORM_HINT=auto`,
damit Electron-Apps nativ unter Wayland laufen und pixelgenau scrollen. In Zen:
`general.smoothScroll.msdPhysics.enabled = true` für macOS-artige Scroll-Physik.

## Tastenkürzel

**Nah am Hyprland-Standard** – Grundlage ist die offizielle Beispiel-Config (SUPER+Q Terminal,
SUPER+C schließen, SUPER+V schwebend, SUPER+R Launcher). Ergänzt, wo Ricer eine klare Mehrheit
haben: SUPER+F Vollbild, Print für Screenshots. Ohne Standard frei gewählt: SUPER+H
Kürzel-Übersicht (H wie Hilfe, SUPER+/ ist auf deutscher Tastatur umständlich),
SUPER+Shift+Leertaste Bar aus/ein (wie Omarchy).

**Kürzel-Übersicht von Hand gepflegt** – `quickshell-keybinds/shell.qml` enthält eine feste
Liste; bei neuen Binds in `hyprland.lua` dort ergänzen. Texte auf Englisch wie Bar und
Benachrichtigungen.

**Kein Zwischenablage-Verlauf** – cliphist ausprobiert und wieder entfernt: dauerhafter
Hintergrundprozess, und alles Kopierte (auch Passwörter) landet auf der Festplatte.

**Kein Dropdown-Terminal, keine Workspace-Übersicht** – das Scratchpad (SUPER+S) reicht;
Übersicht bräuchte das Plugin hyprexpo, Plugins brechen oft bei Hyprland-Updates.

**Bar per Kürzel statt Auto-Hide** – Auto-Hide verworfen, weil die Bar beim Griff zu den
Browser-Tabs ständig hereinfahren würde. Ausblenden per `qs ipc call bar toggle`; nach
Neustart der Bar wieder sichtbar.

## Screenshots

**grim + slurp + satty** – `local/bin/screenshot` (`--full` für den ganzen Bildschirm):
speichert nach `~/Pictures/screenshots`, kopiert in die Zwischenablage, Benachrichtigung mit
Vorschau. Klick darauf öffnet satty (Pfeile, Text, Unschärfe, Zuschneiden), Speichern
überschreibt die Datei.

## Wallpaper-Picker

**Karussell wie bei den meisten Quickshell-Setups** – Hochformat-Karten (bewusst, zeigen einen
Ausschnitt), Auswahl größer, andere abgedunkelt, runde Ecken wie der Rest. Hintergrund
abgedunkelt und weichgezeichnet über den ganzen Bildschirm inkl. Bar
(`exclusionMode: ExclusionMode.Ignore`, Layer-Regel `glass-wallpaper`). Übergang `grow` aus der
Mitte mit 60 fps.

## Live-Wallpaper

**Bilder und Videos in einem Picker** – `~/Pictures/wallpapers` darf `.mp4/.webm/.mkv/.mov`
enthalten; Karten mit „Live“-Schild. `local/bin/set-wallpaper` setzt Bilder mit awww
(„grow“-Übergang) und Videos mit mpvpaper (ohne Ton, Endlosschleife, `hwdec=auto`). Bei Videos
liegt das erste Bild sofort als normales Wallpaper darunter (kein schwarzes Aufblitzen) und
wird unter `~/.cache/wallpaper-picker/frames/` zwischengespeichert. Video-Vorschaubilder heißen
`<name>.mp4.jpg`. Meist Standbild (Akku), Videos für zwischendurch.

**Pausieren über die Bar** – `mpvpaper -p` greift nicht, weil der Hintergrund durch Lücken und
transparente Fenster immer sichtbar bleibt. Die Bar hört auf Hyprland-Ereignisse und hält
mpvpaper per `SIGSTOP` an, sobald auf dem aktiven Workspace ein Fenster offen ist (`SIGCONT`
auf leerem Workspace). hypridle hält es zusätzlich bei ausgeschaltetem Bildschirm an.

**1080p statt 4K** – der Bildschirm hat 1080p; 4K-Videos verlängern den Start und kosten Akku.
Umwandeln: `ffmpeg -i in.mp4 -vf scale=1920:-2 -c:v libx264 -crf 20 -preset slow -an out.mp4`.

## Lockscreen

**SDDM-Theme `glass` selbst gebaut** – gleicher Aufbau wie hyprlock (weichgezeichnetes Wallpaper,
Datum, große Uhr, Glas-Passwortfeld), damit Login und Sperre wieder gleich aussehen. Dazu, was die
meisten Themes haben: Profilbild + Name, Sitzungsauswahl und Tastaturlayout unten links,
Feststelltaste-Warnung, Sleep/Restart/Shut Down unten rechts. Profilbild rund per Canvas (ohne
Shader). Bild: `/usr/share/sddm/faces/<benutzer>.face.icon` (SDDM darf nicht ins Home). Hintergrund wird beim Installieren aus dem aktuellen Wallpaper erzeugt (SDDM darf
nicht ins Home); bei Wallpaper-Wechsel `sddm/install.sh` erneut ausführen.

**hyprlock statt Qylock** – Qylock (gleiches Theme für SDDM und Lockscreen) wieder entfernt:
Design gefiel nicht mehr, und es startete langsam. hyprlock ist der Standard unter Hyprland und
sofort da. Design wie Bar/Popups: weichgezeichnetes Bildschirm-Foto, Datum über großer Uhr
(Inter), Passwortfeld als Glasfläche – bewusst theme-unabhängig. SDDM vorerst ohne Theme
(eingebautes Standard-Design); TTY-Login oder Autologin verworfen (keine Verschlüsselung).

## Spiele

**Split-Lock-Bremse aus** – der Kernel bremst Programme mit „split locks“ absichtlich aus
(sichtbar als `split_lock trap` von Steam in `dmesg`), was Ruckler in Spielen verursachen kann.
`/etc/sysctl.d/99-split-lock.conf`: `kernel.split_lock_mitigate=0` (wie auf dem Steam Deck).

## Icons, GTK, GRUB

**Icons: Papirus-Dark** (vorher WhiteSur – zu sehr macOS, z. B. Finder-Icon bei Thunar). Papirus ist unter Ricern
die häufigste Wahl (Caelestia nutzt es). Die Ordnerfarbe wechselt wie bei Caelestia mit dem Theme (`papirus-folders`
in theme-switch, ohne Passwort per /etc/sudoers.d/papirus-folders): midnight blue, catppuccin violet,
tokyo-night indigo, gruvbox paleorange, nord nordic, kanagawa bluegrey, everforest green.
GTK-Theme für `midnight`: adw-gtk3-dark (wie end-4) mit den Farben aus gtk-colors.css – neutraler GNOME-Look statt
macOS, GTK3- und GTK4-Programme sehen gleich aus. Rückfall bei fehlendem GTK-Theme ebenfalls adw-gtk3-dark. Qt-Apps und Quickshell bekommen die Icons über
`QT_QPA_PLATFORMTHEME=qt6ct`. Neuere libadwaita-Apps ignorieren GTK-Themes.

**GRUB ohne Theme** – das WhiteSur-GRUB-Theme war installiert, die Schrift wirkte aber
pixelig; Inter per `grub-mkfont` war zu viel Aufwand für etwas, das man nur beim Booten sieht.
Zurück zum Standard-Menü: `GRUB_THEME` in `/etc/default/grub` auskommentiert,
`GRUB_GFXMODE=1920x1080,auto` bleibt.

## Deckel

**`HoldoffTimeoutSec=5s`** – systemd ignoriert den Deckel standardmäßig 30 s nach Start/Aufwachen.
Kurz auf- und wieder zuklappen tat deshalb nichts (kein Standby, keine Sperre). Steht in
`/etc/systemd/logind.conf.d/power-key.conf`.

## Netzwerk und VPN

**Tailscale verwaltet `/etc/resolv.conf`** – hängt `tailscaled`, funktioniert kein DNS mehr
(Seiten laden nicht, `ping 1.1.1.1` geht aber). Dann `sudo systemctl restart tailscaled`.

**Kein ProtonVPN** – die offizielle App braucht NetworkManager und einen Schlüsselbund;
WireGuard mit Proton-Config kollidierte mit Tailscale beim DNS (resolvconf). Alles wieder
entfernt. WireGuard-Configs enthalten den privaten Schlüssel und kommen nie ins Repo.

## Bar


## Wallpaper

**Quellen** – Bilder aus dharmx/walls (dunkel, ruhig: Wasser, Nebel, Stadt bei Nacht),
Videos von moewalls. Große Bilder beim Herunterladen auf 2560 px verkleinert.


## Verlauf im Kontrollzentrum: Klick entfernt, kein ×
- Ein Klick (links oder rechts) auf einen Eintrag entfernt ihn – wie bei den Benachrichtigungs-Popups. Kein eigener ×-Knopf.
- Leerer Verlauf: kein eigenes Feld, nur „None“ rechts in der Kopfzeile.
- Offen bleibt der Inhalt oben fest; wird der Verlauf kürzer, gleitet nur die Unterkante nach oben (Listenhöhe animiert). Beim Ausfahren gleitet der Inhalt weiter mit heraus.

## Keine Benachrichtigung beim Theme-Wechsel
- Den Wechsel sieht man sofort; die meisten Ricer (auch Omarchy) wechseln still. `notify-send "Theme changed"` aus theme-switch entfernt.

## Kein TUI-Workspace, kein Systemmonitor-Kürzel
- Showcase-Layouts (btop/cava/fastfetch gekachelt) ordnen die meisten nur für Screenshots von Hand an – kein eigenes Layout.
- btop ohne Kürzel, wird über den Launcher geöffnet (SUPER+SHIFT+T wieder entfernt).
- SUPER+S / SUPER+SHIFT+S bleiben der Scratchpad „magic“ aus der Standardconfig: SUPER+SHIFT+S schiebt das Fenster in den versteckten Workspace, SUPER+S blendet ihn ein/aus, SUPER+SHIFT+Zahl holt es wieder heraus.

## fastfetch
- Häufigster unixporn-Stil: Arch-Logo links, rechts Kästen „System“ und „Hardware“ mit Nerd-Icons, Farbpunkte.
- Alles in ANSI-Blau → wechselt mit dem Theme (kitty-Farben). CPU-Name per /proc/cpuinfo gekürzt, damit nichts umbricht.


## Neovim (LazyVim): Farbschema wechselt mit dem Theme, deckender Hintergrund
- Ricer-Standard: Editor-Farben = System-Theme. `~/.config/nvim/lua/plugins/theme.lua` liest
  `~/.local/state/current-theme` und beobachtet den Ordner → offene Neovim-Fenster wechseln live.
- Schemata: midnight/tokyo-night → tokyonight-night, catppuccin → catppuccin-mocha, gruvbox (hard),
  nord (gbprod), kanagawa-wave, everforest (medium).
- Kein transparenter Hintergrund: Glas-kitty bleibt, Neovim deckend in der Theme-Farbe – beim Programmieren
  besser lesbar (häufiger Kompromiss). Rechtschreibprüfung in Markdown bleibt an (Englisch).
- gruvbox mit Standard-Kontrast: Bei „hard“ ist der Hintergrund exakt die kitty-Glasfarbe (#1d2021) –
  kitty behandelt diese Farbe wie den Standard-Hintergrund und macht sie durchsichtig.
- Keine abgerundeten Ecken für die Neovim-Fläche: Terminals zeichnen nur eckige Zellen (Padding-Trick per kitty-Fernsteuerung verworfen).

## Kontrollzentrum: Energieprofil + Updates
- Energieprofil als Dreier-Schalter (Saver / Balanced / Performance) über power-profiles-daemon
  (Quickshell `PowerProfiles`). Kein tlp – beide vertragen sich nicht.
- Updates nicht in der Bar (dort ist schon der Nachrichten-Punkt), sondern als Pille in der Kopfzeile des
  Kontrollzentrums, nur wenn welche da sind. Zählt `checkupdates` (pacman-contrib) + `yay -Qua`, 90 s nach
  dem Start und dann stündlich; Klick öffnet yay im kitty, danach wird neu gezählt.

## Animationen
- Eigener Block am Ende von hyprland.lua: Fenster ploppen mit leichtem Überschwingen auf, Workspaces
  gleiten seitlich (passt zur 3-Finger-Geste), Scratchpad gleitet von oben. Zurück: Block löschen.

## Screenshots
- Ablauf wie bei den meisten: Auswahl → Datei + Zwischenablage → Benachrichtigung (6 s) mit „Edit“ → satty.
  Bleibt so; die Meldung landet danach im Verlauf.

## Launcher (SUPER+R) und Theme-Picker (SUPER+T) als Schublade der Bar
- Wie bei Caelestia/end-4: fahren mittig unter der Uhr aus der Bar heraus, gleiche gewölbte Übergänge wie
  Dashboard und Kontrollzentrum (mittlere Schublade, Breite gleitet zwischen Dashboard 640 und Launcher 460).
- Launcher: Suchzeile + Apps (höchstens 7 Zeilen, dann scrollen). Theme-Picker: dieselbe Schublade, jede Zeile mit
  Glasfarbe und den sechs Terminal-Farben (color1–6 aus kitty-colors.conf), aktives Theme mit Haken; tippen filtert.
- Gesteuert per `qs ipc call bar launcher|theme`; `overlay` schließt vorher die Schubladen (`closeDrawers`),
  die toggle-Skripte schließen vorher offene Overlays → immer nur eins offen.
- Nur Apps, keine `/`-Befehle oder Rechner (ausprobiert, gefiel nicht).

## Overlays in einem Quickshell (schnell)
- Wie end-4/Caelestia: Wallpaper-Picker, Keybinds, Power-Menü und Übersicht laufen als
  Module in **einem** Quickshell (`~/.config/quickshell-overlays`, Autostart in hyprland.lua). Die toggle-Skripte
  rufen nur `overlay <name>` → `qs ipc … overlay toggle <name>`. Kein Programmstart pro Tastendruck mehr.
- Immer höchstens eines offen; ein anderes Kürzel schaltet direkt um. Geschlossen wird ein Modul entladen
  (LazyLoader) → beim nächsten Öffnen frisch (Suche leer, Übersicht neu, Picker beim aktuellen Wallpaper).
- Die Module sind aus den alten Einzel-Configs erzeugt (`convert.py`: ShellRoot weg, Qt.quit() → closeRequested).
  Änderungen ab jetzt in `quickshell-overlays/*.qml`; die alten Ordner `quickshell-launcher` usw. sind nur Sicherung.
- Zurück: `undo.sh` (stellt die toggle-Skripte aus `*.bak-overlays` wieder her).

## Benachrichtigungen
- Normale Meldungen höchstens 8 s sichtbar (Screenshots usw.), danach im Verlauf.
- „Über Overlays heben“ (kurz aus-/einblenden) ausprobiert – flackert, wieder entfernt.

## Power-Menü im Kontrollzentrum
- Kein eigenes Overlay mehr: Der Power-Knopf in der Kopfzeile klappt darunter eine Reihe auf
  (Sleep, Restart, Shut down, Log out) – wie bei GNOME; Sperren hat seinen eigenen Knopf daneben.
- Das Kontrollzentrum animiert seine Höhe nur beim Öffnen/Schließen; ändert sich drinnen etwas (Power-Reihe,
  Verlauf), folgt die Kante direkt – sonst jagen sich zwei Animationen und es ruckelt.
  `toggle-power` → `qs ipc call bar power` öffnet das Kontrollzentrum mit aufgeklappter Reihe.

## Zwischenablage (SUPER+V)
- cliphist wie bei den meisten: dauerhaft, bis 750 Einträge (Standard), Doppelte wandern nach oben.
  Übersichtlich durch Suchen (durchsucht alle), neueste oben, „Clear“ löscht alles. Vorschaubilder nur für die 30 neuesten Bilder.
- Dritter Modus der mittleren Schublade (wie Launcher/Theme): Suchzeile filtert, Bilder als kleine Vorschau.
  Enter/Klick legt den Eintrag in die Zwischenablage (danach Strg+V), Rechtsklick oder Entf löscht ihn.
- SUPER+V wie bei den meisten (end-4, Caelestia, Windows); Floating dafür auf SUPER+SHIFT+V.

## Bildschirmaufnahme
- gpu-screen-recorder (wie end-4/Caelestia): nimmt über die Grafikkarte auf (Intel Iris Xe, VA-API) → kaum CPU-Last.
- `~/.local/bin/record`: SUPER+Print = Bereich (slurp), SUPER+SHIFT+Print = ganzer Bildschirm; nochmal drücken
  oder Klick auf den roten Punkt in der Bar = stoppen. 60 fps, Systemton (kein Mikrofon), ~/Videos/recordings.
- Bar: roter, pulsierender Punkt mit Laufzeit rechts vor den Status-Icons (per `qs ipc call bar recStart/recStop`).
- Danach Benachrichtigung „Recording saved“ mit „Open“ (wie beim Screenshot).

## Schriften einheitlich
- Oberfläche überall Inter (Bar, Overlays, GTK 11 pt, Qt 10 pt), Monospace überall Maple Mono NF (kitty, Neovim,
  GTK/Qt-Mono, fontconfig-Alias `monospace`). Vorher: GTK Adwaita Sans/Mono, Qt-Mono = Inter, monospace = FreeMono.
- Bar: WLAN-Glyphe etwas größer (17 statt 15) und 1 px höher – wirkt sonst neben Bluetooth/Ton kleiner.

## Kein OSD
- Lautstärke-/Helligkeits-OSD (quickshell-osd) entfernt: erschien zu verzögert. Auch die schnellere Variante
  (Trigger-Datei statt qs ipc) und Mikrofon/Caps-Lock-Anzeigen ausprobiert und verworfen. Lautstärke und
  Helligkeit sieht man im Kontrollzentrum; viele Setups verzichten ebenfalls auf ein OSD.

## Oberflächen-Icons: Material Symbols Rounded
- Statt Lucide wie bei end-4 und Caelestia (unter Quickshell-Ricern am verbreitetsten). Schrift aus dem AUR:
  ttf-material-symbols-variable-git. Icons per Name (Ligatur), z. B. `text: "wifi"`, Strichstärke 400.
- Aktive Kacheln (WLAN, Bluetooth, Nicht stören, Nachtlicht) und das gewählte Energieprofil zeigen das Icon
  gefüllt (`font.variableAxes: { "FILL": 1 }`), inaktiv nur als Umriss.
- Material-Glyphen haben mehr Innenabstand → Icon-Größen ca. 25 % größer als vorher bei Lucide.
  Die WLAN-Sonderbehandlung (größer, 1 px höher) entfällt.
- App-/Ordner-Icons bleiben Papirus-Dark.

## Oberflächen-Icons: Material Symbols Rounded
- Statt Lucide wie bei end-4 und Caelestia (unter Quickshell-Ricern am verbreitetsten). Schrift aus dem AUR:
  ttf-material-symbols-variable-git. Icons per Name (Ligatur), z. B. `text: "wifi"`, Strichstärke 400.
- Aktive Kacheln (WLAN, Bluetooth, Nicht stören, Nachtlicht) und das gewählte Energieprofil zeigen das Icon
  gefüllt (`font.variableAxes: { "FILL": 1 }`), inaktiv nur als Umriss.
- Material-Glyphen haben mehr Innenabstand → Icon-Größen ca. 25 % größer als vorher bei Lucide.
  Die WLAN-Sonderbehandlung (größer, 1 px höher) entfällt.
- App-/Ordner-Icons bleiben Papirus-Dark.

## Lockscreen: Song mit Cover
- hyprlock zeigt unten mittig Cover, Titel und Künstler (über `playerctl`), unsichtbar wenn nichts läuft – so wie die meisten hyprlock-Rices.
- Hilfsskript `~/.local/bin/lock-media` (title | artist | cover). Online-Cover werden in `~/.cache/lock-media/` gespeichert.
- Damit das Cover beim Sperren sofort da ist: Das Skript merkt sich das aktuelle Cover als `current`, hyprlock lädt diese Datei direkt,
  und hypridle holt das Cover vor dem Sperren (`timeout 1`, damit Sperren nie hängt).

## SDDM: eigenes Theme "glass" nachgezogen
- Gleicher Aufbau wie hyprlock (Uhr, Datum, Passwortfeld), jetzt ohne Tabellenziffern (wie die Bar).
- Sleep / Restart / Shut Down mit Material-Icons wie in der Power-Reihe des Kontrollzentrums
  (Material Symbols liegt systemweit unter /usr/share/fonts, darum sieht SDDM sie).
- Hintergrund = aktuelles Wallpaper, weichgezeichnet und abgedunkelt wie hyprlock: `set-wallpaper` schreibt
  `/usr/share/sddm/themes/glass/background.jpg` per ffmpeg (bei Videos das erste Bild).
  Die Datei gehört root:david mit 664 → kein sudo und keine sudoers-Regel nötig.
- Neuinstallation: nach dem Kopieren des Themes einmal
  `sudo chown root:david …/background.jpg && sudo chmod 664 …/background.jpg`
