// Launcher: a frosted card in the upper third of the focused screen, one
// search field over a ranked list (state: services/Launcher.qml). Type to
// search; Up/Down, Ctrl+J/K, Ctrl+N/P, Page Up/Down select; Enter runs;
// Escape clears the query, then closes. Moving the pointer over a row
// selects it, a click runs it, a click outside the card closes.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import qs.services as Services
import "../lib/launcher.js" as LauncherLib
import "../lib/apps.js" as AppsLib

FocusedPanelWindow {
    id: root

    readonly property bool open: Services.Launcher.open
    readonly property var results: Services.Launcher.results
    property int selected: 0
    readonly property var current: results[selected] ?? null

    // Per item kind: the label at the right of a row, the verb for Enter.
    readonly property var kindLabels: ({
            app: "Application",
            action: "Action"
        })
    readonly property var kindVerbs: ({
            app: "Open",
            action: "Run"
        })

    // Pointer position in the window at its last event; x < 0 = none yet
    // since opening.
    property point pointer: Qt.point(-1, -1)

    // True when the pointer really moved since its last event. The first
    // event after opening is the pointer entering the new surface (the
    // card appeared under it), not a move.
    function pointerMovedTo(p) {
        const moved = pointer.x >= 0 && (p.x !== pointer.x || p.y !== pointer.y);
        pointer = p;
        return moved;
    }

    function move(step) {
        if (results.length > 0)
            selected = Math.max(0, Math.min(results.length - 1, selected + step));
    }

    // The focused screen when it opens (FocusedPanelWindow).
    visible: open
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qshell-launcher"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    BackgroundEffect.blurRegion: Region {
        item: card
        radius: Theme.launcherRadius
    }

    onOpenChanged: {
        if (!open)
            return;
        selected = 0;
        pointer = Qt.point(-1, -1);
        appear.restart();
        Qt.callLater(() => field.forceActiveFocus());
    }
    onResultsChanged: {
        selected = 0;
        list.positionViewAtBeginning();
    }
    onSelectedChanged: list.positionViewAtIndex(selected, ListView.Contain)

    // A press outside the card closes.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Services.Launcher.hide()
    }

    component Key: Rectangle {
        property alias text: keyLabel.text

        implicitWidth: Math.max(implicitHeight, keyLabel.implicitWidth + 2 * Theme.launcherKeyPaddingX)
        implicitHeight: keyLabel.implicitHeight + 2 * Theme.launcherKeyPaddingY
        radius: Theme.launcherKeyRadius
        color: Theme.launcherKeyFill
        border.width: 1
        border.color: Theme.launcherKeyBorder

        UiText {
            id: keyLabel
            anchors.centerIn: parent
            color: Theme.textSecondary
            font.pixelSize: Theme.launcherKeySize
        }
    }

    component Hint: RowLayout {
        property alias key: hintKey.text
        property alias text: hintLabel.text

        spacing: Theme.launcherKeyGap

        Key {
            id: hintKey
        }

        UiText {
            id: hintLabel
            color: Theme.textSecondary
            font.pixelSize: Theme.launcherKindSize
        }
    }

    Rectangle {
        id: card

        width: Math.min(Theme.launcherWidth, root.width - 2 * Theme.panelEdgeMargin)
        height: column.implicitHeight
        x: Math.round((root.width - width) / 2)
        y: Math.round(root.height * Theme.launcherTop)
        radius: Theme.launcherRadius
        color: Theme.launcherBackground
        border.width: 1
        border.color: Theme.launcherBorder

        ParallelAnimation {
            id: appear

            NumberAnimation {
                target: card
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.launcherAppear
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: card
                property: "scale"
                from: 0.98
                to: 1
                duration: Theme.launcherAppear
                easing.type: Easing.OutCubic
            }
        }

        // Presses on the card itself (padding, field) do not close it.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        ColumnLayout {
            id: column

            width: parent.width
            spacing: 0

            // Search field.
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.launcherFieldHeight
                Layout.leftMargin: Theme.launcherSideMargin
                Layout.rightMargin: Theme.launcherSideMargin
                spacing: Theme.launcherFieldSpacing

                Icon {
                    name: "search"
                    size: Theme.launcherFieldIconSize
                    color: Theme.textSecondary
                }

                TextInput {
                    id: field

                    Layout.fillWidth: true
                    text: Services.Launcher.query
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.accentText
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.launcherFieldFontSize
                    clip: true
                    onTextChanged: {
                        if (text !== Services.Launcher.query)
                            Services.Launcher.query = text;
                    }

                    Keys.onPressed: event => {
                        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
                        const k = event.key;
                        if (k === Qt.Key_Down || ctrl && (k === Qt.Key_J || k === Qt.Key_N))
                            root.move(1);
                        else if (k === Qt.Key_Up || ctrl && (k === Qt.Key_K || k === Qt.Key_P))
                            root.move(-1);
                        else if (k === Qt.Key_PageDown)
                            root.move(Theme.launcherMaxRows);
                        else if (k === Qt.Key_PageUp)
                            root.move(-Theme.launcherMaxRows);
                        else if (k === Qt.Key_Return || k === Qt.Key_Enter)
                            Services.Launcher.activate(root.current);
                        else if (k === Qt.Key_Escape) {
                            // Through the service: assigning field.text
                            // would break the field's binding to the query.
                            if (field.text !== "")
                                Services.Launcher.query = "";
                            else
                                Services.Launcher.hide();
                        } else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) {
                            // Keeps focus in the field (the only focus while
                            // the launcher holds the keyboard).
                        } else
                            return;
                        event.accepted = true;
                    }

                    UiText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text === ""
                        text: "Search apps"
                        color: Theme.textFaint
                        font.pixelSize: Theme.launcherFieldFontSize
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.divider
            }

            ListView {
                id: list

                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(count, Theme.launcherMaxRows) * Theme.launcherRowHeight + (count > 0 ? 2 * Theme.launcherPadding : 0)
                Layout.leftMargin: Theme.launcherPadding
                Layout.rightMargin: Theme.launcherPadding
                topMargin: Theme.launcherPadding
                bottomMargin: Theme.launcherPadding
                visible: count > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.results

                delegate: Rectangle {
                    id: row

                    required property var modelData
                    required property int index
                    readonly property var item: modelData.item

                    width: ListView.view.width
                    height: Theme.launcherRowHeight
                    radius: Theme.launcherRowRadius
                    color: index === root.selected ? Theme.launcherSelection : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.launcherRowPadding
                        anchors.rightMargin: Theme.launcherRowPadding
                        spacing: Theme.launcherRowSpacing

                        IconImage {
                            implicitSize: Theme.launcherRowIconSize
                            source: AppsLib.iconSource(row.item.icon) || Quickshell.iconPath(row.item.icon, "application-x-executable")
                        }

                        UiText {
                            Layout.maximumWidth: row.width * 0.6
                            text: LauncherLib.highlight(row.item.title, row.modelData.positions)
                            textFormat: Text.StyledText
                            font.pixelSize: Theme.launcherTitleSize
                            elide: Text.ElideRight
                        }

                        UiText {
                            Layout.fillWidth: true
                            text: row.item.subtitle
                            color: Theme.textSecondary
                            font.pixelSize: Theme.launcherSubtitleSize
                            elide: Text.ElideRight
                        }

                        UiText {
                            text: root.kindLabels[row.item.kind] ?? ""
                            color: Theme.textFaint
                            font.pixelSize: Theme.launcherKindSize
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        // Only a real pointer move selects: the card
                        // appearing, or rows scrolling, under a still
                        // pointer leave the selection alone.
                        onPositionChanged: mouse => {
                            if (root.pointerMovedTo(mapToItem(null, mouse.x, mouse.y)))
                                root.selected = row.index;
                        }
                        onClicked: Services.Launcher.activate(row.modelData)
                    }
                }
            }

            UiText {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.launcherRowHeight
                visible: list.count === 0 && field.text !== ""
                text: "No matches"
                color: Theme.textSecondary
                font.pixelSize: Theme.launcherTitleSize
                horizontalAlignment: Text.AlignHCenter
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.divider
            }

            // Key hints.
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.launcherFooterHeight
                Layout.leftMargin: Theme.launcherSideMargin
                Layout.rightMargin: Theme.launcherSideMargin
                spacing: Theme.launcherHintSpacing

                Item {
                    Layout.fillWidth: true
                }

                Hint {
                    visible: root.current !== null
                    key: "↵"
                    text: root.kindVerbs[root.current?.item.kind] ?? "Open"
                }

                Hint {
                    key: "↑↓"
                    text: "Select"
                }

                Hint {
                    key: "esc"
                    text: field.text !== "" ? "Clear" : "Close"
                }
            }
        }
    }
}
