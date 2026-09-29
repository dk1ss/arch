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
        WlrLayershell.namespace: "launcher"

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

        readonly property var filteredApps: {
            const all = [...DesktopEntries.applications.values].filter(d => d.name)
            all.sort((a, b) => a.name.localeCompare(b.name))
            const q = searchInput.text.trim().toLowerCase()
            if (q === "") return all
            return all.filter(d => {
                const name = (d.name || "").toLowerCase()
                const comment = (d.comment || "").toLowerCase()
                return name.includes(q) || comment.includes(q)
            })
        }

        onFilteredAppsChanged: list.currentIndex = filteredApps.length > 0 ? 0 : -1

        function launchCurrent() {
            if (list.currentIndex < 0 || list.currentIndex >= filteredApps.length) return
            const entry = filteredApps[list.currentIndex]
            entry.execute()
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
			    anchors.fill: parent
			    anchors.leftMargin: 10
			    anchors.rightMargin: 10
			    spacing: 12

			    Text {
			        anchors.verticalCenter: parent.verticalCenter
			        text: modelData.name
			        color: "#" + adapter.textColor
			        font.family: "sans-serif"
			        font.pixelSize: 13
                                font.weight: list.currentIndex === index ? Font.Medium : Font.Normal
			    }
			}			

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: list.currentIndex = index
                                onClicked: {
                                    modelData.execute()
                                    Qt.quit()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
