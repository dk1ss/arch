import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// Tastenkürzel-Übersicht (SUPER+H), gleicher Glas-Stil wie Launcher und Picker.
// Die Liste ist bewusst von Hand gepflegt: Bei neuen Kürzeln in hyprland.lua hier ergänzen.
// Esc, SUPER+H oder Klick daneben schließt.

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
        WlrLayershell.namespace: "keybinds"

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

        // Zwei Spalten mit je mehreren Gruppen. keys: einzelne Tasten, werden als Tastenkappen gezeichnet
        readonly property var columns: [
            [
                { title: "Apps", items: [
                    { keys: ["Super", "Q"], label: "Terminal" },
                    { keys: ["Super", "B"], label: "Browser" },
                    { keys: ["Super", "E"], label: "Files" },
                    { keys: ["Super", "R"], label: "App launcher" },
                    { keys: ["Super", "V"], label: "Clipboard" }
                ]},
                { title: "Windows", items: [
                    { keys: ["Super", "C"], label: "Close" },
                    { keys: ["Super", "F"], label: "Fullscreen" },
                    { keys: ["Super", "Shift", "V"], label: "Toggle floating" },
                    { keys: ["Super", "P"], label: "Pseudo-tile" },
                    { keys: ["Super", "J"], label: "Toggle split" },
                    { keys: ["Super", "Arrows"], label: "Move focus" },
                    { keys: ["Super", "LMB"], label: "Move window" },
                    { keys: ["Super", "RMB"], label: "Resize window" }
                ]}
            ],
            [
                { title: "Workspaces", items: [
                    { keys: ["Super", "1–0"], label: "Switch" },
                    { keys: ["Super", "Shift", "1–0"], label: "Move window to" },
                    { keys: ["Super", "Tab"], label: "Overview" },
                    { keys: ["Super", "S"], label: "Scratchpad" },
                    { keys: ["Super", "Shift", "S"], label: "Move to scratchpad" },
                    { keys: ["3 fingers"], label: "Swipe to switch" }
                ]},
                { title: "System", items: [
                    { keys: ["Print"], label: "Screenshot area" },
                    { keys: ["Shift", "Print"], label: "Screenshot screen" },
                    { keys: ["Super", "Print"], label: "Record area" },
                    { keys: ["Super", "Shift", "Print"], label: "Record screen" },
                    { keys: ["Super", "T"], label: "Theme" },
                    { keys: ["Super", "Shift", "Space"], label: "Toggle bar" },
		    { keys: ["Super", "W"], label: "Wallpaper" },
                    { keys: ["Super", "L"], label: "Lock" },
                    { keys: ["Super", "M"], label: "Log out" },
                    { keys: ["Super", "H"], label: "Keybinds" }
                ]}
            ]
        ]

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            focus: true
            Keys.onEscapePressed: root.closeRequested()
            MouseArea { anchors.fill: parent; onClicked: root.closeRequested() }

            Rectangle {
                anchors.centerIn: parent
                width: content.implicitWidth + 48
                height: content.implicitHeight + 40
                radius: 18
                color: Qt.rgba(parseInt(adapter.glass.substr(0, 2), 16) / 255, parseInt(adapter.glass.substr(2, 2), 16) / 255, parseInt(adapter.glass.substr(4, 2), 16) / 255, 0.65)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.12)
                // Klicks auf die Box selbst schließen nicht
                MouseArea { anchors.fill: parent }

                Row {
                    id: content
                    anchors.centerIn: parent
                    spacing: 36

                    Repeater {
                        model: root.columns
                        Column {
                            spacing: 18
                            Repeater {
                                model: modelData
                                Column {
                                    spacing: 8
                                    Text {
                                        text: modelData.title
                                        color: "#" + adapter.secondary
                                        font.family: "sans-serif"
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        opacity: 0.8
                                    }
                                    Repeater {
                                        model: modelData.items
                                        Row {
                                            spacing: 12
                                            // Tastenkappen, feste Breite, damit die Beschreibungen bündig stehen
                                            Row {
                                                width: 150
                                                spacing: 4
                                                Repeater {
                                                    model: modelData.keys
                                                    Rectangle {
                                                        height: 22
                                                        width: keyLabel.implicitWidth + 14
                                                        radius: 6
                                                        color: Qt.rgba(1, 1, 1, 0.1)
                                                        border.width: 1
                                                        border.color: Qt.rgba(1, 1, 1, 0.12)
                                                        Text {
                                                            id: keyLabel
                                                            anchors.centerIn: parent
                                                            text: modelData
                                                            color: "#" + adapter.textColor
                                                            font.family: "sans-serif"
                                                            font.pixelSize: 11
                                                            font.weight: Font.Medium
                                                        }
                                                    }
                                                }
                                            }
                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: modelData.label
                                                color: "#" + adapter.textColor
                                                font.family: "sans-serif"
                                                font.pixelSize: 13
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
