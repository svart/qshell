// A popup menu for a DBus menu handle (tray menus): a frosted card in the
// v3 palette, like the window menu. grabFocus makes it a grabbing popup, so
// the compositor closes it on a click outside. Submenus open on hover or
// click, to the right, or to the left when the right side has no room
// (lib/menu.js cascade).
//
// Usage: Menu { handle: trayItem.menu; anchorItem: someItem }, opened with
// Menus.toggle(menu) from a click handler (Wayland needs the click's input
// to open a grabbing popup; Menus keeps only one menu open).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import "../lib/menu.js" as MenuLib

PopupWindow {
    id: root

    property var handle: null
    property Item anchorItem: null
    // Submenu: open beside anchorItem instead of below it.
    property bool cascade: false
    // The menu this submenu came from (untyped: the type is this file).
    property var parentMenu: null
    // Screen width and, for the top-level menu, its anchor's screen x;
    // set when the menu opens.
    property real screenWidth: 0
    property real anchorX: 0
    // Which side this menu opened on and its estimated screen x, which its
    // own submenus need to pick their side.
    readonly property var side: cascade && parentMenu ? MenuLib.cascade(parentMenu.screenX, parentMenu.implicitWidth, implicitWidth, screenWidth, parentMenu.openLeft) : {
        left: false,
        x: MenuLib.dropX(anchorX, implicitWidth, screenWidth)
    }
    readonly property bool openLeft: side.left
    readonly property real screenX: side.x
    // The row whose submenu is open (a row delegate; var because rows are inline delegates).
    property var openRow: null
    readonly property var entries: MenuLib.collapseSeparators(opener.children.values)
    // Check mark and icon columns are kept for every row when any row has
    // one, so the labels line up.
    readonly property bool anyCheck: entries.some(e => e.buttonType !== QsMenuButtonType.None)
    readonly property bool anyIcon: entries.some(e => e.icon !== "")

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
        submenu.parentMenu = root;
        submenu.screenWidth = Qt.binding(() => root.screenWidth);
        submenu.cascade = true;
        submenu.triggered.connect(root.triggered);
        submenu.visible = true;
    }

    // Close deepest-first: Wayland requires child popups to go before their parent.
    function dismiss() {
        openSubmenu(null);
        visible = false;
    }

    // The linter cannot resolve PopupAnchor or its Margins (see Tooltip.qml).
    // qmllint disable missing-property unqualified unresolved-type
    anchor.item: anchorItem
    anchor.edges: !cascade ? Edges.Bottom | Edges.Left : openLeft ? Edges.Left | Edges.Top : Edges.Right | Edges.Top
    anchor.gravity: openLeft ? Edges.Bottom | Edges.Left : Edges.Bottom | Edges.Right
    // Below the bar like the dropdowns. A submenu sits beside its parent's
    // card (the row is inset by the card's padding) and lines its first row
    // up with the row that opened it.
    anchor.margins.top: cascade ? -Theme.menuPadding : Theme.panelGap
    anchor.margins.left: cascade ? -Theme.menuPadding : 0
    anchor.margins.right: cascade ? -Theme.menuPadding : 0
    // qmllint enable missing-property unqualified unresolved-type
    grabFocus: true
    color: "transparent"
    implicitWidth: Math.max(Theme.menuMinWidth, rows.implicitWidth + 2 * Theme.menuPadding)
    implicitHeight: rows.implicitHeight + 2 * Theme.menuPadding
    BackgroundEffect.blurRegion: Region {
        item: card
        radius: Theme.menuRadius
    }

    // Closed by the compositor (click on another client) or by dismiss().
    onVisibleChanged: {
        if (visible && !cascade && anchorItem) {
            anchorX = anchorItem.mapToItem(null, 0, 0).x;
            // The bar window; the linter types it as QObject.
            const bar = anchorItem.QsWindow.window;
            screenWidth = bar && bar.screen ? bar.screen.width : 0; // qmllint disable missing-property
        }
        if (!visible) {
            openSubmenu(null);
            Menus.hidden(root);
        }
    }

    QsMenuOpener {
        id: opener
        menu: root.handle
    }

    Rectangle {
        id: card

        anchors.fill: parent
        radius: Theme.menuRadius
        color: Theme.glassPanel
        border.width: 1
        border.color: Theme.glassBorder
        focus: true
        Keys.onEscapePressed: root.dismiss()
    }

    ColumnLayout {
        id: rows
        x: Theme.menuPadding
        y: Theme.menuPadding
        width: parent.width - 2 * Theme.menuPadding
        spacing: 0

        Repeater {
            model: root.entries

            MouseArea {
                id: row

                required property QsMenuEntry modelData
                readonly property bool highlighted: (containsMouse || root.openRow === row) && modelData.enabled
                readonly property color textColor: modelData.enabled ? Theme.text : Theme.textFaint
                readonly property var submenu: submenuLoader.item

                Layout.fillWidth: true
                implicitWidth: content.implicitWidth + 2 * Theme.menuItemPaddingX
                implicitHeight: modelData.isSeparator ? 1 + 2 * Theme.menuSeparatorMargin : Theme.menuItemHeight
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
                    x: Theme.menuItemPaddingX
                    width: parent.width - 2 * Theme.menuItemPaddingX
                    height: 1
                    color: Theme.glassBorder
                }

                Rectangle {
                    anchors.fill: parent
                    visible: row.highlighted
                    radius: Theme.menuItemRadius
                    color: row.pressed ? Theme.pressed : Theme.hover
                }

                RowLayout {
                    id: content

                    visible: !row.modelData.isSeparator
                    x: Theme.menuItemPaddingX
                    width: parent.width - 2 * Theme.menuItemPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.menuSpacing

                    // Check box and radio entries: a check mark when on
                    // (as in macOS menus), an empty slot when off.
                    Icon {
                        visible: root.anyCheck
                        opacity: row.modelData.buttonType !== QsMenuButtonType.None && row.modelData.checkState === Qt.Checked ? 1 : 0
                        name: "check"
                        size: Theme.menuIconSize
                        color: row.textColor
                    }

                    IconImage {
                        visible: root.anyIcon
                        implicitSize: Theme.menuIconSize
                        source: row.modelData.icon
                        // Symbolic icons take the text color, as in GTK.
                        layer.enabled: String(source).includes("-symbolic")
                        layer.effect: MultiEffect {
                            brightness: Theme.dark ? 1.0 : 0.0
                            colorization: 1.0
                            colorizationColor: row.textColor
                        }
                    }

                    UiText {
                        Layout.fillWidth: true
                        text: row.modelData.text
                        color: row.textColor
                        font.pixelSize: Theme.panelTextSize
                    }

                    Icon {
                        visible: row.modelData.hasChildren
                        name: "chevron-right"
                        size: Theme.menuIconSize
                        color: Theme.textSecondary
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
