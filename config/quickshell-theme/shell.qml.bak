import QtQuick
import Qt.labs.folderlistmodel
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

        property string currentThemeName: ""

        function trySelectCurrent() {
            if (root.currentThemeName === "" || themeModel.count === 0) return
            for (let i = 0; i < themeModel.count; i++) {
                if (themeModel.get(i, "fileName") === root.currentThemeName) {
                    view.currentIndex = i
                    view.positionViewAtIndex(i, ListView.Center)
                    return
                }
            }
        }    

        function applyTheme(name) {
            Quickshell.execDetached(["bash", "-c", Quickshell.env("HOME") + "/.local/bin/theme-switch '" + name.replace(/'/g, "'\\''") + "'"])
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

	   FolderListModel {
		    id: themeModel
		    folder: "file://" + Quickshell.env("HOME") + "/.config/hypr/themes"
		    showDirs: true
		    showFiles: false
		    sortField: FolderListModel.Name
		    onCountChanged: root.trySelectCurrent()
		}

           Process {
                id: currentThemeCmd
                command: ["cat", Quickshell.env("HOME") + "/.local/state/current-theme"]
                running: true
                stdout: StdioCollector {
                    onStreamFinished: {
                        root.currentThemeName = text.trim()
                        root.trySelectCurrent()
                    }
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: 300
                height: Math.min(260, view.contentHeight + 32)
                radius: 18
                color: Qt.rgba(0, 0, 0, 0.35)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.18)

                ListView {
                    id: view
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 2
                    clip: true
                    model: themeModel
                    focus: true
                    currentIndex: 0

                    delegate: Rectangle {
                        width: view.width
                        height: 40
                        radius: 10
                        color: ListView.isCurrentItem ? Qt.rgba(1, 1, 1, 0.1) : "transparent"

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: fileName
                            color: "#" + adapter.textColor
                            font.family: "Maple Mono NF"
                            font.pixelSize: 13
                                    font.bold: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: view.currentIndex = index
                            onClicked: root.applyTheme(fileName)
                        }
                    }

                    Keys.onDownPressed: currentIndex = Math.min(themeModel.count - 1, currentIndex + 1)
                    Keys.onUpPressed: currentIndex = Math.max(0, currentIndex - 1)
                    Keys.onReturnPressed: {
                        if (currentIndex >= 0 && currentIndex < themeModel.count) {
                            root.applyTheme(String(themeModel.get(currentIndex, "fileName")))
                        }
                    }
                    Keys.onEscapePressed: Qt.quit()
                }
            }
        }
    }
}
