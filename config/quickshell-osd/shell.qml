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
                property string textColor: "e2e2e2"
                property string primary: "ffffff"
            }
        }

        property bool ready: false
        Timer { interval: 2000; running: true; onTriggered: osd.ready = true }

        // --- Lautstärke ---
        PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
        property var sink: Pipewire.defaultAudioSink
        property real volumePct: sink?.audio ? Math.round(sink.audio.volume * 100) : 0
        property bool muted: sink?.audio?.muted ?? false

        Connections {
            target: osd.sink?.audio ?? null
            function onVolumeChanged() { osd.show("volume") }
            function onMutedChanged() { osd.show("volume") }
        }

        // --- Helligkeit (alle 0,05 s prüfen, ohne pro Durchlauf cat zu starten) ---
        property int brightnessPct: 100
        property bool brightnessSeen: false

	Process {
            running: true
            command: ["bash", "-c",
                "d=$(ls -d /sys/class/backlight/* 2>/dev/null | head -n1); " +
                "[ -z \"$d\" ] && exit 0; " +
                "read -r max < \"$d/max_brightness\"; prev=''; " +
                "while :; do read -r cur < \"$d/brightness\"; " +
                "if [ \"$cur\" != \"$prev\" ]; then [ -e $XDG_RUNTIME_DIR/osd-quiet ] || echo \"$cur $max\"; prev=$cur; fi; " +
                "sleep 0.05; done"]

	    stdout: SplitParser {
                onRead: data => {
                    const parts = data.trim().split(" ").map(Number)
                    // Untergrenze muss zu "-n150" in hyprland.lua passen
                    const minRaw = 150
                    const p = Math.pow(parts[0] / parts[1], 1 / 4)
                    const pMin = Math.pow(minRaw / parts[1], 1 / 4)
                    osd.brightnessPct = Math.round(100 * Math.max(0, (p - pMin) / (1 - pMin)))
                    if (osd.brightnessSeen) osd.show("brightness")
                    osd.brightnessSeen = true
                }
            }
	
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
            color: Qt.rgba(0, 0, 0, 0.40)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.12)

            RowLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 12

		Text {
                    // Lucide: sun-dim / sun-medium / sun  bzw.  volume-x / volume / volume-1 / volume-2
                    text: osd.mode === "brightness"
                          ? (osd.brightnessPct < 34 ? "\ue299" : osd.brightnessPct < 67 ? "\ue2b1" : "\ue178")
                          : (osd.muted ? "\ue1ac" :
                             osd.volumePct === 0 ? "\ue1a9" :
                             osd.volumePct < 50 ? "\ue1aa" : "\ue1ab")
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
		    text: String(osd.volumePct).padStart(3, "\u2007")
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
