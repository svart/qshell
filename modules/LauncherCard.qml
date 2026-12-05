// The launcher's card: search field, tabs (All, Applications, Actions,
// Commands, Files; Alt+H/L or Alt+Left/Right), results as a list or as a grid of big icons (the
// switch in the footer, Ctrl+1 / Ctrl+2; saved), key hints.
// State: services/Launcher.qml. A plain Item, shown by modules/Launcher.qml
// (the layer window) and renderable in an offscreen preview. Type to
// search; Up/Down, Ctrl+J/K, Ctrl+N/P, Page Up/Down select (a row or a
// grid row), Left/Right and Ctrl+H/L too in the grid; Enter runs; Escape clears the
// query, then closes. Moving the pointer over a result selects it, a click
// runs it. The card keeps one size in both views and for any results.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs
import qs.components
import qs.services as Services
import "../lib/launcher.js" as LauncherLib

Rectangle {
    id: root

    // Set by the window (modules/Launcher.qml): resets the selection,
    // fades in and takes the keyboard each time it turns true.
    property bool open: false
    readonly property var results: Services.Launcher.results
    property int selected: 0
    readonly property var current: results[selected] ?? null
    readonly property bool grid: Services.Launcher.view === "grid"
    // The view that shows the results now.
    readonly property var resultView: grid ? gridView : list

    // Tab labels (tabs and their kinds: services/Launcher.qml).
    readonly property var tabLabels: ({
            all: "All",
            apps: "Applications",
            actions: "Actions",
            commands: "Commands",
            files: "Files"
        })
    readonly property var placeholders: ({
            all: "Search apps, actions, commands and files",
            apps: "Search applications",
            actions: "Search actions",
            commands: "Search commands",
            files: "Search file and folder names"
        })
    // Per item kind: the verb for Enter.
    readonly property var kindVerbs: ({
            app: "Open",
            action: "Run",
            command: "Run",
            file: "Open",
            folder: "Open"
        })
    // Usage key of the result waiting for its second Enter or click (an
    // item marked confirm: Restart, Shut down); "" for none.
    property string armed: ""

    // Runs a result. One marked confirm runs on the second Enter or click;
    // the first arms it (its row asks to press again).
    function run(result) {
        if (!result)
            return;
        if (result.item.confirm && armed !== result.usageKey) {
            armed = result.usageKey;
            return;
        }
        armed = "";
        Services.Launcher.activate(result);
    }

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

    // A pointer event on a result: select it if the pointer really moved
    // (the card appearing, or results scrolling, under a still pointer
    // leave the selection alone).
    function pointerSelect(area, mouse, index) {
        if (pointerMovedTo(area.mapToItem(null, mouse.x, mouse.y)))
            selected = index;
    }

    // An item's icon for `size` px on this screen: the best installed file
    // (lib/icons.js: an SVG, or a PNG at least that big, scaled down), else
    // Qt's theme lookup (nearest size).
    // Device pixels per logical pixel on this card's screen (icons are
    // picked for the real pixel size).
    readonly property real dpr: Screen.devicePixelRatio

    function iconSource(icon, size) {
        return Services.IconFiles.source(icon, Math.ceil(size * dpr));
    }

    function move(step) {
        if (results.length > 0)
            selected = Math.max(0, Math.min(results.length - 1, selected + step));
    }

    implicitHeight: column.implicitHeight
    onOpenChanged: {
        if (!open)
            return;
        selected = 0;
        armed = "";
        pointer = Qt.point(-1, -1);
        appear.restart();
        Qt.callLater(() => field.forceActiveFocus());
    }
    onResultsChanged: {
        selected = 0;
        armed = "";
        resultView.positionViewAtBeginning();
    }
    onSelectedChanged: {
        armed = "";
        resultView.positionViewAtIndex(selected, ListView.Contain);
    }
    onGridChanged: Qt.callLater(() => resultView.positionViewAtIndex(selected, ListView.Contain))

    // An item's icon: a theme or file icon (`source`), or for a command a
    // stroke glyph from lib/iconpaths.js on a tile.
    component ItemIcon: Item {
        id: itemIcon

        property string glyph: ""
        property string source: ""
        property int size: 0

        implicitWidth: size
        implicitHeight: size

        // Sized from the start, with no source before: an SVG requested at
        // size 0 renders at its natural size ("buffer size is too big").
        IconImage {
            implicitSize: itemIcon.size
            visible: itemIcon.glyph === ""
            source: itemIcon.size > 0 ? itemIcon.source : ""
        }

        Rectangle {
            anchors.fill: parent
            visible: itemIcon.glyph !== ""
            radius: Math.round(itemIcon.size * 0.24)
            color: Theme.launcherGlyphTile
            border.width: 1
            border.color: Theme.launcherGlyphBorder

            Icon {
                anchors.centerIn: parent
                name: itemIcon.glyph
                size: Math.round(itemIcon.size * 0.55)
                color: Theme.text
            }
        }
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

    radius: Theme.launcherRadius
    color: Theme.launcherBackground
    border.width: 1
    border.color: Theme.launcherBorder

    // Fade only: no scale. The window's blur region (BackgroundEffect)
    // follows the card's geometry, not a scale transform, so a card
    // scaled while opening left an unblurred strip at its edges.
    NumberAnimation {
        id: appear

        target: root
        property: "opacity"
        from: 0
        to: 1
        duration: Theme.launcherAppear
        easing.type: Easing.OutCubic
    }

    // Presses on the card itself (padding, field) do not close it.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }

    ColumnLayout {
        id: column

        anchors.fill: parent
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

                Accessible.name: "Search"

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
                    const alt = (event.modifiers & Qt.AltModifier) !== 0;
                    const k = event.key;
                    // One step down is a row: one result, or a grid row.
                    const down = root.grid ? Theme.launcherGridColumns : 1;
                    const rowHeight = root.grid ? Theme.launcherGridCellHeight : Theme.launcherRowHeight;
                    const rows = Math.max(1, Math.floor((root.resultView.height - 2 * Theme.launcherPadding) / rowHeight));
                    const page = root.grid ? rows * Theme.launcherGridColumns : rows;
                    if (alt && (k === Qt.Key_Left || k === Qt.Key_H))
                        Services.Launcher.moveTab(-1);
                    else if (alt && (k === Qt.Key_Right || k === Qt.Key_L))
                        Services.Launcher.moveTab(1);
                    else if (k === Qt.Key_Down || ctrl && (k === Qt.Key_J || k === Qt.Key_N))
                        root.move(down);
                    else if (k === Qt.Key_Up || ctrl && (k === Qt.Key_K || k === Qt.Key_P))
                        root.move(-down);
                    else if (root.grid && (k === Qt.Key_Right || ctrl && k === Qt.Key_L))
                        root.move(1);
                    else if (root.grid && (k === Qt.Key_Left || ctrl && k === Qt.Key_H))
                        root.move(-1);
                    else if (k === Qt.Key_PageDown)
                        root.move(page);
                    else if (k === Qt.Key_PageUp)
                        root.move(-page);
                    else if (ctrl && k === Qt.Key_1)
                        Services.Launcher.setView("list");
                    else if (ctrl && k === Qt.Key_2)
                        Services.Launcher.setView("grid");
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter)
                        root.run(root.current);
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
                    text: root.placeholders[Services.Launcher.tab] ?? ""
                    color: Theme.textFaint
                    font.pixelSize: Theme.launcherFieldFontSize
                }
            }
        }

        // Tabs show the number of matches while searching.
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.launcherPadding
            Layout.rightMargin: Theme.launcherPadding
            Layout.bottomMargin: Theme.launcherPadding
            spacing: Theme.launcherTabSpacing

            Repeater {
                model: Services.Launcher.tabs

                MouseArea {
                    id: tabButton

                    required property var modelData
                    readonly property bool isCurrent: Services.Launcher.tab === modelData.id
                    readonly property int count: Services.Launcher.tabResults[modelData.id]?.length ?? 0

                    implicitWidth: tabContent.implicitWidth + 2 * Theme.launcherTabPaddingX
                    implicitHeight: Theme.launcherTabHeight
                    hoverEnabled: true
                    onClicked: Services.Launcher.setTab(modelData.id)
                    Accessible.role: Accessible.PageTab
                    Accessible.name: root.tabLabels[modelData.id] ?? modelData.id
                    Accessible.description: count + " results"
                    Accessible.checkable: true
                    Accessible.checked: isCurrent
                    Accessible.onPressAction: Services.Launcher.setTab(modelData.id)

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.launcherSwitchRadius
                        color: tabButton.isCurrent ? Theme.launcherSwitchCurrent : tabButton.containsMouse ? Theme.hover : "transparent"
                    }

                    RowLayout {
                        id: tabContent

                        anchors.centerIn: parent
                        spacing: Theme.launcherKeyGap

                        UiText {
                            text: root.tabLabels[tabButton.modelData.id] ?? tabButton.modelData.id
                            color: tabButton.isCurrent ? Theme.text : Theme.textSecondary
                            font.pixelSize: Theme.launcherTabLabelSize
                            font.weight: tabButton.isCurrent ? Font.DemiBold : Font.Medium
                        }

                        UiText {
                            visible: field.text !== ""
                            text: String(tabButton.count)
                            tabular: true
                            color: Theme.textSecondary
                            font.pixelSize: Theme.launcherKindSize
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.divider
        }

        // Results: one height in both views and for any number of
        // results, so the card keeps its size.
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            Layout.preferredHeight: Theme.launcherResultsHeight + 2 * Theme.launcherPadding

            ListView {
                id: list

                anchors.fill: parent
                anchors.leftMargin: Theme.launcherPadding
                anchors.rightMargin: Theme.launcherPadding
                topMargin: Theme.launcherPadding
                bottomMargin: Theme.launcherPadding
                visible: !root.grid
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                // Only the shown view builds delegates.
                model: root.grid ? [] : root.results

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

                        ItemIcon {
                            size: Theme.launcherRowIconSize
                            glyph: row.item.glyph ?? ""
                            source: glyph === "" ? root.iconSource(row.item.icon, Theme.launcherRowIconSize) : ""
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
                            readonly property bool armed: root.armed === row.modelData.usageKey
                            text: armed ? "Press Enter again to confirm" : row.item.subtitle
                            color: armed ? Theme.warning : Theme.textSecondary
                            font.pixelSize: Theme.launcherSubtitleSize
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: mouse => root.pointerSelect(rowArea, mouse, row.index)
                        onClicked: root.run(row.modelData)
                        Accessible.role: Accessible.Button
                        Accessible.name: row.item.title
                        Accessible.description: row.item.subtitle
                        Accessible.onPressAction: root.run(row.modelData)
                    }
                }
            }

            // Icons view (macOS Launchpad): big icon, name under it; a
            // second line only for items that are not apps (an action's
            // app, later a file's folder).
            GridView {
                id: gridView

                anchors.fill: parent
                anchors.leftMargin: Theme.launcherPadding
                anchors.rightMargin: Theme.launcherPadding
                topMargin: Theme.launcherPadding
                bottomMargin: Theme.launcherPadding
                visible: root.grid
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: Math.floor(width / Theme.launcherGridColumns)
                cellHeight: Theme.launcherGridCellHeight
                model: root.grid ? root.results : []

                delegate: Item {
                    id: cell

                    required property var modelData
                    required property int index
                    readonly property var item: modelData.item

                    width: GridView.view.cellWidth
                    height: GridView.view.cellHeight

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: Theme.launcherGridGap / 2
                        radius: Theme.launcherRowRadius
                        color: cell.index === root.selected ? Theme.launcherSelection : "transparent"
                    }

                    // Centered with the second line's room kept in every
                    // cell, so the icons of a row line up.
                    ColumnLayout {
                        x: Theme.launcherGridCellPadding
                        y: Math.round((parent.height - height) / 2)
                        width: parent.width - 2 * Theme.launcherGridCellPadding
                        spacing: Theme.launcherGridGap

                        ItemIcon {
                            Layout.alignment: Qt.AlignHCenter
                            size: Theme.launcherGridIconSize
                            glyph: cell.item.glyph ?? ""
                            source: glyph === "" ? root.iconSource(cell.item.icon, Theme.launcherGridIconSize) : ""
                        }

                        UiText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: LauncherLib.highlight(cell.item.title, cell.modelData.positions)
                            textFormat: Text.StyledText
                            font.pixelSize: Theme.launcherGridLabelSize
                            elide: Text.ElideRight
                        }

                        UiText {
                            Layout.fillWidth: true
                            readonly property bool armed: root.armed === cell.modelData.usageKey
                            opacity: cell.item.kind !== "app" || armed ? 1 : 0
                            horizontalAlignment: Text.AlignHCenter
                            text: armed ? "Enter again to confirm" : cell.item.subtitle
                            color: armed ? Theme.warning : Theme.textSecondary
                            font.pixelSize: Theme.launcherKindSize
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: cellArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onPositionChanged: mouse => root.pointerSelect(cellArea, mouse, cell.index)
                        onClicked: root.run(cell.modelData)
                        Accessible.role: Accessible.Button
                        Accessible.name: cell.item.title
                        Accessible.description: cell.item.subtitle
                        Accessible.onPressAction: root.run(cell.modelData)
                    }
                }
            }

            UiText {
                anchors.centerIn: parent
                visible: root.results.length === 0 && (Services.Launcher.tab === "files" || field.text.trim() !== "")
                // Points to another tab that has matches.
                text: {
                    const launcher = Services.Launcher;
                    if (launcher.fileQuery !== "" && launcher.fileStatus !== "")
                        return launcher.fileStatus;
                    if (launcher.tab === "files" && launcher.fileQuery === "")
                        return "Type at least " + launcher.minFileQueryLength + " characters to search files";
                    if (launcher.tab === "all")
                        return "No matches";
                    const other = launcher.tabs.find(t => t.kinds && t.id !== launcher.tab && (launcher.tabResults[t.id]?.length ?? 0) > 0);
                    const here = "No matches in " + (root.tabLabels[launcher.tab] ?? "");
                    return other ? here + "  ·  " + launcher.tabResults[other.id].length + " in " + (root.tabLabels[other.id] ?? "") : here;
                }
                color: Theme.textSecondary
                font.pixelSize: Theme.launcherTitleSize
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.divider
        }

        // View switch, key hints.
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.launcherFooterHeight
            Layout.leftMargin: Theme.launcherSideMargin
            Layout.rightMargin: Theme.launcherSideMargin
            spacing: Theme.launcherHintSpacing

            // List / Icons, like components/Segmented.qml with icons.
            Rectangle {
                implicitWidth: 2 * Theme.launcherSwitchButtonWidth + 3 * Theme.launcherSwitchInset
                implicitHeight: Theme.launcherSwitchHeight
                radius: Theme.launcherSwitchRadius
                color: Theme.launcherSwitchFill

                Row {
                    anchors.fill: parent
                    anchors.margins: Theme.launcherSwitchInset
                    spacing: Theme.launcherSwitchInset

                    Repeater {
                        model: [
                            {
                                view: "list",
                                icon: "list"
                            },
                            {
                                view: "grid",
                                icon: "grid"
                            }
                        ]

                        MouseArea {
                            id: segment

                            required property var modelData
                            readonly property bool isCurrent: Services.Launcher.view === modelData.view

                            width: Theme.launcherSwitchButtonWidth
                            height: parent.height
                            hoverEnabled: true
                            onClicked: Services.Launcher.setView(modelData.view)
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: modelData.view === "grid" ? "Icons view" : "List view"
                            Accessible.checkable: true
                            Accessible.checked: isCurrent
                            Accessible.onPressAction: Services.Launcher.setView(modelData.view)

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.launcherSwitchRadius - Theme.launcherSwitchInset
                                color: segment.isCurrent ? Theme.launcherSwitchCurrent : segment.containsMouse ? Theme.hover : "transparent"
                            }

                            Icon {
                                anchors.centerIn: parent
                                name: segment.modelData.icon
                                size: Theme.launcherSwitchIconSize
                                color: segment.isCurrent ? Theme.text : Theme.textSecondary
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }

            Hint {
                visible: root.current !== null
                key: "↵"
                text: root.armed !== "" ? "Confirm" : root.kindVerbs[root.current?.item.kind] ?? "Open"
            }

            Hint {
                key: root.grid ? "←↑↓→" : "↑↓"
                text: "Select"
            }

            Hint {
                key: "alt ←→"
                text: "Tab"
            }

            Hint {
                key: "esc"
                text: field.text !== "" ? "Clear" : "Close"
            }
        }
    }
}
