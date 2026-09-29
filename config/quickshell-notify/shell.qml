import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Notifications

// Eigener Benachrichtigungs-Dienst (ersetzt dunst).
// Popups oben rechts unter der Bar, gleicher Glas-Stil wie Bar, Launcher und OSD.
//  - Klick auf die Karte: Standard-Aktion der App (z. B. Chat öffnen), sonst schließen
//  - Rechtsklick: schließen
//  - Maus drüber: Karte bleibt stehen, solange du drauf bist
//  - Kritische Meldungen (z. B. Akku fast leer) bleiben, bis du sie wegklickst

ShellRoot {
    FileView {
        id: colorFile
        path: Qt.resolvedUrl(Quickshell.env("HOME") + "/.config/quickshell/colors.json")
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: adapter
            property string textColor: "e2e2e2"
            property string primary: "ffffff"
            property string secondary: "c6c6c6"
        }
    }

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => n.tracked = true
    }

    PanelWindow {
        id: popupWindow
        anchors.top: true
        anchors.right: true
        margins.top: 52        // unter der Bar (44) + Abstand
        margins.right: 8
        implicitWidth: 340
        implicitHeight: Math.max(1, stack.implicitHeight)
        color: "transparent"
        exclusiveZone: 0
        visible: server.trackedNotifications.values.length > 0
        WlrLayershell.namespace: "quickshell-notify"
        WlrLayershell.layer: WlrLayer.Overlay

        Column {
            id: stack
            width: parent.width
            spacing: 8

            Repeater {
                model: server.trackedNotifications

                Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property var n: modelData

                    // Höchstens 4 gleichzeitig, ältere warten unsichtbar
                    visible: index >= server.trackedNotifications.values.length - 4
                    width: stack.width
                    height: content.implicitHeight + 24
                    radius: 18
                    color: Qt.rgba(0, 0, 0, 0.35)
                    border.width: 1
                    border.color: n.urgency === NotificationUrgency.Critical
                                  ? Qt.rgba(1, 0.23, 0.19, 0.6)
                                  : Qt.rgba(1, 1, 1, 0.18)

                    // Reinrutschen von rechts
                    opacity: 0
                    transform: Translate { id: slide; x: 30 }
                    Component.onCompleted: enterAnim.start()
                    ParallelAnimation {
                        id: enterAnim
                        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutQuad }
                        NumberAnimation { target: slide; property: "x"; to: 0; duration: 220; easing.type: Easing.OutQuad }
                    }

                    // Automatisch ausblenden (nicht bei kritischen, nicht solange die Maus drauf ist)
                    Timer {
                        interval: card.n.expireTimeout > 0 ? card.n.expireTimeout * 1000 : 5000
                        running: card.n.urgency !== NotificationUrgency.Critical && !hover.containsMouse
                        onTriggered: card.n.expire()
                    }

                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) { card.n.dismiss(); return }
                            const def = Array.from(card.n.actions ?? []).find(a => a.identifier === "default")
                            if (def) def.invoke(); else card.n.dismiss()
                        }
                    }

                    Row {
                        id: content
                        x: 12
                        y: 12
                        width: parent.width - 24
                        spacing: 12

                        // App-Icon oder Bild der Nachricht (z. B. Profilbild)
                        IconImage {
                            id: icon
                            readonly property string src: {
                                const img = card.n.image
                                const app = card.n.appIcon
                                if (img !== "") return img.startsWith("/") ? "file://" + img : img
                                if (app === "") return ""
                                if (app.startsWith("/")) return "file://" + app
                                if (app.startsWith("file:") || app.startsWith("image:")) return app
                                return Quickshell.iconPath(app, true)
                            }
                            visible: src !== ""
                            source: src
                            implicitSize: 36
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Column {
                            width: content.width - (icon.visible ? icon.width + content.spacing : 0)
                            spacing: 3

                            Text {
                                width: parent.width
                                text: card.n.appName
                                visible: text !== ""
                                elide: Text.ElideRight
                                font.family: "Maple Mono NF"
                                font.pixelSize: 11
                                color: "#" + adapter.secondary
                            }

                            Text {
                                width: parent.width
                                text: card.n.summary
                                elide: Text.ElideRight
                                font.family: "Maple Mono NF"
                                font.pixelSize: 13
                                font.bold: true
                                color: "#" + adapter.textColor
                            }

                            Text {
                                width: parent.width
                                text: card.n.body
                                visible: text !== ""
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                                font.family: "Maple Mono NF"
                                font.pixelSize: 12
                                color: "#" + adapter.textColor
                                opacity: 0.8
                            }

                            // Aktions-Buttons (z. B. "Antworten"), die Standard-Aktion liegt auf der Karte selbst
                            Row {
                                readonly property var buttons: Array.from(card.n.actions ?? []).filter(a => a.identifier !== "default" && a.text !== "")
                                visible: buttons.length > 0
                                topPadding: 6
                                spacing: 6
                                Repeater {
                                    model: parent.buttons
                                    Rectangle {
                                        required property var modelData
                                        height: 26
                                        width: label.implicitWidth + 20
                                        radius: 13
                                        color: btnHover.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.08)
                                        Text {
                                            id: label
                                            anchors.centerIn: parent
                                            text: modelData.text
                                            font.family: "Maple Mono NF"
                                            font.pixelSize: 11
                                            font.bold: true
                                            color: "#" + adapter.textColor
                                        }
                                        MouseArea {
                                            id: btnHover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: modelData.invoke()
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
