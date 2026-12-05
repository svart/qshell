// Polkit password dialog: a centered sheet over a dimmed screen. Enter
// authenticates, Escape cancels; clicks outside do nothing (modal).
// The password lives only in the field: it is cleared on submit, never
// stored or logged, hidden, not copyable, and marked sensitive so input
// methods (fcitx5) do not learn it.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import qs.services as Services

FocusedPanelWindow {
    id: root

    readonly property var flow: Services.Polkit.flow
    // Submitted, waiting for PAM.
    property bool busy: false
    property string error: ""

    function submit() {
        if (!flow || !flow.isResponseRequired || busy)
            return;
        busy = true;
        error = "";
        flow.submit(field.text);
        field.text = "";
    }

    function cancel() {
        field.text = "";
        if (flow)
            flow.cancelAuthenticationRequest();
    }

    // The focused screen when it appears (FocusedPanelWindow).
    visible: flow !== null && !flow.isCompleted
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qshell-polkit"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: Theme.polkitBackdrop
    BackgroundEffect.blurRegion: Region {
        item: card
        radius: Theme.notificationRadius
    }

    onFlowChanged: {
        busy = false;
        error = "";
        field.text = "";
    }
    onVisibleChanged: {
        if (visible)
            Qt.callLater(() => field.forceActiveFocus());
    }

    Connections {
        target: root.flow

        function onAuthenticationFailed() {
            root.busy = false;
            root.error = "Wrong password. Try again.";
            shake.restart();
            field.forceActiveFocus();
        }

        function onIsResponseRequiredChanged() {
            if (root.flow.isResponseRequired) {
                root.busy = false;
                field.forceActiveFocus();
            }
        }
    }

    // Swallows clicks on the backdrop: the dialog is modal.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }

    component Label: Text {
        color: Theme.notificationText
        font.family: Theme.uiFontFamily
        font.pixelSize: Theme.notificationBodySize
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }

    component Button: Rectangle {
        id: button

        property alias text: label.text
        property bool primary: false
        signal clicked

        implicitWidth: Math.max(96, label.implicitWidth + 28)
        implicitHeight: label.implicitHeight + 14
        radius: Theme.px(8)
        opacity: enabled ? 1 : 0.5
        color: primary ? Theme.notificationLink : area.containsMouse ? Theme.notificationButtonHover : Theme.notificationButton

        Label {
            id: label
            anchors.centerIn: parent
            color: button.primary ? "white" : Theme.notificationText
            font.weight: Font.Medium
            wrapMode: Text.NoWrap
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: button.clicked()
            Accessible.role: Accessible.Button
            Accessible.name: label.text
            Accessible.onPressAction: if (button.enabled) button.clicked()
        }
    }

    Rectangle {
        id: card

        property real shift: 0

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: shift
        width: Theme.polkitWidth
        height: content.implicitHeight + 2 * 20
        radius: Theme.notificationRadius
        color: Theme.notificationBackground
        border.width: 1
        border.color: Theme.notificationBorder

        // Wrong password: a short shake, as macOS does.
        SequentialAnimation {
            id: shake
            loops: 2
            NumberAnimation {
                target: card
                property: "shift"
                to: -10
                duration: 50
            }
            NumberAnimation {
                target: card
                property: "shift"
                to: 10
                duration: 100
            }
            NumberAnimation {
                target: card
                property: "shift"
                to: 0
                duration: 50
            }
        }

        ColumnLayout {
            id: content

            x: 20
            y: 20
            width: parent.width - 40
            spacing: Theme.px(14)

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(14)

                IconImage {
                    Layout.alignment: Qt.AlignTop
                    implicitSize: Theme.polkitIconSize
                    source: Quickshell.iconPath(root.flow?.iconName ?? "", true) || Quickshell.iconPath("dialog-password", true) || Quickshell.iconPath("system-lock-screen", true)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(4)

                    Label {
                        Layout.fillWidth: true
                        text: "Authentication Required"
                        font.pixelSize: Theme.notificationCenterTitleSize
                        font.weight: Font.Bold
                    }

                    Label {
                        Layout.fillWidth: true
                        text: root.flow?.message ?? ""
                    }
                }
            }

            // Several admin identities: choose who authenticates.
            Flow {
                Layout.fillWidth: true
                visible: (root.flow?.identities.length ?? 0) > 1
                spacing: Theme.px(6)

                Repeater {
                    model: root.flow?.identities ?? []

                    Button {
                        required property var modelData
                        text: modelData.displayName
                        primary: root.flow?.selectedIdentity === modelData
                        onClicked: root.flow.selectedIdentity = modelData
                    }
                }
            }

            // Password (or whatever PAM asks for).
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: field.implicitHeight + 16
                radius: Theme.px(8)
                color: Theme.notificationField
                border.width: 1
                border.color: root.error !== "" ? Theme.notificationCritical : field.activeFocus ? Theme.notificationLink : Theme.notificationBorder

                TextInput {
                    id: field

                    anchors.verticalCenter: parent.verticalCenter
                    x: 12
                    width: parent.width - 24
                    enabled: !root.busy && (root.flow?.isResponseRequired ?? false)
                    echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    passwordMaskDelay: 0
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhHiddenText
                    color: Theme.notificationText
                    selectionColor: Theme.notificationLink
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.notificationSummarySize
                    clip: true
                    onAccepted: root.submit()
                    Keys.onEscapePressed: root.cancel()

                    Label {
                        visible: field.text === ""
                        text: root.busy ? "Checking…" : (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                        color: Theme.notificationSecondary
                        font.pixelSize: Theme.notificationSummarySize
                        wrapMode: Text.NoWrap
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                readonly property string info: root.flow?.supplementaryMessage ?? ""
                visible: text !== ""
                text: root.error || info
                color: root.error !== "" || root.flow?.supplementaryIsError ? Theme.notificationCritical : Theme.notificationSecondary
                font.pixelSize: Theme.notificationSmallSize
            }

            // What is asking: the polkit action.
            Label {
                Layout.fillWidth: true
                text: root.flow?.actionId ?? ""
                color: Theme.notificationSecondary
                font.pixelSize: Theme.notificationSmallSize
                elide: Text.ElideMiddle
                wrapMode: Text.NoWrap
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.px(8)

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    text: "Cancel"
                    onClicked: root.cancel()
                }

                Button {
                    text: "Authenticate"
                    primary: true
                    enabled: !root.busy && field.text !== ""
                    onClicked: root.submit()
                }
            }
        }
    }
}
