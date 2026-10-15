import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Shapes
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Durchgehende Bar oben, Glas, nach außen gewölbte Ecken.
// Alle Farben der Bar stehen in "pal" – ein heller Modus muss später nur dort ansetzen.
ShellRoot {

    // Ein Eintrag rechts: Icon, beim Drüberfahren klappt ein Text aus.
    component StatusItem: Item {
        id: item
        property string icon: ""
        property string label: ""
        property bool dimmed: false
        // Inline-Komponenten sehen die IDs der Datei nicht – Farben kommen von außen
        property color fg: "white"
        property color hoverColor: Qt.rgba(1, 1, 1, 0.10)
        signal clicked()

        readonly property bool hovered: mouse.containsMouse
        height: 28
        clip: true
        width: 28 + (hovered && label !== "" ? labelText.width + 6 : 0)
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
            width: 28
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: item.icon
            font.family: "lucide"
            font.pixelSize: 15
            color: item.fg
            opacity: item.dimmed ? 0.45 : 1.0
        }

        Text {
            id: labelText
            x: 28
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

    // --- Farben und Maße an einer Stelle ---
    QtObject {
        id: pal
        readonly property color fg: "#" + adapter.textColor          // Schrift und Icons
        readonly property color fgDim: Qt.rgba(fg.r, fg.g, fg.b, 0.55) // belegte Workspaces
        readonly property color accent: "#" + adapter.primary            // Theme-Akzent (heute im Kalender)
        readonly property color fgFaint: Qt.rgba(fg.r, fg.g, fg.b, 0.25) // leere Workspaces
        // Fläche: schwarzes Glas mit Blur (Theme-Farbe `surface` ausprobiert – grau gefiel nicht)
        readonly property color glass: Qt.rgba(0, 0, 0, 0.35)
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
    }

    FileView {
        id: colorFile
        path: Qt.resolvedUrl(Quickshell.env("HOME") + "/.config/quickshell/colors.json")
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: adapter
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
        implicitHeight: pal.height + pal.radius
        exclusiveZone: pal.height
        color: "transparent"
        WlrLayershell.namespace: "quickshell"
        // Klicks nur auf dem Streifen abfangen, darunter bleiben die Fenster bedienbar
        mask: Region { item: strip }

        // SUPER+SHIFT+Leertaste blendet die Bar aus und wieder ein (qs ipc call bar toggle).
        // Ausgeblendet geben die Fenster den Platz frei.
        IpcHandler {
            target: "bar"
            function toggle(): void { bar.visible = !bar.visible }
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

        // --- Akku ---
        property var batteryDevice: UPower.displayDevice
        property real batteryPct: bar.batteryDevice ? Math.round(bar.batteryDevice.percentage * 100) : 0
        property bool batteryCharging: bar.batteryDevice ? bar.batteryDevice.state === UPowerDeviceState.Charging : false
        property bool batteryPresent: bar.batteryDevice ? bar.batteryDevice.isLaptopBattery : false
        property color batteryColor: bar.batteryCharging ? "#34c759" :
                                      (bar.batteryPct <= 15 ? "#ff3b30" :
                                       bar.batteryPct <= 30 ? "#ff9500" : pal.fg)

        // --- Akku-Warnung: einmal bei 15 %, kritisch bei 5 %, nach dem Laden wieder scharf ---
        property int warnedLevel: 100
        onBatteryPctChanged: checkBattery()
        onBatteryChargingChanged: checkBattery()
        function checkBattery() {
            if (!bar.batteryPresent) return
            if (bar.batteryCharging) { bar.warnedLevel = 100; return }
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
        property string wifiSsid: ""
        property int wifiStrength: 0   // 0-100, aus RSSI umgerechnet

        // HINWEIS: Interface "wlan0" ist hart kodiert (auf dem Laptop pruefen: ip link)
        Process {
            id: wifiCheck
            command: ["iwctl", "station", "wlan0", "show"]
            running: false
            stdout: StdioCollector {
                onStreamFinished: {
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

            // Fläche: ein geschlossener Umriss
            ShapePath {
                strokeWidth: -1
                fillColor: pal.glass
                PathSvg {
                    path: "M0,0 L" + background.w + ",0 "
                          + background.svg(background.rightCurve.slice().reverse())
                          + " " + background.svg(background.leftCurve.slice().reverse()) + " Z"
                }
            }
            // Feine Kante entlang der Unterseite und der Bögen
            ShapePath {
                strokeWidth: 1
                strokeColor: pal.line
                fillColor: "transparent"
                PathSvg {
                    path: "M0," + (background.h + background.r) + " "
                          + background.svg(background.leftCurve) + " " + background.svg(background.rightCurve)
                }
            }
        }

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
                            font.weight: slot.isActive ? Font.DemiBold : Font.Medium
                            font.features: { "tnum": 1 }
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
                            onClicked: Hyprland.dispatch("workspace " + slot.wsId)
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
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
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

                // WLAN: Balken je nach Signalstärke, Netzwerkname beim Drüberfahren
                StatusItem {
                    fg: pal.fg
                    hoverColor: pal.hover
                    // Lucide: wifi-off / wifi / wifi-high / wifi-low / wifi-zero
                    icon: !bar.wifiConnected ? "" :
                          bar.wifiStrength > 75 ? "" :
                          bar.wifiStrength > 50 ? "" :
                          bar.wifiStrength > 25 ? "" : ""
                    dimmed: !bar.wifiConnected
                    label: bar.wifiConnected ? bar.wifiSsid : "Disconnected"
                    onClicked: iwctlCmd.running = true
                }

                // Bluetooth: verbundenes Gerät beim Drüberfahren
                StatusItem {
                    fg: pal.fg
                    hoverColor: pal.hover
                    // Lucide: bluetooth-off / bluetooth-connected / bluetooth
                    icon: !bar.btEnabled ? "" :
                          bar.btDevice ? "" : ""
                    dimmed: !bar.btEnabled
                    label: !bar.btEnabled ? "Off" : (bar.btDevice ? bar.btDevice.name : "On")
                    onClicked: bluetuiCmd.running = true
                }

                // Lautstärke: Prozent beim Drüberfahren
                StatusItem {
                    fg: pal.fg
                    hoverColor: pal.hover
                    // Lucide: volume-x / volume / volume-1 / volume-2
                    icon: bar.muted ? "" :
                          bar.volumePct === 0 ? "" :
                          bar.volumePct < 50 ? "" : ""
                    dimmed: bar.muted
                    label: bar.muted ? "Muted" : bar.volumePct + "%"
                    onClicked: audioCmd.running = true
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

                    MouseArea { id: batteryHover; anchors.fill: parent; hoverEnabled: true }
                }

                // Power: gehört jetzt mit in die Reihe
                StatusItem {
                    fg: pal.fg
                    hoverColor: pal.hover
                    icon: ""   // Lucide: power
                    onClicked: Quickshell.execDetached(["bash", "-c", Quickshell.env("HOME") + "/.local/bin/toggle-power"])
                }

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
                            font.weight: Font.DemiBold
                            font.features: { "tnum": 1 }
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

    // --- Monatskalender: Klick auf die Uhr, schwebt mittig unter der Bar ---
    PanelWindow {
        id: calendar
        anchors.top: true
        margins.top: pal.height + 8
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 300
        implicitHeight: calBox.implicitHeight
        color: "transparent"
        visible: false
        WlrLayershell.namespace: "quickshell-calendar"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        // angezeigter Monat (immer der 1.)
        property date shown: new Date()
        readonly property date today: clock.date

        function toggle() {
            if (!visible) {
                const d = new Date()
                shown = new Date(d.getFullYear(), d.getMonth(), 1)
            }
            visible = !visible
        }
        function move(n) { shown = new Date(shown.getFullYear(), shown.getMonth() + n, 1) }

        // Klick außerhalb schließt den Kalender
        HyprlandFocusGrab {
            windows: [calendar]
            active: calendar.visible
            onCleared: calendar.visible = false
        }

        Rectangle {
            id: calBox
            width: parent.width
            implicitHeight: calColumn.implicitHeight + 32
            radius: 18
            color: Qt.rgba(0, 0, 0, 0.35)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.12)
            focus: true
            Keys.onEscapePressed: calendar.visible = false
            Keys.onLeftPressed: calendar.move(-1)
            Keys.onRightPressed: calendar.move(1)

            // Mausrad blättert durch die Monate
            WheelHandler {
                property real acc: 0
                onWheel: (e) => {
                    acc += e.angleDelta.y
                    while (acc >= 120) { calendar.move(-1); acc -= 120 }
                    while (acc <= -120) { calendar.move(1); acc += 120 }
                }
            }

            Column {
                id: calColumn
                anchors.top: parent.top
                anchors.topMargin: 16
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 32
                spacing: 10

                // Kopf: Monat + Jahr, Pfeile zum Blättern
                Item {
                    width: parent.width
                    height: 28
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: calendar.shown.toLocaleDateString(Qt.locale("en_US"), "MMMM yyyy")
                        color: pal.fg
                        font.family: "sans-serif"
                        font.pixelSize: 15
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
                            model: [{ icon: "", dir: -1 }, { icon: "", dir: 1 }]   // Lucide: chevron-left / chevron-right
                            delegate: Rectangle {
                                required property var modelData
                                width: 28; height: 28; radius: 8
                                color: navArea.containsMouse ? pal.hover : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.modelData.icon
                                    font.family: "lucide"
                                    font.pixelSize: 16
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
                            font.pixelSize: 11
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
                            height: 34

                            Rectangle {
                                anchors.centerIn: parent
                                width: 30; height: 30; radius: 15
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
        }
    }
}
