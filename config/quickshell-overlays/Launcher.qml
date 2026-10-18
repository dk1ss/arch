import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets

// App-Launcher (SUPER+R): Suchzeile oben, gefilterte Apps mit Icon darunter.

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

        readonly property var items: {
            const q = searchInput.text.trim().toLowerCase()
            const all = [...DesktopEntries.applications.values].filter(d => d.name && !d.noDisplay)
            all.sort((a, b) => a.name.localeCompare(b.name))
            const apps = q === "" ? all : all.filter(d => (d.name || "").toLowerCase().includes(q) || (d.comment || "").toLowerCase().includes(q))
            return apps.map(d => ({ name: d.name, icon: d.icon || "", entry: d }))
        }

        onItemsChanged: list.currentIndex = items.length > 0 ? 0 : -1

        function run(it) { if (it) { it.entry.execute(); root.closeRequested() } }
        function launchCurrent() {
            if (list.currentIndex >= 0 && list.currentIndex < items.length) run(items[list.currentIndex])
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            MouseArea { anchors.fill: parent; z: -1; onClicked: root.closeRequested() }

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
                                text: "\ue151"   // Lucide: search
                                color: "#" + adapter.secondary
                                font.family: "lucide"
                                font.pixelSize: 14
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
                                Keys.onEnterPressed: root.launchCurrent()
                                Keys.onEscapePressed: root.closeRequested()

                                // Hinweis, solange nichts eingetippt ist
                                Text {
                                    visible: searchInput.text === ""
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Search"
                                    color: "#" + adapter.secondary
                                    opacity: 0.55
                                    font: searchInput.font
                                }
                            }
                        }
                    }

                    ListView {
                        id: list
                        width: parent.width
                        height: parent.height - 50
                        clip: true
                        model: root.items
                        spacing: 2
                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            required property int index
                            width: list.width
                            height: 44
                            radius: 10
                            color: ListView.isCurrentItem ? Qt.rgba(1, 1, 1, 0.1) : "transparent"

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 10

                                // App-Icon aus dem Icon-Theme bzw. Lucide-Glyph für Befehle
                                Item {
                                    width: 24
                                    height: 24
                                    anchors.verticalCenter: parent.verticalCenter
                                    IconImage {
                                        anchors.fill: parent
                                        readonly property string src: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, true) : ""
                                        visible: src !== ""
                                        source: src
                                    }
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: list.width - 54
                                    spacing: 1
                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: row.modelData.name
                                        color: "#" + adapter.textColor
                                        font.family: "sans-serif"
                                        font.pixelSize: 13
                                        font.weight: list.currentIndex === row.index ? Font.Medium : Font.Normal
                                    }
                                }
                            }

                            // Auswahl folgt der Maus erst bei Bewegung
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onPositionChanged: list.currentIndex = row.index
                                onClicked: root.run(row.modelData)
                            }
                        }
                    }
                }
            }
        }
    }
