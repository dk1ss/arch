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

// Full-width bar at the top, glass, corners curving outward.
// All bar colors live in "pal" – a light mode only needs to hook in there later.
ShellRoot {

    // One item on the right: icon, a label slides out on hover.
    component StatusItem: Item {
        id: item
        property string icon: ""
        property string label: ""
        // visual balancing: some Material glyphs look smaller at the same size (e.g. Wi-Fi)
        property int iconSize: 16   // matches the 13 px clock font
        property real iconShift: 0
        property bool dimmed: false
        // Inline components can't see the file's IDs – colors are passed in from outside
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
            // Same everywhere: outline icons, bold (wght 500)
            font.variableAxes: ({ "FILL": 0, "wght": 500 })
            renderType: Text.NativeRendering   // otherwise holes in overlapping shapes (speaker)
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


    // --- Building blocks for the control center (colors passed in, inline components can't see IDs) ---

    // Quick toggle tile: click toggles, arrow on the right opens details (optional)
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
        // Arrow: details (impala / bluetui)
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

    // Slider: icon on the left, track with knob; drag or click sets the value, mouse wheel in 5 % steps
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

    // --- Colors and sizes in one place ---
    QtObject {
        id: pal
        readonly property color fg: "#" + adapter.textColor          // text and icons
        readonly property color fgDim: Qt.rgba(fg.r, fg.g, fg.b, 0.55) // occupied workspaces
        readonly property color accent: "#" + adapter.primary            // theme accent (today in the calendar)
        readonly property color fgFaint: Qt.rgba(fg.r, fg.g, fg.b, 0.25) // empty workspaces
        // Surface: black glass with blur (tried the theme color `surface` – didn't like the gray)
        // Glass color comes from the theme (colors.json "glass": darkest color of the palette, whitesur = black)
        readonly property color glassBase: "#" + adapter.glass
        readonly property color glass: Qt.rgba(glassBase.r, glassBase.g, glassBase.b, 0.65)
        readonly property real glassOpen: 0.65                     // opacity with a drawer open
        readonly property color line: Qt.rgba(1, 1, 1, 0.10)         // thin bottom edge
        readonly property color hover: Qt.rgba(1, 1, 1, 0.10)        // hover surface
        readonly property color active: Qt.rgba(1, 1, 1, 0.18)       // active workspace
        readonly property int height: 28                              // height of the strip
        // Curved corners parallel to the windows: window rounding (14) + gap (gaps_out 8),
        // same squircle shape as Hyprland (rounding_power 3)
        readonly property int radius: 22
        readonly property real roundingPower: 3
        // Clock: true = right of the status icons (like macOS), false = time only, centered
        readonly property bool clockRight: false
        // Control center flush with the right screen edge (true) or with a gap (false)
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
        // The window is taller by the corner rounding; only the strip is reserved
        // The window is always as tall as strip + open calendar. If it grew on open,
        // Hyprland would briefly resize it and the whole bar would wobble.
        // The empty part is transparent, clicks pass through (mask), blur only under the shape (ignore_alpha).
        // Only the strip is reserved.
        implicitHeight: pal.height + 800   // fixed: the largest control center (4 history entries) fits
        exclusiveZone: pal.height
        color: "transparent"
        WlrLayershell.namespace: "quickshell"
        // Hidden/shown by hand (SUPER+SHIFT+Space). Also hidden while the active workspace
        // has a fullscreen window: otherwise a re-shown bar would sit on top of it.
        property bool userHidden: false
        readonly property bool fullscreenHere: Hyprland.focusedWorkspace?.hasFullscreen ?? false
        visible: !userHidden && !fullscreenHere
        // Only catch clicks on the strip, windows below stay usable
        mask: Region { item: strip; Region { item: drawer } Region { item: ccDrawer } Region { item: launchDrawer } }
        // Keyboard while a drawer is open; the focus grab (HyprlandFocusGrab) gives it to the bar.
        // Not "Exclusive": switching would release the grab immediately and the drawer would close.
        WlrLayershell.keyboardFocus: (calendar.open || control.open || launch.open) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        // --- Calendar that slides out of the bar (click on the clock) ---
        QtObject {
            id: calendar
            property bool open: false
            property date shown: new Date()
            readonly property date today: clock.date
            readonly property real width: 640   // dashboard: calendar on the left, widgets on the right
            readonly property real fullH: calContent.implicitHeight + 26
            // open height, animated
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

        // --- Dashboard data: weather (Open-Meteo, Vienna), system, uptime ---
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

            // WMO weather code -> Material icon + text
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
        // every 15 minutes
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
        // only while the dashboard is open
        Timer { interval: 2000; running: calendar.open; repeat: true; triggeredOnStart: true; onTriggered: sysRead.running = true }

        // Update music progress (MPRIS doesn't report the position on its own)
        Timer {
            interval: 1000; repeat: true
            running: calendar.open && (bar.player?.isPlaying ?? false)
            onTriggered: bar.player.positionChanged()
        }

        // --- Control center, slides out on the right below the status icons ---
        QtObject {
            id: control
            property bool open: false
            property bool powerOpen: false       // row with lock/suspend/… below the header
            readonly property real width: 340
            readonly property real fullH: ccContent.implicitHeight + 28
            property real drawerH: open ? fullH : 0
            // Only animate on open/close. If the height changes inside (power row, history), the
            // edge follows directly – otherwise the animation chases the growing row and it stutters.
            property bool moving: false
            Behavior on drawerH { enabled: control.moving; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            // quickshell-notify reads this and moves notifications out of the way to the left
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

        // --- Launcher and theme picker: slide out centered below the clock (like the dashboard) ---
        QtObject {
            id: launch
            property bool open: false
            property string mode: "apps"          // "apps", "theme" or "clip"
            property real openedAt: 0
            // true only while sliding out: then the content glides out with the edge
            property bool opening: false
            readonly property real width: 460
            readonly property real fullH: launchContent.implicitHeight + 28
            property real drawerH: open ? fullH : 0
            Behavior on drawerH { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            // same button again = close, other mode = switch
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

        // --- OSD: volume, microphone, brightness, caps lock ---
        // Small drawer centered below the clock, disappears after 1.5 s. No extra process per key press:
        // volume and mic come straight from PipeWire, brightness and caps lock via small files
        // in $XDG_RUNTIME_DIR that the keybinds in hyprland.lua write.
        QtObject {
            id: osd
            property bool open: false
            property string icon: "volume_up"
            property real value: 0            // 0..1 for the bar
            property string valueText: ""     // right of the bar ("45%", "Muted")
            property string label: ""         // instead of a bar: text only (microphone, caps lock)
            property bool dim: false          // icon dimmed (e.g. caps lock off)
            property bool ready: false        // only shortly after start, otherwise it flashes while loading
            readonly property real width: 260
            readonly property real fullH: 48
            // Open drawers take priority (the control center has its own sliders -> otherwise shown twice)
            readonly property bool blocked: calendar.open || launch.open || control.open
            property real drawerH: open && !blocked ? fullH : 0
            // When the dashboard/launcher opens, the OSD disappears immediately and the drawer grows in its place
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
        // Once a drawer opens, the OSD is done (otherwise it shows up again afterwards)
        Connections { target: calendar; function onOpenChanged() { if (calendar.open) osd.open = false } }
        Connections { target: launch; function onOpenChanged() { if (launch.open) osd.open = false } }
        Connections { target: control; function onOpenChanged() { if (control.open) osd.open = false } }
        // Only set focus once the window has the keyboard
        Timer { id: launchFocus; interval: 30; onTriggered: launchInput.forceActiveFocus() }

        // Apps (sorted, filtered by the search)
        readonly property var appItems: {
            const q = launchInput.text.trim().toLowerCase()
            const all = [...DesktopEntries.applications.values].filter(d => d.name && !d.noDisplay)
            all.sort((a, b) => a.name.localeCompare(b.name))
            return q === "" ? all : all.filter(d => (d.name || "").toLowerCase().includes(q) || (d.comment || "").toLowerCase().includes(q))
        }
        // Themes with color dots (color1–6 from kitty-colors.conf) and glass color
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
        // Clipboard (cliphist, persistent, up to 750): all entries, newest first. Thumbnails only for the
        // 30 newest images (in $XDG_RUNTIME_DIR/clip), so the drawer opens instantly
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
                // Put the entry back on the clipboard (then paste with Ctrl+V)
                if (i >= 0 && i < clipItems.length)
                    Quickshell.execDetached(["bash", "-c", "printf '%s\\t\\n' \"$1\" | cliphist decode | wl-copy", "_", clipItems[i].id])
            } else if (i >= 0 && i < themeItems.length) {
                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/theme-switch", themeItems[i].name])
            }
            launch.open = false
        }

        Timer { id: ccMoveDone; interval: 300; onTriggered: control.moving = false }

        // A click outside the bar closes all drawers
        HyprlandFocusGrab {
            windows: [bar]
            active: calendar.open || control.open || launch.open
            onCleared: {
                calendar.open = false
                control.open = false
                // opened via shortcut: ignore a release right at the moment of opening
                if (Date.now() - launch.openedAt > 400) launch.open = false
            }
        }

        // --- Screen recording: red dot with time in the bar, click stops ---
        property bool recording: false
        property real recStart: 0
        property int recSecs: 0
        Timer { interval: 1000; running: bar.recording; repeat: true; triggeredOnStart: true
                onTriggered: bar.recSecs = Math.floor((Date.now() - bar.recStart) / 1000) }
        // After a bar restart: is a recording still running? (start time is in $XDG_RUNTIME_DIR/recording)
        Process {
            running: true
            command: ["bash", "-c", "pgrep -x gpu-screen-reco >/dev/null && cat \"$XDG_RUNTIME_DIR/recording\" 2>/dev/null"]
            stdout: StdioCollector { onStreamFinished: { const t = parseInt(text); if (t > 0) { bar.recStart = t * 1000; bar.recording = true } } }
        }

        // --- Notification history (written by quickshell-notify) ---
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
        // "5m ago" etc.; ticks with the bar's clock
        function ago(t) {
            const mins = Math.floor((clock.date.getTime() - t) / 60000)
            return mins < 1 ? "now" : mins < 60 ? mins + "m" : mins < 1440 ? Math.floor(mins / 60) + "h" : Math.floor(mins / 1440) + "d"
        }

        // --- Do Not Disturb: a file that quickshell-notify also watches ---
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

        // --- Night light: hyprsunset on/off ---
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

        // --- Brightness for the slider: same curve as keys and OSD (exponent 4, minimum 150) ---
        property real brightness: 0.5     // 0..1, perceptual
        property int brightnessMax: 0
        Process {
            id: brightnessRead
            command: ["brightnessctl", "-m"]
            stdout: StdioCollector { onStreamFinished: bar.applyBrightness(text) }
        }
        // Parse the output of "brightnessctl -m": device,class,current,percent%,maximum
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
        // Brightness keys write "brightnessctl -m" here -> OSD
        FileView {
            path: Quickshell.env("XDG_RUNTIME_DIR") + "/osd-brightness"
            watchChanges: true
            onFileChanged: reload()
            onLoaded: {
                if (!bar.applyBrightness(text())) return
                osd.show("sunny",
                         bar.brightness, "", "")   // bar only, no percentage (like GNOME/macOS)
            }
        }
        // Caps lock: the keybind writes "true"/"false" (from hyprctl devices) here -> OSD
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

        // --- Media: prefer the player that is currently playing ---
        readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null

        // SUPER+SHIFT+Space hides and shows the bar (qs ipc call bar toggle).
        // While hidden, windows take over the space.
        IpcHandler {
            target: "bar"
            function launcher(): void { launch.toggle("apps") }
            function theme(): void { launch.toggle("theme") }
            function clipboard(): void { launch.toggle("clip") }
            // Overlays (wallpaper, overview …) close the drawers first
            function power(): void {
                if (control.open && control.powerOpen) { control.open = false; return }
                if (!control.open) control.toggle()
                control.powerOpen = true
            }
            // Screen recording (~/.local/bin/record reports start/stop)
            function recStart(): void { bar.recStart = Date.now(); bar.recording = true }
            function recStop(): void { bar.recording = false }
            function closeDrawers(): void { calendar.open = false; control.open = false; launch.open = false }
            function toggle(): void { bar.userHidden = !bar.userHidden }
        }

        // Pause the live wallpaper while windows are open on the active workspace (saves battery).
        // mpvpaper -p doesn't help here, because the background stays visible through gaps and transparency.
        Process {
            id: wallPauseCheck
            command: ["bash", "-c", "n=$(hyprctl activeworkspace -j | jq .windows); if [ \"$n\" -gt 0 ]; then pkill -STOP -x mpvpaper; else pkill -CONT -x mpvpaper; fi"]
        }
        // Wait briefly so several events at once (window closed + workspace switch) trigger only one check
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

        // --- Volume ---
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

        // --- Microphone (only for the OSD when muting) ---
        PwObjectTracker { objects: [Pipewire.defaultAudioSource] }
        Connections {
            target: Pipewire.defaultAudioSource?.audio ?? null
            function onMutedChanged() {
                const m = Pipewire.defaultAudioSource.audio.muted
                osd.show(m ? "mic_off" : "mic", 0, "", m ? "Microphone muted" : "Microphone on")
            }
        }

        // --- Battery ---
        property var batteryDevice: UPower.displayDevice
        property real batteryPct: bar.batteryDevice ? Math.round(bar.batteryDevice.percentage * 100) : 0
        property bool batteryCharging: bar.batteryDevice ? bar.batteryDevice.state === UPowerDeviceState.Charging : false
        property bool batteryPresent: bar.batteryDevice ? bar.batteryDevice.isLaptopBattery : false
        property color batteryColor: bar.batteryCharging ? "#34c759" :
                                      (bar.batteryPct <= 15 ? "#ff3b30" :
                                       bar.batteryPct <= 30 ? "#ff9500" : pal.fg)

        // --- Battery warning: once at 15 %, critical at 5 %. Re-armed only above 20 % –
        // not on the charging status, which flips back and forth briefly on some batteries (otherwise one warning per percent).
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
        property int wifiStrength: 0   // 0-100, converted from RSSI

        // NOTE: interface "wlan0" is hard-coded (check on the laptop: ip link)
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

        // --- Updates (official packages via checkupdates, AUR via yay) ---
        property int updates: 0
        Process {
            id: updCheck
            command: ["bash", "-c", "{ checkupdates 2>/dev/null; yay -Qua 2>/dev/null; } | grep -c ."]
            stdout: StdioCollector { onStreamFinished: bar.updates = parseInt(text) || 0 }
        }
        // first check shortly after start (network), then hourly
        Timer { interval: 90000; running: true; onTriggered: updCheck.running = true }
        Timer { interval: 3600000; running: true; repeat: true; onTriggered: updCheck.running = true }
        // Terminal with yay; recount afterwards
        Process {
            id: updRun
            command: ["kitty", "--title", "Updates", "-e", "bash", "-c", "yay; echo; read -n1 -rsp 'Done – press any key to close'"]
            onExited: updCheck.running = true
        }

        SystemClock { id: clock; precision: SystemClock.Minutes }

        // --- Background: strip + corners curving outward ---
        Shape {
            id: background
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            readonly property real w: width
            readonly property real h: pal.height
            readonly property real r: pal.radius

            // Points of a squircle quarter curve (|x|^p + |y|^p = r^p) around the center (cx, cy),
            // from angle a0 to a1 (in degrees, 0 = right, 90 = down)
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
            // left corner: from bottom-left (180°) to top (270°), right corner: from top (270°) to right (360°)
            readonly property var leftCurve: corner(r, h + r, 180, 270)
            readonly property var rightCurve: corner(w - r, h + r, 270, 360)
            function svg(pts) { return pts.map(q => "L" + q.x.toFixed(2) + "," + q.y.toFixed(2)).join(" ") }

            // Drawers: calendar centered below the clock, control center on the right below the status icons
            readonly property real calH: calendar.drawerH + launch.drawerH + osd.drawerH
            // Width of the center drawer: dashboard or launcher, glides when switching
            property real centerW: osd.drawerH > 0.5 ? osd.width : (launch.open ? launch.width : calendar.width)
            // Only glide when switching between two open drawers. Coming from nothing,
            // open at the right width straight away (otherwise e.g. the OSD starts 640 px wide).
            Behavior on centerW {
                enabled: osd.drawerH <= 0.5 && calendar.drawerH + launch.drawerH > 0.5
                NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
            }
            // 0 = all closed, 1 = one drawer fully open
            readonly property real openness: Math.max(calendar.drawerH / Math.max(1, calendar.fullH),
                                                      control.drawerH / Math.max(1, control.fullH),
                                                      launch.drawerH / Math.max(1, launch.fullH),
                                                      osd.drawerH / osd.fullH)
            readonly property real ccH: control.drawerH
            readonly property real calX: (w - centerW) / 2
            readonly property real ccX: pal.ccFlush ? w - control.width : w - 40 - control.width
            function f(v) { return v.toFixed(2) }
            // One drawer: curved outward at the joint (16), rounded corners at the bottom (18)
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
            // Flush drawer on the right edge: left side as usual, bottom-right blends into the screen edge
            // like the bar, with an outward-curving squircle corner
            function flushRightPath(xl, dh) {
                const jr = Math.min(16, dh)
                const pr = Math.min(18, Math.max(0, dh - jr))
                return "L" + f(xl - jr) + "," + f(h) + " "
                     + "A" + f(jr) + "," + f(jr) + " 0 0 1 " + f(xl) + "," + f(h + jr) + " "
                     + "L" + f(xl) + "," + f(h + dh - pr) + " "
                     + "A" + f(pr) + "," + f(pr) + " 0 0 0 " + f(xl + pr) + "," + f(h + dh) + " "
                     + svg(corner(w - r, h + dh + r, 270, 360))
            }
            // Bottom edge from left to right, drawers in order from the left
            function bottomEdge() {
                const ccOut = ccH > 0.5
                return svg(leftCurve) + " "
                     + drawerPath(calX, centerW, calH)
                     + (pal.ccFlush && ccOut ? flushRightPath(ccX, ccH)
                                             : drawerPath(ccX, control.width, ccH) + svg(rightCurve))
            }

            // Surface: one closed outline
            ShapePath {
                strokeWidth: -1
                // darker when open (35 % -> 65 %) so text stays readable over bright windows
                fillColor: Qt.rgba(pal.glass.r, pal.glass.g, pal.glass.b,
                                   pal.glass.a + (pal.glassOpen - pal.glass.a) * background.openness)
                PathSvg {
                    path: "M0," + (background.h + background.r) + " " + background.bottomEdge()
                          + " L" + background.w + ",0 L0,0 Z"
                }
            }
            // Thin edge along the bottom, the arcs and the drawer
            ShapePath {
                strokeWidth: 1
                strokeColor: pal.line
                fillColor: "transparent"
                PathSvg {
                    path: "M0," + (background.h + background.r) + " " + background.bottomEdge()
                }
            }
        }

        // --- OSD content: icon, bar in the theme color, percentage – or icon + text ---
        // Not part of the click mask: clicks pass through, the OSD catches nothing.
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
                // sticks to the bottom edge -> glides out with the edge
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
                        renderType: Text.NativeRendering   // the Qt default punches holes in overlapping shapes (sun, speaker)
                        font.pixelSize: 20
                        color: pal.fg
                        opacity: osd.dim ? 0.45 : 1
                    }
                    // Bar (volume, brightness)
                    Rectangle {
                        visible: osd.label === ""
                        anchors.verticalCenter: parent.verticalCenter
                        width: 150; height: 4; radius: 2
                        color: Qt.rgba(1, 1, 1, 0.15)
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, osd.value))
                            visible: osd.value > 0.02   // dunkelste Stufe: ganz leer, kein Reststrich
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
                    // Text only (microphone, caps lock)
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

        // --- Launcher / theme picker: center drawer below the clock ---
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
                // While sliding in and out the content hangs on the edge (glides along); when open it stays fixed at the top –
                // otherwise it slides down as if newly opened when a letter is deleted (list gets longer)
                y: launch.open && !launch.opening ? 14 : Math.min(14, parent.height - implicitHeight - 14)
                opacity: Math.min(1, launch.drawerH / launch.fullH * 1.5)
                spacing: 10

                // Search field (filters apps or themes)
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
                            // Delete removes the selected clipboard entry (when the search is empty)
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
                    // Clipboard: clear the whole history (like "Clear all" for notifications)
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
                    // at most 7 rows, then scroll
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

                        // App: icon + name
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

                        // Theme: color swatch with dots + name, active one with a check mark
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
                        // Clipboard: image preview or text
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

                        // Selection follows the mouse only when it moves
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPositionChanged: launchList.currentIndex = lrow.index
                            // Right-click removes an entry from the clipboard
                            onClicked: (m) => {
                                if (m.button === Qt.RightButton) { if (launch.mode === "clip") bar.clipDelete(lrow.index); return }
                                bar.launchRun(lrow.index)
                            }
                        }
                    }
                }
            }
        }

        // --- Drawer: content slides out with the edge ---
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
                // sticks to the bottom edge of the drawer -> glides out with it
                y: parent.height - height - 12
                opacity: Math.min(1, calendar.drawerH / calendar.fullH * 1.5)

                Column {
                    id: calColumn
                    x: 12
                    width: 232
                    spacing: 6

                    // Mouse wheel scrolls through the months (only over the calendar)
                    WheelHandler {
                        property real acc: 0
                        onWheel: (e) => {
                            acc += e.angleDelta.y
                            while (acc >= 120) { calendar.move(-1); acc -= 120 }
                            while (acc <= -120) { calendar.move(1); acc += 120 }
                        }
                    }

                    // Header: month + year, arrows to navigate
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
                            // Clicking the title jumps back to today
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

                    // Weekdays, Monday first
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

                    // 6 weeks x 7 days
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
                                    // dark number on light accent colors, white otherwise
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

                // --- Dashboard on the right: greeting, weather, system, music ---
                Column {
                    id: dashRight
                    x: calColumn.x + calColumn.width + 16
                    width: parent.width - x - 14
                    spacing: 8

                    // Greeting + uptime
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

                        // Weather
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

                        // System: CPU, RAM, storage as thin bars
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

                    // Music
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
                            // Progress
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
                            // Controls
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


        // --- Control center drawer ---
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
                // While sliding out the content sticks to the bottom edge (glides out with it); when open it stays
                // fixed at the top – otherwise everything jumps when the history gets shorter
                y: Math.min(14, parent.height - implicitHeight - 14)
                opacity: Math.min(1, control.drawerH / control.fullH * 1.5)
                spacing: 8

                // Header: battery on the left, lock + power off on the right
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
                        // Updates available: small pill, click opens yay in a terminal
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
                            // Material Symbols: lock / power – power expands the row of actions below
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

                // Power row: expands below the header (instead of a separate power menu)
                Item {
                    id: powerRow
                    width: parent.width
                    height: control.powerOpen ? 58 : 0
                    visible: height > 0.5
                    clip: true
                    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    // One surface, four fields (fewer boxes, calmer)
                    Rectangle {
                        width: parent.width
                        height: 58
                        radius: 14
                        color: Qt.rgba(1, 1, 1, 0.07)
                        // hangs on the bottom edge of the row -> glides out like the drawers
                        y: parent.height - 58
                        opacity: Math.min(1, parent.height / 58 * 1.5)
                        Row {
                            id: powerBtns
                            anchors.fill: parent
                            anchors.margins: 4
                            Repeater {
                                // Like GNOME: lock has its own button in the header, the rest goes here.
                                // Material Symbols: moon / rotate-ccw / power / log-out
                                model: [{ icon: "bedtime", label: "Sleep",    cmd: "systemctl suspend" },
                                        { icon: "restart_alt", label: "Restart",  cmd: "systemctl reboot" },
                                        { icon: "power_settings_new", label: "Shut down", cmd: "systemctl poweroff" },
                                        { icon: "logout", label: "Log out",  cmd: "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'" }]
                                delegate: Rectangle {
                                    id: pBtn
                                    required property var modelData
                                    width: powerBtns.width / 4
                                    height: powerBtns.height
                                    radius: 10
                                    color: pArea.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 4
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
                                            color: Qt.rgba(pal.fg.r, pal.fg.g, pal.fg.b, 0.8)
                                            font.family: "sans-serif"
                                            font.pixelSize: 11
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
                }

                // Quick toggles 2 x 2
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

                // Power profile (power-profiles-daemon): flat segmented switch, selection only subtly tinted
                Rectangle {
                    width: parent.width
                    height: 44
                    radius: 14
                    color: Qt.rgba(1, 1, 1, 0.07)
                    Row {
                        id: profileRow
                        anchors.fill: parent
                        anchors.margins: 4
                        Repeater {
                            // Material Symbols: leaf / scale / zap
                            model: [{ p: PowerProfile.PowerSaver, icon: "eco", name: "Saver" },
                                    { p: PowerProfile.Balanced, icon: "balance", name: "Balanced" },
                                    { p: PowerProfile.Performance, icon: "bolt", name: "Performance" }]
                            delegate: Rectangle {
                                id: seg
                                required property var modelData
                                readonly property bool sel: PowerProfiles.profile === modelData.p
                                // selected: accent color on a faint accent surface; otherwise muted
                                readonly property color ink: sel ? pal.accent : Qt.rgba(pal.fg.r, pal.fg.g, pal.fg.b, 0.8)
                                width: profileRow.width / 3
                                height: profileRow.height
                                radius: 10
                                color: sel ? Qt.rgba(pal.accent.r, pal.accent.g, pal.accent.b, 0.20)
                                           : (segArea.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent")
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: seg.modelData.icon
                                        font.family: "Material Symbols Rounded"
                                        font.variableAxes: ({ "FILL": 0, "wght": 500 })
                                        renderType: Text.NativeRendering
                                        font.pixelSize: 16
                                        color: seg.ink
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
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
                }

                // Sliders: volume and brightness share one card
                Rectangle {
                    width: parent.width
                    height: sliderCol.implicitHeight + 8
                    radius: 14
                    color: Qt.rgba(1, 1, 1, 0.07)
                    Column {
                        id: sliderCol
                        anchors.centerIn: parent
                        width: parent.width
                        CcSlider {
                            width: parent.width
                            height: 38
                            color: "transparent"
                            fg: pal.fg; accent: pal.accent
                            // Material Symbols: volume-x / volume-2
                            icon: bar.muted ? "volume_off" : "volume_up"
                            value: bar.muted ? 0 : bar.volumePct / 100
                            onMoved: (v) => { if (bar.sink?.audio) { bar.sink.audio.muted = false; bar.sink.audio.volume = v } }
                            onIconClicked: if (bar.sink?.audio) bar.sink.audio.muted = !bar.sink.audio.muted
                        }
                        CcSlider {
                            width: parent.width
                            height: 38
                            color: "transparent"
                            fg: pal.fg; accent: pal.accent
                            icon: "sunny"   // Material Symbols: classic sun with free-standing rays
                            value: bar.brightness
                            onMoved: (v) => bar.setBrightness(v)
                        }
                    }
                }

                // --- Notification history ---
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
                    // at most 4 visible, the rest via mouse wheel
                    height: Math.min(bar.history.length, 4) * 60 - (bar.history.length > 0 ? 6 : 0)
                    clip: true
                    // Height glides when an entry disappears – no jump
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
                        // Click (left or right) removes the entry – like for notifications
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

        // Re-read brightness while the control center is open (keys, hypridle)
        Timer { interval: 500; repeat: true; running: control.open; onTriggered: brightnessRead.running = true }

        // Re-read Wi-Fi status shortly after toggling
        Timer { id: wifiCheckLater; interval: 1500; onTriggered: wifiCheck.running = true }

        // Content sits only in the strip
        Item {
            id: strip
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: pal.height

            // --- Left: workspaces as numbers ---
            // Always 10 fixed slots. Visible are 1 up to the highest used or current
            // workspace, empty ones in between very faint. Nothing gets rebuilt when switching.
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

                        // reveal: 0 = collapsed, 1 = visible – only this is animated
                        property real reveal: shown ? 1 : 0
                        Behavior on reveal { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

                        height: pal.height
                        width: reveal * 24
                        opacity: reveal
                        clip: true

                        // Active workspace: round surface behind the number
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

                            // An urgent workspace pulses gently until you switch to it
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
                            // Hyprland 0.56 with Lua config: commands in Lua syntax
                            onClicked: Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.focus({ workspace = "' + slot.wsId + '" })'])
                        }
                    }
                }
            }

            // --- Center (only when pal.clockRight is false): time, date on hover, click = calendar ---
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
                        font.weight: Font.DemiBold   // clock as an eye-catcher, without tnum (otherwise a 1 with a foot)
                        color: pal.fg
                    }
                }
                MouseArea {
                    id: clockCenterHover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    // Left: month calendar, right: calcure
                    onClicked: (mouse) => { if (mouse.button === Qt.RightButton) calcureCmd.running = true; else calendar.toggle() }
                }
            }

            // --- Right: Wi-Fi, Bluetooth, volume, battery, power ---
            Row {
                id: statusRow
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                // Recording in progress: red dot + time, click stops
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
                            // slow pulse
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

                // Dot: unread notifications in the history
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

                // Wi-Fi: bars depending on signal strength, network name on hover
                StatusItem {
                    fg: pal.fg
                    hoverColor: pal.hover
                    // Material Symbols: wifi_off / wifi / wifi_2_bar / wifi_1_bar (always arc style)
                    iconSize: 14   // the Wi-Fi glyph is very wide
                    icon: !bar.wifiConnected ? "wifi_off" :
                          bar.wifiStrength > 66 ? "wifi" :
                          bar.wifiStrength > 33 ? "wifi_2_bar" : "wifi_1_bar"
                    dimmed: !bar.wifiConnected
                    label: bar.wifiConnected ? bar.wifiSsid : "Disconnected"
                    onClicked: control.toggle()
                }

                // Bluetooth: connected device on hover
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

                // Volume: percentage on hover
                StatusItem {
                    fg: pal.fg
                    hoverColor: pal.hover
                    // Material Symbols: volume-x / volume / volume-1 / volume-2
                    iconSize: 17   // the volume glyph is small
                    icon: bar.muted ? "volume_off" :
                          bar.volumePct === 0 ? "volume_mute" :
                          bar.volumePct < 50 ? "volume_down" : "volume_up"
                    dimmed: bar.muted
                    label: bar.muted ? "Muted" : bar.volumePct + "%"
                    onClicked: control.toggle()
                }

                // Battery: drawn by hand, percentage on hover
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

                                // While charging the fill breathes slowly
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

                // Power lives in the control center (like macOS / GNOME / caelestia)

                // Date and clock on the far right like macOS (when pal.clockRight), click opens the calendar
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
                            font.weight: Font.DemiBold   // clock as an eye-catcher, without tnum (otherwise a 1 with a foot)
                            color: pal.fg
                        }
                    }
                    MouseArea {
                        id: clockRightHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        // Left: month calendar, right: calcure
                        onClicked: (mouse) => { if (mouse.button === Qt.RightButton) calcureCmd.running = true; else calendar.toggle() }
                    }
                }
            }
        }
    }
}
