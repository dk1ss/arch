import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Bluetooth
import QtQuick
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

ShellRoot {

    // Ein Eintrag in der Status-Pille: Icon, beim Drüberfahren klappt ein Text aus.
    component StatusItem: Item {
        id: item
        property string icon: ""
        property string label: ""
        property bool dimmed: false
        property color fg: "white"
        signal clicked()

        readonly property bool hovered: mouse.containsMouse
        height: 32
        clip: true
        width: 30 + (hovered && label !== "" ? labelText.width + 8 : 0)
        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }

        Text {
            x: 0
            width: 30
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: item.icon
            font.family: "lucide"
            font.pixelSize: 16
            color: item.fg
            opacity: item.dimmed ? 0.45 : 1.0
        }

        Text {
            id: labelText
            x: 30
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

    PanelWindow {
        id: bar
        anchors.top: true
        anchors.left: true
        anchors.right: true
        implicitHeight: 44
        color: "transparent"
        WlrLayershell.namespace: "quickshell"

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
                                       bar.batteryPct <= 30 ? "#ff9500" : ("#" + adapter.textColor))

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

        SystemClock { id: clock; precision: SystemClock.Seconds }

        // --- Links: Workspaces ---
        // Es gibt immer 10 feste Punkte. Sichtbar sind die von 1 bis zum höchsten
        // benutzten bzw. aktuellen Workspace, leere dazwischen ganz schwach.
        // Dadurch stimmt die Position immer, und beim Wechseln wird nichts neu aufgebaut.
        property int maxWorkspace: Math.min(10, Math.max(1,
            Hyprland.focusedWorkspace?.id ?? 1,
            ...Hyprland.workspaces.values.filter(w => w.id > 0 && w.id <= 10).map(w => w.id)))

        Rectangle {
            id: leftPill
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: 32
            width: leftRow.implicitWidth + 24
            radius: 18
            color: Qt.rgba(0, 0, 0, 0.35)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.18)

            Row {
                id: leftRow
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0
                Repeater {
                    model: 10
                    Item {
                        id: slot
                        property int wsId: index + 1
                        property bool shown: wsId <= bar.maxWorkspace
                        property var ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
                        property bool isActive: Hyprland.focusedWorkspace?.id === wsId
                        property bool isUrgent: (ws?.urgent ?? false) && !isActive

                        // reveal: 0 = eingeklappt, 1 = sichtbar. Nur das wird beim Auftauchen/
                        // Verschwinden animiert. Beim Wechseln des aktiven Punkts folgt die Breite
                        // dem Punkt direkt, sonst frisst er kurz den Abstand zum Nachbarn.
                        property real reveal: shown ? 1 : 0
                        Behavior on reveal { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

                        height: 32
                        width: reveal * (dot.width + (index === 0 ? 0 : 8))
                        opacity: reveal
                        clip: true

                        Rectangle {
                            id: dot
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: slot.isActive ? 22 : 8
                            height: 8
                            radius: 4
                            color: slot.isActive ? ("#" + adapter.primary) :
                                   slot.isUrgent ? "#ff9500" :
                                   slot.ws ? ("#" + adapter.secondary) : Qt.rgba(1, 1, 1, 0.15)
                            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }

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
        }

        // --- Mitte: Uhr ---
        // Beim Drüberfahren klappt das Datum davor aus, Klick öffnet den Kalender.
        Rectangle {
            id: centerPill
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: clockItem.width + 24
            height: 32
            radius: 18
            color: Qt.rgba(0, 0, 0, 0.35)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.18)

            Item {
                id: clockItem
                anchors.centerIn: parent
                height: 32
                clip: true
                readonly property bool hovered: clockHover.containsMouse
                readonly property real extra: dateText.implicitWidth + 8
                width: clockText.implicitWidth + (hovered ? extra : 0)
                Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

                // 0 = zu, 1 = ganz offen. Der Text wird erst sichtbar, wenn Platz da ist.
                readonly property real openness: Math.max(0, Math.min(1, (width - clockText.implicitWidth) / extra))

                Text {
                    id: dateText
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd, d MMM")
                    font.family: "sans-serif"
                    font.pixelSize: 12
		    font.weight: Font.Medium
                    color: "#" + adapter.textColor
                    opacity: 0.7 * Math.pow(clockItem.openness, 3)
                }

                Text {
                    id: clockText
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(clock.date, "hh:mm")
                    color: "#" + adapter.textColor
                    font.family: "sans-serif"
                    font.pixelSize: 14
                    font.bold: true
                    font.features: { "tnum": 1 }
		}

                MouseArea {
                    id: clockHover
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: calcureCmd.running = true
                }
            }
        }

        // --- Rechts: eine Status-Pille + Power ---
        Row {
            id: rightIslands
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            // Status-Pille: WLAN, Bluetooth, Lautstärke, Akku
            Rectangle {
                height: 32
                width: statusRow.implicitWidth + 12
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)

                Row {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 0

                    // WLAN: Balken je nach Signalstärke, Netzwerkname beim Drüberfahren
                    StatusItem {
                        fg: "#" + adapter.textColor
                        // Lucide: wifi-off / wifi / wifi-high / wifi-low / wifi-zero
                        icon: !bar.wifiConnected ? "\ue1af" :
                              bar.wifiStrength > 75 ? "\ue1ae" :
                              bar.wifiStrength > 50 ? "\ue5f7" :
                              bar.wifiStrength > 25 ? "\ue5f8" : "\ue5f9"
                        dimmed: !bar.wifiConnected
                        label: bar.wifiConnected ? bar.wifiSsid : "Disconnected"
                        onClicked: iwctlCmd.running = true
                    }

                    // Bluetooth: verbundenes Gerät beim Drüberfahren
                    StatusItem {
                        fg: "#" + adapter.textColor
                        // Lucide: bluetooth-off / bluetooth-connected / bluetooth
                        icon: !bar.btEnabled ? "\ue1b9" :
                              bar.btDevice ? "\ue1b8" : "\ue05c"
                        dimmed: !bar.btEnabled
                        label: !bar.btEnabled ? "Off" : (bar.btDevice ? bar.btDevice.name : "On")
                        onClicked: bluetuiCmd.running = true
                    }

                    // Lautstärke: Prozent beim Drüberfahren
                    StatusItem {
                        fg: "#" + adapter.textColor
                        // Lucide: volume-x / volume / volume-1 / volume-2
                        icon: bar.muted ? "\ue1ac" :
                              bar.volumePct === 0 ? "\ue1a9" :
                              bar.volumePct < 50 ? "\ue1aa" : "\ue1ab"
                        dimmed: bar.muted
                        label: bar.muted ? "Muted" : bar.volumePct + "%"
                        onClicked: audioCmd.running = true
                    }

                    // Akku: selbst gezeichnet, Prozent beim Drüberfahren
                    Item {
                        id: batteryItem
                        visible: bar.batteryPresent
                        height: 32
                        clip: true
                        property bool hovered: batteryHover.containsMouse
                        width: 34 + (hovered ? batteryPctText.implicitWidth + 8 : 0)
                        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }

                        Item {
                            x: 5
                            width: 24
                            height: 11
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: 21
                                height: 11
                                radius: 3
                                color: "transparent"
                                border.width: 1.5
                                border.color: Qt.rgba(1, 1, 1, 0.55)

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
                                color: Qt.rgba(1, 1, 1, 0.55)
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
                }
            }

            // Power bleibt ein eigener Kreis
            Rectangle {
                width: 32
                height: 32
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)
                Text {
                    anchors.centerIn: parent
                    text: "\ue140"   // Lucide: power
                    font.family: "lucide"
                    font.pixelSize: 16
                    color: "#" + adapter.textColor
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: Quickshell.execDetached(["bash", "-c", Quickshell.env("HOME") + "/.local/bin/toggle-power"])
                }
            }
        }
    }
}
