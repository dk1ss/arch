# Entscheidungen und warum

**systemd-boot statt GRUB** – war bereits installiert (UKI via mkinitcpio). Nur Reihenfolge
und Timeout angepasst. Einschränkung: systemd-boot liest nur seine eigene EFI-Partition,
deshalb werden Windows-Bootdateien in die Arch-ESP kopiert (siehe fixes.md).

**Eigene EFI-Partition für Arch auf dem Laptop** – Windows-ESP hat nur 200 MB, zu klein für
UKIs; Vollschreiben könnte Windows-Updates blockieren.

**Laptop als Klon statt Neuinstallation** – `rsync` vom externen System auf neue Partition,
danach fstab, `/etc/kernel/cmdline`, `bootctl install`, `efibootmgr`. Spart kompletten Neuaufbau.

**Quickshell statt Waybar/Rofi/Fuzzel** – ein Stil für alles (Bar + alle Picker), live
Theme-Wechsel über `colors.json` (FileView mit `watchChanges` + `onFileChanged: reload()`).
Rofi wieder entfernt (Theming-Aufwand), fuzzel nach Quickshell-Launcher entfernt.

**Glasmorphism, dunkel, farblos** – Panel-Hintergrund fest schwarz-transparent,
Theme-Farbe nur für Text/Akzente. Heller Glas-Modus / Light-Theme ausprobiert und verworfen.

**Keine Control-Center-Box** – jedes Bar-Icon öffnet direkt sein TUI (impala/bluetui/wiremix).
Merge-Effekt Bar↔Kalender verworfen (zwei Wayland-Surfaces → sichtbare Naht, Pro-Ecken-Radius
ist Tech-Preview).

**iwd + impala statt NetworkManager + nmtui** – impala ist die populärste WLAN-TUI, braucht iwd.
dhcpcd nur für Ethernet.

**dunst statt mako/swaync** – swaync-Widgets nicht gebraucht, dunst simpel + passt zum Glas-Stil.

**awww statt swww** – swww ist eingestellt, awww ist der offizielle Nachfolger.

**Wallpaper-Picker mit Thumbnail-Cache** – Originale (4K) zu langsam; Thumbs 560x840 (2x
Anzeigegröße wegen scale 1.12). Auswahl nur per `scale`, nicht width/height (sonst Ruckeln).
Skew-/Karussell-Effekt (Serpantinum, wallpaperCarousel) verworfen: nur als Teil kompletter
Fremd-Shells (DMS/Noctalia) verfügbar.

**Toggle-Wrapper** – ohne sie öffnet jeder Tastendruck eine weitere Quickshell-Instanz.

**Theme-Auswahl** – nur populäre Schemata behalten; Adwaita als GTK-Basis für `dark`/`matugen`
(Orchis getestet, verworfen). Adwaita ist Teil von GTK und nicht löschbar.

**matugen als eigenes Theme** – Farben aus Wallpaper, regeneriert automatisch beim
Wallpaper-Wechsel, solange `matugen` aktiv ist.

**Nerd-Font-Icons nur aus Font Awesome** – Material-Design-Codepoints nicht verlässlich
verifizierbar; deshalb nur 2 Lautstärke-Stufen, WLAN-Status über Deckkraft statt Icon-Wechsel.

**Bar-Layout** – links Workspaces, rechts Uhr → WLAN → BT → Lautstärke → Power,
Lautstärke-Pille mind. 75px breit (sonst verschiebt sich alles bei 100%).
