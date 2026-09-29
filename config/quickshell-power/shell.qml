import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

ShellRoot {
    PanelWindow {
        id: root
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
                property string surface: "1a1a1a"
                property string textColor: "e2e2e2"
                property string primary: "ffffff"
                property string secondary: "c6c6c6"
            }
        }

        readonly property var actions: [
            { label: "Lock", cmd: Quickshell.env("HOME") + "/.local/share/quickshell-lockscreen/lock.sh" },
            { label: "Sleep", cmd: "systemctl suspend" },
            { label: "Reboot", cmd: "systemctl reboot" },
            { label: "Shutdown", cmd: "systemctl poweroff" }
        ]

        function runCurrent() {
            if (list.currentIndex < 0 || list.currentIndex >= actions.length) return
            Quickshell.execDetached(["bash", "-c", actions[list.currentIndex].cmd])
            Qt.quit()
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"

            MouseArea {
                anchors.fill: parent
                z: -1
                onClicked: Qt.quit()
            }

            Rectangle {
                anchors.centerIn: parent
                width: 300
		height: list.contentHeight + 32
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.18)

                ListView {
                    id: list
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 2
                    clip: true
                    model: root.actions
                    focus: true
                    currentIndex: 0

                    delegate: Rectangle {
                        width: list.width
                        height: 40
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
                                font.weight: Font.Medium
                        }

                        MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    onEntered: list.currentIndex = index
    onClicked: {
        Quickshell.execDetached(["bash", "-c", modelData.cmd])
        Qt.quit()
    }
}
                    }

		    Keys.onDownPressed: currentIndex = Math.min(root.actions.length - 1, currentIndex + 1)
Keys.onUpPressed: currentIndex = Math.max(0, currentIndex - 1)
                    Keys.onReturnPressed: root.runCurrent()
                    Keys.onEscapePressed: Qt.quit()
                }
            }
        }
    }
}
