import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire

ShellRoot {
    PanelWindow {
        id: osd
        anchors.bottom: true
        margins.bottom: 90
        implicitWidth: 240
        implicitHeight: 56
        color: "transparent"
        visible: false
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell-osd"
        WlrLayershell.layer: WlrLayer.Overlay

        FileView {
            id: colorFile
            path: Qt.resolvedUrl(Quickshell.env("HOME") + "/.config/quickshell/colors.json")
            watchChanges: true
            onFileChanged: reload()
            JsonAdapter {
                id: adapter
                property string glass: "000000"
                property string textColor: "e2e2e2"
                property string primary: "ffffff"
            }
        }

        property bool ready: false
        Timer { interval: 2000; running: true; onTriggered: osd.ready = true }

        // --- Lautstärke: Werte live aus Pipewire, Popup nur auf Zuruf der Lautstärketasten ---
        // hyprland.lua: wpctl … && qs ipc -p ~/.config/quickshell-osd call osd volume
        PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
        property var sink: Pipewire.defaultAudioSink
        property real volumePct: sink?.audio ? Math.round(sink.audio.volume * 100) : 0
        property bool muted: sink?.audio?.muted ?? false

        // --- Helligkeit: ebenfalls nur auf Zuruf der Helligkeitstasten ---
        // hyprland.lua: brightnessctl … && qs ipc -p ~/.config/quickshell-osd call osd brightness
        // Dadurch erscheint beim Dimmen durch hypridle kein Popup.
        property int brightnessPct: 100

        Process {
            id: readBrightness
            command: ["bash", "-c",
                "d=$(ls -d /sys/class/backlight/* 2>/dev/null | head -n1); " +
                "[ -z \"$d\" ] && exit 0; " +
                "echo \"$(cat \"$d/brightness\") $(cat \"$d/max_brightness\")\""]
            stdout: StdioCollector {
                onStreamFinished: {
                    const parts = text.trim().split(" ").map(Number)
                    if (parts.length < 2 || !parts[1]) return
                    // Untergrenze muss zu "-n150" in hyprland.lua passen
                    const minRaw = 150
                    const p = Math.pow(parts[0] / parts[1], 1 / 4)
                    const pMin = Math.pow(minRaw / parts[1], 1 / 4)
                    osd.brightnessPct = Math.round(100 * Math.max(0, (p - pMin) / (1 - pMin)))
                    osd.show("brightness")
                }
            }
        }

        IpcHandler {
            target: "osd"
            function brightness(): void { readBrightness.running = true }
            function volume(): void { osd.show("volume") }
        }

        // --- Anzeigen / Ausblenden ---
        property string mode: "volume"

        Timer {
            id: hideTimer
            interval: 1400
            onTriggered: osd.visible = false
        }

        function show(kind) {
            if (!osd.ready) return
            osd.mode = kind
            osd.visible = true
            hideTimer.restart()
        }

        Rectangle {
            anchors.fill: parent
            radius: 18
            color: Qt.rgba(parseInt(adapter.glass.substr(0, 2), 16) / 255, parseInt(adapter.glass.substr(2, 2), 16) / 255, parseInt(adapter.glass.substr(4, 2), 16) / 255, 0.65)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.12)

            RowLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 12

                Text {
                    // Lucide: sun-dim / sun-medium / sun  bzw.  volume-x / volume / volume-1 / volume-2
                    text: osd.mode === "brightness"
                          ? (osd.brightnessPct < 34 ? "" : osd.brightnessPct < 67 ? "" : "")
                          : (osd.muted ? "" :
                             osd.volumePct === 0 ? "" :
                             osd.volumePct < 50 ? "" : "")
                    font.family: "lucide"
                    font.pixelSize: 18
                    color: "#" + adapter.textColor
                    opacity: (osd.mode === "volume" && osd.muted) ? 0.35 : 1.0
                    horizontalAlignment: Text.AlignHCenter
                    Layout.preferredWidth: 20
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 6
                    radius: 3
                    color: Qt.rgba(1, 1, 1, 0.15)

                    Rectangle {
                        height: parent.height
                        radius: 3
                        color: "#" + adapter.primary
                        opacity: (osd.mode === "volume" && osd.muted) ? 0.35 : 1.0
                        width: parent.width * Math.max(0, Math.min(100,
                                   osd.mode === "brightness" ? osd.brightnessPct : osd.volumePct)) / 100
                        Behavior on width { NumberAnimation { duration: 60; easing.type: Easing.OutQuad } }
                    }
                }

                Text {
                    visible: osd.mode === "volume"
                    text: String(osd.volumePct).padStart(3, " ")
                    font.features: { "tnum": 1 }
                    font.family: "sans-serif"
                    font.pixelSize: 14
                    font.bold: true
                    color: "#" + adapter.textColor
                }
            }
        }
    }
}
