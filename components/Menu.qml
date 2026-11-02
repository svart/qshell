// A popup menu for a DBus menu handle (tray menus), drawn with Theme fonts
// and colors. grabFocus makes it a grabbing popup, so the compositor closes
// it on a click outside. Submenus open on hover or click, to the right.
//
// Usage: Menu { handle: trayItem.menu; anchorItem: someItem }, opened with
// Menus.toggle(menu) from a click handler (Wayland needs the click's input
// to open a grabbing popup; Menus keeps only one menu open).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs
import qs.components
import "../lib/menu.js" as MenuLib

PopupWindow {
    id: root

    property var handle: null
    property Item anchorItem: null
    // Submenu: open to the right of anchorItem instead of below it.
    property bool cascade: false
    // The row whose submenu is open (a row delegate; var because rows are inline delegates).
    property var openRow: null

    // An entry was activated: the whole menu tree should close.
    signal triggered

    function openSubmenu(row) {
        if (openRow === row)
            return;
        if (openRow && openRow.submenu)
            openRow.submenu.dismiss();
        openRow = row;
    }

    // Set up a submenu that a row's LazyLoader created. The parameter is
    // untyped because the type is this file itself.
    function setupSubmenu(submenu, row) {
        submenu.handle = row.modelData;
        submenu.anchorItem = row;
        submenu.cascade = true;
        submenu.triggered.connect(root.triggered);
        submenu.visible = true;
    }

    // Close deepest-first: Wayland requires child popups to go before their parent.
    function dismiss() {
        openSubmenu(null);
        visible = false;
    }

    // The linter cannot resolve PopupAnchor (see Tooltip.qml).
    // qmllint disable missing-property
    anchor.item: anchorItem
    anchor.edges: cascade ? Edges.Right | Edges.Top : Edges.Bottom | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    // qmllint enable missing-property
    grabFocus: true
    color: Theme.menuBackground
    implicitWidth: rows.implicitWidth
    implicitHeight: rows.implicitHeight + 2 * Theme.menuPaddingY

    // Closed by the compositor (click on another client) or by dismiss().
    onVisibleChanged: {
        if (!visible) {
            openSubmenu(null);
            Menus.hidden(root);
        }
    }

    QsMenuOpener {
        id: opener
        menu: root.handle
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.dismiss()
    }

    ColumnLayout {
        id: rows
        y: Theme.menuPaddingY
        width: parent.width
        spacing: 0

        Repeater {
            model: MenuLib.collapseSeparators(opener.children.values)

            MouseArea {
                id: row

                required property QsMenuEntry modelData
                readonly property bool highlighted: (containsMouse || root.openRow === row) && modelData.enabled
                readonly property color textColor: !modelData.enabled ? Theme.menuDisabled : highlighted ? Theme.menuHighlightText : Theme.menuForeground
                readonly property var submenu: submenuLoader.item

                Layout.fillWidth: true
                implicitWidth: content.implicitWidth + 2 * Theme.menuItemPaddingX
                implicitHeight: modelData.isSeparator ? 1 + 2 * Theme.menuSeparatorMargin : content.implicitHeight + 2 * Theme.menuItemPaddingY
                enabled: !modelData.isSeparator && modelData.enabled
                hoverEnabled: true

                onContainsMouseChanged: if (containsMouse) root.openSubmenu(modelData.hasChildren ? row : null)
                onClicked: {
                    if (modelData.hasChildren) {
                        root.openSubmenu(row);
                    } else {
                        modelData.triggered();
                        root.triggered();
                    }
                }

                Rectangle {
                    visible: row.modelData.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 1
                    color: Theme.menuSeparator
                }

                Rectangle {
                    anchors.fill: parent
                    visible: row.highlighted
                    color: Theme.menuHighlight
                }

                RowLayout {
                    id: content

                    visible: !row.modelData.isSeparator
                    x: Theme.menuItemPaddingX
                    width: parent.width - 2 * Theme.menuItemPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.menuSpacing

                    // Check box / radio state (Nerd Font glyphs).
                    ThemedText {
                        visible: row.modelData.buttonType !== QsMenuButtonType.None
                        color: row.textColor
                        text: {
                            const on = row.modelData.checkState === Qt.Checked;
                            if (row.modelData.buttonType === QsMenuButtonType.RadioButton)
                                return on ? "󰐾" : "󰐽";
                            return on ? "󰄲" : "󰄱";
                        }
                    }

                    IconImage {
                        visible: row.modelData.icon !== ""
                        implicitSize: Theme.menuIconSize
                        source: row.modelData.icon
                        // Symbolic icons take the text color, as in GTK.
                        layer.enabled: String(source).includes("-symbolic")
                        layer.effect: MultiEffect {
                            brightness: row.highlighted ? 1.0 : 0.0
                            colorization: 1.0
                            colorizationColor: row.textColor
                        }
                    }

                    ThemedText {
                        Layout.fillWidth: true
                        text: row.modelData.text
                        textFormat: Text.PlainText
                        color: row.textColor
                    }

                    ThemedText {
                        visible: row.modelData.hasChildren
                        text: "›"
                        color: row.textColor
                    }
                }

                LazyLoader {
                    id: submenuLoader

                    active: root.visible && root.openRow === row
                    source: Qt.resolvedUrl("Menu.qml")
                    onItemChanged: if (item) root.setupSubmenu(item, row)
                }
            }
        }
    }
}
