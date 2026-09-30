# Entscheidungen und warum

## System

**Linux nur auf dem Laptop** – Desktop und externe SSD spielen keine Rolle mehr. Laptop: Acer,
Intel-CPU mit Intel-Iris-Grafik, Dual-Boot mit Windows 11.

**Bootloader** – ursprünglich systemd-boot (UKI via mkinitcpio, Windows-Bootdateien in die
Arch-ESP kopiert, siehe fixes.md). `bootctl status` zeigt inzwischen GRUB 2.14 als aktiven
Bootloader – noch offen, welcher bleibt (siehe open-issues.md).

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

**Keine Control-Center-Box (bisher)** – jedes Bar-Icon öffnet direkt sein TUI (impala/bluetui/wiremix).

## Bar

**Layout** – links Workspaces, Mitte Uhr, rechts eine Status-Pille (WLAN, Bluetooth,
Lautstärke, Akku) plus Power als eigener Kreis (Aktion statt Status).

**Workspaces bis zum höchsten benutzten** – nur benutzte anzeigen verliert die Position
(1–3 belegt + 9 aktiv sah aus wie 4). Deshalb Punkte von 1 bis zum höchsten benutzten/aktuellen,
leere dazwischen schwach. 10 feste Slots, die nur auf-/zuklappen (kein Neuaufbau → kein
Ruckeln). Dringende Workspaces pulsieren orange. Kein Scrollen zum Wechseln
(Drei-Finger-Wischen reicht).

**Uhr mit Datum beim Drüberfahren** – Musikanzeige in der Mitte ausprobiert und verworfen.

**Status-Pille: Details nur beim Drüberfahren** – Netzwerkname, Bluetooth-Gerät, Lautstärke,
Akku-Prozent klappen aus. Normalzustand nur Icons. Lautstärke-Wert steht im OSD-Popup,
deshalb keine Zahl in der Bar.

**Akku selbst gezeichnet** – Umriss + Füllung nach Ladestand. Farben fest und theme-unabhängig:
grün beim Laden, orange ≤ 30 %, rot ≤ 15 %. Beim Laden „atmet“ die Füllung statt Blitz-Symbol
(Blitz war auf dem kleinen Akku zu fummelig).

**WLAN-Signalstärke aus `iwctl`-RSSI** – 0–4 Balken, Umrechnung `2 * (RSSI + 100)`.

## Icons und Schrift

**Lucide als Icon-Set** – dünne Linien passend zum gezeichneten Akku. Vorher Font Awesome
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

**OSD passiv statt eigener Tasten** – die Laptop-Tasten funktionieren über die Hyprland-Binds
mit `wpctl`/`brightnessctl`. Das Popup belegt nichts selbst, sondern reagiert auf
Pipewire-Änderungen und fragt die Helligkeit alle 50 ms aus `/sys/class/backlight` ab.

**Helligkeit wahrnehmungsgerecht** – `brightnessctl -e4 -n150`: gleichmäßig wirkende Schritte,
Untergrenze 150 (darunter zeigt das Panel keinen Unterschied). Das Popup rechnet mit derselben
Kurve und Untergrenze (`minRaw` muss zu `-n` passen).

**Eigene Benachrichtigungen statt dunst** – Aufbau wie macOS (Icon, Titel + Zeit, Text),
dazu eine ablaufende Leiste in der Theme-Farbe (rot und voll bei kritischen). Kein X,
Rechtsklick schließt. Fenster fest groß mit Maske (`mask: Region`), damit beim Verschwinden
keine Blur-Reste bleiben. Karten gleiten raus und klappen zusammen.

## Themes

**Theme-Auswahl** – nur populäre Schemata behalten; Adwaita als GTK-Basis für `dark`/`matugen`
(Orchis getestet, verworfen). Adwaita ist Teil von GTK und nicht löschbar.

**matugen als eigenes Theme** – Farben aus Wallpaper, regeneriert automatisch beim
Wallpaper-Wechsel, solange `matugen` aktiv ist.

**Theme-Picker ohne Suche** – bei 5–6 Themes unnötig. Gleicher Stil wie der Launcher,
schöne Namen („Tokyo Night“), startet auf dem aktiven Theme.

**`theme-switch` merkt sich das Theme zuerst** – wegen `set -euo pipefail` bricht das Script
beim ersten Fehler ab; das Merken steht deshalb vor allen Kopien.

## Leerlauf

**hypridle nach dem Wiki-Beispiel** – 2,5 min dimmen, 5 min sperren (Qylock), 5,5 min
Bildschirm aus, 15 min Standby. Standby nur im Akkubetrieb: `grep -qsx 1
/sys/class/power_supply/*/online || systemctl suspend` prüft alle Stromquellen (`ACAD` und
USB-C), damit Laden per USB-C auch zählt.

**Akku-Warnung in der Bar** – Benachrichtigung bei 15 % und kritisch bei 5 %, jeweils nur
einmal pro Entladung.
