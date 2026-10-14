// SDDM-Theme "Glass" – gleicher Aufbau wie ~/.config/hypr/hyprlock.conf
// Fläche 35 % schwarz, Rand 1 px weiß 18 %, Radius 18, Schrift Inter
import QtQuick
import QtQuick.Controls

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "black"

    readonly property string userName: userModel.lastUser
    readonly property int session: sessionModel.lastIndex
    readonly property var en: Qt.locale("en_US")
    property date now: new Date()

    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: root.now = new Date()
    }

    // Hintergrund: schon beim Installieren weichgezeichnet und abgedunkelt
    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }

    // Datum über der Uhr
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
        font.features: { "tnum": 1 }
    }

    // Benutzername nur, wenn SDDM keinen letzten Benutzer kennt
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
            color: Qt.rgba(0, 0, 0, 0.35)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.18)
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

    // Passwortfeld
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
            color: Qt.rgba(0, 0, 0, 0.35)
            border.width: 1
            border.color: password.failed ? Qt.rgba(1, 0.35, 0.35, 0.9) : Qt.rgba(1, 1, 1, 0.18)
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

        // Kopfschütteln bei falschem Passwort (wie macOS)
        SequentialAnimation {
            id: shake
            NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: -12; duration: 50 }
            NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: 12; duration: 80 }
            NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: -8; duration: 70 }
            NumberAnimation { target: password; property: "anchors.horizontalCenterOffset"; to: 0; duration: 60 }
        }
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

    // Unten rechts: Neustart / Ausschalten
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
        spacing: 10

        Repeater {
            model: [
                { label: "Restart",   action: function() { sddm.reboot() },   ok: sddm.canReboot },
                { label: "Shut Down", action: function() { sddm.powerOff() }, ok: sddm.canPowerOff }
            ]
            delegate: Rectangle {
                required property var modelData
                visible: modelData.ok
                width: btnText.implicitWidth + 32
                height: 36
                radius: 18
                color: btnArea.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)
                Text {
                    id: btnText
                    anchors.centerIn: parent
                    text: parent.modelData.label
                    color: Qt.rgba(1, 1, 1, 0.85)
                    font.family: "Inter"
                    font.pixelSize: 14
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: btnArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: parent.modelData.action()
                }
            }
        }
    }

    Component.onCompleted: (root.userName === "" ? userField : password).forceActiveFocus()
}
