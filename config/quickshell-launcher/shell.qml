import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets

// App-Launcher (SUPER+R): Suchzeile oben, Treffer darunter.
//   Text      → Apps
//   /…        → Befehle (/theme, /wallpaper, /keybinds, /clipboard, /lock, /suspend, /reboot, /shutdown, /logout)
//   /theme …  → Themes direkt auswählen
//   =…        → Rechner, Enter kopiert das Ergebnis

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

        readonly property string home: Quickshell.env("HOME")
        readonly property string bin: home + "/.local/bin/"

        // Themes = Ordner in ~/.config/hypr/themes, aktuelles aus ~/.local/state/current-theme
        property var themes: []
        property string currentTheme: ""
        Process {
            running: true
            command: ["bash", "-c", "ls -1 ~/.config/hypr/themes; echo \"@$(cat ~/.local/state/current-theme 2>/dev/null)\""]
            stdout: StdioCollector {
                onStreamFinished: {
                    const lines = text.split("\n").filter(l => l !== "")
                    root.currentTheme = (lines.find(l => l.startsWith("@")) || "@").slice(1)
                    root.themes = lines.filter(l => !l.startsWith("@"))
                }
            }
        }
        function pretty(n) { return n.split("-").map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ") }

        // Lucide-Glyphen
        readonly property var commands: [
            { key: "theme",     name: "Theme",     comment: "Choose a color theme",  glyph: "", sub: true },
            { key: "wallpaper", name: "Wallpaper", comment: "Open the wallpaper picker", glyph: "", cmd: bin + "toggle-wallpaper" },
            { key: "keybinds",  name: "Keybinds",  comment: "Show keyboard shortcuts", glyph: "", cmd: bin + "toggle-keybinds" },
            { key: "clipboard", name: "Clipboard", comment: "Open clipboard",        glyph: "", cmd: bin + "toggle-clipboard" },
            { key: "lock",      name: "Lock",      comment: "Lock the screen",       glyph: "", cmd: "loginctl lock-session" },
            { key: "suspend",   name: "Suspend",   comment: "Sleep",                 glyph: "", cmd: "systemctl suspend" },
            { key: "logout",    name: "Log out",   comment: "End the session",       glyph: "", cmd: "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'" },
            { key: "reboot",    name: "Reboot",    comment: "Restart the computer",  glyph: "", cmd: "systemctl reboot" },
            { key: "shutdown",  name: "Shut down", comment: "Power off",             glyph: "", cmd: "systemctl poweroff" }
        ]

        // Rechner: nur Zahlen und Rechenzeichen, "," als Komma, "^" als Potenz
        function calc(expr) {
            if (!/^[0-9+\-*\/().,%^\s]+$/.test(expr) || !/[0-9]/.test(expr)) return null
            try {
                const v = Function("return (" + expr.replace(/,/g, ".").replace(/\^/g, "**") + ")")()
                if (typeof v !== "number" || !isFinite(v)) return null
                return String(Math.round(v * 1e10) / 1e10)
            } catch (e) { return null }
        }

        readonly property var items: {
            const raw = searchInput.text
            const q = raw.trim().toLowerCase()
            // Rechner
            if (raw.startsWith("=")) {
                const r = calc(raw.slice(1))
                return r === null ? [] : [{ kind: "calc", name: "= " + r, comment: "Enter to copy", glyph: "", value: r }]
            }
            // Befehle
            if (q.startsWith("/")) {
                const cq = raw.replace(/^\s+/, "").toLowerCase()        // Leerzeichen am Ende zählt: "/theme " → Themes
                const parts = cq.slice(1).split(/\s+/)
                if (parts[0] === "theme" && cq.includes(" ")) {
                    const f = parts.slice(1).join(" ")
                    return root.themes.filter(t => t.includes(f) || pretty(t).toLowerCase().includes(f)).map(t => ({
                        kind: "theme", name: pretty(t), theme: t,
                        comment: t === root.currentTheme ? "Current theme" : "",
                        glyph: t === root.currentTheme ? "" : ""
                    }))
                }
                return root.commands.filter(c => c.key.startsWith(parts[0]) || c.name.toLowerCase().includes(parts[0]))
                    .map(c => Object.assign({ kind: "cmd" }, c))
            }
            // Apps
            const all = [...DesktopEntries.applications.values].filter(d => d.name && !d.noDisplay)
            all.sort((a, b) => a.name.localeCompare(b.name))
            const apps = (q === "" ? all : all.filter(d => (d.name || "").toLowerCase().includes(q) || (d.comment || "").toLowerCase().includes(q)))
            return apps.map(d => ({ kind: "app", name: d.name, comment: d.comment || "", icon: d.icon || "", entry: d }))
        }

        onItemsChanged: list.currentIndex = items.length > 0 ? 0 : -1

        function run(it) {
            if (!it) return
            if (it.kind === "app") { it.entry.execute(); Qt.quit(); return }
            if (it.kind === "calc") { Quickshell.execDetached(["wl-copy", it.value]); Qt.quit(); return }
            if (it.kind === "theme") { Quickshell.execDetached([bin + "theme-switch", it.theme]); Qt.quit(); return }
            if (it.sub) { searchInput.text = "/" + it.key + " "; return }     // /theme → Themes zeigen
            Quickshell.execDetached(["bash", "-c", it.cmd]); Qt.quit()
        }
        function launchCurrent() {
            if (list.currentIndex >= 0 && list.currentIndex < items.length) run(items[list.currentIndex])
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
                                Keys.onEnterPressed: root.launchCurrent()
                                Keys.onEscapePressed: Qt.quit()
                                // Tab vervollständigt einen Befehl (z. B. /th → /theme )
                                Keys.onTabPressed: {
                                    const it = root.items[list.currentIndex]
                                    if (it && it.kind === "cmd") searchInput.text = "/" + it.key + (it.sub ? " " : "")
                                }

                                // Hinweis, solange nichts eingetippt ist
                                Text {
                                    visible: searchInput.text === ""
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Search  ·  / commands  ·  = calc"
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
                                    Text {
                                        anchors.centerIn: parent
                                        visible: !!row.modelData.glyph
                                        text: row.modelData.glyph || ""
                                        font.family: "lucide"
                                        font.pixelSize: 16
                                        color: "#" + adapter.textColor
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
                                    // Beschreibung nur bei Befehlen/Themes/Rechner, Apps bleiben einzeilig
                                    Text {
                                        visible: row.modelData.kind !== "app" && text !== ""
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: row.modelData.comment || ""
                                        color: "#" + adapter.secondary
                                        opacity: 0.7
                                        font.family: "sans-serif"
                                        font.pixelSize: 11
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
}
