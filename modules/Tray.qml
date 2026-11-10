// System tray, behaving like waybar's (sni/item.cpp in waybar 0.15.0):
// (menus are drawn by components/Menu.qml, not Qt platform menus)
// passive items hidden; left click opens the menu for menu-only items and
// activates the others; right click opens the menu; middle click is the
// secondary action; scrolling is forwarded to the item.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs
import qs.components
import "../lib/scroll.js" as Scroll

RowLayout {
    spacing: Theme.traySpacing
    Layout.fillHeight: true
    Layout.leftMargin: Theme.trayMargin
    Layout.rightMargin: Theme.trayMargin

    Repeater {
        model: SystemTray.items

        MouseArea {
            id: entry

            required property SystemTrayItem modelData
            readonly property string tipTitle: modelData.tooltipTitle || modelData.title
            property int restX: 0
            property int restY: 0

            function openMenu() {
                if (modelData.hasMenu)
                    Menus.toggle(menu);
            }

            // blueman's icon is replaced by the Bluetooth module (blueman
            // itself keeps running as the pairing agent).
            visible: modelData.status !== Status.Passive && !(Features.bluetooth && modelData.id === "blueman")
            implicitWidth: Theme.trayIconSize
            Layout.fillHeight: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            hoverEnabled: true
            Accessible.role: Accessible.Button
            Accessible.name: tipTitle || modelData.id
            Accessible.onPressAction: Menus.accessiblePress(() => modelData.onlyMenu ? openMenu() : modelData.activate())

            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton)
                    modelData.secondaryActivate();
                else if (mouse.button === Qt.RightButton || modelData.onlyMenu)
                    openMenu();
                else
                    modelData.activate();
            }

            onWheel: wheel => {
                const y = Scroll.steps(restY, wheel.angleDelta.y);
                const x = Scroll.steps(restX, wheel.angleDelta.x);
                restY = y.rest;
                restX = x.rest;
                if (y.steps)
                    modelData.scroll(y.steps, false);
                if (x.steps)
                    modelData.scroll(x.steps, true);
            }

            IconImage {
                anchors.centerIn: parent
                implicitSize: Theme.trayIconSize
                source: entry.modelData.icon
                // GTK draws "-symbolic" icons in the text color; Qt draws them as shipped (dark).
                layer.enabled: String(source).includes("-symbolic")
                // In the text color of the light/dark palette.
                layer.effect: MultiEffect {
                    brightness: Theme.dark ? 1.0 : 0.0
                    colorization: 1.0
                    colorizationColor: Theme.text
                }
            }

            Menu {
                id: menu
                handle: entry.modelData.menu
                anchorItem: entry
                onTriggered: dismiss()
            }

            Tooltip {
                target: entry
                hovered: entry.containsMouse && entry.tipTitle !== ""

                // Plain text: tray tooltips come from any app; no markup or images.
                TooltipText {
                    text: entry.tipTitle
                    textFormat: Text.PlainText
                    font.weight: entry.modelData.tooltipDescription !== "" ? Font.DemiBold : Font.Normal
                }

                TooltipText {
                    visible: text !== ""
                    text: entry.modelData.tooltipDescription
                    textFormat: Text.PlainText
                }
            }
        }
    }
}
