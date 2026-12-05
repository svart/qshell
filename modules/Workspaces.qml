// Workspaces as groups of their windows' app icons (niri column order,
// floating last), only workspaces with windows. The active group is tinted
// with an accent outline; the focused window has a line under its icon. Click focuses a
// window, right click opens its window menu; scroll switches workspaces.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs
import qs.components
import qs.services as Services
import "../lib/niri.js" as NiriLib
import "../lib/scroll.js" as Scroll

Item {
    id: root

    required property ShellScreen screen
    readonly property var groups: NiriLib.groups(Services.Niri.state, screen.name)
    property int scrollRest: 0

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.barButtonHeight
    Layout.alignment: Qt.AlignVCenter

    function iconFor(appId) {
        if (appId === "niri")
            return Qt.resolvedUrl("../icons/niri-nested.svg");
        const entry = Services.IconFiles.desktopEntry(appId);
        return Services.IconFiles.source(entry?.icon || appId, Math.ceil(Theme.barAppIconSize * Screen.devicePixelRatio));
    }

    WindowMenu {
        id: windowMenu
    }

    // Scroll anywhere over the groups: next/previous workspace.
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const r = Scroll.steps(root.scrollRest, event.angleDelta.y);
            root.scrollRest = r.rest;
            if (r.steps !== 0)
                Services.Niri.action([r.steps > 0 ? "focus-workspace-down" : "focus-workspace-up"]);
        }
    }

    RowLayout {
        id: row
        anchors.fill: parent
        spacing: Theme.px(6)

        Repeater {
            model: root.groups

            Rectangle {
                id: group

                required property var modelData

                implicitWidth: icons.implicitWidth + 16
                implicitHeight: Theme.barButtonHeight
                radius: Theme.barButtonRadius
                color: modelData.active ? Theme.accentSoft : Theme.groupFill
                border.width: 1
                border.color: modelData.active ? Theme.accentOutline : modelData.urgent ? Theme.critical : Theme.groupBorder

                RowLayout {
                    id: icons
                    anchors.centerIn: parent
                    spacing: Theme.barAppSpacing

                    Repeater {
                        model: group.modelData.windows

                        MouseArea {
                            id: app

                            required property var modelData

                            // The full bar height (beyond the group pill), so a
                            // click at the bar's edge counts.
                            implicitWidth: Theme.barAppIconSize
                            implicitHeight: Theme.barHeight
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            Accessible.role: Accessible.Button
                            Accessible.name: modelData.title || modelData.appId || "window"
                            Accessible.description: modelData.appId + (modelData.focused ? ", focused" : "")
                            Accessible.onPressAction: Services.Niri.focusWindow(modelData.id)
                            onClicked: mouse => {
                                if (mouse.button === Qt.LeftButton) {
                                    Services.Niri.focusWindow(modelData.id);
                                } else {
                                    windowMenu.window = modelData;
                                    windowMenu.anchorItem = app;
                                    Menus.toggle(windowMenu);
                                }
                            }

                            IconImage {
                                anchors.centerIn: parent
                                implicitSize: Theme.barAppIconSize
                                source: root.iconFor(app.modelData.appId)
                                opacity: app.containsMouse || app.modelData.focused ? 1 : 0.85
                            }

                            // Under the icon, inside the group pill.
                            Rectangle {
                                visible: app.modelData.focused
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.verticalCenter
                                anchors.topMargin: Theme.barAppIconSize / 2
                                width: Theme.barFocusLineWidth
                                height: Theme.barFocusLineHeight
                                radius: height / 2
                                color: Theme.barFocusLine
                            }

                            Tooltip {
                                target: app
                                hovered: app.containsMouse

                                TooltipText {
                                    text: app.modelData.title || app.modelData.appId
                                    textFormat: Text.PlainText
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
