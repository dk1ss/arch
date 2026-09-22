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
        WlrLayershell.namespace: "wallpaper-picker"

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

        readonly property real itemWidth: 280
        readonly property real itemHeight: 420
        readonly property string thumbsPath: "/.cache/wallpaper-picker/thumbs/"
        readonly property string wallpapersPath: "/Pictures/wallpapers/"
	property string currentWallpaperName: ""

        function trySelectCurrent() {
            if (root.currentWallpaperName === "" || wallModel.count === 0) return
            for (let i = 0; i < wallModel.count; i++) {
                if (wallModel.get(i, "fileName") === root.currentWallpaperName) {
                    view.currentIndex = i
                    view.positionViewAtIndex(i, ListView.Center)
                    return
                }
            }
        }	

        function thumbUrlToOriginalPath(url) {
            let p = String(url).replace("file://", "")
            return p.replace(root.thumbsPath, root.wallpapersPath)
        }

	function applyWallpaper(path) {
	    Quickshell.execDetached(["bash", "-c",
	        "mkdir -p ~/.local/state && echo '" + path.replace(/'/g, "'\\''") + "' > ~/.local/state/current-wallpaper && " +
	        "awww img '" + path.replace(/'/g, "'\\''") + "' --transition-type wipe --transition-duration 1 && " +
	        "if [ \"$(cat ~/.local/state/current-theme 2>/dev/null)\" = \"matugen\" ]; then ~/.local/bin/theme-switch matugen; fi"])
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
                id: wallModel
                folder: "file://" + Quickshell.env("HOME") + root.thumbsPath
                nameFilters: ["*.jpg", "*.jpeg", "*.png"]
                showDirs: false
                sortField: FolderListModel.Name
                onCountChanged: root.trySelectCurrent()
            }
		
	    Process {
                id: currentWallCmd
                command: ["cat", Quickshell.env("HOME") + "/.local/state/current-wallpaper"]
                running: true
                stdout: StdioCollector {
                    onStreamFinished: {
                        root.currentWallpaperName = text.trim().split("/").pop()
                        root.trySelectCurrent()
                    }
                }
            }

            ListView {
                id: view
                anchors.fill: parent
                orientation: ListView.Horizontal
                spacing: 24
                clip: false
                model: wallModel

                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: (width - root.itemWidth) / 2
                preferredHighlightEnd: (width + root.itemWidth) / 2
                highlightMoveDuration: 400
                cacheBuffer: 2000
                focus: true

                header: Item { width: Math.max(0, (view.width - root.itemWidth) / 2) }
                footer: Item { width: Math.max(0, (view.width - root.itemWidth) / 2) }

                delegate: Item {
                    id: delegateRoot
                    readonly property bool isCurrent: ListView.isCurrentItem

                    width: root.itemWidth
                    height: root.itemHeight
                    anchors.verticalCenter: parent.verticalCenter
                    z: isCurrent ? 10 : 1
                    scale: isCurrent ? 1.12 : 1.0

                    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

                    Item {
                        anchors.fill: parent
                        anchors.margins: 3
                        clip: true

                        Rectangle {
                            anchors.fill: parent
			    color: Qt.rgba(1, 1, 1, 0.08)
                        }

                        Image {
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            source: fileUrl
                            asynchronous: true
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 4
                        color: "transparent"
                        Behavior on border.width { NumberAnimation { duration: 200 } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (delegateRoot.isCurrent) {
                                root.applyWallpaper(root.thumbUrlToOriginalPath(fileUrl))
                            } else {
                                view.currentIndex = index
                            }
                        }
                    }
                }

                Shortcut { sequence: "Left"; onActivated: view.currentIndex = Math.max(0, view.currentIndex - 1) }
                Shortcut { sequence: "Right"; onActivated: view.currentIndex = Math.min(wallModel.count - 1, view.currentIndex + 1) }
                Shortcut {
                    sequence: "Return"
                    onActivated: {
                        if (view.currentIndex >= 0 && view.currentIndex < wallModel.count) {
                            root.applyWallpaper(root.thumbUrlToOriginalPath(wallModel.get(view.currentIndex, "fileUrl")))
                        }
                    }
                }
                Shortcut { sequence: "Escape"; onActivated: Qt.quit() }
            }
        }
    }
}
