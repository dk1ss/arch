import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets

// App-Launcher (SUPER+R): Suchzeile oben, gefilterte Apps mit Icon darunter.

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
        WlrLayershell.namespace: "launcher"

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

        readonly property var filteredApps: {
            const all = [...DesktopEntries.applications.values].filter(d => d.name)
            all.sort((a, b) => a.name.localeCompare(b.name))
            const q = searchInput.text.trim().toLowerCase()
            if (q === "") return all
            return all.filter(d => (d.name || "").toLowerCase().includes(q) || (d.comment || "").toLowerCase().includes(q))
        }

        onFilteredAppsChanged: list.currentIndex = filteredApps.length > 0 ? 0 : -1

        function launchCurrent() {
            if (list.currentIndex < 0 || list.currentIndex >= filteredApps.length) return
            filteredApps[list.currentIndex].execute()
            Qt.quit()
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
                color: Qt.rgba(parseInt(adapter.glass.substr(0, 2), 16) / 255, parseInt(adapter.glass.substr(2, 2), 16) / 255, parseInt(adapter.glass.substr(4, 2), 16) / 255, 0.65)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.12)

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
                                font.family: "sans-serif"
                                font.pixelSize: 13
                                font.weight: Font.Medium
                            }
                            TextInput {
                                id: searchInput
                                width: 220
                                anchors.verticalCenter: parent.verticalCenter
                                color: "#" + adapter.textColor
                                font.family: "sans-serif"
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                focus: true
                                Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                                Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
                                Keys.onReturnPressed: root.launchCurrent()
                                Keys.onEscapePressed: Qt.quit()
                            }
                        }
                    }

                    ListView {
                        id: list
                        width: parent.width
                        height: parent.height - 50
                        clip: true
                        model: root.filteredApps
                        spacing: 2
                        delegate: Rectangle {
                            width: list.width
                            height: 44
                            radius: 10
                            color: ListView.isCurrentItem ? Qt.rgba(1, 1, 1, 0.1) : "transparent"

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 10

                                // App-Icon aus dem Icon-Theme; fehlt es, bleibt der Platz frei, damit die Namen bündig sind
                                Item {
                                    width: 24
                                    height: 24
                                    anchors.verticalCenter: parent.verticalCenter
                                    IconImage {
                                        anchors.fill: parent
                                        readonly property string src: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                                        visible: src !== ""
                                        source: src
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: list.width - 54
                                    elide: Text.ElideRight
                                    text: modelData.name
                                    color: "#" + adapter.textColor
                                    font.family: "sans-serif"
                                    font.pixelSize: 13
                                    font.weight: list.currentIndex === index ? Font.Medium : Font.Normal
                                }
                            }

                            // Auswahl folgt der Maus erst bei Bewegung
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onPositionChanged: list.currentIndex = index
                                onClicked: { modelData.execute(); Qt.quit() }
                            }
                        }
                    }
                }
            }
        }
    }
}
