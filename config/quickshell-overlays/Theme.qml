import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Theme-Picker: schlichte Liste im Glas-Stil, beim Öffnen steht die Auswahl auf dem aktiven Theme.
// Pfeiltasten + Enter oder Klick zum Wechseln, Escape oder Klick daneben zum Schließen.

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
        WlrLayershell.namespace: "theme-picker"

        FileView {
            id: colorFile
            path: Qt.resolvedUrl(Quickshell.env("HOME") + "/.config/quickshell/colors.json")
            watchChanges: true
            onFileChanged: reload()
            JsonAdapter {
                id: adapter
                property string glass: "000000"
                property string textColor: "e2e2e2"
                property string secondary: "c6c6c6"
            }
        }

        property var allThemes: []
        property string currentThemeName: ""

        // "tokyo-night" -> "Tokyo Night"
        function prettyName(name) {
            return name.split(/[-_]/).map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ")
        }

        // Auswahl auf das aktive Theme setzen, sobald Liste und aktuelles Theme bekannt sind
        function selectCurrent() {
            const i = allThemes.indexOf(currentThemeName)
            list.currentIndex = i >= 0 ? i : 0
            list.positionViewAtIndex(list.currentIndex, ListView.Contain)
        }
        onAllThemesChanged: selectCurrent()
        onCurrentThemeNameChanged: selectCurrent()

        Process {
            command: ["bash", "-c", "ls -1 \"$HOME/.config/hypr/themes\""]
            running: true
            stdout: StdioCollector {
                onStreamFinished: root.allThemes = text.split("\n").map(s => s.trim()).filter(s => s !== "").sort()
            }
        }

        Process {
            command: ["cat", Quickshell.env("HOME") + "/.local/state/current-theme"]
            running: true
            stdout: StdioCollector {
                onStreamFinished: root.currentThemeName = text.trim()
            }
        }

        function applyTheme(name) {
            Quickshell.execDetached(["bash", "-c", Quickshell.env("HOME") + "/.local/bin/theme-switch '" + name.replace(/'/g, "'\\''") + "'"])
            root.closeRequested()
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            MouseArea { anchors.fill: parent; z: -1; onClicked: root.closeRequested() }

            Rectangle {
                anchors.centerIn: parent
                width: 300
                height: Math.min(360, list.contentHeight + 32)
                radius: 18
                color: Qt.rgba(parseInt(adapter.glass.substr(0, 2), 16) / 255, parseInt(adapter.glass.substr(2, 2), 16) / 255, parseInt(adapter.glass.substr(4, 2), 16) / 255, 0.65)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.12)

                ListView {
                    id: list
                    anchors.fill: parent
                    anchors.margins: 16
                    clip: true
                    spacing: 2
                    focus: true
                    model: root.allThemes

                    Keys.onDownPressed: currentIndex = Math.min(count - 1, currentIndex + 1)
                    Keys.onUpPressed: currentIndex = Math.max(0, currentIndex - 1)
                    Keys.onReturnPressed: if (currentIndex >= 0) root.applyTheme(root.allThemes[currentIndex])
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
                            text: root.prettyName(modelData)
                            color: "#" + adapter.textColor
                            font.family: "sans-serif"
                            font.pixelSize: 13
                            font.weight: list.currentIndex === index ? Font.Medium : Font.Normal
                        }

                        // Häkchen beim gerade aktiven Theme
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            visible: modelData === root.currentThemeName
                            text: "\uf00c"
                            font.family: "sans-serif"
                            font.pixelSize: 12
                            color: "#" + adapter.secondary
                        }

                        // Auswahl folgt der Maus erst, wenn sie sich bewegt – sonst "klaut" der
                        // Zeiger beim Öffnen die Auswahl, nur weil er zufällig über einem Eintrag steht
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: list.currentIndex = index
                            onClicked: root.applyTheme(modelData)
                        }
                    }
                }
            }
        }
    }
