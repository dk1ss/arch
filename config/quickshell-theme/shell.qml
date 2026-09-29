import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Theme-Picker im gleichen Design wie der App-Launcher (SUPER+R):
// Suchzeile oben, gefilterte Liste darunter.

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
        WlrLayershell.namespace: "theme-picker"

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

        property var allThemes: []
        property string currentThemeName: ""

        // Theme-Ordner einlesen
        Process {
            command: ["bash", "-c", "ls -1 \"$HOME/.config/hypr/themes\""]
            running: true
            stdout: StdioCollector {
                onStreamFinished: {
                    root.allThemes = text.split("\n").map(s => s.trim()).filter(s => s !== "").sort()
                }
            }
        }

        // Aktuelles Theme lesen
        Process {
            command: ["cat", Quickshell.env("HOME") + "/.local/state/current-theme"]
            running: true
            stdout: StdioCollector {
                onStreamFinished: root.currentThemeName = text.trim()
            }
        }

        readonly property var filteredThemes: {
            const q = searchInput.text.trim().toLowerCase()
            if (q === "") return root.allThemes
            return root.allThemes.filter(t => t.toLowerCase().includes(q))
        }

        // Ohne Suche steht die Auswahl auf dem aktiven Theme, mit Suche auf dem ersten Treffer
        onFilteredThemesChanged: {
            const i = searchInput.text.trim() === "" ? filteredThemes.indexOf(currentThemeName) : -1
            list.currentIndex = i >= 0 ? i : (filteredThemes.length > 0 ? 0 : -1)
        }
        onCurrentThemeNameChanged: {
            if (searchInput.text.trim() !== "") return
            const i = filteredThemes.indexOf(currentThemeName)
            if (i >= 0) list.currentIndex = i
        }

        function applyTheme(name) {
            Quickshell.execDetached(["bash", "-c", Quickshell.env("HOME") + "/.local/bin/theme-switch '" + name.replace(/'/g, "'\\''") + "'"])
            Qt.quit()
        }

        function applyCurrent() {
            if (list.currentIndex < 0 || list.currentIndex >= filteredThemes.length) return
            applyTheme(filteredThemes[list.currentIndex])
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            MouseArea { anchors.fill: parent; z: -1; onClicked: Qt.quit() }

            Rectangle {
                anchors.centerIn: parent
                width: 300
                height: 260
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)

                Column {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    Item {
                        width: parent.width
                        height: 30
                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: ">"
                                color: "#" + adapter.secondary
                                font.family: "Maple Mono NF"
                                font.pixelSize: 13
                                font.bold: true
                            }
                            TextInput {
                                id: searchInput
                                width: 220
                                anchors.verticalCenter: parent.verticalCenter
                                color: "#" + adapter.textColor
                                font.family: "Maple Mono NF"
                                font.pixelSize: 13
                                font.bold: true
                                focus: true
                                Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                                Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
                                Keys.onReturnPressed: root.applyCurrent()
                                Keys.onEscapePressed: Qt.quit()
                            }
                        }
                    }

                    ListView {
                        id: list
                        width: parent.width
                        height: parent.height - 50
                        clip: true
                        model: root.filteredThemes
                        spacing: 2
                        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                        delegate: Rectangle {
                            width: list.width
                            height: 44
                            radius: 10
                            color: ListView.isCurrentItem ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData
                                color: "#" + adapter.textColor
                                font.family: "Maple Mono NF"
                                font.pixelSize: 13
                                font.bold: true
                            }
                            // Häkchen beim gerade aktiven Theme
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                visible: modelData === root.currentThemeName
                                text: ""
                                color: "#" + adapter.secondary
                                font.family: "Maple Mono NF"
                                font.pixelSize: 12
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: list.currentIndex = index
                                onClicked: root.applyTheme(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
