import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

ShellRoot {
    PanelWindow {
        id: bar
        anchors.top: true
        anchors.left: true
        anchors.right: true
        implicitHeight: 44
        color: "transparent"
        WlrLayershell.namespace: "quickshell"

        FileView {
            id: colorFile
            path: Qt.resolvedUrl(Quickshell.env("HOME") + "/.config/quickshell/colors.json")
            watchChanges: true
            onFileChanged: reload()
            JsonAdapter {
                id: adapter
                property string surface: "1a1a1a"
                property string textColor: "e2e2e2"
                property string primary: "ffffff"
                property string secondary: "c6c6c6"
            }
        }

        PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
        property var sink: Pipewire.defaultAudioSink
        property real volumePct: sink?.audio ? Math.round(sink.audio.volume * 100) : 0
        property bool muted: sink?.audio?.muted ?? false

        function adjustVolume(delta) {
            if (!sink?.audio) return
            sink.audio.muted = false
            sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + delta))
        }

        property var batteryDevice: UPower.displayDevice
        property real batteryPct: bar.batteryDevice ? Math.round(bar.batteryDevice.percentage * 100) : 0
        property bool batteryCharging: bar.batteryDevice ? bar.batteryDevice.state === UPowerDeviceState.Charging : false
        property bool batteryPresent: bar.batteryDevice ? bar.batteryDevice.isLaptopBattery : false
        property color batteryColor: bar.batteryCharging ? "#34c759" :
                                      (bar.batteryPct <= 15 ? "#ff3b30" :
                                       bar.batteryPct <= 30 ? "#ff9500" : ("#" + adapter.textColor))

        property bool wifiConnected: false
        property string wifiSsid: ""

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
                    } else {
                        bar.wifiConnected = false
                        bar.wifiSsid = ""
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
                anchors.centerIn: parent
                spacing: 8
                Repeater {
                    model: 10
                    Rectangle {
                        property var ws: Hyprland.workspaces.values.find(w => w.id === index + 1)
                        property bool isActive: Hyprland.focusedWorkspace?.id === (index + 1)
                        width: isActive ? 22 : 8
                        height: 8
                        radius: 4
                        color: isActive ? ("#" + adapter.primary) : (ws ? ("#" + adapter.secondary) : Qt.rgba(1, 1, 1, 0.15))
                        Behavior on width { NumberAnimation { duration: 100; easing.type: Easing.OutQuad } }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            onClicked: Hyprland.dispatch("workspace " + (index + 1))
                        }
                    }
                }
            }
        }

        // --- Mitte: Uhr ---
        Rectangle {
            id: centerPill
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: clockText.implicitWidth + 24
            height: 32
            radius: 18
            color: Qt.rgba(0, 0, 0, 0.35)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.18)
            Text {
                id: clockText
                anchors.centerIn: parent
                text: Qt.formatDateTime(clock.date, "hh:mm")
                color: "#" + adapter.textColor
                font.family: "Maple Mono NF"
                font.pixelSize: 14
                font.bold: true
            }
            MouseArea { anchors.fill: parent; onClicked: calcureCmd.running = true }
        }

        // --- Rechts: Wifi / Bluetooth / Lautstaerke / Akku / Power ---
        Row {
            id: rightIslands
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Rectangle {
                width: 32
                height: 32
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)
                Text {
                    id: wifiIcon
                    anchors.centerIn: parent
                    text: "\uf1eb"
                    font.family: "Maple Mono NF"
                    font.pixelSize: 12
                    color: "#" + adapter.textColor
                    opacity: bar.wifiConnected ? 1.0 : 0.35
                }
                MouseArea { anchors.fill: parent; onClicked: iwctlCmd.running = true }
            }

            Rectangle {
                width: 32
                height: 32
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)
                Text {
                    id: btIcon
                    anchors.centerIn: parent
                    text: "\uf294"
                    font.family: "Maple Mono NF"
                    font.pixelSize: 12
                    color: Bluetooth.defaultAdapter?.enabled ? ("#" + adapter.textColor) : Qt.rgba(1, 1, 1, 0.35)
                }
                MouseArea { anchors.fill: parent; onClicked: bluetuiCmd.running = true }
            }

            Rectangle {
                width: volumeContent.implicitWidth + 20
                height: 32
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)
                RowLayout {
                    id: volumeContent
                    anchors.centerIn: parent
                    spacing: 9
                    opacity: bar.muted ? 0.35 : 1.0
                    Text {
                        text: bar.volumePct > 50 ? "\uf028" : "\uf027"
                        font.family: "Maple Mono NF"
                        font.pixelSize: 12
                        color: "#" + adapter.textColor
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 16
                    }
                    Text {
                        text: String(bar.volumePct).padStart(3, " ")
                        font.family: "Maple Mono NF"
                        font.pixelSize: 14
                        font.bold: true
                        color: "#" + adapter.textColor
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: audioCmd.running = true
                    onWheel: wheel => bar.adjustVolume(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
                }
            }

            Rectangle {
                visible: bar.batteryPresent
                width: batteryContent.implicitWidth + 20
                height: 32
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)
                RowLayout {
                    id: batteryContent
                    anchors.centerIn: parent
                    spacing: 3
                    Text {
                        text: bar.batteryCharging ? "\uf0e7" :
                              (bar.batteryPct > 75 ? "\uf240" :
                               bar.batteryPct > 50 ? "\uf241" :
                               bar.batteryPct > 25 ? "\uf242" :
                               bar.batteryPct > 10 ? "\uf243" : "\uf244")
                        font.family: "Maple Mono NF"
                        font.pixelSize: 12
                        color: bar.batteryColor
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 16
                    }
                    Text {
                        text: String(bar.batteryPct).padStart(3, " ") + "%"
                        font.family: "Maple Mono NF"
                        font.pixelSize: 14
                        font.bold: true
                        color: bar.batteryColor
                    }
                }
            }

            Rectangle {
                width: 32
                height: 32
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)
                Text {
                    id: powerIcon
                    anchors.centerIn: parent
                    text: "\uf011"
                    font.family: "Maple Mono NF"
                    font.pixelSize: 12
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
