// What one screen of the lock screen shows (lock.qml puts it in a
// WlSessionLockSurface; a plain Item so it can be previewed): the blurred
// wallpaper and a password field with "*" per character, a warning
// triangle while Caps Lock is on, and the keyboard layout. Under the
// field: attempts left after a wrong password, or the wait after too many
// (no input meanwhile).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services
import "../lib/faillock.js" as FaillockLib

Item {
    id: root

    readonly property bool lockedOut: Services.Faillock.lockedOut
    readonly property int attemptsLeft: Services.Faillock.attemptsLeft
    readonly property string status: {
        if (Services.Faillock.lockedForever)
            return "Too many attempts. Locked until an administrator runs faillock --reset.";
        if (lockedOut)
            return "Too many attempts. Try again in " + FaillockLib.formatWait(Services.Faillock.secondsLeft);
        if (Services.Auth.busy)
            return "Checking…";
        const attempts = attemptsLeft < Services.Faillock.deny ? FaillockLib.attemptsText(attemptsLeft) : "";
        if (Services.Auth.message !== "")
            return Services.Auth.message + (attempts !== "" ? ". " + attempts : "");
        return attempts;
    }

    BlurredWallpaper {
        anchors.fill: parent
        source: Services.Wallpaper.path !== "" ? "file://" + Services.Wallpaper.path : ""
        blur: Theme.lockBlur
        dim: Theme.lockDim
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Theme.lockFieldWidth
        spacing: Theme.px(16)

        Icon {
            Layout.alignment: Qt.AlignHCenter
            name: "lock"
            size: Theme.px(28)
            color: "#ffffff"
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Theme.lockFieldHeight
            radius: Theme.px(14)
            color: Theme.lockField
            border.width: 1
            border.color: password.activeFocus && !root.lockedOut ? Theme.accentOutline : Theme.glassBorder
            opacity: root.lockedOut ? 0.55 : 1

            TextInput {
                id: password

                anchors.left: parent.left
                anchors.right: indicators.left
                anchors.leftMargin: Theme.px(20)
                anchors.rightMargin: Theme.px(12)
                anchors.verticalCenter: parent.verticalCenter
                // Read-only, not disabled: the field keeps the keyboard focus.
                readOnly: root.lockedOut || Services.Auth.busy
                echoMode: TextInput.Password
                passwordCharacter: "*"
                passwordMaskDelay: 0
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhHiddenText
                color: Theme.text
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.lockFontSize
                font.letterSpacing: 3
                clip: true
                focus: true
                Component.onCompleted: forceActiveFocus()
                onAccepted: Services.Auth.submit(password)
                Keys.onEscapePressed: text = ""
            }

            UiText {
                anchors.left: password.left
                anchors.verticalCenter: parent.verticalCenter
                visible: password.text === ""
                text: root.lockedOut ? "Locked" : "Password"
                color: Theme.textFaint
                font.pixelSize: Theme.lockFontSize - 4
            }

            Row {
                id: indicators

                anchors.right: parent.right
                anchors.rightMargin: Theme.px(16)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.px(12)

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Services.CapsLock.on
                    name: "alert-triangle"
                    size: Theme.px(20)
                    color: Theme.warning
                }

                UiText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Services.Xkb.shortName(Services.Niri.keyboardLayout).toUpperCase()
                    color: Theme.textSecondary
                    font.pixelSize: Theme.barSmallFontSize
                    font.weight: Font.Bold
                    font.letterSpacing: 0.5
                }
            }
        }

        UiText {
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.status
            color: root.lockedOut || Services.Auth.message !== "" ? Theme.critical : "#ffffff"
            font.pixelSize: Theme.panelTextSize
            font.weight: Font.DemiBold
        }
    }
}
