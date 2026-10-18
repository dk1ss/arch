import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Widgets

// Workspace-Übersicht (SUPER+Tab): alle belegten Workspaces als kleine Bildschirme mit Live-Vorschau.
//   Klick auf Workspace → hinwechseln · Klick auf Fenster → fokussieren · Fenster ziehen → verschieben
//   ←/→ + Enter, Zahlen 1–9, Esc oder SUPER+Tab schließt.

ShellRoot {
    PanelWindow {
        id: root
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "overview"

        FileView {
            path: Quickshell.env("HOME") + "/.config/quickshell/colors.json"
            watchChanges: true
            onFileChanged: reload()
            JsonAdapter {
                id: adapter
                property string glass: "000000"
                property string primary: "0a84ff"
                property string textColor: "e2e2e2"
                property string secondary: "c6c6c6"
            }
        }
        readonly property color glass: Qt.rgba(parseInt(adapter.glass.substr(0, 2), 16) / 255, parseInt(adapter.glass.substr(2, 2), 16) / 255, parseInt(adapter.glass.substr(4, 2), 16) / 255, 0.65)
        readonly property color glassStrong: Qt.rgba(glass.r, glass.g, glass.b, 0.8)
        readonly property color glassDeep: Qt.rgba(glass.r, glass.g, glass.b, 0.88)   // Vollbild-Hintergrund
        readonly property color accent: "#" + adapter.primary
        readonly property color fg: "#" + adapter.textColor


        // Daten direkt per hyprctl (Quickshells Workspace-Liste bleibt mit Hyprland 0.56 beim Start leer)
        property int activeWs: 1
        property var clients: []
        property var wsIds: []
        Process {
            id: hyprData
            running: true
            command: ["bash", "-c", "hyprctl -j activeworkspace; echo '@@'; hyprctl -j clients"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const parts = text.split("@@")
                        const active = JSON.parse(parts[0])
                        const cl = JSON.parse(parts[1]).filter(c => c.workspace && c.workspace.id > 0 && c.mapped !== false && !c.hidden)
                        root.activeWs = active.id
                        root.clients = cl
                        const ids = [...new Set(cl.map(c => c.workspace.id))]
                        if (!ids.includes(active.id)) ids.push(active.id)
                        root.wsIds = ids.sort((a, b) => a - b)
                        root.selected = Math.max(0, root.shown.indexOf(root.activeWs))
                    } catch (e) { console.warn("overview: hyprctl-Daten unlesbar", e) }
                }
            }
        }
        Component.onCompleted: Hyprland.refreshToplevels()   // liefert die Wayland-Fenster für die Live-Vorschau
        property int selected: 0

        // "full": ganzer Bildschirm, 1–9 im 3×3-Raster, deckender Hintergrund (wie hyprexpo)
        // "grid": 1–10 im 5×2-Raster auf einer Glasfläche · "gnome": nur belegte Workspaces, ohne Kasten
        property string style: "full"
        readonly property bool full: style === "full"
        readonly property bool grid: style === "grid" || full
        readonly property int cols: full ? 3 : (style === "grid" ? 5 : Math.max(1, shown.length))
        readonly property var shown: full ? [1, 2, 3, 4, 5, 6, 7, 8, 9] : (style === "grid" ? [1, 2, 3, 4, 5, 6, 7, 8, 9, 10] : wsIds)

        // Größe der Karten: so viele wie möglich in einer Reihe, höchstens 1/5 des Bildschirms
        readonly property real sw: screen?.width ?? 1920        // echter Bildschirm (Fensterpositionen)
        readonly property real sh: screen?.height ?? 1080
        readonly property real availW: width > 0 ? width : sw  // Platz unter der Bar
        readonly property real availH: height > 0 ? height : sh
        readonly property real sc: full ? Math.min((availW - 96 - 2 * 24) / 3 / sw, (availH - 72 - 2 * 24) / 3 / sh)
                                 : grid ? 0.13
                                        : Math.min(0.22, (sw - 160 - Math.max(0, wsIds.length - 1) * 28) / Math.max(1, wsIds.length) / sw)
        readonly property real cardW: sw * sc
        readonly property real cardH: sh * sc

        function windowsOn(id) { return clients.filter(c => c.workspace.id === id) }
        // Wayland-Fenster zu einem hyprctl-Client: über die Adresse, sonst über App + Titel
        function waylandFor(c) {
            const h = Hyprland.toplevels.values.find(t => t.lastIpcObject?.address === c.address
                                                       || ("0x" + t.address) === c.address || t.address === c.address)
            if (h && h.wayland) return h.wayland
            return ToplevelManager.toplevels.values.find(w => w.appId === c.class && w.title === c.title) ?? null
        }

        // Befehle an Hyprland (Lua-Schreibweise), kurz warten, dann schließen
        function dsp(expr) { Quickshell.execDetached(["hyprctl", "dispatch", expr]) }
        function act(expr) { dsp(expr); quitTimer.start() }
        Timer { id: quitTimer; interval: 80; onTriggered: Qt.quit() }
        function goTo(id) { act('hl.dsp.focus({ workspace = "' + id + '" })') }
        function focusWin(addr) { act('hl.dsp.focus({ window = "address:' + addr + '" })') }
        // Fenster verschieben: erst fokussieren, dann ohne Mitwechseln verschieben
        function moveWin(addr, id) {
            Quickshell.execDetached(["bash", "-c",
                "hyprctl dispatch 'hl.dsp.focus({ window = \"address:" + addr + "\" })' && " +
                "hyprctl dispatch 'hl.dsp.window.move({ workspace = \"" + id + "\", follow = false })'"])
            refreshLater.restart()
        }

        // --- Ziehen: Kopie des Fensters folgt der Maus ---
        property var dragWin: null          // Toplevel, das gezogen wird
        property point dragPos: Qt.point(0, 0)
        function cardAt(p) {
            for (let i = 0; i < cards.count; i++) {
                const c = cards.itemAt(i)
                const q = c.mapFromItem(null, p.x, p.y)
                if (q.x >= 0 && q.y >= 0 && q.x <= c.width && q.y <= c.height) return c
            }
            return null
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Qt.quit()
            Keys.onLeftPressed: root.selected = Math.max(0, root.selected - 1)
            Keys.onRightPressed: root.selected = Math.min(root.shown.length - 1, root.selected + 1)
            Keys.onUpPressed: if (root.grid) root.selected = Math.max(0, root.selected - root.cols)
            Keys.onDownPressed: if (root.grid) root.selected = Math.min(root.shown.length - 1, root.selected + root.cols)
            Keys.onReturnPressed: root.goTo(root.shown[root.selected])
            Keys.onEnterPressed: root.goTo(root.shown[root.selected])
            Keys.onPressed: (e) => { if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) root.goTo(e.key - Qt.Key_0) }

            // Hintergrund, Klick daneben schließt. full: deckend (Wallpaper, abgedunkelt), sonst halbdurchsichtig
            Rectangle {
                anchors.fill: parent
                // wie der Wallpaper-Picker: leicht abgedunkelt, Hyprland zeichnet dahinter weich (layer_rule)
                color: root.full ? Qt.rgba(0, 0, 0, 0.35) : Qt.rgba(0, 0, 0, root.grid ? 0.4 : 0.55)
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: 180 } }
                MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
            }

            // Glasleiste mit den Karten
            Rectangle {
                id: panel
                anchors.centerIn: parent
                readonly property bool boxed: root.style === "grid"
                width: cardRow.width + (boxed ? 40 : 0)
                height: cardRow.height + (boxed ? 40 : 0)
                radius: 22
                color: boxed ? root.glassStrong : "transparent"
                border.width: boxed ? 1 : 0
                border.color: Qt.rgba(1, 1, 1, 0.10)
                scale: 0.94
                opacity: 0
                Component.onCompleted: { scale = 1; opacity = 1 }
                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 180 } }
                MouseArea { anchors.fill: parent }   // Klicks auf die Leiste schließen nicht

                Grid {
                    id: cardRow
                    anchors.centerIn: parent
                    columns: root.cols
                    columnSpacing: root.full ? 24 : (root.grid ? 16 : 28)
                    rowSpacing: root.full ? 24 : (root.grid ? 16 : 0)

                    Repeater {
                        id: cards
                        model: root.shown
                        delegate: Column {
                            id: card
                            required property int modelData
                            required property int index
                            readonly property int wsId: modelData
                            readonly property bool isSel: root.selected === index
                            readonly property bool dropHere: root.dragWin !== null && root.cardAt(root.dragPos) === card
                            spacing: root.grid ? 0 : 10

                            Item {
                                id: screenBox
                                width: root.cardW
                                height: root.cardH
                                // leere Workspaces im Raster etwas zurücknehmen
                                opacity: root.grid && root.windowsOn(card.wsId).length === 0 && !card.isSel ? (root.full ? 0.7 : 0.55) : 1
                                Behavior on opacity { NumberAnimation { duration: 120 } }

                                // ClippingRectangle schneidet Wallpaper und Fenster an der Rundung ab (clip tut das nicht)
                                ClippingRectangle {
                                    id: clipBox
                                    anchors.fill: parent
                                    radius: root.full ? 14 : (root.grid ? 10 : 14)
                                    color: Qt.rgba(0, 0, 0, 0.4)

                                // Maus über der Karte – auch über ihren Fenstern
                                HoverHandler { onHoveredChanged: if (hovered) root.selected = card.index }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.goTo(card.wsId)
                                }

                                // Fenster an ihrer echten Position, verkleinert
                                Repeater {
                                    model: root.windowsOn(card.wsId)
                                    delegate: Item {
                                        id: win
                                        required property var modelData
                                        readonly property var ipc: modelData
                                        x: ipc.at[0] * root.sc
                                        y: ipc.at[1] * root.sc
                                        width: ipc.size[0] * root.sc
                                        height: ipc.size[1] * root.sc
                                        opacity: root.dragWin === modelData ? 0.3 : 1

                                        ClippingRectangle {
                                            anchors.fill: parent
                                            radius: 6
                                            color: Qt.rgba(root.glass.r, root.glass.g, root.glass.b, 0.92)
                                            ScreencopyView {
                                                id: shot
                                                anchors.fill: parent
                                                captureSource: root.waylandFor(win.modelData)
                                                live: false   // ein Bild beim Öffnen reicht – ständiges Aufnehmen lässt die Maus ruckeln
                                            }
                                            // Kein Bild (z. B. minimiert): App-Icon
                                            IconImage {
                                                visible: !shot.hasContent
                                                anchors.centerIn: parent
                                                implicitSize: Math.min(parent.width, parent.height) * 0.4
                                                source: Quickshell.iconPath(win.ipc.class || "", "application-x-executable")
                                            }
                                        }
                                        // Rahmen über der Vorschau
                                        Rectangle {
                                            anchors.fill: parent
                                            radius: 6
                                            color: "transparent"
                                            border.width: winArea.containsMouse ? 2 : 0
                                            border.color: root.accent
                                        }

                                        MouseArea {
                                            id: winArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            preventStealing: true
                                            property point start
                                            property bool moved: false
                                            onPressed: (m) => { start = Qt.point(m.x, m.y); moved = false }
                                            onPositionChanged: (m) => {
                                                if (!pressed) return
                                                if (!moved && Math.hypot(m.x - start.x, m.y - start.y) > 6) { moved = true; root.dragWin = win.modelData }
                                                if (moved) root.dragPos = mapToItem(null, m.x, m.y)
                                            }
                                            onReleased: (m) => {
                                                if (!moved) return
                                                const target = root.cardAt(mapToItem(null, m.x, m.y))
                                                const addr = win.ipc.address
                                                root.dragWin = null
                                                if (target && target.wsId !== card.wsId) root.moveWin(addr, target.wsId)
                                            }
                                            onClicked: if (!moved) root.focusWin(win.ipc.address)
                                        }
                                    }
                                }
                                }
                                // Rahmen als eigene Ebene über dem abgeschnittenen Inhalt – sauber an der Rundung
                                Rectangle {
                                    z: 4
                                    anchors.fill: parent
                                    radius: clipBox.radius
                                    color: "transparent"
                                    readonly property bool active: card.wsId === root.activeWs
                                    border.width: active || card.dropHere ? 3 : (card.isSel ? 2 : 1)
                                    border.color: active || card.dropHere ? root.accent
                                                : card.isSel ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(1, 1, 1, 0.14)
                                    Behavior on border.color { ColorAnimation { duration: 120 } }
                                }
                                // Nummer als kleines Schild in der Ecke (Raster)
                                Rectangle {
                                    visible: root.grid
                                    z: 5
                                    x: root.full ? 12 : 6; y: x
                                    width: root.full ? 28 : 20; height: width; radius: width / 2
                                    color: card.wsId === root.activeWs ? root.accent : Qt.rgba(0, 0, 0, 0.55)
                                    Text {
                                        anchors.centerIn: parent
                                        text: card.wsId
                                        color: card.wsId === root.activeWs && root.accent.hslLightness > 0.65 ? "#1c1c1e" : "white"
                                        font.family: "sans-serif"
                                        font.pixelSize: root.full ? 14 : 11
                                        font.weight: Font.DemiBold
                                    }
                                }

                            }

                            Text {
                                visible: !root.grid
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: card.wsId
                                color: card.wsId === root.activeWs ? root.accent : root.fg
                                font.family: "sans-serif"
                                font.pixelSize: 13
                                font.weight: card.wsId === root.activeWs ? Font.DemiBold : Font.Medium
                            }
                        }
                    }
                }
            }

            // Kopie des gezogenen Fensters
            Rectangle {
                visible: root.dragWin !== null
                width: root.dragWin ? root.dragWin.size[0] * root.sc : 0
                height: root.dragWin ? root.dragWin.size[1] * root.sc : 0
                x: root.dragPos.x - width / 2
                y: root.dragPos.y - height / 2
                radius: 4
                color: Qt.rgba(1, 1, 1, 0.1)
                border.width: 2
                border.color: root.accent
                clip: true
                ScreencopyView {
                    anchors.fill: parent
                    captureSource: root.dragWin ? root.waylandFor(root.dragWin) : null
                    live: false   // ein Bild beim Öffnen reicht – ständiges Aufnehmen lässt die Maus ruckeln
                }
            }
        }

        // Nach dem Verschieben die Positionen neu holen
        Timer { id: refreshLater; interval: 200; onTriggered: { hyprData.running = true; Hyprland.refreshToplevels() } }
    }
}
