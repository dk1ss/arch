import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Shapes
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Widgets

// Durchgehende Bar oben, Glas, nach außen gewölbte Ecken.
// Alle Farben der Bar stehen in "pal" – ein heller Modus muss später nur dort ansetzen.
ShellRoot {

    // Ein Eintrag rechts: Icon, beim Drüberfahren klappt ein Text aus.
    component StatusItem: Item {
        id: item
        property string icon: ""
        property string label: ""
        // optisch angleichen: manche Material-Glyphen wirken bei gleicher Größe kleiner (z. B. WLAN)
        property int iconSize: 16   // passend zur 13-px-Schrift der Uhr
        property real iconShift: 0
        property bool dimmed: false
        // Inline-Komponenten sehen die IDs der Datei nicht – Farben kommen von außen
        property color fg: "white"
        property color hoverColor: Qt.rgba(1, 1, 1, 0.10)
        signal clicked()

        readonly property bool hovered: mouse.containsMouse
        height: 28
        clip: true
        width: 24 + (hovered && label !== "" ? labelText.width + 6 : 0)
        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 3
            anchors.bottomMargin: 3
            radius: 8
            color: item.hoverColor
            opacity: item.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }

        Text {
            x: 0
            width: 24
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: item.iconShift
            horizontalAlignment: Text.AlignHCenter
            text: item.icon
            font.family: "Material Symbols Rounded"
            // Überall gleich: Linien-Icons, kräftig (wght 500)
            font.variableAxes: ({ "FILL": 0, "wght": 500 })
            renderType: Text.NativeRendering   // sonst Löcher in überlappenden Formen (Lautsprecher)
            font.pixelSize: item.iconSize
            color: item.fg
            opacity: item.dimmed ? 0.45 : 1.0
        }

        Text {
            id: labelText
            x: 24
            width: Math.min(implicitWidth, 130)
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
            text: item.label
            font.family: "sans-serif"
            font.pixelSize: 12
            font.weight: Font.Medium
            color: item.fg
            opacity: item.hovered ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: item.clicked()
        }
    }


    // --- Bausteine fürs Kontrollzentrum (Farben kommen von außen, Inline-Komponenten sehen keine IDs) ---

    // Schnellschalter-Kachel: Klick schaltet, Pfeil rechts öffnet Details (optional)
    component CcTile: Rectangle {
        id: tile
        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property bool active: false
        property bool hasMore: false
        property color fg: "white"
        property color accent: "#0a84ff"
        signal clicked()
        signal more()
        height: 56
        radius: 14
        color: tileArea.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.07)
        Behavior on color { ColorAnimation { duration: 120 } }

        MouseArea { id: tileArea; anchors.fill: parent; hoverEnabled: true; onClicked: tile.clicked() }

        Rectangle {
            id: iconCircle
            x: 9
            anchors.verticalCenter: parent.verticalCenter
            width: 30; height: 30; radius: 15
            color: tile.active ? tile.accent : Qt.rgba(1, 1, 1, 0.12)
            Behavior on color { ColorAnimation { duration: 150 } }
            Text {
                anchors.centerIn: parent
                text: tile.icon
                font.family: "Material Symbols Rounded"
                font.variableAxes: ({ "FILL": 0, "wght": 500 })
                renderType: Text.NativeRendering
                font.pixelSize: 20
                color: tile.active && tile.accent.hslLightness > 0.65 ? "#1c1c1e" : "white"
            }
        }
        Column {
            anchors.left: iconCircle.right
            anchors.leftMargin: 9
            anchors.right: moreBtn.visible ? moreBtn.left : parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                width: parent.width
                text: tile.title
                elide: Text.ElideRight
                color: tile.fg
                font.family: "sans-serif"
                font.pixelSize: 13
                font.weight: Font.Medium
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: tile.subtitle
                elide: Text.ElideRight
                color: Qt.rgba(tile.fg.r, tile.fg.g, tile.fg.b, 0.55)
                font.family: "sans-serif"
                font.pixelSize: 11
            }
        }
        // Pfeil: Details (impala / bluetui)
        Rectangle {
            id: moreBtn
            visible: tile.hasMore
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            width: 20; height: 36; radius: 8
            color: moreArea.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent"
            Text {
                anchors.centerIn: parent
                text: "chevron_right"   // Material Symbols: chevron-right
                font.family: "Material Symbols Rounded"
                font.variableAxes: ({ "FILL": 0, "wght": 500 })
                renderType: Text.NativeRendering
                font.pixelSize: 18
                color: Qt.rgba(tile.fg.r, tile.fg.g, tile.fg.b, 0.6)
            }
            MouseArea { id: moreArea; anchors.fill: parent; hoverEnabled: true; onClicked: tile.more() }
        }
    }

    // Regler: Icon links, Leiste mit Knopf; Ziehen oder Klicken setzt den Wert, Mausrad in 5-%-Schritten
    component CcSlider: Rectangle {
        id: sl
        property string icon: ""
        property real value: 0          // 0..1
        property color fg: "white"
        property color accent: "#0a84ff"
        signal moved(real v)
        signal iconClicked()
        height: 40
        radius: 14
        color: Qt.rgba(1, 1, 1, 0.07)

        Text {
            id: slIcon
            x: 12
            width: 20
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: sl.icon
            font.family: "Material Symbols Rounded"
            font.variableAxes: ({ "FILL": 0, "wght": 500 })
            renderType: Text.NativeRendering
            font.pixelSize: 20
            color: sl.fg
            MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: sl.iconClicked() }
        }
        Item {
            id: track
            anchors.left: slIcon.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            height: 20

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 6; radius: 3
                color: Qt.rgba(1, 1, 1, 0.15)
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(6, parent.width * Math.max(0, Math.min(1, sl.value))); height: 6; radius: 3
                color: sl.accent
            }
            Rectangle {
                x: parent.width * Math.max(0, Math.min(1, sl.value)) - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: 14; height: 14; radius: 7
                color: "white"
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -8
                function set(mx) { sl.moved(Math.max(0, Math.min(1, (mx - 8) / track.width))) }
                onPressed: (m) => set(m.x)
                onPositionChanged: (m) => { if (pressed) set(m.x) }
                onWheel: (w) => sl.moved(Math.max(0, Math.min(1, sl.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
            }
        }
    }

    // --- Farben und Maße an einer Stelle ---
    QtObject {
        id: pal
        readonly property color fg: "#" + adapter.textColor          // Schrift und Icons
        readonly property color fgDim: Qt.rgba(fg.r, fg.g, fg.b, 0.55) // belegte Workspaces
        readonly property color accent: "#" + adapter.primary            // Theme-Akzent (heute im Kalender)
        readonly property color fgFaint: Qt.rgba(fg.r, fg.g, fg.b, 0.25) // leere Workspaces
        // Fläche: schwarzes Glas mit Blur (Theme-Farbe `surface` ausprobiert – grau gefiel nicht)
        // Glasfarbe kommt vom Theme (colors.json "glass": dunkelste Farbe der Palette, whitesur = Schwarz)
        readonly property color glassBase: "#" + adapter.glass
        readonly property color glass: Qt.rgba(glassBase.r, glassBase.g, glassBase.b, 0.65)
        readonly property real glassOpen: 0.65                     // Deckkraft bei offener Schublade
        readonly property color line: Qt.rgba(1, 1, 1, 0.10)         // feine Kante unten
        readonly property color hover: Qt.rgba(1, 1, 1, 0.10)        // Hover-Fläche
        readonly property color active: Qt.rgba(1, 1, 1, 0.18)       // aktiver Workspace
        readonly property int height: 28                              // Höhe des Streifens
        // Gewölbte Ecken parallel zu den Fenstern: Fenster-Rundung (14) + Abstand (gaps_out 8),
        // gleiche Squircle-Form wie Hyprland (rounding_power 3)
        readonly property int radius: 22
        readonly property real roundingPower: 3
        // Uhr: true = rechts neben den Status-Icons (wie macOS), false = nur Uhrzeit in der Mitte
        readonly property bool clockRight: false
        // Kontrollzentrum bündig am rechten Bildschirmrand (true) oder mit Abstand (false)
        readonly property bool ccFlush: true
    }

    FileView {
        id: colorFile
        path: Qt.resolvedUrl(Quickshell.env("HOME") + "/.config/quickshell/colors.json")
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: adapter
            property string glass: "000000"
            property string textColor: "e2e2e2"
            property string primary: "ffffff"
            property string secondary: "c6c6c6"
        }
    }

    PanelWindow {
        id: bar
        anchors.top: true
        anchors.left: true
        anchors.right: true
        // Fenster ist um die Ecken-Rundung höher, reserviert wird nur der Streifen
        // Fenster ist immer so hoch wie Streifen + ausgefahrener Kalender. Würde es sich beim Öffnen
        // vergrößern, zieht Hyprland es kurz auf die neue Größe und die ganze Bar wackelt.
        // Der leere Teil ist durchsichtig, Klicks gehen durch (mask), Blur nur unter der Form (ignore_alpha).
        // Reserviert wird nur der Streifen.
        implicitHeight: pal.height + 800   // fest: größtes Kontrollzentrum (4 Einträge im Verlauf) passt hinein
        exclusiveZone: pal.height
        color: "transparent"
        WlrLayershell.namespace: "quickshell"
        // Von Hand aus-/eingeblendet (SUPER+SHIFT+Leertaste). Zusätzlich weg, solange auf dem aktiven
        // Workspace ein Fenster im Vollbild ist: Eine neu eingeblendete Bar läge sonst über dem Vollbild.
        property bool userHidden: false
        readonly property bool fullscreenHere: Hyprland.focusedWorkspace?.hasFullscreen ?? false
        visible: !userHidden && !fullscreenHere
        // Klicks nur auf dem Streifen abfangen, darunter bleiben die Fenster bedienbar
        mask: Region { item: strip; Region { item: drawer } Region { item: ccDrawer } Region { item: launchDrawer } }
        // Tastatur bei offener Schublade; der Fokus-Griff (HyprlandFocusGrab) gibt sie der Bar.
        // Nicht "Exclusive": der Wechsel löst den Griff sofort wieder aus und die Schublade klappt zu.
        WlrLayershell.keyboardFocus: (calendar.open || control.open || launch.open) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        // --- Kalender, der aus der Bar herausfährt (Klick auf die Uhr) ---
        QtObject {
            id: calendar
            property bool open: false
            property date shown: new Date()
            readonly property date today: clock.date
            readonly property real width: 640   // Dashboard: Kalender links, Widgets rechts
            readonly property real fullH: calContent.implicitHeight + 26
            // ausgefahrene Höhe, animiert
            property real drawerH: open ? fullH : 0
            Behavior on drawerH { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            function toggle() {
                if (!open) {
                    const d = new Date()
                    shown = new Date(d.getFullYear(), d.getMonth(), 1)
                    control.open = false
                    launch.open = false
                }
                open = !open
            }
            function move(n) { shown = new Date(shown.getFullYear(), shown.getMonth() + n, 1) }
        }

        // --- Dashboard-Daten: Wetter (Open-Meteo, Wien), System, Laufzeit ---
        QtObject {
            id: dash
            readonly property string userName: {
                const u = Quickshell.env("USER") || ""
                return u.charAt(0).toUpperCase() + u.slice(1)
            }
            property string temp: "–"
            property string tempMax: "–"
            property string tempMin: "–"
            property string weatherIcon: "cloud"   // Material Symbols: cloud
            property string weatherText: "Loading…"
            property real cpu: 0
            property real ram: 0
            property real disk: 0
            property string uptime: ""
            property real prevIdle: 0
            property real prevTotal: 0

            // WMO-Wettercode -> Material-Icon + Text
            function setWeather(c, isDay) {
                if (c === 0) { weatherIcon = isDay ? "sunny" : "bedtime"; weatherText = "Clear" }
                else if (c <= 2) { weatherIcon = isDay ? "partly_cloudy_day" : "partly_cloudy_night"; weatherText = "Partly cloudy" }
                else if (c === 3) { weatherIcon = "cloud"; weatherText = "Cloudy" }
                else if (c === 45 || c === 48) { weatherIcon = "foggy"; weatherText = "Fog" }
                else if (c >= 51 && c <= 57) { weatherIcon = "rainy_light"; weatherText = "Drizzle" }
                else if ((c >= 61 && c <= 67) || (c >= 80 && c <= 82)) { weatherIcon = "rainy"; weatherText = "Rain" }
                else if ((c >= 71 && c <= 77) || c === 85 || c === 86) { weatherIcon = "weather_snowy"; weatherText = "Snow" }
                else if (c >= 95) { weatherIcon = "thunderstorm"; weatherText = "Thunderstorm" }
                else { weatherIcon = "cloud"; weatherText = "Cloudy" }
            }
        }

        Process {
            id: weatherFetch
            command: ["curl", "-sf", "--max-time", "10",
                "https://api.open-meteo.com/v1/forecast?latitude=48.21&longitude=16.37&current=temperature_2m,weather_code,is_day&daily=temperature_2m_max,temperature_2m_min&timezone=Europe%2FVienna&forecast_days=1"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const j = JSON.parse(text)
                        dash.temp = Math.round(j.current.temperature_2m) + "°"
                        dash.tempMax = Math.round(j.daily.temperature_2m_max[0]) + "°"
                        dash.tempMin = Math.round(j.daily.temperature_2m_min[0]) + "°"
                        dash.setWeather(j.current.weather_code, j.current.is_day === 1)
                    } catch (e) { dash.weatherText = "No connection" }
                }
            }
        }
        // alle 15 Minuten
        Timer { interval: 900000; running: true; repeat: true; triggeredOnStart: true; onTriggered: weatherFetch.running = true }

        Process {
            id: sysRead
            command: ["bash", "-c", "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; df -P / | tail -1; cat /proc/uptime"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const L = text.trim().split("\n")
                    if (L.length < 5) return
                    const c = L[0].trim().split(/\s+/).slice(1).map(Number)
                    const idle = c[3] + (c[4] || 0), total = c.reduce((a, b) => a + b, 0)
                    if (dash.prevTotal > 0 && total > dash.prevTotal)
                        dash.cpu = 1 - (idle - dash.prevIdle) / (total - dash.prevTotal)
                    dash.prevIdle = idle; dash.prevTotal = total
                    const memT = parseInt(L[1].split(/\s+/)[1]), memA = parseInt(L[2].split(/\s+/)[1])
                    dash.ram = memT > 0 ? 1 - memA / memT : 0
                    dash.disk = parseInt(L[3].trim().split(/\s+/)[4]) / 100
                    const up = Math.floor(parseFloat(L[4]) / 60)
                    dash.uptime = "up " + (up >= 60 ? Math.floor(up / 60) + "h " : "") + (up % 60) + "m"
                }
            }
        }
        // nur solange das Dashboard offen ist
        Timer { interval: 2000; running: calendar.open; repeat: true; triggeredOnStart: true; onTriggered: sysRead.running = true }

        // Fortschritt der Musik aktualisieren (MPRIS meldet die Position nicht von selbst)
        Timer {
            interval: 1000; repeat: true
            running: calendar.open && (bar.player?.isPlaying ?? false)
            onTriggered: bar.player.positionChanged()
        }

        // --- Kontrollzentrum, fährt rechts unter den Status-Icons heraus ---
        QtObject {
            id: control
            property bool open: false
            property bool powerOpen: false       // Reihe Sperren/Ruhezustand/… unter der Kopfzeile
            readonly property real width: 340
            readonly property real fullH: ccContent.implicitHeight + 28
            property real drawerH: open ? fullH : 0
            // Nur beim Öffnen/Schließen animieren. Ändert sich drinnen die Höhe (Power-Reihe, Verlauf), folgt die
            // Kante direkt – sonst jagt die Animation der wachsenden Reihe hinterher und es ruckelt.
            property bool moving: false
            Behavior on drawerH { enabled: control.moving; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            // quickshell-notify liest das und lässt die Benachrichtigungen nach links ausweichen
            onOpenChanged: {
                moving = true
                ccMoveDone.restart()
                Quickshell.execDetached(["bash", "-c", "echo " + (open ? 1 : 0) + " > \"$XDG_RUNTIME_DIR/cc-open\""])
            }
            Component.onCompleted: Quickshell.execDetached(["bash", "-c", "echo 0 > \"$XDG_RUNTIME_DIR/cc-open\""])
            function toggle() {
                if (!open) {
                    calendar.open = false
                    launch.open = false
                    powerOpen = false
                    if (bar.histUnread) bar.writeHistory(bar.history, false)
                    nightCheck.running = true
                    brightnessRead.running = true
                    wifiCheck.running = true
                }
                open = !open
            }
        }

        // --- Launcher und Theme-Picker: fahren mittig unter der Uhr heraus (wie das Dashboard) ---
        QtObject {
            id: launch
            property bool open: false
            property string mode: "apps"          // "apps", "theme" oder "clip"
            property real openedAt: 0
            // true nur während des Ausfahrens: dann gleitet der Inhalt mit der Kante heraus
            property bool opening: false
            readonly property real width: 460
            readonly property real fullH: launchContent.implicitHeight + 28
            property real drawerH: open ? fullH : 0
            Behavior on drawerH { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            // gleicher Knopf nochmal = zu, anderer Modus = umschalten
            function toggle(m) {
                if (open && mode === m) { open = false; return }
                mode = m
                calendar.open = false
                control.open = false
                launchInput.text = ""
                launchList.currentIndex = 0
                if (m === "theme") themeList.running = true
                if (m === "clip") { bar.clips = []; clipList.running = true }
                openedAt = Date.now()
                opening = true
                openingDone.restart()
                open = true
                launchFocus.restart()
            }
        }
        Timer { id: openingDone; interval: 280; onTriggered: launch.opening = false }

        // --- OSD: Lautstärke, Mikrofon, Helligkeit, Feststelltaste ---
        // Kleine Schublade mittig unter der Uhr, verschwindet nach 1,5 s. Kein eigener Prozess pro Tastendruck:
        // Lautstärke und Mikrofon kommen direkt von PipeWire, Helligkeit und Feststelltaste über kleine Dateien
        // in $XDG_RUNTIME_DIR, die die Keybinds in hyprland.lua schreiben.
        QtObject {
            id: osd
            property bool open: false
            property string icon: "volume_up"
            property real value: 0            // 0..1 für den Balken
            property string valueText: ""     // rechts neben dem Balken ("45%", "Muted")
            property string label: ""         // statt Balken: nur Text (Mikrofon, Feststelltaste)
            property bool dim: false          // Icon abgeblendet (z. B. Feststelltaste aus)
            property bool ready: false        // erst kurz nach dem Start, sonst blitzt es beim Laden auf
            readonly property real width: 260
            readonly property real fullH: 48
            // Offene Schubladen haben Vorrang (Kontrollzentrum hat eigene Regler -> sonst doppelt)
            readonly property bool blocked: calendar.open || launch.open || control.open
            property real drawerH: open && !blocked ? fullH : 0
            // Öffnet sich Dashboard/Launcher, verschwindet das OSD sofort und die Schublade wächst an seiner Stelle
            Behavior on drawerH { enabled: !(calendar.open || launch.open); NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            function show(ic, v, vt, l, d) {
                if (!ready || blocked) return
                icon = ic; value = v; valueText = vt; label = l; dim = d ?? false
                open = true
                osdHide.restart()
            }
        }
        Timer { id: osdHide; interval: 1500; onTriggered: osd.open = false }
        Timer { interval: 2000; running: true; onTriggered: osd.ready = true }
        // Geht eine Schublade auf, ist das OSD erledigt (sonst taucht es danach nochmal auf)
        Connections { target: calendar; function onOpenChanged() { if (calendar.open) osd.open = false } }
        Connections { target: launch; function onOpenChanged() { if (launch.open) osd.open = false } }
        Connections { target: control; function onOpenChanged() { if (control.open) osd.open = false } }
        // Fokus erst setzen, wenn das Fenster die Tastatur hat
        Timer { id: launchFocus; interval: 30; onTriggered: launchInput.forceActiveFocus() }

        // Apps (sortiert, gefiltert nach der Suche)
        readonly property var appItems: {
            const q = launchInput.text.trim().toLowerCase()
            const all = [...DesktopEntries.applications.values].filter(d => d.name && !d.noDisplay)
            all.sort((a, b) => a.name.localeCompare(b.name))
            return q === "" ? all : all.filter(d => (d.name || "").toLowerCase().includes(q) || (d.comment || "").toLowerCase().includes(q))
        }
        // Themes mit Farbpunkten (color1–6 aus kitty-colors.conf) und Glasfarbe
        property var themes: []
        property string currentTheme: ""
        Process {
            id: themeList
            command: ["bash", "-c", `
                echo "@$(cat ~/.local/state/current-theme 2>/dev/null)"
                for d in ~/.config/hypr/themes/*/; do
                    n=$(basename "$d")
                    g=$(jq -r '.glass // "000000"' "$d/colors.json" 2>/dev/null)
                    c=$(grep -E '^color[1-6][[:space:]]' "$d/kitty-colors.conf" 2>/dev/null | awk '{print $2}' | tr '\n' ' ')
                    echo "$n|$g|$c"
                done`]
            stdout: StdioCollector {
                onStreamFinished: {
                    const L = text.trim().split("\n")
                    bar.currentTheme = (L.find(l => l.startsWith("@")) || "@").slice(1)
                    bar.themes = L.filter(l => !l.startsWith("@") && l.includes("|")).map(l => {
                        const [n, g, c] = l.split("|")
                        return { name: n, glass: "#" + g.replace("#", ""), colors: c.trim().split(/\s+/).filter(x => x !== "") }
                    })
                    const i = bar.themes.findIndex(t => t.name === bar.currentTheme)
                    launchList.currentIndex = Math.max(0, i)
                }
            }
        }
        // Zwischenablage (cliphist, dauerhaft, bis 750): alle Einträge, neueste oben. Vorschaubilder nur für die
        // 30 neuesten Bilder (in $XDG_RUNTIME_DIR/clip), damit die Schublade sofort aufgeht
        property var clips: []
        Process {
            id: clipList
            command: ["bash", "-c", `
                dir="\${XDG_RUNTIME_DIR:-/tmp}/clip"; mkdir -p "$dir"
                n=0
                cliphist list 2>/dev/null | while IFS=$'\\t' read -r id rest; do
                    case "$rest" in
                        "[[ binary data"*)
                            ext=$(printf '%s' "$rest" | grep -oE 'png|jpeg|jpg|bmp|webp' | head -1)
                            f="$dir/$id.\${ext:-png}"
                            n=$((n+1))
                            [ $n -le 30 ] && [ ! -s "$f" ] && printf '%s\\t%s\\n' "$id" "$rest" | cliphist decode > "$f" 2>/dev/null
                            [ -s "$f" ] || f=
                            size=$(printf '%s' "$rest" | grep -oE '[0-9]+x[0-9]+' | head -1)
                            printf '%s\\timg\\t%s\\t%s\\n' "$id" "$f" "$size" ;;
                        *) printf '%s\\ttxt\\t%s\\n' "$id" "$rest" ;;
                    esac
                done`]
            stdout: StdioCollector {
                onStreamFinished: bar.clips = text.split("\n").filter(l => l.includes("\t")).map(l => {
                    const p = l.split("\t")
                    return p[1] === "img" ? { id: p[0], img: p[2] ? "file://" + p[2] : "", text: "Image" + (p[3] ? "  ·  " + p[3] : "") }
                                          : { id: p[0], img: "", text: p.slice(2).join(" ") }
                })
            }
        }
        readonly property var clipItems: {
            const q = launchInput.text.trim().toLowerCase()
            return q === "" ? clips : clips.filter(c => c.text.toLowerCase().includes(q))
        }
        function clipClear() {
            Quickshell.execDetached(["bash", "-c", "cliphist wipe; rm -rf \"${XDG_RUNTIME_DIR:-/tmp}/clip\""])
            bar.clips = []
        }
        function clipDelete(i) {
            if (i < 0 || i >= clipItems.length) return
            const id = clipItems[i].id
            Quickshell.execDetached(["bash", "-c", "printf '%s\\t\\n' \"$1\" | cliphist delete", "_", id])
            bar.clips = bar.clips.filter(c => c.id !== id)
        }

        function pretty(n) { return n.split(/[-_]/).map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ") }
        readonly property var themeItems: {
            const q = launchInput.text.trim().toLowerCase()
            return q === "" ? themes : themes.filter(t => t.name.includes(q) || pretty(t.name).toLowerCase().includes(q))
        }
        function launchRun(i) {
            if (launch.mode === "apps") {
                if (i >= 0 && i < appItems.length) appItems[i].execute()
            } else if (launch.mode === "clip") {
                // Eintrag wieder in die Zwischenablage legen (danach einfügen mit Strg+V)
                if (i >= 0 && i < clipItems.length)
                    Quickshell.execDetached(["bash", "-c", "printf '%s\\t\\n' \"$1\" | cliphist decode | wl-copy", "_", clipItems[i].id])
            } else if (i >= 0 && i < themeItems.length) {
                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/theme-switch", themeItems[i].name])
            }
            launch.open = false
        }

        Timer { id: ccMoveDone; interval: 300; onTriggered: control.moving = false }

        // Klick außerhalb der Bar schließt alle Schubladen
        HyprlandFocusGrab {
            windows: [bar]
            active: calendar.open || control.open || launch.open
            onCleared: {
                calendar.open = false
                control.open = false
                // per Tastenkürzel geöffnet: ein Lösen direkt beim Öffnen ignorieren
                if (Date.now() - launch.openedAt > 400) launch.open = false
            }
        }

        // --- Bildschirmaufnahme: roter Punkt mit Zeit in der Bar, Klick stoppt ---
        property bool recording: false
        property real recStart: 0
        property int recSecs: 0
        Timer { interval: 1000; running: bar.recording; repeat: true; triggeredOnStart: true
                onTriggered: bar.recSecs = Math.floor((Date.now() - bar.recStart) / 1000) }
        // Nach einem Neustart der Bar: läuft noch eine Aufnahme? (Startzeit steht in $XDG_RUNTIME_DIR/recording)
        Process {
            running: true
            command: ["bash", "-c", "pgrep -x gpu-screen-reco >/dev/null && cat \"$XDG_RUNTIME_DIR/recording\" 2>/dev/null"]
            stdout: StdioCollector { onStreamFinished: { const t = parseInt(text); if (t > 0) { bar.recStart = t * 1000; bar.recording = true } } }
        }

        // --- Verlauf der Benachrichtigungen (schreibt quickshell-notify) ---
        FileView {
            id: histFile
            path: Quickshell.env("HOME") + "/.local/state/notifications.json"
            watchChanges: true
            onFileChanged: reload()
        }
        readonly property var histData: {
            try { const t = histFile.text(); return t.trim() !== "" ? JSON.parse(t) : { unread: false, items: [] } }
            catch (e) { return { unread: false, items: [] } }
        }
        readonly property var history: Array.isArray(histData.items) ? histData.items : []
        readonly property bool histUnread: histData.unread === true && history.length > 0
        function writeHistory(items, unread) {
            histFile.setText(JSON.stringify({ unread: unread, items: items }))
        }
        function removeHistory(id) { writeHistory(history.filter(i => i.id !== id), false) }
        function clearHistory() { writeHistory([], false) }
        // "5m ago" usw.; tickt über die Uhr der Bar
        function ago(t) {
            const mins = Math.floor((clock.date.getTime() - t) / 60000)
            return mins < 1 ? "now" : mins < 60 ? mins + "m" : mins < 1440 ? Math.floor(mins / 60) + "h" : Math.floor(mins / 1440) + "d"
        }

        // --- Nicht stören: Datei, die auch quickshell-notify beobachtet ---
        FileView {
            id: dndFile
            path: Quickshell.env("HOME") + "/.local/state/dnd"
            watchChanges: true
            onFileChanged: reload()
        }
        readonly property bool dnd: dndFile.text().trim() === "1"
        function setDnd(on) {
            Quickshell.execDetached(["bash", "-c", "mkdir -p ~/.local/state && echo " + (on ? 1 : 0) + " > ~/.local/state/dnd"])
        }

        // --- Nachtlicht: hyprsunset an/aus ---
        property bool nightLight: false
        Process {
            id: nightCheck
            command: ["pgrep", "-x", "hyprsunset"]
            onExited: (code) => bar.nightLight = code === 0
        }
        function setNightLight(on) {
            bar.nightLight = on
            Quickshell.execDetached(["bash", "-c", on ? "setsid -f hyprsunset -t 4500 >/dev/null 2>&1" : "pkill -x hyprsunset"])
        }

        // --- Helligkeit für den Regler: gleiche Kurve wie Tasten und OSD (Exponent 4, Untergrenze 150) ---
        property real brightness: 0.5     // 0..1, wahrnehmungsgerecht
        property int brightnessMax: 0
        Process {
            id: brightnessRead
            command: ["brightnessctl", "-m"]
            stdout: StdioCollector { onStreamFinished: bar.applyBrightness(text) }
        }
        // Ausgabe von "brightnessctl -m" auswerten: gerät,klasse,aktuell,prozent%,maximum
        function applyBrightness(t) {
            const m = t.trim().split("\n")[0].split(",")
            if (m.length < 5) return false
            const cur = parseInt(m[2]), max = parseInt(m[4])
            if (!max) return false
            bar.brightnessMax = max
            const p = Math.pow(cur / max, 1 / 4), pMin = Math.pow(150 / max, 1 / 4)
            bar.brightness = Math.max(0, Math.min(1, (p - pMin) / (1 - pMin)))
            return true
        }
        // Helligkeitstasten schreiben "brightnessctl -m" hierhin -> OSD
        FileView {
            path: Quickshell.env("XDG_RUNTIME_DIR") + "/osd-brightness"
            watchChanges: true
            onFileChanged: reload()
            onLoaded: {
                if (!bar.applyBrightness(text())) return
                osd.show(bar.brightness < 0.5 ? "brightness_low" : "brightness_high",
                         bar.brightness, "", "")   // nur Balken, ohne Prozent (wie GNOME/macOS)
            }
        }
        // Feststelltaste: Keybind schreibt "true"/"false" (aus hyprctl devices) hierhin -> OSD
        FileView {
            path: Quickshell.env("XDG_RUNTIME_DIR") + "/osd-caps"
            watchChanges: true
            onFileChanged: reload()
            onLoaded: {
                const on = text().trim() === "true"
                osd.show("keyboard_capslock", 0, "", on ? "Caps Lock on" : "Caps Lock off", !on)
            }
        }
        function setBrightness(v) {
            if (!bar.brightnessMax) return
            bar.brightness = v
            const pMin = Math.pow(150 / bar.brightnessMax, 1 / 4)
            const raw = Math.round(bar.brightnessMax * Math.pow(pMin + v * (1 - pMin), 4))
            Quickshell.execDetached(["brightnessctl", "-q", "set", String(Math.max(150, raw))])
        }

        // --- Medien: bevorzugt der Player, der gerade spielt ---
        readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null

        // SUPER+SHIFT+Leertaste blendet die Bar aus und wieder ein (qs ipc call bar toggle).
        // Ausgeblendet geben die Fenster den Platz frei.
        IpcHandler {
            target: "bar"
            function launcher(): void { launch.toggle("apps") }
            function theme(): void { launch.toggle("theme") }
            function clipboard(): void { launch.toggle("clip") }
            // Overlays (Wallpaper, Übersicht …) schließen vorher die Schubladen
            function power(): void {
                if (control.open && control.powerOpen) { control.open = false; return }
                if (!control.open) control.toggle()
                control.powerOpen = true
            }
            // Bildschirmaufnahme (~/.local/bin/record meldet Start/Stopp)
            function recStart(): void { bar.recStart = Date.now(); bar.recording = true }
            function recStop(): void { bar.recording = false }
            function closeDrawers(): void { calendar.open = false; control.open = false; launch.open = false }
            function toggle(): void { bar.userHidden = !bar.userHidden }
        }

        // Live-Wallpaper anhalten, solange auf dem aktiven Workspace Fenster offen sind (spart Akku).
        // mpvpaper -p greift hier nicht, weil der Hintergrund durch Lücken und Transparenz sichtbar bleibt.
        Process {
            id: wallPauseCheck
            command: ["bash", "-c", "n=$(hyprctl activeworkspace -j | jq .windows); if [ \"$n\" -gt 0 ]; then pkill -STOP -x mpvpaper; else pkill -CONT -x mpvpaper; fi"]
        }
        // Kurz warten, damit mehrere Ereignisse auf einmal (Fenster zu + Workspace-Wechsel) nur eine Prüfung auslösen
        Timer {
            id: wallPauseTimer
            interval: 150
            running: true
            onTriggered: wallPauseCheck.running = true
        }
        Connections {
            target: Hyprland
            function onRawEvent(event) {
                if (["workspace", "workspacev2", "openwindow", "closewindow", "movewindow", "movewindowv2", "focusedmon"].includes(event.name))
                    wallPauseTimer.restart()
            }
        }

        // --- Lautstärke ---
        PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
        property var sink: Pipewire.defaultAudioSink
        property real volumePct: sink?.audio ? Math.round(sink.audio.volume * 100) : 0
        property bool muted: sink?.audio?.muted ?? false
        Connections {
            target: bar.sink?.audio ?? null
            function onVolumeChanged() { bar.osdVolume() }
            function onMutedChanged() { bar.osdVolume() }
        }
        function osdVolume() {
            const a = bar.sink?.audio
            if (!a) return
            const v = Math.round(a.volume * 100)
            osd.show(a.muted || v === 0 ? "volume_off" : v < 50 ? "volume_down" : "volume_up",
                     a.muted ? 0 : Math.min(1, a.volume), a.muted ? "Muted" : v + "%", "")
        }

        // --- Mikrofon (nur fürs OSD beim Stummschalten) ---
        PwObjectTracker { objects: [Pipewire.defaultAudioSource] }
        Connections {
            target: Pipewire.defaultAudioSource?.audio ?? null
            function onMutedChanged() {
                const m = Pipewire.defaultAudioSource.audio.muted
                osd.show(m ? "mic_off" : "mic", 0, "", m ? "Microphone muted" : "Microphone on")
            }
        }

        // --- Akku ---
        property var batteryDevice: UPower.displayDevice
        property real batteryPct: bar.batteryDevice ? Math.round(bar.batteryDevice.percentage * 100) : 0
        property bool batteryCharging: bar.batteryDevice ? bar.batteryDevice.state === UPowerDeviceState.Charging : false
        property bool batteryPresent: bar.batteryDevice ? bar.batteryDevice.isLaptopBattery : false
        property color batteryColor: bar.batteryCharging ? "#34c759" :
                                      (bar.batteryPct <= 15 ? "#ff3b30" :
                                       bar.batteryPct <= 30 ? "#ff9500" : pal.fg)

        // --- Akku-Warnung: einmal bei 15 %, kritisch bei 5 %. Wieder scharf erst ab 20 % –
        // nicht beim Laden-Status, der springt bei manchen Akkus kurz hin und her (sonst Warnung pro Prozent).
        property int warnedLevel: 100
        onBatteryPctChanged: checkBattery()
        function checkBattery() {
            if (!bar.batteryPresent || bar.batteryPct <= 0) return
            if (bar.batteryPct >= 20) { bar.warnedLevel = 100; return }
            if (bar.batteryCharging) return
            if (bar.batteryPct <= 5 && bar.warnedLevel > 5) {
                bar.warnedLevel = 5
                Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Battery",
                    "Battery critical", bar.batteryPct + "% left – plug in now"])
            } else if (bar.batteryPct <= 15 && bar.warnedLevel > 15) {
                bar.warnedLevel = 15
                Quickshell.execDetached(["notify-send", "-a", "Battery",
                    "Battery low", bar.batteryPct + "% left"])
            }
        }

        // --- Bluetooth ---
        property bool btEnabled: Bluetooth.defaultAdapter?.enabled ?? false
        property var btDevice: Bluetooth.devices.values.find(d => d.connected) ?? null

        // --- WLAN ---
        property bool wifiConnected: false
        property bool wifiPowered: true
        property string wifiSsid: ""
        property int wifiStrength: 0   // 0-100, aus RSSI umgerechnet

        // HINWEIS: Interface "wlan0" ist hart kodiert (auf dem Laptop pruefen: ip link)
        Process {
            id: wifiCheck
            command: ["bash", "-c", "iwctl device wlan0 show; iwctl station wlan0 show"]
            running: false
            stdout: StdioCollector {
                onStreamFinished: {
                    bar.wifiPowered = /Powered\s+on/.test(text)
                    if (text.includes("Connected network")) {
                        bar.wifiConnected = true
                        bar.wifiSsid = text.split("Connected network")[1].split("\n")[0].trim()
                        const m = text.match(/^\s*RSSI\s+(-?\d+)/m)
                        if (m) bar.wifiStrength = Math.max(0, Math.min(100, 2 * (parseInt(m[1]) + 100)))
                    } else {
                        bar.wifiConnected = false
                        bar.wifiSsid = ""
                        bar.wifiStrength = 0
                    }
                }
            }
        }

        Timer {
            interval: 5000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: wifiCheck.running = true
        }

        Process { id: iwctlCmd; command: ["kitty", "-e", "impala"]; running: false }
        Process { id: bluetuiCmd; command: ["kitty", "-e", "bluetui"]; running: false }
        Process { id: audioCmd; command: ["kitty", "-e", "wiremix"]; running: false }
        Process { id: calcureCmd; command: ["kitty", "-e", "calcure"]; running: false }

        // --- Updates (offizielle Pakete per checkupdates, AUR per yay) ---
        property int updates: 0
        Process {
            id: updCheck
            command: ["bash", "-c", "{ checkupdates 2>/dev/null; yay -Qua 2>/dev/null; } | grep -c ."]
            stdout: StdioCollector { onStreamFinished: bar.updates = parseInt(text) || 0 }
        }
        // erste Prüfung kurz nach dem Start (Netz), dann stündlich
        Timer { interval: 90000; running: true; onTriggered: updCheck.running = true }
        Timer { interval: 3600000; running: true; repeat: true; onTriggered: updCheck.running = true }
        // Terminal mit yay; danach neu zählen
        Process {
            id: updRun
            command: ["kitty", "--title", "Updates", "-e", "bash", "-c", "yay; echo; read -n1 -rsp 'Fertig – Taste drücken zum Schließen'"]
            onExited: updCheck.running = true
        }

        SystemClock { id: clock; precision: SystemClock.Minutes }

        // --- Hintergrund: Streifen + nach außen gewölbte Ecken ---
        Shape {
            id: background
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            readonly property real w: width
            readonly property real h: pal.height
            readonly property real r: pal.radius

            // Punkte einer Squircle-Viertelkurve (|x|^p + |y|^p = r^p) um den Mittelpunkt (cx, cy),
            // von Winkel a0 nach a1 (in Grad, 0 = rechts, 90 = unten)
            function corner(cx, cy, a0, a1) {
                const p = pal.roundingPower, n = 24, pts = []
                for (let i = 0; i <= n; i++) {
                    const t = (a0 + (a1 - a0) * i / n) * Math.PI / 180
                    const c = Math.cos(t), si = Math.sin(t)
                    pts.push(Qt.point(cx + r * Math.sign(c) * Math.pow(Math.abs(c), 2 / p),
                                      cy + r * Math.sign(si) * Math.pow(Math.abs(si), 2 / p)))
                }
                return pts
            }
            // linke Ecke: von unten-links (180°) nach oben (270°), rechte Ecke: von oben (270°) nach rechts (360°)
            readonly property var leftCurve: corner(r, h + r, 180, 270)
            readonly property var rightCurve: corner(w - r, h + r, 270, 360)
            function svg(pts) { return pts.map(q => "L" + q.x.toFixed(2) + "," + q.y.toFixed(2)).join(" ") }

            // Schubladen: Kalender mittig unter der Uhr, Kontrollzentrum rechts unter den Status-Icons
            readonly property real calH: calendar.drawerH + launch.drawerH + osd.drawerH
            // Breite der mittleren Schublade: Dashboard oder Launcher, gleitet beim Umschalten
            property real centerW: osd.drawerH > 0.5 ? osd.width : (launch.open ? launch.width : calendar.width)
            // Nur gleiten, wenn zwischen zwei offenen Schubladen gewechselt wird. Aus dem Nichts heraus
            // gleich in der richtigen Breite aufgehen (sonst startet z. B. das OSD 640 px breit).
            Behavior on centerW {
                enabled: osd.drawerH <= 0.5 && calendar.drawerH + launch.drawerH > 0.5
                NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
            }
            // 0 = alles zu, 1 = eine Schublade ganz offen
            readonly property real openness: Math.max(calendar.drawerH / Math.max(1, calendar.fullH),
                                                      control.drawerH / Math.max(1, control.fullH),
                                                      launch.drawerH / Math.max(1, launch.fullH),
                                                      osd.drawerH / osd.fullH)
            readonly property real ccH: control.drawerH
            readonly property real calX: (w - centerW) / 2
            readonly property real ccX: pal.ccFlush ? w - control.width : w - 40 - control.width
            function f(v) { return v.toFixed(2) }
            // Eine Schublade: am Übergang nach außen gewölbt (16), unten runde Ecken (18)
            function drawerPath(xl, dw, dh) {
                if (dh <= 0.5) return ""
                const xr = xl + dw
                const jr = Math.min(16, dh)
                const pr = Math.min(18, Math.max(0, dh - jr))
                return "L" + f(xl - jr) + "," + f(h) + " "
                     + "A" + f(jr) + "," + f(jr) + " 0 0 1 " + f(xl) + "," + f(h + jr) + " "
                     + "L" + f(xl) + "," + f(h + dh - pr) + " "
                     + "A" + f(pr) + "," + f(pr) + " 0 0 0 " + f(xl + pr) + "," + f(h + dh) + " "
                     + "L" + f(xr - pr) + "," + f(h + dh) + " "
                     + "A" + f(pr) + "," + f(pr) + " 0 0 0 " + f(xr) + "," + f(h + dh - pr) + " "
                     + "L" + f(xr) + "," + f(h + jr) + " "
                     + "A" + f(jr) + "," + f(jr) + " 0 0 1 " + f(xr + jr) + "," + f(h) + " "
            }
            // Bündige Schublade am rechten Rand: links wie sonst, unten-rechts geht sie wie die Bar
            // mit nach außen gewölbter Squircle-Ecke in den Bildschirmrand über
            function flushRightPath(xl, dh) {
                const jr = Math.min(16, dh)
                const pr = Math.min(18, Math.max(0, dh - jr))
                return "L" + f(xl - jr) + "," + f(h) + " "
                     + "A" + f(jr) + "," + f(jr) + " 0 0 1 " + f(xl) + "," + f(h + jr) + " "
                     + "L" + f(xl) + "," + f(h + dh - pr) + " "
                     + "A" + f(pr) + "," + f(pr) + " 0 0 0 " + f(xl + pr) + "," + f(h + dh) + " "
                     + svg(corner(w - r, h + dh + r, 270, 360))
            }
            // Unterkante von links nach rechts, Schubladen in Reihenfolge von links
            function bottomEdge() {
                const ccOut = ccH > 0.5
                return svg(leftCurve) + " "
                     + drawerPath(calX, centerW, calH)
                     + (pal.ccFlush && ccOut ? flushRightPath(ccX, ccH)
                                             : drawerPath(ccX, control.width, ccH) + svg(rightCurve))
            }

            // Fläche: ein geschlossener Umriss
            ShapePath {
                strokeWidth: -1
                // offen dunkler (35 % -> 65 %), damit Text auch über hellen Fenstern lesbar bleibt
                fillColor: Qt.rgba(pal.glass.r, pal.glass.g, pal.glass.b,
                                   pal.glass.a + (pal.glassOpen - pal.glass.a) * background.openness)
                PathSvg {
                    path: "M0," + (background.h + background.r) + " " + background.bottomEdge()
                          + " L" + background.w + ",0 L0,0 Z"
                }
            }
            // Feine Kante entlang der Unterseite, der Bögen und der Schublade
            ShapePath {
                strokeWidth: 1
                strokeColor: pal.line
                fillColor: "transparent"
                PathSvg {
                    path: "M0," + (background.h + background.r) + " " + background.bottomEdge()
                }
            }
        }

        // --- OSD-Inhalt: Icon, Balken in der Theme-Farbe, Prozent – oder Icon + Text ---
        // Nicht in der Klick-Maske: Klicks gehen durch, das OSD fängt nichts ab.
        Item {
            id: osdDrawer
            x: (parent.width - osd.width) / 2
            y: pal.height
            width: osd.width
            height: osd.drawerH
            clip: true
            visible: height > 0.5

            Item {
                width: parent.width
                height: 36
                // klebt an der Unterkante -> gleitet mit der Kante heraus
                y: parent.height - height - 8
                opacity: Math.min(1, osd.drawerH / osd.fullH * 1.5)

                Row {
                    anchors.centerIn: parent
                    spacing: 12
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: osd.icon
                        font.family: "Material Symbols Rounded"
                        font.variableAxes: ({ "FILL": 0, "wght": 500 })
                        renderType: Text.NativeRendering   // Qt-Standard stanzt Löcher in überlappende Formen (Sonne, Lautsprecher)
                        font.pixelSize: 20
                        color: pal.fg
                        opacity: osd.dim ? 0.45 : 1
                    }
                    // Balken (Lautstärke, Helligkeit)
                    Rectangle {
                        visible: osd.label === ""
                        anchors.verticalCenter: parent.verticalCenter
                        width: 150; height: 4; radius: 2
                        color: Qt.rgba(1, 1, 1, 0.15)
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, osd.value))
                            height: parent.height
                            radius: 2
                            color: pal.accent
                            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        }
                    }
                    Text {
                        visible: osd.label === "" && osd.valueText !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        width: 40
                        horizontalAlignment: Text.AlignRight
                        text: osd.valueText
                        color: pal.fg
                        font.family: "sans-serif"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                    // Nur Text (Mikrofon, Feststelltaste)
                    Text {
                        visible: osd.label !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: osd.label
                        color: pal.fg
                        font.family: "sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }
            }
        }

        // --- Launcher / Theme-Picker: mittlere Schublade unter der Uhr ---
        Item {
            id: launchDrawer
            x: (parent.width - launch.width) / 2
            y: pal.height
            width: launch.width
            height: launch.drawerH
            clip: true
            visible: height > 0.5

            Column {
                id: launchContent
                width: parent.width - 28
                x: 14
                // Beim Aus- und Einfahren hängt der Inhalt an der Kante (gleitet mit), offen bleibt er oben fest –
                // sonst rutscht er beim Löschen eines Buchstabens (Liste wird länger) nach unten wie neu aufgeklappt
                y: launch.open && !launch.opening ? 14 : Math.min(14, parent.height - implicitHeight - 14)
                opacity: Math.min(1, launch.drawerH / launch.fullH * 1.5)
                spacing: 10

                // Suchzeile (filtert Apps bzw. Themes)
                Rectangle {
                    width: parent.width
                    height: 38
                    radius: 12
                    color: Qt.rgba(1, 1, 1, 0.07)
                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: launch.mode === "theme" ? "palette" : launch.mode === "clip" ? "content_paste" : "search"   // Material Symbols: palette / clipboard / search
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 18
                            color: pal.fgDim
                        }
                        TextInput {
                            id: launchInput
                            width: launchContent.width - (launch.mode === "clip" ? 120 : 60)
                            anchors.verticalCenter: parent.verticalCenter
                            color: pal.fg
                            font.family: "sans-serif"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            Keys.onDownPressed: launchList.currentIndex = Math.min(launchList.count - 1, launchList.currentIndex + 1)
                            Keys.onUpPressed: launchList.currentIndex = Math.max(0, launchList.currentIndex - 1)
                            Keys.onReturnPressed: bar.launchRun(launchList.currentIndex)
                            Keys.onEnterPressed: bar.launchRun(launchList.currentIndex)
                            Keys.onEscapePressed: launch.open = false
                            // Entf löscht den gewählten Eintrag der Zwischenablage (wenn die Suche leer ist)
                            Keys.onDeletePressed: (e) => { if (launch.mode === "clip" && launchInput.text === "") bar.clipDelete(launchList.currentIndex); else e.accepted = false }
                            onTextChanged: launchList.currentIndex = 0
                            Text {
                                visible: launchInput.text === ""
                                anchors.verticalCenter: parent.verticalCenter
                                text: launch.mode === "theme" ? "Theme" : launch.mode === "clip" ? "Clipboard" : "Search"
                                color: pal.fgDim
                                font: launchInput.font
                            }
                        }
                    }
                    // Zwischenablage: ganzen Verlauf löschen (wie "Clear all" bei den Benachrichtigungen)
                    Rectangle {
                        visible: launch.mode === "clip" && bar.clips.length > 0
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: clipClearText.implicitWidth + 18
                        height: 24
                        radius: 12
                        color: clipClearArea.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.07)
                        Text {
                            id: clipClearText
                            anchors.centerIn: parent
                            text: "Clear"
                            color: pal.fg
                            font.family: "sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                        MouseArea { id: clipClearArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.clipClear() }
                    }
                }

                ListView {
                    id: launchList
                    width: parent.width
                    // höchstens 7 Zeilen, dann scrollen
                    height: Math.min(count, 7) * 46 - (count > 0 ? 2 : 0)
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: 0
                    model: launch.mode === "theme" ? bar.themeItems : launch.mode === "clip" ? bar.clipItems : bar.appItems
                    delegate: Rectangle {
                        id: lrow
                        required property var modelData
                        required property int index
                        width: launchList.width
                        height: 44
                        radius: 12
                        color: launchList.currentIndex === index ? Qt.rgba(1, 1, 1, 0.10) : "transparent"

                        // App: Icon + Name
                        Row {
                            visible: launch.mode === "apps"
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12
                            Item {
                                width: 24; height: 24
                                anchors.verticalCenter: parent.verticalCenter
                                IconImage {
                                    anchors.fill: parent
                                    readonly property string src: launch.mode === "apps" && lrow.modelData.icon ? Quickshell.iconPath(lrow.modelData.icon, true) : ""
                                    visible: src !== ""
                                    source: src
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: launchList.width - 60
                                elide: Text.ElideRight
                                text: launch.mode === "apps" ? lrow.modelData.name : ""
                                color: pal.fg
                                font.family: "sans-serif"
                                font.pixelSize: 13
                                font.weight: launchList.currentIndex === lrow.index ? Font.Medium : Font.Normal
                            }
                        }

                        // Theme: Farbfläche mit Punkten + Name, aktives mit Haken
                        Row {
                            visible: launch.mode === "theme"
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 92; height: 26; radius: 8
                                color: launch.mode === "theme" ? lrow.modelData.glass : "transparent"
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, 0.12)
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 4
                                    Repeater {
                                        model: launch.mode === "theme" ? lrow.modelData.colors : []
                                        Rectangle {
                                            required property var modelData
                                            width: 10; height: 10; radius: 5
                                            color: modelData
                                        }
                                    }
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: launch.mode === "theme" ? bar.pretty(lrow.modelData.name) : ""
                                color: pal.fg
                                font.family: "sans-serif"
                                font.pixelSize: 13
                                font.weight: launchList.currentIndex === lrow.index ? Font.Medium : Font.Normal
                            }
                        }
                        // Zwischenablage: Bild-Vorschau oder Text
                        Row {
                            visible: launch.mode === "clip"
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12
                            ClippingRectangle {
                                visible: launch.mode === "clip" && lrow.modelData.img !== ""
                                anchors.verticalCenter: parent.verticalCenter
                                width: 52; height: 32; radius: 6
                                color: Qt.rgba(1, 1, 1, 0.07)
                                Image {
                                    anchors.fill: parent
                                    source: launch.mode === "clip" ? lrow.modelData.img : ""
                                    fillMode: Image.PreserveAspectCrop
                                    sourceSize: Qt.size(104, 64)
                                    asynchronous: true
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: launchList.width - (launch.mode === "clip" && lrow.modelData.img !== "" ? 100 : 36)
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                textFormat: Text.PlainText
                                text: launch.mode === "clip" ? lrow.modelData.text.replace(/\s+/g, " ") : ""
                                color: launch.mode === "clip" && lrow.modelData.img !== "" ? pal.fgDim : pal.fg
                                font.family: "sans-serif"
                                font.pixelSize: 13
                                font.weight: launchList.currentIndex === lrow.index ? Font.Medium : Font.Normal
                            }
                        }
                        Text {
                            visible: launch.mode === "theme" && lrow.modelData.name === bar.currentTheme
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: "check"   // Material Symbols: check
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 18
                            color: pal.accent
                        }

                        // Auswahl folgt der Maus erst bei Bewegung
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPositionChanged: launchList.currentIndex = lrow.index
                            // Rechtsklick entfernt einen Eintrag aus der Zwischenablage
                            onClicked: (m) => {
                                if (m.button === Qt.RightButton) { if (launch.mode === "clip") bar.clipDelete(lrow.index); return }
                                bar.launchRun(lrow.index)
                            }
                        }
                    }
                }
            }
        }

        // --- Schublade: Inhalt fährt mit der Kante heraus ---
        Item {
            id: drawer
            x: (parent.width - calendar.width) / 2
            y: pal.height
            width: calendar.width
            height: calendar.drawerH
            clip: true
            visible: height > 0.5
            focus: calendar.open
            Keys.onEscapePressed: calendar.open = false
            Keys.onLeftPressed: calendar.move(-1)
            Keys.onRightPressed: calendar.move(1)

            Item {
                id: calContent
                width: parent.width
                implicitHeight: Math.max(calColumn.implicitHeight, dashRight.implicitHeight)
                height: implicitHeight
                // klebt an der Unterkante der Schublade -> gleitet beim Ausfahren mit heraus
                y: parent.height - height - 12
                opacity: Math.min(1, calendar.drawerH / calendar.fullH * 1.5)

                Column {
                    id: calColumn
                    x: 12
                    width: 232
                    spacing: 6

                    // Mausrad blättert durch die Monate (nur über dem Kalender)
                    WheelHandler {
                        property real acc: 0
                        onWheel: (e) => {
                            acc += e.angleDelta.y
                            while (acc >= 120) { calendar.move(-1); acc -= 120 }
                            while (acc <= -120) { calendar.move(1); acc += 120 }
                        }
                    }

                    // Kopf: Monat + Jahr, Pfeile zum Blättern
                    Item {
                        width: parent.width
                        height: 26
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            text: calendar.shown.toLocaleDateString(Qt.locale("en_US"), "MMMM yyyy")
                            color: pal.fg
                            font.family: "sans-serif"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            // Klick auf den Titel springt zurück zu heute
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { const d = new Date(); calendar.shown = new Date(d.getFullYear(), d.getMonth(), 1) }
                            }
                        }
                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Repeater {
                                model: [{ icon: "chevron_left", dir: -1 }, { icon: "chevron_right", dir: 1 }]   // Material Symbols: chevron-left / chevron-right
                                delegate: Rectangle {
                                    required property var modelData
                                    width: 24; height: 24; radius: 7
                                    color: navArea.containsMouse ? pal.hover : "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: parent.modelData.icon
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 20
                                        color: pal.fg
                                    }
                                    MouseArea {
                                        id: navArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: calendar.move(parent.modelData.dir)
                                    }
                                }
                            }
                        }
                    }

                    // Wochentage, Montag zuerst
                    Row {
                        Repeater {
                            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                            delegate: Text {
                                required property string modelData
                                width: calColumn.width / 7
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                color: pal.fgDim
                                font.family: "sans-serif"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                            }
                        }
                    }

                    // 6 Wochen x 7 Tage
                    Grid {
                        columns: 7
                        Repeater {
                            model: 42
                            delegate: Item {
                                required property int index
                                readonly property int offset: (new Date(calendar.shown.getFullYear(), calendar.shown.getMonth(), 1).getDay() + 6) % 7
                                readonly property date day: new Date(calendar.shown.getFullYear(), calendar.shown.getMonth(), 1 + index - offset)
                                readonly property bool inMonth: day.getMonth() === calendar.shown.getMonth()
                                readonly property bool isToday: day.getFullYear() === calendar.today.getFullYear()
                                                             && day.getMonth() === calendar.today.getMonth()
                                                             && day.getDate() === calendar.today.getDate()
                                width: calColumn.width / 7
                                height: 28

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 24; height: 24; radius: 12
                                    color: parent.isToday ? pal.accent : "transparent"
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.day.getDate()
                                    // auf hellen Akzentfarben dunkle Zahl, sonst weiße
                                    color: parent.isToday ? (pal.accent.hslLightness > 0.65 ? "#1c1c1e" : "white")
                                                          : (parent.inMonth ? pal.fg : pal.fgFaint)
                                    font.family: "sans-serif"
                                    font.pixelSize: 13
                                    font.weight: parent.isToday ? Font.DemiBold : Font.Normal
                                    font.features: { "tnum": 1 }
                                }
                            }
                        }
                    }
                }

                // --- Dashboard rechts: Begrüßung, Wetter, System, Musik ---
                Column {
                    id: dashRight
                    x: calColumn.x + calColumn.width + 16
                    width: parent.width - x - 14
                    spacing: 8

                    // Begrüßung + Laufzeit
                    Item {
                        width: parent.width
                        height: 26
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 2
                            anchors.verticalCenter: parent.verticalCenter
                            text: {
                                const h = clock.date.getHours()
                                return (h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening")
                                       + ", " + dash.userName
                            }
                            color: pal.fg
                            font.family: "sans-serif"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: dash.uptime
                            color: pal.fgDim
                            font.family: "sans-serif"
                            font.pixelSize: 11
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 8
                        readonly property real cardW: (width - spacing) / 2

                        // Wetter
                        Rectangle {
                            width: parent.cardW
                            height: 92
                            radius: 14
                            color: Qt.rgba(1, 1, 1, 0.07)
                            Text {
                                x: 14; y: 12
                                text: dash.weatherIcon
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 32
                                color: pal.fg
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 14
                                y: 10
                                text: dash.temp
                                color: pal.fg
                                font.family: "sans-serif"
                                font.pixelSize: 26
                                font.weight: Font.DemiBold
                                font.features: { "tnum": 1 }
                            }
                            Column {
                                x: 14
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 10
                                spacing: 1
                                Text {
                                    text: dash.weatherText
                                    color: pal.fg
                                    font.family: "sans-serif"
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                }
                                Text {
                                    text: "Vienna  ·  H " + dash.tempMax + "  L " + dash.tempMin
                                    color: pal.fgDim
                                    font.family: "sans-serif"
                                    font.pixelSize: 11
                                    font.features: { "tnum": 1 }
                                }
                            }
                        }

                        // System: CPU, RAM, Speicher als schmale Balken
                        Rectangle {
                            width: parent.cardW
                            height: 92
                            radius: 14
                            color: Qt.rgba(1, 1, 1, 0.07)
                            Column {
                                anchors.fill: parent
                                anchors.margins: 13
                                spacing: 9
                                Repeater {
                                    // Material Symbols: cpu / memory-stick / hard-drive
                                    model: [{ icon: "memory", key: "cpu" },
                                            { icon: "memory_alt", key: "ram" },
                                            { icon: "hard_drive", key: "disk" }]
                                    delegate: Item {
                                        id: sysRow
                                        required property var modelData
                                        readonly property real v: dash[modelData.key]
                                        width: parent.width
                                        height: 16
                                        Text {
                                            id: sysIcon
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: sysRow.modelData.icon
                                            font.family: "Material Symbols Rounded"
                                            font.pixelSize: 16
                                            color: pal.fgDim
                                        }
                                        Rectangle {
                                            anchors.left: sysIcon.right
                                            anchors.leftMargin: 8
                                            anchors.right: sysPct.left
                                            anchors.rightMargin: 8
                                            anchors.verticalCenter: parent.verticalCenter
                                            height: 5; radius: 2.5
                                            color: Qt.rgba(1, 1, 1, 0.15)
                                            Rectangle {
                                                height: parent.height; radius: 2.5
                                                width: Math.max(5, parent.width * Math.min(1, sysRow.v))
                                                color: sysRow.v > 0.85 ? "#ff9500" : pal.accent
                                                Behavior on width { NumberAnimation { duration: 300 } }
                                            }
                                        }
                                        Text {
                                            id: sysPct
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 32
                                            horizontalAlignment: Text.AlignRight
                                            text: Math.round(sysRow.v * 100) + "%"
                                            color: pal.fg
                                            font.family: "sans-serif"
                                            font.pixelSize: 11
                                            font.features: { "tnum": 1 }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Musik
                    Rectangle {
                        width: parent.width
                        height: 104
                        radius: 14
                        color: Qt.rgba(1, 1, 1, 0.07)

                        Rectangle {
                            id: dashArt
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 80; height: 80; radius: 10
                            color: Qt.rgba(1, 1, 1, 0.10)
                            clip: true
                            Text {
                                anchors.centerIn: parent
                                visible: dashArtImg.status !== Image.Ready
                                text: "music_note"   // Material Symbols: music
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 32
                                color: pal.fgDim
                            }
                            Image {
                                id: dashArtImg
                                anchors.fill: parent
                                source: bar.player?.trackArtUrl ?? ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                        Column {
                            anchors.left: dashArt.right
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            Text {
                                width: parent.width
                                text: bar.player?.trackTitle || "Nothing playing"
                                elide: Text.ElideRight
                                color: pal.fg
                                font.family: "sans-serif"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            Text {
                                width: parent.width
                                text: bar.player ? (bar.player.trackArtist || bar.player.identity || "") : "Play something in Spotify or the browser"
                                elide: Text.ElideRight
                                color: pal.fgDim
                                font.family: "sans-serif"
                                font.pixelSize: 11
                            }
                            // Fortschritt
                            Item {
                                width: parent.width
                                height: 14
                                visible: (bar.player?.length ?? 0) > 0
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width; height: 4; radius: 2
                                    color: Qt.rgba(1, 1, 1, 0.15)
                                    Rectangle {
                                        height: parent.height; radius: 2
                                        width: parent.width * Math.min(1, (bar.player?.position ?? 0) / Math.max(1, bar.player?.length ?? 1))
                                        color: pal.fg
                                    }
                                }
                            }
                            // Steuerung
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 6
                                visible: bar.player !== null
                                Repeater {
                                    model: ["prev", "toggle", "next"]
                                    delegate: Rectangle {
                                        id: dmBtn
                                        required property string modelData
                                        width: 30; height: 30; radius: 15
                                        color: dmArea.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                                        Text {
                                            anchors.centerIn: parent
                                            // Material Symbols: skip-back / play / pause / skip-forward
                                            text: dmBtn.modelData === "prev" ? "skip_previous"
                                                : dmBtn.modelData === "next" ? "skip_next"
                                                : (bar.player?.isPlaying ? "pause" : "play_arrow")
                                            font.family: "Material Symbols Rounded"
                                            font.pixelSize: dmBtn.modelData === "toggle" ? 22 : 19
                                            color: pal.fg
                                        }
                                        MouseArea {
                                            id: dmArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: {
                                                const p = bar.player
                                                if (!p) return
                                                if (dmBtn.modelData === "prev") p.previous()
                                                else if (dmBtn.modelData === "next") p.next()
                                                else p.togglePlaying()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }


        // --- Kontrollzentrum-Schublade ---
        Item {
            id: ccDrawer
            x: pal.ccFlush ? parent.width - control.width : parent.width - 40 - control.width
            y: pal.height
            width: control.width
            height: control.drawerH
            clip: true
            visible: height > 0.5
            focus: control.open
            Keys.onEscapePressed: control.open = false

            Column {
                id: ccContent
                width: parent.width - 28
                x: 14
                // Beim Ausfahren klebt der Inhalt an der Unterkante (gleitet mit heraus), offen bleibt er
                // oben fest – sonst springt alles, wenn der Verlauf kürzer wird
                y: Math.min(14, parent.height - implicitHeight - 14)
                opacity: Math.min(1, control.drawerH / control.fullH * 1.5)
                spacing: 8

                // Kopfzeile: Akku links, Sperren + Ausschalten rechts
                Item {
                    width: parent.width
                    height: 32
                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: bar.batteryPresent ? bar.batteryPct + "%" : "AC"
                            color: bar.batteryColor
                            font.family: "sans-serif"
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            font.features: { "tnum": 1 }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: bar.batteryCharging ? "Charging" : "Battery"
                            color: pal.fgDim
                            font.family: "sans-serif"
                            font.pixelSize: 12
                        }
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        // Updates verfügbar: kleine Pille, Klick öffnet yay im Terminal
                        Rectangle {
                            visible: bar.updates > 0
                            height: 30
                            width: updRow.implicitWidth + 22
                            radius: 15
                            color: updArea.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.07)
                            Row {
                                id: updRow
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "download"   // Material Symbols: download
                                    font.family: "Material Symbols Rounded"
                                    font.variableAxes: ({ "FILL": 0, "wght": 500 })
                                    renderType: Text.NativeRendering
                                    font.pixelSize: 16
                                    color: pal.accent
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: bar.updates
                                    color: pal.fg
                                    font.family: "sans-serif"
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    font.features: { "tnum": 1 }
                                }
                            }
                            MouseArea {
                                id: updArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: { control.open = false; updRun.running = true }
                            }
                        }
                        Repeater {
                            // Material Symbols: lock / power – Power klappt darunter die Reihe mit den Aktionen auf
                            model: [{ icon: "lock", power: false }, { icon: "power_settings_new", power: true }]
                            delegate: Rectangle {
                                id: hdrBtn
                                required property var modelData
                                readonly property bool on: modelData.power && control.powerOpen
                                width: 30; height: 30; radius: 15
                                color: on ? pal.accent : (hdrArea.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.07))
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: hdrBtn.modelData.icon
                                    font.family: "Material Symbols Rounded"
                                    font.variableAxes: ({ "FILL": 0, "wght": 500 })
                                    renderType: Text.NativeRendering
                                    font.pixelSize: 18
                                    color: hdrBtn.on ? (pal.accent.hslLightness > 0.65 ? "#1c1c1e" : "white") : pal.fg
                                }
                                MouseArea {
                                    id: hdrArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        if (hdrBtn.modelData.power) { control.powerOpen = !control.powerOpen; return }
                                        control.open = false
                                        Quickshell.execDetached(["loginctl", "lock-session"])
                                    }
                                }
                            }
                        }
                    }
                }

                // Power-Reihe: klappt unter der Kopfzeile auf (statt eigenem Power-Menü)
                Item {
                    id: powerRow
                    width: parent.width
                    height: control.powerOpen ? 62 : 0
                    visible: height > 0.5
                    clip: true
                    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Row {
                        id: powerBtns
                        width: parent.width
                        spacing: 6
                        // hängt an der Unterkante der Reihe -> gleitet wie die Schubladen heraus
                        y: parent.height - 62
                        opacity: Math.min(1, parent.height / 62 * 1.5)
                        Repeater {
                            // Wie GNOME: Sperren hat seinen eigenen Knopf in der Kopfzeile, hier nur der Rest.
                            // Material Symbols: moon / rotate-ccw / power / log-out
                            model: [{ icon: "bedtime", label: "Sleep",    cmd: "systemctl suspend" },
                                    { icon: "restart_alt", label: "Restart",  cmd: "systemctl reboot" },
                                    { icon: "power_settings_new", label: "Shut down", cmd: "systemctl poweroff" },
                                    { icon: "logout", label: "Log out",  cmd: "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'" }]
                            delegate: Rectangle {
                                id: pBtn
                                required property var modelData
                                width: (powerBtns.width - 3 * powerBtns.spacing) / 4
                                height: 62
                                radius: 14
                                color: pArea.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07)
                                Behavior on color { ColorAnimation { duration: 120 } }
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: pBtn.modelData.icon
                                        font.family: "Material Symbols Rounded"
                                        font.variableAxes: ({ "FILL": 0, "wght": 500 })
                                        renderType: Text.NativeRendering
                                        font.pixelSize: 20
                                        color: pal.fg
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: pBtn.modelData.label
                                        color: pal.fg
                                        font.family: "sans-serif"
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                    }
                                }
                                MouseArea {
                                    id: pArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: { control.open = false; Quickshell.execDetached(["bash", "-c", pBtn.modelData.cmd]) }
                                }
                            }
                        }
                    }
                }

                // Schnellschalter 2 x 2
                Grid {
                    columns: 2
                    spacing: 8
                    width: parent.width
                    readonly property real tileW: (width - spacing) / 2

                    CcTile {
                        width: parent.tileW
                        fg: pal.fg; accent: pal.accent
                        icon: bar.wifiPowered ? "wifi" : "wifi_off"
                        title: "Wi-Fi"
                        subtitle: !bar.wifiPowered ? "Off" : (bar.wifiConnected ? bar.wifiSsid : "Not connected")
                        active: bar.wifiPowered
                        hasMore: true
                        onClicked: {
                            bar.wifiPowered = !bar.wifiPowered
                            Quickshell.execDetached(["bash", "-c", "iwctl device wlan0 set-property Powered " + (bar.wifiPowered ? "on" : "off") + "; sleep 1"])
                            wifiCheckLater.restart()
                        }
                        onMore: { control.open = false; iwctlCmd.running = true }
                    }
                    CcTile {
                        width: parent.tileW
                        fg: pal.fg; accent: pal.accent
                        icon: bar.btEnabled ? (bar.btDevice ? "bluetooth_connected" : "bluetooth") : "bluetooth_disabled"
                        title: "Bluetooth"
                        subtitle: !bar.btEnabled ? "Off" : (bar.btDevice ? bar.btDevice.name : "On")
                        active: bar.btEnabled
                        hasMore: true
                        onClicked: if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
                        onMore: { control.open = false; bluetuiCmd.running = true }
                    }
                    CcTile {
                        width: parent.tileW
                        fg: pal.fg; accent: pal.accent
                        icon: bar.dnd ? "notifications_off" : "notifications"   // Material Symbols: bell-off / bell
                        title: "Do Not Disturb"
                        subtitle: bar.dnd ? "On" : "Off"
                        active: bar.dnd
                        onClicked: bar.setDnd(!bar.dnd)
                    }
                    CcTile {
                        width: parent.tileW
                        fg: pal.fg; accent: pal.accent
                        icon: "nightlight"   // Material: nightlight
                        title: "Night Light"
                        subtitle: bar.nightLight ? "On" : "Off"
                        active: bar.nightLight
                        onClicked: bar.setNightLight(!bar.nightLight)
                    }
                }

                // Energieprofil (power-profiles-daemon)
                Row {
                    id: profileRow
                    width: parent.width
                    spacing: 6
                    Repeater {
                        // Material Symbols: leaf / scale / zap
                        model: [{ p: PowerProfile.PowerSaver, icon: "eco", name: "Saver" },
                                { p: PowerProfile.Balanced, icon: "balance", name: "Balanced" },
                                { p: PowerProfile.Performance, icon: "bolt", name: "Performance" }]
                        delegate: Rectangle {
                            id: seg
                            required property var modelData
                            readonly property bool sel: PowerProfiles.profile === modelData.p
                            readonly property color ink: sel && pal.accent.hslLightness > 0.65 ? "#1c1c1e" : (sel ? "white" : pal.fg)
                            width: (profileRow.width - 2 * profileRow.spacing) / 3
                            height: 56
                            radius: 14
                            color: sel ? pal.accent : (segArea.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.07))
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Column {
                                anchors.centerIn: parent
                                spacing: 4
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: seg.modelData.icon
                                    font.family: "Material Symbols Rounded"
                                    font.variableAxes: ({ "FILL": 0, "wght": 500 })
                                    renderType: Text.NativeRendering
                                    font.pixelSize: 20
                                    color: seg.ink
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: seg.modelData.name
                                    color: seg.ink
                                    font.family: "sans-serif"
                                    font.pixelSize: 12
                                    font.weight: seg.sel ? Font.DemiBold : Font.Medium
                                }
                            }
                            MouseArea {
                                id: segArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: PowerProfiles.profile = seg.modelData.p
                            }
                        }
                    }
                }

                // Regler
                CcSlider {
                    width: parent.width
                    fg: pal.fg; accent: pal.accent
                    // Material Symbols: volume-x / volume-2
                    icon: bar.muted ? "volume_off" : "volume_up"
                    value: bar.muted ? 0 : bar.volumePct / 100
                    onMoved: (v) => { if (bar.sink?.audio) { bar.sink.audio.muted = false; bar.sink.audio.volume = v } }
                    onIconClicked: if (bar.sink?.audio) bar.sink.audio.muted = !bar.sink.audio.muted
                }
                CcSlider {
                    width: parent.width
                    fg: pal.fg; accent: pal.accent
                    // Material Symbols: sun-dim / sun
                    icon: bar.brightness < 0.5 ? "brightness_low" : "brightness_high"
                    value: bar.brightness
                    onMoved: (v) => bar.setBrightness(v)
                }

                // --- Verlauf der Benachrichtigungen ---
                Item {
                    width: parent.width
                    height: 24
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Notifications"
                        color: pal.fg
                        font.family: "sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        visible: bar.history.length === 0
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: "None"
                        color: pal.fgDim
                        font.family: "sans-serif"
                        font.pixelSize: 12
                    }
                    Rectangle {
                        visible: bar.history.length > 0
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: clearText.implicitWidth + 18
                        height: 22
                        radius: 11
                        color: clearArea.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.07)
                        Text {
                            id: clearText
                            anchors.centerIn: parent
                            text: "Clear all"
                            color: pal.fg
                            font.family: "sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                        MouseArea { id: clearArea; anchors.fill: parent; hoverEnabled: true; onClicked: bar.clearHistory() }
                    }
                }

                ListView {
                    id: histList
                    visible: bar.history.length > 0
                    width: parent.width
                    // höchstens 4 sichtbar, der Rest per Mausrad
                    height: Math.min(bar.history.length, 4) * 60 - (bar.history.length > 0 ? 6 : 0)
                    clip: true
                    // Höhe gleitet, wenn ein Eintrag verschwindet – kein Sprung
                    Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    spacing: 6
                    boundsBehavior: Flickable.StopAtBounds
                    model: bar.history
                    delegate: Rectangle {
                        id: hItem
                        required property var modelData
                        width: histList.width
                        height: 54
                        radius: 12
                        color: hHover.hovered ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(1, 1, 1, 0.07)
                        HoverHandler { id: hHover }

                        Rectangle {
                            id: hIcon
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: 30; height: 30; radius: 8
                            color: Qt.rgba(1, 1, 1, 0.10)
                            clip: true
                            Text {
                                anchors.centerIn: parent
                                visible: hImg.status !== Image.Ready
                                text: "notifications"   // Material Symbols: bell
                                font.family: "Material Symbols Rounded"
                                font.variableAxes: ({ "FILL": 0, "wght": 500 })
                                renderType: Text.NativeRendering
                                font.pixelSize: 18
                                color: pal.fgDim
                            }
                            Image {
                                id: hImg
                                anchors.fill: parent
                                source: hItem.modelData.icon || ""
                                sourceSize: Qt.size(60, 60)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                        Column {
                            anchors.left: hIcon.right
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1
                            Item {
                                width: parent.width
                                height: hTitle.implicitHeight
                                Text {
                                    id: hTitle
                                    width: parent.width - hTime.implicitWidth - 6
                                    text: hItem.modelData.summary || hItem.modelData.app || ""
                                    elide: Text.ElideRight
                                    color: hItem.modelData.critical ? "#ff6b61" : pal.fg
                                    font.family: "sans-serif"
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    id: hTime
                                    anchors.right: parent.right
                                    anchors.baseline: hTitle.baseline
                                    text: bar.ago(hItem.modelData.time)
                                    color: pal.fgDim
                                    font.family: "sans-serif"
                                    font.pixelSize: 10
                                }
                            }
                            Text {
                                width: parent.width
                                visible: text !== ""
                                text: hItem.modelData.body || ""
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                color: pal.fgDim
                                font.family: "sans-serif"
                                font.pixelSize: 11
                            }
                        }
                        // Klick (links oder rechts) entfernt den Eintrag – wie bei den Benachrichtigungen
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.removeHistory(hItem.modelData.id)
                        }
                    }
                }
            }
        }

        // Helligkeit nachlesen, solange das Kontrollzentrum offen ist (Tasten, hypridle)
        Timer { interval: 500; repeat: true; running: control.open; onTriggered: brightnessRead.running = true }

        // WLAN-Status kurz nach dem Umschalten neu lesen
        Timer { id: wifiCheckLater; interval: 1500; onTriggered: wifiCheck.running = true }

        // Inhalt sitzt nur im Streifen
        Item {
            id: strip
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: pal.height

            // --- Links: Workspaces als Zahlen ---
            // Immer 10 feste Plätze. Sichtbar sind die von 1 bis zum höchsten benutzten bzw.
            // aktuellen Workspace, leere dazwischen ganz schwach. Beim Wechseln wird nichts neu aufgebaut.
            property int maxWorkspace: Math.min(10, Math.max(1,
                Hyprland.focusedWorkspace?.id ?? 1,
                ...Hyprland.workspaces.values.filter(w => w.id > 0 && w.id <= 10).map(w => w.id)))

            Row {
                id: workspaces
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Repeater {
                    model: 10
                    Item {
                        id: slot
                        property int wsId: index + 1
                        property bool shown: wsId <= strip.maxWorkspace
                        property var ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
                        property bool isActive: Hyprland.focusedWorkspace?.id === wsId
                        property bool isUrgent: (ws?.urgent ?? false) && !isActive

                        // reveal: 0 = eingeklappt, 1 = sichtbar – nur das wird animiert
                        property real reveal: shown ? 1 : 0
                        Behavior on reveal { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

                        height: pal.height
                        width: reveal * 24
                        opacity: reveal
                        clip: true

                        // Aktiver Workspace: runde Fläche hinter der Zahl
                        Rectangle {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            radius: 10
                            color: pal.active
                            opacity: slot.isActive ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                        }

                        Text {
                            id: num
                            anchors.centerIn: parent
                            text: slot.wsId
                            font.family: "sans-serif"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: slot.isUrgent ? "#ff9500" :
                                   slot.isActive ? pal.fg :
                                   slot.ws ? pal.fgDim : pal.fgFaint
                            Behavior on color { ColorAnimation { duration: 150 } }

                            // Dringender Workspace pulsiert leicht, bis du hinwechselst
                            SequentialAnimation on opacity {
                                running: slot.isUrgent
                                loops: Animation.Infinite
                                alwaysRunToEnd: true
                                NumberAnimation { to: 0.35; duration: 600; easing.type: Easing.InOutQuad }
                                NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutQuad }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            // Hyprland 0.56 mit Lua-Config: Befehle in Lua-Schreibweise
                            onClicked: Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.focus({ workspace = "' + slot.wsId + '" })'])
                        }
                    }
                }
            }

            // --- Mitte (nur wenn pal.clockRight false): Uhrzeit, Datum beim Drüberfahren, Klick = Kalender ---
            Item {
                id: clockCenter
                visible: !pal.clockRight
                anchors.centerIn: parent
                height: pal.height
                width: centerRow.implicitWidth + 20
                readonly property bool hovered: clockCenterHover.containsMouse

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 3
                    anchors.bottomMargin: 3
                    radius: 8
                    color: pal.hover
                    opacity: clockCenter.hovered ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                }
                Row {
                    id: centerRow
                    anchors.centerIn: parent
                    spacing: clockCenter.hovered ? 8 : 0
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd MMM d")
                        font.family: "sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: pal.fg
                        width: clockCenter.hovered ? implicitWidth : 0
                        clip: true
                        opacity: clockCenter.hovered ? 0.7 : 0
                        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatDateTime(clock.date, "hh:mm")
                        font.family: "sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold   // Uhr als Blickfang, ohne tnum (sonst 1 mit Fuß)
                        color: pal.fg
                    }
                }
                MouseArea {
                    id: clockCenterHover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    // Links: Monatskalender, rechts: calcure
                    onClicked: (mouse) => { if (mouse.button === Qt.RightButton) calcureCmd.running = true; else calendar.toggle() }
                }
            }

            // --- Rechts: WLAN, Bluetooth, Lautstärke, Akku, Power ---
            Row {
                id: statusRow
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                // Aufnahme läuft: roter Punkt + Zeit, Klick stoppt
                Rectangle {
                    visible: bar.recording
                    anchors.verticalCenter: parent.verticalCenter
                    height: 20
                    width: recRow.implicitWidth + 16
                    radius: 10
                    color: recArea.containsMouse ? Qt.rgba(1, 0.27, 0.23, 0.30) : Qt.rgba(1, 0.27, 0.23, 0.18)
                    Row {
                        id: recRow
                        anchors.centerIn: parent
                        spacing: 6
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 7; height: 7; radius: 3.5
                            color: "#ff453a"
                            // langsames Pulsieren
                            SequentialAnimation on opacity {
                                running: bar.recording; loops: Animation.Infinite
                                NumberAnimation { to: 0.35; duration: 800; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1; duration: 800; easing.type: Easing.InOutSine }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Math.floor(bar.recSecs / 60) + ":" + ("0" + (bar.recSecs % 60)).slice(-2)
                            color: pal.fg
                            font.family: "sans-serif"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            font.features: { "tnum": 1 }
                        }
                    }
                    MouseArea {
                        id: recArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/record"])
                    }
                }
                Item { width: bar.recording ? 6 : 0; height: 1 }

                // Punkt: ungelesene Benachrichtigungen im Verlauf
                Item {
                    width: bar.histUnread ? 12 : 0
                    height: pal.height
                    visible: width > 0
                    Rectangle {
                        anchors.centerIn: parent
                        width: 6; height: 6; radius: 3
                        color: pal.accent
                    }
                }

                // WLAN: Balken je nach Signalstärke, Netzwerkname beim Drüberfahren
                StatusItem {
                    fg: pal.fg
                    hoverColor: pal.hover
                    // Material Symbols: wifi_off / wifi / wifi_2_bar / wifi_1_bar (immer Bogen-Stil)
                    iconSize: 14   // WLAN-Glyphe ist sehr breit
                    icon: !bar.wifiConnected ? "wifi_off" :
                          bar.wifiStrength > 66 ? "wifi" :
                          bar.wifiStrength > 33 ? "wifi_2_bar" : "wifi_1_bar"
                    dimmed: !bar.wifiConnected
                    label: bar.wifiConnected ? bar.wifiSsid : "Disconnected"
                    onClicked: control.toggle()
                }

                // Bluetooth: verbundenes Gerät beim Drüberfahren
                StatusItem {
                    fg: pal.fg
                    hoverColor: pal.hover
                    // Material Symbols: bluetooth-off / bluetooth-connected / bluetooth
                    icon: !bar.btEnabled ? "bluetooth_disabled" :
                          bar.btDevice ? "bluetooth_connected" : "bluetooth"
                    dimmed: !bar.btEnabled
                    label: !bar.btEnabled ? "Off" : (bar.btDevice ? bar.btDevice.name : "On")
                    onClicked: control.toggle()
                }

                // Lautstärke: Prozent beim Drüberfahren
                StatusItem {
                    fg: pal.fg
                    hoverColor: pal.hover
                    // Material Symbols: volume-x / volume / volume-1 / volume-2
                    iconSize: 17   // Lautstärke-Glyphe ist klein
                    icon: bar.muted ? "volume_off" :
                          bar.volumePct === 0 ? "volume_mute" :
                          bar.volumePct < 50 ? "volume_down" : "volume_up"
                    dimmed: bar.muted
                    label: bar.muted ? "Muted" : bar.volumePct + "%"
                    onClicked: control.toggle()
                }

                // Akku: selbst gezeichnet, Prozent beim Drüberfahren
                Item {
                    id: batteryItem
                    visible: bar.batteryPresent
                    height: pal.height
                    clip: true
                    property bool hovered: batteryHover.containsMouse
                    width: 34 + (hovered ? batteryPctText.implicitWidth + 8 : 0)
                    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }

                    Rectangle {
                        anchors.fill: parent
                        anchors.topMargin: 3
                        anchors.bottomMargin: 3
                        radius: 8
                        color: pal.hover
                        opacity: batteryItem.hovered ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }

                    Item {
                        x: 6
                        width: 24
                        height: 11
                        anchors.verticalCenter: parent.verticalCenter

                        Rectangle {
                            width: 21
                            height: 11
                            radius: 3
                            color: "transparent"
                            border.width: 1.5
                            border.color: Qt.rgba(pal.fg.r, pal.fg.g, pal.fg.b, 0.55)

                            Rectangle {
                                x: 2.5
                                y: 2.5
                                height: parent.height - 5
                                width: Math.max(1.5, (parent.width - 5) * Math.min(100, bar.batteryPct) / 100)
                                radius: 1.5
                                color: bar.batteryColor
                                Behavior on width { NumberAnimation { duration: 200 } }

                                // Beim Laden atmet die Füllung langsam
                                SequentialAnimation on opacity {
                                    running: bar.batteryCharging
                                    loops: Animation.Infinite
                                    alwaysRunToEnd: true
                                    NumberAnimation { to: 0.4; duration: 1000; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1.0; duration: 1000; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                        Rectangle {
                            x: 22
                            anchors.verticalCenter: parent.verticalCenter
                            width: 2
                            height: 5
                            radius: 1
                            color: Qt.rgba(pal.fg.r, pal.fg.g, pal.fg.b, 0.55)
                        }
                    }

                    Text {
                        id: batteryPctText
                        x: 34
                        anchors.verticalCenter: parent.verticalCenter
                        text: bar.batteryPct + "%"
                        font.family: "sans-serif"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: bar.batteryColor
                        opacity: batteryItem.hovered ? 1.0 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                    }

                    MouseArea { id: batteryHover; anchors.fill: parent; hoverEnabled: true; onClicked: control.toggle() }
                }

                // Power steckt im Kontrollzentrum (wie bei macOS / GNOME / caelestia)

                // Datum und Uhr ganz rechts wie bei macOS (wenn pal.clockRight), Klick öffnet den Kalender
                Item {
                    id: clockRightItem
                    visible: pal.clockRight
                    height: pal.height
                    width: rightClockRow.implicitWidth + 16

                    Rectangle {
                        anchors.fill: parent
                        anchors.topMargin: 3
                        anchors.bottomMargin: 3
                        radius: 8
                        color: pal.hover
                        opacity: clockRightHover.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                    Row {
                        id: rightClockRow
                        anchors.centerIn: parent
                        spacing: 7
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd MMM d")
                            font.family: "sans-serif"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: pal.fg
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Qt.formatDateTime(clock.date, "hh:mm")
                            font.family: "sans-serif"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold   // Uhr als Blickfang, ohne tnum (sonst 1 mit Fuß)
                            color: pal.fg
                        }
                    }
                    MouseArea {
                        id: clockRightHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        // Links: Monatskalender, rechts: calcure
                        onClicked: (mouse) => { if (mouse.button === Qt.RightButton) calcureCmd.running = true; else calendar.toggle() }
                    }
                }
            }
        }
    }
}
