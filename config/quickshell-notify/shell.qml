import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Notifications

// Eigener Benachrichtigungs-Dienst (ersetzt dunst).
// Aufbau wie macOS (Icon, Titel + Zeit, Text), dazu eine ablaufende Leiste in der Theme-Farbe.
// Schrift: Systemschrift (keine feste Angabe, Qt nimmt die Standard-Sans von fontconfig).
//  - Klick: Standard-Aktion der App (z. B. Chat öffnen), sonst schließen
//  - Rechtsklick: schließen
//  - Maus drauf: Timer pausiert, Aktions-Knöpfe und ganzer Text erscheinen
//  - Kritische Meldungen bleiben, bis du sie schließt (rote Leiste)
//  - Nicht stören (Kachel im Kontrollzentrum, Datei ~/.local/state/dnd): normale Meldungen werden
//    nicht angezeigt, kritische (z. B. Akku fast leer) kommen trotzdem

ShellRoot {
    id: root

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

    // Nicht stören: "1" = an. Schreibt das Kontrollzentrum in der Bar.
    FileView {
        id: dndFile
        path: Quickshell.env("HOME") + "/.local/state/dnd"
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property bool dnd: dndFile.text().trim() === "1"

    // --- Verlauf: ~/.local/state/notifications.json, neueste zuerst, höchstens 50.
    // Die Bar zeigt ihn im Kontrollzentrum an, löscht Einträge und setzt "unread" zurück.
    FileView {
        id: histFile
        path: Quickshell.env("HOME") + "/.local/state/notifications.json"
        watchChanges: true
        onFileChanged: reload()
    }
    function iconFor(n) {
        const img = n.image, app = n.appIcon
        if (img !== "") return img.startsWith("/") ? "file://" + img : img
        if (app === "") return ""
        if (app.startsWith("/")) return "file://" + app
        if (app.startsWith("file:") || app.startsWith("image:")) return app
        return Quickshell.iconPath(app, true)
    }
    function addHistory(n) {
        let h = { unread: false, items: [] }
        try { const t = histFile.text(); if (t.trim() !== "") h = JSON.parse(t) } catch (e) {}
        if (!Array.isArray(h.items)) h.items = []
        h.items.unshift({
            id: Date.now() + "-" + n.id,
            app: n.appName,
            summary: n.summary !== "" ? n.summary : n.appName,
            body: n.body,
            icon: root.iconFor(n),
            time: Date.now(),
            critical: n.urgency === NotificationUrgency.Critical
        })
        h.items = h.items.slice(0, 50)
        h.unread = true
        histFile.setText(JSON.stringify(h))
    }

    // Kontrollzentrum offen? (schreibt die Bar) -> Karten rücken nach links daneben
    FileView {
        id: ccFile
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/cc-open"
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property bool ccOpen: ccFile.text().trim() === "1"
    // so weit rücken die Karten: Breite Kontrollzentrum (340) + Übergang (16)
    readonly property int ccShift: 356

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        // Jede Meldung kommt in den Verlauf (auch bei "Nicht stören").
        // Bei "Nicht stören" nur kritische Meldungen anzeigen, die anderen gleich verwerfen.
        onNotification: n => {
            root.addHistory(n)
            if (root.dnd && n.urgency !== NotificationUrgency.Critical) n.expire()
            else n.tracked = true
        }
    }

    // Für die Zeitangabe ("now", "2m ago") – tickt alle 30 Sekunden
    property real now: Date.now()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = Date.now() }

    PanelWindow {
        id: popupWindow
        anchors.top: true
        anchors.right: true
        margins.top: 36        // unter der Bar (28) + Abstand wie bei den Fenstern (8)
        margins.right: 8
        // Feste Größe: das Fenster springt nie in der Höhe, dadurch keine Blur-Reste.
        // Durchsichtige Bereiche werden nicht weichgezeichnet (ignore_alpha in Hyprland)
        // und sind dank der Maske auch durchklickbar.
        // Breiter als eine Karte, damit die Karten bei offenem Kontrollzentrum nach links
        // gleiten können, ohne dass sich das Fenster bewegt (sonst ruckelt es)
        implicitWidth: 350 + root.ccShift
        implicitHeight: 720
        color: "transparent"
        exclusiveZone: 0
        visible: server.trackedNotifications.values.length > 0
        mask: Region { item: stack }
        WlrLayershell.namespace: "quickshell-notify"
        WlrLayershell.layer: WlrLayer.Overlay

        Column {
            id: stack
            width: 350
            x: root.ccOpen ? 0 : root.ccShift
            Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            spacing: 0   // Abstand steckt in jedem Eintrag, damit er beim Verschwinden mit zusammenklappt

            Repeater {
                model: server.trackedNotifications

                Item {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property var n: modelData
                    readonly property bool critical: n.urgency === NotificationUrgency.Critical
                    readonly property real arrived: Date.now()
                    readonly property bool hovered: hoverH.hovered
                    readonly property var buttons: Array.from(n.actions ?? []).filter(a => a.identifier !== "default" && a.text !== "")

                    property real life: 1        // 1 = gerade gekommen, 0 = läuft ab
                    property real collapse: 1    // 1 = offen, 0 = zusammengeklappt
                    property bool leaving: false
                    property var pendingAction: null
                    property string closeKind: "dismiss"

                    // Höchstens 4 gleichzeitig, ältere warten unsichtbar
                    visible: index >= server.trackedNotifications.values.length - 4
                    width: stack.width
                    height: (card.height + 10) * collapse
                    clip: true

                    // Schließen mit Animation: rausgleiten, dann zusammenklappen, dann wirklich entfernen
                    function close(kind, action) {
                        if (leaving) return
                        leaving = true
                        closeKind = kind
                        pendingAction = action ?? null
                        lifeAnim.stop()
                        exitAnim.start()
                    }

                    Component.onCompleted: {
                        enterAnim.start()
                        if (!critical) lifeAnim.start()
                    }

                    NumberAnimation {
                        id: lifeAnim
                        target: entry
                        property: "life"
                        from: 1; to: 0
                        duration: entry.n.expireTimeout > 0 ? Math.min(entry.n.expireTimeout, 8) * 1000 : 5000   // Sekunden; höchstens 8 s, der Verlauf hebt sie auf
                        paused: running && entry.hovered
                        onFinished: if (!entry.leaving) entry.close("expire")
                    }

                    ParallelAnimation {
                        id: enterAnim
                        NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                        NumberAnimation { target: slide; property: "x"; from: 40; to: 0; duration: 260; easing.type: Easing.OutCubic }
                    }

                    SequentialAnimation {
                        id: exitAnim
                        ParallelAnimation {
                            NumberAnimation { target: card; property: "opacity"; to: 0; duration: 180; easing.type: Easing.InCubic }
                            NumberAnimation { target: slide; property: "x"; to: 60; duration: 200; easing.type: Easing.InCubic }
                        }
                        NumberAnimation { target: entry; property: "collapse"; to: 0; duration: 160; easing.type: Easing.OutCubic }
                        ScriptAction {
                            script: {
                                const n = entry.n
                                const a = entry.pendingAction
                                if (a) {
                                    // "resident"-Meldungen bleiben nach einer Aktion bestehen – dann selbst schließen
                                    const keep = n.resident
                                    a.invoke()
                                    if (keep) n.dismiss()
                                } else if (entry.closeKind === "expire") n.expire()
                                else n.dismiss()
                            }
                        }
                    }

                    Rectangle {
                        id: card
                        width: parent.width
                        height: body.implicitHeight + 30
                        radius: 18
                        color: Qt.rgba(parseInt(adapter.glass.substr(0, 2), 16) / 255, parseInt(adapter.glass.substr(2, 2), 16) / 255, parseInt(adapter.glass.substr(4, 2), 16) / 255, 0.65)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.12)
                        transform: Translate { id: slide; x: 40 }
                        opacity: 0
                        Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                        HoverHandler { id: hoverH }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) { entry.close("dismiss"); return }
                                const def = Array.from(entry.n.actions ?? []).find(a => a.identifier === "default")
                                entry.close("dismiss", def)
                            }
                        }

                        Item {
                            id: body
                            x: 14
                            y: 14
                            width: parent.width - 28
                            implicitHeight: Math.max(icon.visible ? 38 : 0, textCol.implicitHeight)

                            // App-Icon oder Bild der Nachricht (z. B. Profilbild), leicht abgerundet
                            ClippingRectangle {
                                id: icon
                                readonly property string src: {
                                    const img = entry.n.image
                                    const app = entry.n.appIcon
                                    if (img !== "") return img.startsWith("/") ? "file://" + img : img
                                    if (app === "") return ""
                                    if (app.startsWith("/")) return "file://" + app
                                    if (app.startsWith("file:") || app.startsWith("image:")) return app
                                    return Quickshell.iconPath(app, true)
                                }
                                visible: src !== ""
                                width: 38
                                height: 38
                                radius: 9
                                color: "transparent"
                                IconImage {
                                    anchors.fill: parent
                                    source: icon.src
                                }
                            }

                            Column {
                                id: textCol
                                x: icon.visible ? icon.width + 12 : 0
                                width: parent.width - x
                                spacing: 2

                                // Titel + Zeit in einer Zeile
                                Item {
                                    width: parent.width
                                    height: title.implicitHeight
                                    Text {
                                        id: title
                                        width: parent.width - time.implicitWidth - 8
                                        text: entry.n.summary !== "" ? entry.n.summary : entry.n.appName
                                        elide: Text.ElideRight
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: "#" + adapter.textColor
                                    }
                                    Text {
                                        id: time
                                        anchors.right: parent.right
                                        anchors.baseline: title.baseline
                                        text: {
                                            const mins = Math.floor((root.now - entry.arrived) / 60000)
                                            return mins < 1 ? "now" : mins < 60 ? mins + "m ago" : Math.floor(mins / 60) + "h ago"
                                        }
                                        font.pixelSize: 11
                                        color: "#" + adapter.textColor
                                        opacity: 0.5
                                    }
                                }

                                Text {
                                    width: parent.width
                                    text: entry.n.body
                                    visible: text !== ""
                                    textFormat: Text.PlainText
                                    wrapMode: Text.Wrap
                                    maximumLineCount: entry.hovered ? 8 : 3
                                    elide: Text.ElideRight
                                    font.pixelSize: 13
                                    color: "#" + adapter.textColor
                                    opacity: 0.8
                                }

                                // Aktionen nur beim Drüberfahren
                                Row {
                                    visible: entry.hovered && entry.buttons.length > 0
                                    topPadding: 8
                                    spacing: 6
                                    Repeater {
                                        model: entry.buttons
                                        Rectangle {
                                            required property var modelData
                                            height: 26
                                            width: label.implicitWidth + 22
                                            radius: 13
                                            color: btnHover.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(1, 1, 1, 0.1)
                                            Text {
                                                id: label
                                                anchors.centerIn: parent
                                                text: modelData.text
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                                color: "#" + adapter.textColor
                                            }
                                            MouseArea {
                                                id: btnHover
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                onClicked: entry.close("dismiss", modelData)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Ablaufende Leiste unten: Theme-Farbe, bei kritischen Meldungen rot und voll
                        Rectangle {
                            x: 18
                            y: parent.height - 7
                            height: 2
                            radius: 1
                            width: (parent.width - 36) * (entry.critical ? 1 : entry.life)
                            color: entry.critical ? "#ff3b30" : ("#" + adapter.primary)
                            opacity: 0.6
                        }
                    }
                }
            }
        }
    }
}
