import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets

// Wallpaper-Picker (SUPER+W): Karussell, Auswahl in der Mitte größer.
// Bilder und Videos (Live-Wallpaper) aus ~/Pictures/wallpapers; Videos tragen ein "Live"-Schild.
// Das eigentliche Setzen übernimmt ~/.local/bin/set-wallpaper (awww bzw. mpvpaper).
//  - Pfeiltasten, Mausrad oder Trackpad: blättern
//  - Enter oder Klick auf die Mitte: übernehmen
//  - Esc oder Klick daneben: schließen
// Hintergrund wird abgedunkelt und weichgezeichnet (Layer-Regel "glass-wallpaper" in hyprland.lua).

    PanelWindow {
        id: root
        signal closeRequested()
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "transparent"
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
                const f = wallModel.get(i, "fileName")
                if (f === root.currentWallpaperName || f === root.currentWallpaperName + ".jpg") {
                    view.currentIndex = i
                    view.positionViewAtIndex(i, ListView.Center)
                    return
                }
            }
        }

        function isVideoThumb(name) {
            return /\.(mp4|webm|mkv|mov)\.jpg$/i.test(name)
        }

        // Vorschaubild -> Original. Bei Videos hängt am Vorschaubild ein ".jpg" (foo.mp4.jpg)
        function thumbUrlToOriginalPath(url) {
            let p = String(url).replace("file://", "").replace(root.thumbsPath, root.wallpapersPath)
            if (root.isVideoThumb(p)) p = p.slice(0, -4)
            return decodeURIComponent(p)
        }

        function step(dir) {
            view.currentIndex = Math.max(0, Math.min(wallModel.count - 1, view.currentIndex + dir))
        }

        function applyWallpaper(path) {
            // Pfad als Argument übergeben, damit Leer- und Sonderzeichen keine Rolle spielen
            Quickshell.execDetached(["bash", "-c", "\"$HOME/.local/bin/set-wallpaper\" \"$1\"", "_", path])
            root.closeRequested()
        }

        // Abgedunkelter Hintergrund, blendet beim Öffnen weich ein
        Rectangle {
            id: scrim
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.35)
            opacity: 0
            Component.onCompleted: opacity = 1
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent; z: -1; onClicked: root.closeRequested() }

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

                // Mausrad und Trackpad blättern bildweise (Bewegung wird gesammelt, damit ein
                // Trackpad-Wisch nicht zehn Bilder auf einmal überspringt)
                property real wheelAcc: 0
                WheelHandler {
                    target: null
                    onWheel: event => {
                        const d = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)
                                  ? event.angleDelta.x : event.angleDelta.y
                        view.wheelAcc += d
                        if (view.wheelAcc <= -120) { root.step(1); view.wheelAcc = 0 }
                        else if (view.wheelAcc >= 120) { root.step(-1); view.wheelAcc = 0 }
                    }
                }

                delegate: Item {
                    id: delegateRoot
                    readonly property bool isCurrent: ListView.isCurrentItem
                    width: root.itemWidth
                    height: root.itemHeight
                    anchors.verticalCenter: parent.verticalCenter
                    z: isCurrent ? 10 : 1
                    // scale statt width/height-Animation: kein Neu-Layout, kein Ruckeln
                    scale: isCurrent ? 1.12 : 1.0
                    // Nicht ausgewählte Karten treten zurück
                    opacity: isCurrent ? 1.0 : 0.55
                    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

                    // Abgerundete Karte im gleichen Glas-Stil wie der Rest
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: 18
                        color: Qt.rgba(1, 1, 1, 0.08)

                        Image {
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            source: fileUrl
                            asynchronous: true
                        }
                    }

                    // "Live"-Schild bei Videos
                    Rectangle {
                        visible: root.isVideoThumb(fileName)
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.margins: 12
                        height: 22
                        width: liveLabel.implicitWidth + 18
                        radius: 11
                        color: Qt.rgba(0, 0, 0, 0.45)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.12)
                        Text {
                            id: liveLabel
                            anchors.centerIn: parent
                            text: "Live"
                            color: "white"
                            font.family: "sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, delegateRoot.isCurrent ? 0.35 : 0.18)
                        Behavior on border.color { ColorAnimation { duration: 300 } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (delegateRoot.isCurrent) root.applyWallpaper(root.thumbUrlToOriginalPath(fileUrl))
                            else view.currentIndex = index
                        }
                    }
                }

                Shortcut { sequence: "Left"; onActivated: root.step(-1) }
                Shortcut { sequence: "Right"; onActivated: root.step(1) }
                Shortcut {
                    sequence: "Return"
                    onActivated: {
                        if (view.currentIndex >= 0 && view.currentIndex < wallModel.count)
                            root.applyWallpaper(root.thumbUrlToOriginalPath(wallModel.get(view.currentIndex, "fileUrl")))
                    }
                }
                Shortcut { sequence: "Escape"; onActivated: root.closeRequested() }
            }
        }
    }
