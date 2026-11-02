// Taskbar like waybar's wlr/taskbar: one icon per window on this bar's
// screen ("all-outputs": false), in opening order; tooltip = title;
// left click focuses, middle click closes.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import "../lib/screens.js" as Screens

RowLayout {
    id: root

    required property ShellScreen screen

    spacing: Theme.taskbarSpacing
    Layout.fillHeight: true

    Repeater {
        model: ToplevelManager.toplevels

        MouseArea {
            id: button

            required property Toplevel modelData
            // App icon from the desktop entry, as waybar looks it up by app id.
            readonly property string iconName: {
                const entry = DesktopEntries.heuristicLookup(modelData.appId);
                return entry ? entry.icon : modelData.appId;
            }

            visible: Screens.onScreen(modelData.screens, root.screen)
            implicitWidth: Theme.taskbarIconSize + 2 * Theme.taskbarButtonPadding
            Layout.fillHeight: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            hoverEnabled: true

            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton)
                    modelData.close();
                else
                    modelData.activate();
            }

            Rectangle {
                anchors.fill: parent
                visible: button.containsMouse
                color: Theme.taskbarHover
            }

            Image {
                anchors.centerIn: parent
                width: Theme.taskbarIconSize
                height: Theme.taskbarIconSize
                sourceSize.width: Theme.taskbarIconSize
                sourceSize.height: Theme.taskbarIconSize
                source: Quickshell.iconPath(button.iconName, "application-x-executable")
                smooth: true
                mipmap: true
            }

            Tooltip {
                target: button
                hovered: button.containsMouse

                ThemedText {
                    text: button.modelData.title
                    textFormat: Text.PlainText
                }
            }
        }
    }
}
