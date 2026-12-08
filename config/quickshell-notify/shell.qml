import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Notifications

// Custom notification daemon (replaces dunst).
// Layout like macOS (icon, title + time, text), plus a countdown bar in the theme color.
// Font: system font (no fixed value, Qt uses the default sans from fontconfig).
//  - Click: the app's default action (e.g. open the chat), otherwise close
//  - Right-click: close
//  - Hover: timer pauses, action buttons and the full text appear
//  - Critical notifications stay until you close them (red bar)
//  - Do Not Disturb (tile in the control center, file ~/.local/state/dnd): normal notifications are
//    not shown, critical ones (e.g. battery almost empty) still come through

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

    // Do Not Disturb: "1" = on. Written by the control center in the bar.
    FileView {
        id: dndFile
        path: Quickshell.env("HOME") + "/.local/state/dnd"
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property bool dnd: dndFile.text().trim() === "1"

    // --- History: ~/.local/state/notifications.json, newest first, at most 50.
    // The bar shows it in the control center, deletes entries and resets "unread".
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

    // Control center open? (written by the bar) -> cards move to the left next to it
    FileView {
        id: ccFile
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/cc-open"
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property bool ccOpen: ccFile.text().trim() === "1"
    // how far the cards move: control center width (340) + joint (16)
    readonly property int ccShift: 356

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        // Every notification goes into the history (also with "Do Not Disturb").
        // With "Do Not Disturb" only show critical notifications, discard the others right away.
        onNotification: n => {
            root.addHistory(n)
            if (root.dnd && n.urgency !== NotificationUrgency.Critical) n.expire()
            else n.tracked = true
        }
    }

    // For the time label ("now", "2m ago") – ticks every 30 seconds
    property real now: Date.now()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = Date.now() }

    PanelWindow {
        id: popupWindow
        anchors.top: true
        anchors.right: true
        margins.top: 36        // below the bar (28) + gap like the windows (8)
        margins.right: 8
        // Fixed size: the window never jumps in height, so no blur leftovers.
        // Transparent areas aren't blurred (ignore_alpha in Hyprland)
        // and thanks to the mask they can be clicked through.
        // Wider than one card so the cards can glide to the left when the control center is open
        // without the window moving (otherwise it stutters)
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
            spacing: 0   // spacing lives in each entry so it collapses along with it when it disappears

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

                    property real life: 1        // 1 = just arrived, 0 = expiring
                    property real collapse: 1    // 1 = open, 0 = collapsed
                    property bool leaving: false
                    property var pendingAction: null
                    property string closeKind: "dismiss"

                    // At most 4 at once, older ones wait invisibly
                    visible: index >= server.trackedNotifications.values.length - 4
                    width: stack.width
                    height: (card.height + 10) * collapse
                    clip: true

                    // Close with animation: slide out, then collapse, then actually remove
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
                        duration: entry.n.expireTimeout > 0 ? Math.min(entry.n.expireTimeout, 8) * 1000 : 5000   // seconds; at most 8 s, the history keeps them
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
                                    // "resident" notifications stay after an action – then close them ourselves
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

                            // App icon or the notification's image (e.g. profile picture), slightly rounded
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

                                // Title + time on one line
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

                                // Actions only on hover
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

                        // Countdown bar at the bottom: theme color, red and full for critical notifications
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
