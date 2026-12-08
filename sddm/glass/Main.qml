// SDDM theme "Glass" – same layout as ~/.config/hypr/hyprlock.conf
// Surface 35 % black, border 1 px white 18 %, radius 18, font Inter
// Plus, like most themes: profile picture + name, session picker, keyboard layout,
// caps lock warning, suspend / restart / shut down
import QtQuick
import QtQuick.Controls
import QtQuick.Shapes

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "black"

    readonly property string userName: userModel.lastUser
    property int session: sessionModel.lastIndex
    property string sessionName: ""
    property string realName: ""
    property string userIcon: ""
    readonly property var en: Qt.locale("en_US")
    property date now: new Date()

    // shared colors
    readonly property color glass: Qt.rgba(0, 0, 0, 0.35)
    readonly property color edge: Qt.rgba(1, 1, 1, 0.18)
    readonly property color hoverGlass: Qt.rgba(1, 1, 1, 0.12)

    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: root.now = new Date()
    }

    // Get name and profile picture of the last user from the user model
    Repeater {
        model: userModel
        delegate: Item {
            required property string name
            required property string realName
            required property string icon
            // Ignore SDDM's default face and show the initial instead
            Component.onCompleted: if (name === root.userName) {
                root.realName = realName
                root.userIcon = icon.endsWith("/faces/.face.icon") ? "" : icon
            }
        }
    }
    // Get the name of the selected session
    Repeater {
        id: sessionNames
        model: sessionModel
        delegate: Item {
            required property int index
            required property string name
            Component.onCompleted: if (index === root.session) root.sessionName = name
        }
    }

    // Background: already blurred and dimmed at install time
    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }

    // A click on empty space closes the session list
    MouseArea {
        anchors.fill: parent
        onClicked: { sessionList.visible = false; password.forceActiveFocus() }
    }

    // Date above the clock
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -270
        text: root.en.toString(root.now, "dddd, MMMM d")
        color: Qt.rgba(1, 1, 1, 0.85)
        font.family: "Inter"
        font.pixelSize: 26
    }

    // Uhr
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -170
        text: Qt.formatTime(root.now, "HH:mm")
        color: "white"
        font.family: "Inter"
        font.bold: true
        font.pixelSize: 128
    }

    // Profile picture: /usr/share/sddm/faces/<user>.face.icon (or AccountsService), otherwise the initial
    Item {
        id: avatar
        visible: root.userName !== ""
        width: 76; height: 76
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 70

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: root.glass
            border.width: 1
            border.color: root.edge
            Text {
                anchors.centerIn: parent
                visible: !face.ready
                text: (root.realName || root.userName).charAt(0).toUpperCase()
                color: "white"
                font.family: "Inter"
                font.pixelSize: 32
                font.weight: Font.DemiBold
            }
        }
        // Profile picture drawn round (Canvas instead of a shader mask, works everywhere)
        Canvas {
            id: face
            anchors.fill: parent
            anchors.margins: 1
            property string src: root.userIcon !== "" ? ("file://" + root.userIcon) : ""
            property bool ready: src !== "" && isImageLoaded(src)
            onSrcChanged: if (src !== "") loadImage(src)
            onImageLoaded: { ready = isImageLoaded(src); requestPaint() }
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                if (!ready) return
                ctx.save()
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, width / 2, 0, 2 * Math.PI)
                ctx.closePath()
                ctx.clip()
                ctx.drawImage(src, 0, 0, width, height)
                ctx.restore()
            }
        }
    }

    // Name
    Text {
        visible: root.userName !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 132
        text: root.realName || root.userName
        color: "white"
        font.family: "Inter"
        font.pixelSize: 17
        font.weight: Font.Medium
    }

    // Username only if SDDM doesn't know a last user
    TextField {
        id: userField
        visible: root.userName === ""
        width: 280; height: 48
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 140
        horizontalAlignment: TextInput.AlignHCenter
        color: "white"
        font.family: "Inter"
        font.pixelSize: 16
        background: Rectangle {
            radius: 18
            color: root.glass
            border.width: 1
            border.color: root.edge
            Text {
                anchors.centerIn: parent
                visible: userField.text === ""
                text: "Username"
                color: Qt.rgba(1, 1, 1, 0.5)
                font: userField.font
            }
        }
        Keys.onReturnPressed: password.forceActiveFocus()
    }

    // Password field
    TextField {
        id: password
        width: 280; height: 48
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 200
        focus: true
        echoMode: TextInput.Password
        passwordCharacter: "●"
        property string hint: "Password"
        horizontalAlignment: TextInput.AlignHCenter
        color: "white"
        font.family: "Inter"
        font.pixelSize: 16
        property bool failed: false
        background: Rectangle {
            radius: 18
            color: root.glass
            border.width: 1
            border.color: password.failed ? Qt.rgba(1, 0.35, 0.35, 0.9) : root.edge
            Behavior on border.color { ColorAnimation { duration: 200 } }
            Text {
                anchors.centerIn: parent
                visible: password.text === ""
                text: password.hint
                color: password.failed ? Qt.rgba(1, 0.55, 0.55, 0.9) : Qt.rgba(1, 1, 1, 0.5)
                font: password.font
            }
        }
        onTextChanged: if (text !== "") { failed = false; hint = "Password" }
        onAccepted: {
            const user = root.userName !== "" ? root.userName : userField.text
            sddm.login(user, text, root.session)
        }

        // Head shake on a wrong password (like macOS)
        SequentialAnimation {
            id: shake
            NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: -12; duration: 50 }
            NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: 12; duration: 80 }
            NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: -8; duration: 70 }
            NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: 0; duration: 60 }
        }
    }

    // Caps lock warning below the password field
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: password.bottom
        anchors.topMargin: 12
        text: "Caps Lock is on"
        color: Qt.rgba(1, 1, 1, 0.75)
        font.family: "Inter"
        font.pixelSize: 13
        font.weight: Font.Medium
        opacity: keyboard.capsLock ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            password.text = ""
            password.hint = "Wrong password"
            password.failed = true
            shake.start()
            password.forceActiveFocus()
        }
    }

    // Glass button for the bottom corners
    component GlassButton: Rectangle {
        id: btn
        property string label: ""
        property string icon: ""     // Material Symbols, empty = no icon
        property bool chevron: false
        signal clicked()
        width: btnRow.implicitWidth + 32
        height: 36
        radius: 18
        color: btnArea.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.35)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.18)
        Row {
            id: btnRow
            anchors.centerIn: parent
            spacing: 8
            Text {
                visible: btn.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: btn.icon
                color: Qt.rgba(1, 1, 1, 0.85)
                font.family: "Material Symbols Rounded"
                font.pixelSize: 18
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: btn.label
                color: Qt.rgba(1, 1, 1, 0.85)
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.Medium
            }
            // small arrow pointing up (the list opens upward)
            Shape {
                visible: btn.chevron
                width: 9; height: 6
                anchors.verticalCenter: parent.verticalCenter
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Qt.rgba(1, 1, 1, 0.7)
                    strokeWidth: 1.5
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    startX: 0.75; startY: 5.25
                    PathLine { x: 4.5; y: 1 }
                    PathLine { x: 8.25; y: 5.25 }
                }
            }
        }
        MouseArea {
            id: btnArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    // Bottom left: session and keyboard layout
    Row {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 28
        spacing: 10

        GlassButton {
            id: sessionButton
            label: root.sessionName !== "" ? root.sessionName : "Session"
            chevron: sessionModel.rowCount() > 1
            onClicked: sessionList.visible = !sessionList.visible
        }
        GlassButton {
            id: layoutButton
            visible: keyboard.layouts.length > 0
            label: keyboard.layouts.length > 0 ? keyboard.layouts[keyboard.currentLayout].shortName.toUpperCase() : ""
            // Click switches to the next layout (if several are configured)
            onClicked: if (keyboard.layouts.length > 1)
                keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length
        }
    }

    // List of sessions, opens above the button
    Rectangle {
        id: sessionList
        visible: false
        anchors.left: parent.left
        anchors.leftMargin: 28
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28 + 36 + 10
        width: Math.max(200, sessionColumn.implicitWidth + 12)
        height: sessionColumn.implicitHeight + 12
        radius: 18
        color: Qt.rgba(0, 0, 0, 0.55)
        border.width: 1
        border.color: root.edge

        Column {
            id: sessionColumn
            anchors.centerIn: parent
            width: parent.width - 12
            Repeater {
                model: sessionModel
                delegate: Rectangle {
                    required property int index
                    required property string name
                    width: sessionColumn.width
                    height: 36
                    radius: 12
                    color: rowArea.containsMouse ? root.hoverGlass : "transparent"
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: parent.name
                        color: "white"
                        font.family: "Inter"
                        font.pixelSize: 14
                        font.weight: index === root.session ? Font.DemiBold : Font.Normal
                    }
                    Text {
                        visible: index === root.session
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: "✓"
                        color: "white"
                        font.family: "Inter"
                        font.pixelSize: 14
                    }
                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.session = parent.index
                            root.sessionName = parent.name
                            sessionList.visible = false
                            password.forceActiveFocus()
                        }
                    }
                }
            }
        }
    }

    // Bottom right: suspend / restart / shut down
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
        spacing: 10

        GlassButton { visible: sddm.canSuspend;  icon: "bedtime";            label: "Sleep";     onClicked: sddm.suspend() }
        GlassButton { visible: sddm.canReboot;   icon: "restart_alt";        label: "Restart";   onClicked: sddm.reboot() }
        GlassButton { visible: sddm.canPowerOff; icon: "power_settings_new"; label: "Shut Down"; onClicked: sddm.powerOff() }
    }

    Component.onCompleted: (root.userName === "" ? userField : password).forceActiveFocus()
}
