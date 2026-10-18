import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Power-Menü: gleicher Stil wie Launcher und Theme-Picker.

    PanelWindow {
        id: root
        signal closeRequested()
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "power-menu"

        FileView {
            id: colorFile
            path: Qt.resolvedUrl(Quickshell.env("HOME") + "/.config/quickshell/colors.json")
            watchChanges: true
            onFileChanged: reload()
            JsonAdapter {
                id: adapter
                property string glass: "000000"
                property string textColor: "e2e2e2"
            }
        }

        readonly property var actions: [
            { label: "Lock", cmd: "loginctl lock-session" },
            { label: "Sleep", cmd: "systemctl suspend" },
            { label: "Reboot", cmd: "systemctl reboot" },
            { label: "Shutdown", cmd: "systemctl poweroff" }
        ]

        function run(i) {
            if (i < 0 || i >= actions.length) return
            Quickshell.execDetached(["bash", "-c", actions[i].cmd])
            root.closeRequested()
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            MouseArea { anchors.fill: parent; z: -1; onClicked: root.closeRequested() }

            Rectangle {
                anchors.centerIn: parent
                width: 300
                height: list.contentHeight + 32
                radius: 18
                color: Qt.rgba(parseInt(adapter.glass.substr(0, 2), 16) / 255, parseInt(adapter.glass.substr(2, 2), 16) / 255, parseInt(adapter.glass.substr(4, 2), 16) / 255, 0.65)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.12)

                ListView {
                    id: list
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 2
                    clip: true
                    interactive: false
                    model: root.actions
                    focus: true
                    currentIndex: 0

                    // root.-Präfix nötig, sonst "ReferenceError: actions is not defined"
                    Keys.onDownPressed: currentIndex = Math.min(root.actions.length - 1, currentIndex + 1)
                    Keys.onUpPressed: currentIndex = Math.max(0, currentIndex - 1)
                    Keys.onReturnPressed: root.run(currentIndex)
                    Keys.onEscapePressed: root.closeRequested()

                    delegate: Rectangle {
                        width: list.width
                        height: 44
                        radius: 10
                        color: ListView.isCurrentItem ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: "#" + adapter.textColor
                            font.family: "sans-serif"
                            font.pixelSize: 13
                            font.weight: list.currentIndex === index ? Font.Medium : Font.Normal
                        }
                        // Auswahl folgt der Maus erst bei Bewegung
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: list.currentIndex = index
                            onClicked: root.run(index)
                        }
                    }
                }
            }
        }
    }
