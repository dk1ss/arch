import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire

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

        PwObjectTracker {
            objects: [Pipewire.defaultAudioSink]
        }
        property var sink: Pipewire.defaultAudioSink
        property real volumePct: sink?.audio ? Math.round(sink.audio.volume * 100) : 0
        property bool muted: sink?.audio?.muted ?? false

        function adjustVolume(delta) {
            if (!sink?.audio) return
            sink.audio.muted = false
            sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + delta))
        }

        property bool wifiConnected: false
        property string wifiSsid: ""
	property int wifiRssi: -100 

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

        Process { id: calcureCmd; command: ["kitty", "-e", "calcure"]; running: false }
	Process { id: iwctlCmd; command: ["kitty", "-e", "impala"]; running: false }
        Process { id: bluetuiCmd; command: ["kitty", "-e", "bluetui"]; running: false }
        Process { id: audioCmd; command: ["kitty", "-e", "wiremix"]; running: false }

        SystemClock {
            id: clock
            precision: SystemClock.Seconds
        }

        // --- Linke Insel: Workspaces ---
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
	        // --- Rechte Reihe: Uhrzeit / Wifi / Bluetooth / Lautstaerke / Power, einzeln ---
        Row {
            id: rightIslands
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Rectangle {
                width: clockText.implicitWidth + 20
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
		    font.pixelSize: 13
		    font.bold: true
		}
		
		MouseArea {
		        anchors.fill: parent
		        onClicked: calcureCmd.running = true
		    }
            }

            Rectangle {
                width: wifiIcon.implicitWidth + 20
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
		    font.pixelSize: 13
		    color: "#" + adapter.textColor
		    opacity: bar.wifiConnected ? 1.0 : 0.35
		}

                MouseArea {
                    anchors.fill: parent
                    onClicked: iwctlCmd.running = true
                }
            }

            Rectangle {
                width: btIcon.implicitWidth + 20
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
                    font.pixelSize: 15
                    color: Bluetooth.defaultAdapter?.enabled ? ("#" + adapter.textColor) : Qt.rgba(1, 1, 1, 0.35)
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: bluetuiCmd.running = true
                }
            }

            Rectangle {
		width: Math.max(volumeContent.implicitWidth + 20, 75)
                height: 32
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)

                RowLayout {
                    id: volumeContent
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: bar.muted ? "\uf6a9" : (bar.volumePct > 50 ? "\uf028" : "\uf027")
                        font.family: "Maple Mono NF"
                        font.pixelSize: 13
                        color: "#" + adapter.textColor
                    }
                    Text {
                        text: bar.volumePct + "%"
                        font.family: "Maple Mono NF"
                        font.pixelSize: 13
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
                width: powerIcon.implicitWidth + 20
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
                    font.pixelSize: 13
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
