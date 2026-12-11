// Settings window: a normal window with a page list on the left. Open or
// not and the page are Services.Settings (the control center's gear, the
// launcher's Commands, IPC `settings`). Every change goes to Config
// (config.json) at once, the wallpaper to Services.Wallpaper; there is no
// Save button. A singleton: shell.qml touches it at start, so the window
// exists to follow the service.
pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Widgets
import qs
import qs.components
import qs.services as Services
import "../lib/config.js" as ConfigLib
import "../lib/battery.js" as BatteryLib
import "../lib/format.js" as Format
import "../lib/idle.js" as Idle
import "../lib/tz.js" as Tz

Singleton {
    id: root

    readonly property bool open: Services.Settings.open
    property bool resizingForScale: false
    property bool restoreScaleFocus: false

    function applyInterfaceScale(value) {
        const scale = Math.round(value);
        if (scale === Config.values.appearance.scale)
            return;
        Config.set("appearance.scale", scale);
        // Quickshell applies a floating window's implicit size at creation.
        // Leave the slider's input handler before replacing its window.
        Qt.callLater(reopenAtNewScale);
    }

    function reopenAtNewScale() {
        if (!open)
            return;
        restoreScaleFocus = page === "appearance";
        resizingForScale = true;
        reopenTimer.start();
    }

    Timer {
        id: reopenTimer
        interval: 0
        onTriggered: root.resizingForScale = false
    }
    // The Add a time zone dialog is open; the zone picked in it.
    property bool adding: false
    property string pick: ""
    property bool addingPlacementApp: false
    readonly property var placement: Config.values.windowPlacement

    function monitorLabel(monitor) {
        return monitor.model && monitor.model !== monitor.name ? monitor.model + " (" + monitor.name + ")" : monitor.name;
    }

    // The DropdownRow whose list is open, or null.
    property var choice: null
    readonly property string page: Services.Settings.page
    // Available pages, ordered by their sidebar labels.
    readonly property var pages: [
        {
            key: "idle",
            icon: "lock",
            label: "Lock and idle"
        },
        {
            key: "clock",
            icon: "clock",
            label: "Clock"
        },
        {
            key: "thresholds",
            icon: "alert-triangle",
            label: "Thresholds"
        },
        {
            key: "appearance",
            icon: "contrast",
            label: "Appearance"
        },
        {
            key: "battery",
            icon: "bolt",
            label: "Battery"
        },
        {
            key: "system-monitor",
            icon: "gauge",
            label: "System monitor"
        },
        {
            key: "widgets",
            icon: "sparkle",
            label: "Widgets"
        },
        {
            key: "window-placement",
            icon: "window",
            label: "Window placement"
        },
        {
            key: "monitors",
            icon: "window",
            label: "Monitors"
        },
        {
            key: "wallpaper",
            icon: "image",
            label: "Wallpaper"
        }
    ].filter(p => Services.Settings.pages.includes(p.key))
        .sort((a, b) => a.label.localeCompare(b.label))

    // The bar shows this zone ("local" or an added zone). Only the bar's
    // display changes, not the system time.
    function setBarZone(id) {
        Config.set("clock.barZone", id);
    }

    function addZone(id) {
        Config.set("clock.zones", Tz.addZone(Config.values.clock.zones, id));
        adding = false;
    }

    // A removed bar zone leaves the bar too, so adding it again later does
    // not move it back there.
    function removeZone(id) {
        Config.set("clock.zones", Tz.removeZone(Config.values.clock.zones, id));
        if (Config.values.clock.barZone === id)
            Config.set("clock.barZone", "local");
    }

    function appInfo(id, entry) {
        return { id, name: entry?.name || id, icon: entry?.icon || "" };
    }

    function placementChoices(query) {
        const selected = new Set(placement.apps);
        for (const id of placement.apps) {
            const desktopId = DesktopEntries.heuristicLookup(id)?.id;
            if (desktopId)
                selected.add(desktopId);
        }

        const candidates = new Map();
        for (const entry of DesktopEntries.applications.values)
            candidates.set(entry.id, appInfo(entry.id, entry));
        for (const window of Object.values(Services.Niri.state.windows)) {
            if (!window.app_id)
                continue;
            const entry = DesktopEntries.heuristicLookup(window.app_id);
            const id = entry?.id || window.app_id;
            if (!candidates.has(id))
                candidates.set(id, appInfo(id, entry));
        }
        const term = query.trim().toLowerCase();
        return Array.from(candidates.values()).filter(app => !selected.has(app.id)
            && (app.name.toLowerCase().includes(term) || app.id.toLowerCase().includes(term)))
            .sort((a, b) => a.name.localeCompare(b.name));
    }

    function addPlacementApp(id) {
        if (!placement.apps.includes(id))
            Config.set("windowPlacement.apps", placement.apps.concat(id));
    }

    function setPlacementFloating(id, floating) {
        const apps = placement.floatingApps;
        Config.set("windowPlacement.floatingApps", floating ? apps.concat(id) : apps.filter(appId => appId !== id));
    }

    function removePlacementApp(id) {
        setPlacementFloating(id, false);
        Config.set("windowPlacement.apps", placement.apps.filter(appId => appId !== id));
    }

    // The idle unit may have stopped since the last look.
    onOpenChanged: {
        if (open && Features.idle)
            Services.Idle.checkService();
        if (!open) {
            adding = false;
            addingPlacementApp = false;
            choice = null;
        }
    }

    // A page change over IPC leaves no list open on a hidden page.
    onPageChanged: {
        choice = null;
        addingPlacementApp = false;
    }

    // A wallpaper to choose (a FolderListModel row): click uses it; the one
    // in use has an accent border and a check. Shows the file manager's
    // cached thumbnail when there is one (the pictures are large: decoding
    // 61 of them took 3.5 s), else the picture itself.
    component WallpaperThumb: MouseArea {
        id: thumb

        required property string filePath
        readonly property bool current: !Services.Solar.active && Services.Wallpaper.path === filePath
        readonly property var sources: Services.Wallpaper.thumbnailSources(filePath)
        // The source tried now; a missing one moves on to the next.
        property int tried: 0

        hoverEnabled: true
        onClicked: Services.Wallpaper.set(filePath)
        Accessible.role: Accessible.Button
        Accessible.name: filePath.split("/").pop()
        Accessible.checkable: true
        Accessible.checked: current
        Accessible.onPressAction: Services.Wallpaper.set(filePath)

        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: Theme.settingsThumbInset
            radius: Theme.settingsThumbRadius - Theme.settingsThumbInset
            color: Theme.groupFill

            Image {
                anchors.fill: parent
                source: thumb.sources[thumb.tried]
                // A fixed decode width: bound to `width` (0 at creation)
                // it would decode the full picture first, then again.
                sourceSize.width: Theme.settingsThumbDecodeWidth
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                onStatusChanged: {
                    if (status === Image.Error && thumb.tried < thumb.sources.length - 1)
                        thumb.tried++;
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.settingsThumbRadius
            color: "transparent"
            border.width: thumb.current ? Theme.settingsThumbInset : 1
            border.color: thumb.current ? Theme.accent : thumb.containsMouse ? Theme.divider : "transparent"
        }

        Rectangle {
            visible: thumb.current
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 2 * Theme.settingsThumbInset + 4
            width: Theme.px(22)
            height: Theme.px(22)
            radius: Theme.px(11)
            color: Theme.accent

            Icon {
                anchors.centerIn: parent
                name: "check"
                size: Theme.px(14)
                color: Theme.accentText
            }
        }
    }

    component CoordinateField: ColumnLayout {
        id: field

        required property string label
        required property string key
        required property real limit
        readonly property var value: ConfigLib.get(Config.values, key)
        readonly property string input: entry.text.trim()
        readonly property bool valid: input === "" ||
            (/^[+-]?(?:\d+(?:\.\d*)?|\.\d+)$/.test(input) && Math.abs(Number(input)) <= limit)

        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        spacing: Theme.px(4)

        UiText {
            text: field.label
            font.pixelSize: Theme.settingsTextSize
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Theme.settingsRowHeight
            radius: Theme.px(10)
            color: Theme.groupFill
            border.width: 1
            border.color: entry.activeFocus ? Theme.accentOutline : Theme.glassBorder

            TextInput {
                id: entry

                anchors.fill: parent
                anchors.leftMargin: Theme.px(12)
                anchors.rightMargin: Theme.px(12)
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                selectByMouse: true
                maximumLength: 16
                color: Theme.text
                selectionColor: Theme.accent
                selectedTextColor: Theme.accentText
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.settingsTextSize
                Accessible.name: field.label
                text: field.value === null ? "" : String(field.value)
                onEditingFinished: {
                    if (field.valid) {
                        const next = field.input === "" ? null : Number(field.input);
                        if (next !== field.value)
                            Config.set(field.key, next);
                    }
                }
            }
        }

        Note {
            visible: !field.valid
            text: "Enter a number from " + (-field.limit) + " to " + field.limit + "."
        }
    }

    component PageTitle: UiText {
        font.pixelSize: Theme.settingsPageTitleSize
        font.weight: Font.DemiBold
    }

    component SectionTitle: UiText {
        Layout.topMargin: Theme.px(10)
        font.pixelSize: Theme.settingsSmallSize
        font.weight: Font.DemiBold
        color: Theme.textSecondary
    }

    component Note: UiText {
        Layout.fillWidth: true
        font.pixelSize: Theme.settingsSmallSize
        color: Theme.textSecondary
        wrapMode: Text.WordWrap
    }

    // A rounded card that holds rows.
    component Group: Rectangle {
        default property alias content: groupColumn.data
        property alias spacing: groupColumn.spacing

        Layout.fillWidth: true
        implicitHeight: groupColumn.implicitHeight + Theme.px(28)
        radius: Theme.px(14)
        color: Theme.tile

        ColumnLayout {
            id: groupColumn
            x: Theme.px(14)
            y: Theme.px(14)
            width: parent.width - 28
            spacing: Theme.px(16)
        }
    }

    // Title and description on the left, a switch on the right.
    component SwitchRow: RowLayout {
        id: switchRow

        property string key: ""
        property string title: ""
        property string description: ""

        Layout.fillWidth: true
        spacing: Theme.px(16)

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(2)

            UiText {
                Layout.fillWidth: true
                text: switchRow.title
                font.pixelSize: Theme.settingsTextSize
            }

            Note {
                visible: switchRow.description !== ""
                text: switchRow.description
            }
        }

        Switch {
            accessibleName: switchRow.title
            checked: ConfigLib.get(Config.values, switchRow.key) === true
            onToggled: {
                if (switchRow.enabled)
                    Config.set(switchRow.key, !checked);
            }
        }
    }

    // Title and description on the left; on the right a button with the
    // current option that opens the list of options (the window's
    // choiceLayer, through root.choice).
    component DropdownRow: RowLayout {
        id: dropdownRow

        property string title: ""
        property string description: ""
        property var options: []
        property string current: ""
        readonly property var currentOption: options.find(o => o.key === current)
        readonly property bool isOpen: root.choice === dropdownRow
        // The list opens under this item.
        readonly property Item anchor: choiceButton
        signal selected(string key)

        Layout.fillWidth: true
        spacing: Theme.px(16)

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(2)

            UiText {
                Layout.fillWidth: true
                text: dropdownRow.title
                font.pixelSize: Theme.settingsTextSize
            }

            Note {
                visible: dropdownRow.description !== ""
                text: dropdownRow.description
            }
        }

        MouseArea {
            id: choiceButton

            Layout.preferredWidth: Theme.settingsChoiceWidth
            implicitHeight: Theme.settingsRowHeight
            hoverEnabled: true
            onClicked: root.choice = dropdownRow.isOpen ? null : dropdownRow
            Accessible.role: Accessible.ComboBox
            Accessible.name: dropdownRow.title
            Accessible.description: dropdownRow.currentOption ? dropdownRow.currentOption.label : ""
            Accessible.onPressAction: {
                if (dropdownRow.enabled)
                    root.choice = dropdownRow.isOpen ? null : dropdownRow;
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.px(10)
                color: choiceButton.pressed ? Theme.pressed : Theme.hover
                border.width: 1
                border.color: dropdownRow.isOpen ? Theme.accentOutline : choiceButton.containsMouse ? Theme.divider : "transparent"
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.px(14)
                anchors.rightMargin: Theme.px(12)
                spacing: Theme.px(8)

                UiText {
                    Layout.fillWidth: true
                    text: dropdownRow.currentOption ? dropdownRow.currentOption.label : dropdownRow.current
                    font.pixelSize: Theme.settingsSmallSize
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Icon {
                    name: "chevron-down"
                    size: Theme.px(18)
                    color: Theme.textSecondary
                }
            }
        }
    }

    // Title and the value on one line, a 0-100 slider under them; every
    // move goes to `key` in Config.
    component SliderRow: ColumnLayout {
        id: sliderRow

        property string key: ""
        property string title: ""
        property string description: ""
        property string icon: ""
        readonly property int value: ConfigLib.get(Config.values, key)

        Layout.fillWidth: true
        spacing: Theme.px(8)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(16)

            UiText {
                Layout.fillWidth: true
                text: sliderRow.title
                font.pixelSize: Theme.settingsTextSize
            }

            UiText {
                text: sliderRow.value + " %"
                font.pixelSize: Theme.settingsSmallSize
                font.weight: Font.Medium
                color: Theme.textSecondary
            }
        }

        Note {
            visible: sliderRow.description !== ""
            text: sliderRow.description
        }

        Slider {
            Layout.fillWidth: true
            icon: sliderRow.icon
            accessibleName: sliderRow.title
            value: sliderRow.value
            onMoved: v => Config.set(sliderRow.key, Math.round(v))
        }
    }

    // Idle times in minutes for one config key.
    component MinutesRow: DropdownRow {
        id: minutesRow

        property string key: ""
        property var presets: []
        readonly property int value: ConfigLib.get(Config.values, key)

        options: Idle.minuteOptions(presets, value)
        current: String(value)
        onSelected: k => Config.set(key, parseInt(k))
    }

    // A threshold for one config key: presets and the value in use; values
    // that would break the warning/critical order are disabled.
    component ThresholdRow: DropdownRow {
        id: thresholdRow

        property string key: ""
        property var presets: []
        property string unit: "%"
        property int min: 0
        property int max: 1000
        readonly property int value: ConfigLib.get(Config.values, key)

        options: Format.thresholdOptions(presets, value, unit, min, max)
        current: String(value)
        onSelected: k => Config.set(key, parseInt(k))
    }

    component ChargeLevelRow: RowLayout {
        id: chargeLevel

        required property string title
        required property int activeLevel
        readonly property int value: entry.acceptableInput ? Number(entry.text) : -1

        Layout.fillWidth: true

        function reset() {
            entry.draft = null;
        }

        UiText {
            Layout.fillWidth: true
            text: chargeLevel.title
            font.pixelSize: Theme.settingsTextSize
        }

        Rectangle {
            Layout.preferredWidth: Theme.settingsIntervalWidth
            implicitHeight: Theme.settingsRowHeight
            radius: Theme.px(10)
            color: Theme.hover
            border.width: 1
            border.color: entry.activeFocus ? Theme.accentOutline : Theme.divider

            TextInput {
                id: entry

                property var draft: null

                anchors.fill: parent
                anchors.margins: Theme.px(4)
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                selectByMouse: true
                activeFocusOnTab: true
                color: Theme.text
                selectionColor: Theme.accent
                selectedTextColor: Theme.accentText
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.settingsTextSize
                Accessible.name: chargeLevel.title

                validator: IntValidator {
                    locale: "C"
                    bottom: 1
                    top: 100
                }

                text: draft === null ? String(chargeLevel.activeLevel) : draft
                onTextEdited: draft = text
            }
        }
    }

    // A round button, filled with the accent when checked.
    component Radio: Rectangle {
        id: radio

        property bool checked: false

        implicitWidth: Theme.px(20)
        implicitHeight: Theme.px(20)
        radius: Theme.px(10)
        color: "transparent"
        border.width: 2
        border.color: checked ? Theme.accent : Theme.textSecondary

        Rectangle {
            visible: radio.checked
            anchors.centerIn: parent
            width: Theme.px(10)
            height: Theme.px(10)
            radius: Theme.px(5)
            color: Theme.accent
        }
    }

    // A small round button with an icon.
    component IconButton: MouseArea {
        id: iconButton

        property string icon: ""
        property string accessibleName: ""

        implicitWidth: Theme.px(32)
        implicitHeight: Theme.px(32)
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: accessibleName
        Accessible.onPressAction: iconButton.clicked(null)

        Rectangle {
            anchors.fill: parent
            radius: Theme.px(16)
            border.width: iconButton.activeFocus ? 1 : 0
            border.color: Theme.accentOutline
            color: iconButton.pressed ? Theme.pressed : iconButton.containsMouse ? Theme.hover : "transparent"
        }

        Icon {
            anchors.centerIn: parent
            name: iconButton.icon
            size: Theme.px(16)
            color: Theme.textSecondary
        }
    }

    // A text button for the dialog; `primary` is filled with the accent.
    component DialogButton: MouseArea {
        id: dialogButton

        property string label: ""
        property bool primary: false
        property bool usable: true

        implicitWidth: Math.max(Theme.px(84), buttonLabel.implicitWidth + Theme.px(28))
        implicitHeight: Theme.px(Math.round(34 * Theme.settingsFontScale))
        enabled: usable
        hoverEnabled: true
        opacity: usable ? 1 : 0.45
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: if (usable) dialogButton.clicked(null)

        Rectangle {
            anchors.fill: parent
            radius: Theme.px(10)
            border.width: dialogButton.activeFocus ? 1 : 0
            border.color: Theme.accentOutline
            color: dialogButton.primary ? Theme.accent : dialogButton.pressed ? Theme.pressed : dialogButton.containsMouse ? Theme.hover : Theme.tile
        }

        UiText {
            id: buttonLabel
            anchors.centerIn: parent
            text: dialogButton.label
            font.pixelSize: Theme.settingsButtonTextSize
            font.weight: Font.DemiBold
            color: dialogButton.primary ? Theme.accentText : Theme.text
        }
    }

    component PlacementAppLabel: RowLayout {
        id: appLabel

        required property var app
        spacing: Theme.px(10)

        Image {
            Layout.preferredWidth: Theme.settingsTextSize + 4
            Layout.preferredHeight: Layout.preferredWidth
            source: Services.IconFiles.source(appLabel.app.icon, Math.ceil(Layout.preferredWidth * Screen.devicePixelRatio))
            fillMode: Image.PreserveAspectFit
        }

        UiText {
            Layout.fillWidth: true
            text: appLabel.app.name
            font.pixelSize: Theme.settingsTextSize
            elide: Text.ElideRight
        }
    }

    // One zone: the radio puts its time in the bar (a click on the name
    // works too); the delete button (not for local time) removes it.
    component ZoneRow: RowLayout {
        id: zoneRow

        // Tz.localZone() or one of Services.Time.addedZones.
        property var zone: ({})
        readonly property bool local: zone.local === true
        readonly property bool known: local || zone.offsetMinutes !== undefined
        readonly property bool missing: Services.Time.missing.indexOf(zone.id) >= 0
        readonly property date now: Services.Time.now
        readonly property int offset: known ? Tz.offsetOf(zone, now) : 0
        readonly property string relative: Tz.relative(now, offset, -now.getTimezoneOffset()).offset
        readonly property string fromLocal: relative === "same time" ? "same time as local" : relative + " from local"
        readonly property string detail: local ? "System time zone, " + Tz.utcLabel(offset) + " now" : missing ? "Not in the system's time zone database (" + zone.id + ")" : !known ? zone.country : (zone.country !== "" ? zone.country + ", " : "") + Tz.utcLabel(offset) + ", " + fromLocal

        Layout.fillWidth: true
        spacing: Theme.px(16)

        MouseArea {
            Layout.fillWidth: true
            implicitHeight: zoneText.implicitHeight
            enabled: zoneRow.known
            onClicked: root.setBarZone(zoneRow.zone.id)
            Accessible.role: Accessible.Button
            Accessible.name: zoneRow.zone.city || zoneRow.zone.id || ""
            Accessible.description: zoneRow.detail
            Accessible.onPressAction: if (zoneRow.known) root.setBarZone(zoneRow.zone.id)

            RowLayout {
                anchors.fill: parent
                spacing: Theme.px(14)

                Radio {
                    checked: Services.Time.barZone.id === zoneRow.zone.id
                    opacity: zoneRow.known ? 1 : 0.4
                }

                ColumnLayout {
                    id: zoneText

                    Layout.fillWidth: true
                    spacing: Theme.px(2)

                    UiText {
                        Layout.fillWidth: true
                        text: zoneRow.zone.city
                        font.pixelSize: Theme.settingsTextSize
                    }

                    Note {
                        text: zoneRow.detail
                        color: zoneRow.missing ? Theme.warning : Theme.textSecondary
                    }
                }
            }
        }

        IconButton {
            visible: !zoneRow.local
            icon: "trash"
            accessibleName: "Remove " + (zoneRow.zone.city || zoneRow.zone.id)
            onClicked: root.removeZone(zoneRow.zone.id)
        }
    }

    // Lock, screen off and suspend for "battery" or "ac".
    component PowerGroup: Group {
        id: powerGroup

        property string source: ""
        readonly property string prefix: "idle." + source + "."

        MinutesRow {
            key: powerGroup.prefix + "lockMinutes"
            presets: Theme.settingsLockPresets
            title: "Lock the screen after"
        }

        MinutesRow {
            key: powerGroup.prefix + "screenOffMinutes"
            presets: Theme.settingsLockPresets
            title: "Turn the screen off after"
        }

        MinutesRow {
            key: powerGroup.prefix + "suspendMinutes"
            presets: Theme.settingsSuspendPresets
            title: "Suspend after"
            description: Idle.suspendNote(Config.values.idle[powerGroup.source])
        }
    }

    component PageButton: MouseArea {
        id: pageButton

        required property var modelData
        readonly property bool current: root.page === modelData.key

        Layout.fillWidth: true
        implicitHeight: Theme.settingsRowHeight
        hoverEnabled: true
        onClicked: Services.Settings.page = modelData.key
        Accessible.role: Accessible.PageTab
        Accessible.name: modelData.label
        Accessible.checkable: true
        Accessible.checked: current
        Accessible.onPressAction: Services.Settings.page = modelData.key

        Rectangle {
            anchors.fill: parent
            radius: Theme.px(8)
            color: pageButton.current ? Theme.accentSoft : pageButton.containsMouse ? Theme.hover : "transparent"
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(10)
            anchors.rightMargin: Theme.px(10)
            spacing: Theme.px(10)

            Icon {
                name: pageButton.modelData.icon
                size: Theme.px(16)
            }

            UiText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: pageButton.modelData.label
                font.pixelSize: Theme.settingsTextSize
                elide: Text.ElideRight
                font.weight: pageButton.current ? Font.DemiBold : Font.Normal
            }
        }
    }

    LazyLoader {
        active: root.open && !root.resizingForScale

        FloatingWindow {
            readonly property ShellScreen display: screen

            title: Theme.settingsTitle
            implicitWidth: display ? Math.min(Theme.settingsWidth, display.width - 2 * Theme.settingsScreenMargin) : Theme.settingsWidth
            implicitHeight: display ? Math.min(Theme.settingsHeight, display.height - Theme.barHeight - 2 * Theme.settingsScreenMargin) : Theme.settingsHeight
            minimumSize: Qt.size(Theme.settingsSidebarWidth + Theme.px(400), Theme.px(360))
            color: Theme.settingsBackground
            visible: true
            // Closed by the compositor (e.g. a close-window bind).
            onVisibleChanged: {
                if (!visible && !root.resizingForScale)
                    Services.Settings.open = false;
            }

            Shortcut {
                sequence: "Escape"
                onActivated: {
                    if (root.choice)
                        root.choice = null;
                    else if (root.adding)
                        root.adding = false;
                    else if (root.addingPlacementApp)
                        root.addingPlacementApp = false;
                    else
                        Services.Settings.open = false;
                }
            }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.fillHeight: true
                    Layout.preferredWidth: Theme.settingsSidebarWidth
                    color: Theme.settingsSidebar

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.px(12)
                        spacing: Theme.px(2)

                        Repeater {
                            model: root.pages

                            PageButton {}
                        }

                        Item {
                            Layout.fillHeight: true
                        }
                    }
                }

                Flickable {
                    id: pageArea

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    readonly property string page: root.page

                    contentHeight: pageColumn.implicitHeight + 2 * Theme.settingsPadding
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    onPageChanged: contentY = 0

                    Controls.ScrollBar.vertical: Controls.ScrollBar {
                        policy: ["wallpaper", "monitors"].includes(pageArea.page) ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
                        hoverEnabled: false
                        palette.mid: Theme.textSecondary
                        palette.dark: Theme.text
                    }

                    // Every page; a layout skips the hidden ones.
                    ColumnLayout {
                        id: pageColumn

                        x: Theme.settingsPadding
                        y: Theme.settingsPadding
                        width: pageArea.width - 2 * Theme.settingsPadding

                        // ---- Lock and idle ----
                        ColumnLayout {
                            visible: root.page === "idle"
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            PageTitle {
                                text: "Lock and idle"
                            }

                            Note {
                                text: "Times count from the last key press or pointer move. swayidle (qshell-idle.service) runs them, also while the shell is down."
                            }

                            Note {
                                readonly property string unitState: Features.idle ? Services.Idle.serviceState : "active"

                                visible: unitState !== "" && unitState !== "active" && unitState !== "activating"
                                color: Theme.warning
                                text: unitState === "not-installed" ? "qshell-idle.service is not installed, so these times do nothing. Run make install in the qshell repo." : "qshell-idle.service is " + unitState + ", so these times do nothing. See journalctl --user -u qshell-idle."
                            }

                            SectionTitle {
                                text: "ON BATTERY"
                            }

                            PowerGroup {
                                source: "battery"
                            }

                            SectionTitle {
                                text: "ON AC"
                            }

                            PowerGroup {
                                source: "ac"
                            }

                            SectionTitle {
                                text: "SLEEP"
                            }

                            Group {
                                SwitchRow {
                                    key: "idle.lockBeforeSleep"
                                    title: "Lock before sleep"
                                    description: "Closing the lid, the Sleep button and idle suspend lock the screen first."
                                }
                            }
                        }

                        // ---- Clock ----
                        ColumnLayout {
                            visible: root.page === "clock"
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            PageTitle {
                                text: "Clock"
                            }

                            Note {
                                text: "The round button picks the zone whose date and time the bar shows; the calendar lists the others. It changes only what the bar shows, not the system time. Zones and their offsets, daylight saving time included, come from the system's time zone database."
                            }

                            SectionTitle {
                                text: "ZONES"
                            }

                            Group {
                                ZoneRow {
                                    zone: Tz.localZone()
                                }

                                Repeater {
                                    model: Services.Time.addedZones

                                    ZoneRow {
                                        required property var modelData

                                        zone: modelData
                                    }
                                }

                                MouseArea {
                                    id: addRow

                                    Layout.fillWidth: true
                                    implicitHeight: Theme.px(Math.round(32 * Theme.settingsFontScale))
                                    hoverEnabled: true
                                    onClicked: root.adding = true
                                    Accessible.role: Accessible.Button
                                    Accessible.name: "Add a time zone"
                                    Accessible.onPressAction: root.adding = true

                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: Theme.px(14)

                                        Icon {
                                            name: "plus"
                                            size: Theme.px(20)
                                            color: Theme.accent
                                        }

                                        UiText {
                                            Layout.fillWidth: true
                                            text: "Add a time zone"
                                            color: Theme.accent
                                            font.pixelSize: Theme.settingsTextSize
                                            font.weight: addRow.containsMouse ? Font.DemiBold : Font.Medium
                                        }
                                    }
                                }
                            }
                        }

                        // ---- Wallpaper ----
                        ColumnLayout {
                            id: wallpaperPage

                            readonly property int thumbnailWidth: Math.max(0,
                                Math.floor((width - (Theme.settingsThumbColumns - 1) * Theme.settingsThumbGap) / Theme.settingsThumbColumns))
                            readonly property int thumbnailHeight: Math.round(thumbnailWidth * 9 / 16)

                            visible: root.page === "wallpaper"
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            PageTitle {
                                text: "Wallpaper"
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.settingsThumbGap

                                Item {
                                    Layout.alignment: Qt.AlignTop
                                    Layout.preferredWidth: wallpaperPage.thumbnailWidth
                                    Layout.preferredHeight: wallpaperPage.thumbnailHeight

                                    ClippingRectangle {
                                        anchors.fill: parent
                                        anchors.margins: Theme.settingsThumbInset
                                        radius: Theme.settingsThumbRadius - Theme.settingsThumbInset
                                        color: Theme.earthBackground

                                        Loader {
                                            anchors.fill: parent
                                            active: wallpaperPage.visible && Features.wallpaper
                                            sourceComponent: EarthWallpaper { showDetails: false }
                                        }
                                    }

                                    Rectangle {
                                        visible: Services.Solar.active
                                        anchors.fill: parent
                                        radius: Theme.settingsThumbRadius
                                        color: "transparent"
                                        border.width: Theme.settingsThumbInset
                                        border.color: Theme.accent
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignTop
                                    spacing: Theme.settingsThumbGap

                                    SwitchRow {
                                        key: "wallpaper.earth"
                                        title: "Earth wallpaper"
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        enabled: Services.Solar.active
                                        opacity: enabled ? 1 : Theme.settingsDisabledOpacity
                                        spacing: Theme.settingsThumbGap

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.settingsThumbGap
                                            uniformCellSizes: true

                                            CoordinateField {
                                                label: "Latitude"
                                                key: "wallpaper.latitude"
                                                limit: 90
                                            }

                                            CoordinateField {
                                                label: "Longitude"
                                                key: "wallpaper.longitude"
                                                limit: 180
                                            }
                                        }

                                        SwitchRow {
                                            key: "wallpaper.clouds"
                                            title: "Satellite clouds"
                                            description: Services.EarthClouds.active
                                                ? Services.EarthClouds.status + ". " + Services.EarthClouds.attribution + "."
                                                : "Download a cloud image when online."
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                visible: Services.Solar.hasLocation
                                Layout.fillWidth: true
                                enabled: Services.Solar.active
                                opacity: enabled ? 1 : Theme.settingsDisabledOpacity

                                DropdownRow {
                                    title: "Sunrise and sunset time zone"
                                    description: "Add more time zones on the Clock page."
                                    current: Services.Solar.settings.timeZone
                                    options: {
                                        const zones = Config.values.clock.zones;
                                        const ids = current === "local" || zones.includes(current) ? zones : zones.concat([current]);
                                        return [{ key: "local", label: "System time" }].concat(ids.map(id => ({ key: id, label: id })));
                                    }
                                    onSelected: key => Config.set("wallpaper.timeZone", key)
                                }

                                Note {
                                    visible: text !== ""
                                    text: Services.Solar.times
                                }
                            }

                            Note {
                                visible: Services.Solar.active && !Services.Solar.hasLocation
                                text: "Enter both coordinates to show a pin and its sunrise and sunset."
                            }

                            Note {
                                text: "Pictures in " + Services.Wallpaper.folder.replace(Quickshell.env("HOME"), "~") + ". Click one to use it on every screen; it stays after a restart."
                            }

                            // Built only while the page shows (decodes every picture).
                            Loader {
                                Layout.fillWidth: true
                                Layout.topMargin: Theme.px(6)
                                active: root.page === "wallpaper" && Features.wallpaper

                                sourceComponent: Flow {
                                    spacing: Theme.settingsThumbGap

                                    Repeater {
                                        model: FolderListModel {
                                            folder: "file://" + Services.Wallpaper.folder
                                            nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
                                            caseSensitive: false
                                            showDirs: false
                                            sortField: FolderListModel.Name
                                        }

                                        WallpaperThumb {
                                            width: wallpaperPage.thumbnailWidth
                                            height: wallpaperPage.thumbnailHeight
                                        }
                                    }
                                }
                            }
                        }

                        // ---- Appearance ----
                        ColumnLayout {
                            visible: root.page === "appearance"
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            PageTitle {
                                text: "Appearance"
                            }

                            SectionTitle {
                                text: "BAR"
                            }

                            Group {
                                spacing: Theme.px(8)

                                UiText {
                                    Layout.fillWidth: true
                                    text: "Show bar on"
                                    font.pixelSize: Theme.settingsTextSize
                                }

                                Controls.ButtonGroup {
                                    id: barMonitorMode
                                }

                                Controls.RadioButton {
                                    text: "All monitors"
                                    checked: Services.BarDisplays.allMonitors
                                    Controls.ButtonGroup.group: barMonitorMode
                                    font.pixelSize: Theme.settingsTextSize
                                    palette.windowText: Theme.text
                                    onClicked: Services.BarDisplays.setAllMonitors(true)
                                }

                                Controls.RadioButton {
                                    text: "Selected monitors"
                                    checked: !Services.BarDisplays.allMonitors
                                    Controls.ButtonGroup.group: barMonitorMode
                                    font.pixelSize: Theme.settingsTextSize
                                    palette.windowText: Theme.text
                                    onClicked: Services.BarDisplays.setAllMonitors(false)
                                }

                                Repeater {
                                    model: Services.BarDisplays.allMonitors ? [] : Services.BarDisplays.monitors

                                    Controls.CheckBox {
                                        required property var modelData

                                        Layout.fillWidth: true
                                        Layout.leftMargin: Theme.px(24)
                                        text: root.monitorLabel(modelData)
                                        checked: Services.BarDisplays.isSelected(modelData.name)
                                        font.pixelSize: Theme.settingsTextSize
                                        palette.windowText: Theme.text
                                        onClicked: Services.BarDisplays.setSelected(modelData, checked)
                                    }
                                }

                                Repeater {
                                    model: Services.BarDisplays.unavailable

                                    Controls.CheckBox {
                                        required property var modelData

                                        Layout.fillWidth: true
                                        Layout.leftMargin: Theme.px(24)
                                        text: root.monitorLabel(modelData) + " (unavailable)"
                                        checked: true
                                        font.pixelSize: Theme.settingsTextSize
                                        palette.windowText: Theme.text
                                        onClicked: Services.BarDisplays.removeUnavailable(modelData)
                                    }
                                }

                                UiText {
                                    visible: Services.BarDisplays.usingFallback
                                    Layout.fillWidth: true
                                    text: "No selected monitor is available. The bar is shown on an available monitor."
                                    font.pixelSize: Theme.settingsSmallSize
                                    color: Theme.textSecondary
                                    wrapMode: Text.WordWrap
                                }
                            }

                            SectionTitle {
                                text: "SIZE"
                            }

                            Group {
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.px(12)

                                    UiText {
                                        Layout.fillWidth: true
                                        text: "Interface scale"
                                        font.pixelSize: Theme.settingsTextSize
                                    }

                                    UiText {
                                        text: Math.round(interfaceScale.value) + "%"
                                        font.pixelSize: Theme.settingsSmallSize
                                    }

                                    DialogButton {
                                        label: "Reset"
                                        Accessible.name: "Reset interface scale to 100%"
                                        usable: Config.values.appearance.scale !== ConfigLib.SCALE_DEFAULT
                                        onClicked: root.applyInterfaceScale(ConfigLib.SCALE_DEFAULT)
                                    }
                                }

                                Controls.Slider {
                                    id: interfaceScale

                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Theme.px(28)
                                    from: ConfigLib.SCALE_MIN
                                    to: ConfigLib.SCALE_MAX
                                    stepSize: ConfigLib.SCALE_STEP
                                    snapMode: Controls.Slider.SnapAlways
                                    value: Config.values.appearance.scale
                                    Accessible.name: "Interface scale"
                                    onMoved: {
                                        if (!pressed)
                                            root.applyInterfaceScale(value);
                                    }
                                    onPressedChanged: {
                                        if (!pressed)
                                            root.applyInterfaceScale(value);
                                    }
                                    Component.onCompleted: {
                                        if (root.restoreScaleFocus) {
                                            root.restoreScaleFocus = false;
                                            forceActiveFocus();
                                        }
                                    }

                                    background: Rectangle {
                                        y: (interfaceScale.height - height) / 2
                                        width: interfaceScale.width
                                        implicitHeight: Theme.px(8)
                                        height: implicitHeight
                                        radius: height / 2
                                        color: Theme.hover

                                        Rectangle {
                                            width: parent.width * interfaceScale.visualPosition
                                            height: parent.height
                                            radius: parent.radius
                                            color: Theme.accent
                                        }
                                    }

                                    handle: Rectangle {
                                        x: interfaceScale.visualPosition * (interfaceScale.width - width)
                                        y: (interfaceScale.height - height) / 2
                                        implicitWidth: Theme.px(20)
                                        implicitHeight: implicitWidth
                                        radius: width / 2
                                        color: Theme.settingsBackground
                                        border.color: interfaceScale.activeFocus ? Theme.accent : Theme.settingsPickerBorder
                                        border.width: interfaceScale.activeFocus ? 2 : 1
                                    }
                                }
                            }

                            SectionTitle {
                                text: "GLASS"
                            }

                            Group {
                                SliderRow {
                                    key: "appearance.opacity"
                                    icon: "contrast"
                                    title: "Opacity"
                                    description: "The bar, dropdowns, menus, tooltips, notifications and the launcher. 0 % is clear glass, 100 % solid; 50 % is the default."
                                }
                            }
                        }

                        ColumnLayout {
                            visible: root.page === "monitors"
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            RowLayout {
                                Layout.fillWidth: true

                                PageTitle {
                                    Layout.fillWidth: true
                                    text: "Monitors"
                                }

                                SettingsAction {
                                    text: "Identify monitors"
                                    enabled: Services.BarDisplays.monitors.length > 0
                                    onClicked: Services.BarDisplays.identify()
                                }
                            }

                            Loader {
                                id: monitorsPage
                                Layout.fillWidth: true
                                active: parent.visible
                                source: "MonitorsSettings.qml"
                            }

                            Connections {
                                target: monitorsPage.item
                                function onProfileOpened(): void {
                                    pageArea.contentY = 0;
                                }
                            }
                        }

                        // ---- Window placement ----
                        ColumnLayout {
                            visible: root.page === "window-placement"
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            PageTitle {
                                text: "Window placement"
                            }

                            Note {
                                text: "Remember position, size, and monitor for the apps on this list."
                            }

                            Group {

                                RowLayout {
                                    Layout.fillWidth: true

                                    UiText {
                                        Layout.fillWidth: true
                                        text: "Selected applications"
                                        font.pixelSize: Theme.settingsTextSize
                                        font.weight: Font.DemiBold
                                    }

                                    DialogButton {
                                        id: addAppButton

                                        label: root.addingPlacementApp ? "Done" : "Add app"
                                        activeFocusOnTab: true
                                        onClicked: root.addingPlacementApp = !root.addingPlacementApp
                                        Keys.onSpacePressed: addAppButton.clicked(null)
                                        Keys.onReturnPressed: addAppButton.clicked(null)
                                    }
                                }

                                Group {
                                    visible: root.addingPlacementApp
                                    spacing: Theme.px(6)
                                    color: Theme.settingsBackground
                                    border.width: 1
                                    border.color: Theme.settingsPickerBorder

                                    onVisibleChanged: {
                                        if (visible) {
                                            appSearch.clear();
                                            appSearch.forceActiveFocus();
                                        }
                                    }

                                    UiText {
                                        Layout.fillWidth: true
                                        text: "Add applications"
                                        font.pixelSize: Theme.settingsSmallSize
                                        font.weight: Font.DemiBold
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: Theme.settingsRowHeight
                                        radius: Theme.px(10)
                                        color: Theme.tile
                                        border.width: 1
                                        border.color: appSearch.activeFocus ? Theme.accentOutline : Theme.glassBorder

                                        TextInput {
                                            id: appSearch

                                            anchors.fill: parent
                                            anchors.leftMargin: Theme.px(12)
                                            anchors.rightMargin: Theme.px(12)
                                            verticalAlignment: TextInput.AlignVCenter
                                            clip: true
                                            selectByMouse: true
                                            color: Theme.text
                                            selectionColor: Theme.accent
                                            selectedTextColor: Theme.accentText
                                            font.family: Theme.uiFontFamily
                                            font.pixelSize: Theme.settingsTextSize
                                            Accessible.name: "Search applications"
                                            onTextChanged: appResults.currentIndex = 0
                                            Keys.onDownPressed: appResults.incrementCurrentIndex()
                                            Keys.onUpPressed: appResults.decrementCurrentIndex()
                                            onAccepted: {
                                                const app = appResults.model[appResults.currentIndex];
                                                if (app)
                                                    root.addPlacementApp(app.id);
                                            }
                                        }

                                        UiText {
                                            anchors.left: appSearch.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: appSearch.text === ""
                                            text: "Search applications"
                                            color: Theme.textSecondary
                                            font.pixelSize: Theme.settingsTextSize
                                        }
                                    }

                                    ListView {
                                        id: appResults

                                        visible: count > 0
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Math.min(count, 5) * Theme.settingsRowHeight
                                        clip: true
                                        boundsBehavior: Flickable.StopAtBounds
                                        model: root.addingPlacementApp ? root.placementChoices(appSearch.text) : []

                                        delegate: MouseArea {
                                            id: appResult

                                            required property var modelData
                                            readonly property bool current: ListView.isCurrentItem

                                            width: appResults.width
                                            height: Theme.settingsRowHeight
                                            hoverEnabled: true
                                            onClicked: root.addPlacementApp(modelData.id)
                                            Accessible.role: Accessible.Button
                                            Accessible.name: "Add " + modelData.name
                                            Accessible.onPressAction: root.addPlacementApp(modelData.id)

                                            Rectangle {
                                                anchors.fill: parent
                                                radius: Theme.px(8)
                                                color: appResult.current ? Theme.accentSoft : appResult.containsMouse ? Theme.hover : "transparent"
                                            }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: Theme.px(10)
                                                anchors.rightMargin: Theme.px(10)

                                                PlacementAppLabel {
                                                    Layout.fillWidth: true
                                                    app: appResult.modelData
                                                }

                                                Icon {
                                                    name: "plus"
                                                    color: Theme.textSecondary
                                                }
                                            }
                                        }
                                    }

                                    Note {
                                        visible: appResults.count === 0
                                        text: "No matching applications."
                                    }
                                }

                                Note {
                                    visible: root.placement.apps.length === 0 && !root.addingPlacementApp
                                    text: "No applications selected."
                                }

                                Repeater {
                                    model: root.placement.apps

                                    RowLayout {
                                        id: selectedApp

                                        required property string modelData
                                        readonly property var app: root.appInfo(modelData, Services.IconFiles.desktopEntry(modelData))

                                        Layout.fillWidth: true

                                        PlacementAppLabel {
                                            Layout.fillWidth: true
                                            app: selectedApp.app
                                        }

                                        UiText {
                                            text: "Open floating"
                                            color: Theme.textSecondary
                                            font.pixelSize: Theme.settingsSmallSize
                                        }

                                        Switch {
                                            id: floatingSwitch

                                            accessibleName: "Open " + selectedApp.app.name + " floating"
                                            activeFocusOnTab: true
                                            border.width: activeFocus ? 2 : 0
                                            border.color: Theme.accentOutline
                                            checked: root.placement.floatingApps.includes(selectedApp.modelData)
                                            onToggled: root.setPlacementFloating(selectedApp.modelData, !checked)
                                            Keys.onSpacePressed: floatingSwitch.toggled()
                                            Keys.onReturnPressed: floatingSwitch.toggled()
                                        }

                                        IconButton {
                                            id: removeAppButton

                                            icon: "trash"
                                            accessibleName: "Remove " + selectedApp.app.name
                                            activeFocusOnTab: true
                                            onClicked: root.removePlacementApp(selectedApp.modelData)
                                            Keys.onSpacePressed: removeAppButton.clicked(null)
                                            Keys.onReturnPressed: removeAppButton.clicked(null)
                                        }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            visible: root.page === "widgets"
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            PageTitle {
                                text: "Widgets"
                            }

                            Group {
                                SwitchRow {
                                    key: "widgets.agents.enabled"
                                    title: "Agents monitoring"
                                    description: "Show running agents and their sessions in the top bar."
                                }
                            }

                            Group {
                                SwitchRow {
                                    key: "widgets.internetIp.enabled"
                                    title: "Internet IP"
                                    description: "Show the country flag for your public IPv4 address."
                                }

                                RowLayout {
                                    Layout.fillWidth: true

                                    UiText {
                                        Layout.fillWidth: true
                                        text: "Check interval (seconds)"
                                        font.pixelSize: Theme.settingsTextSize
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: Theme.settingsIntervalWidth
                                        implicitHeight: Theme.settingsRowHeight
                                        radius: Theme.px(10)
                                        color: Theme.hover
                                        border.width: 1
                                        border.color: intervalInput.activeFocus ? Theme.accentOutline : Theme.divider

                                        TextInput {
                                            id: intervalInput

                                            readonly property int configured: Config.values.widgets.internetIp.intervalSeconds

                                            anchors.fill: parent
                                            anchors.margins: Theme.px(4)
                                            horizontalAlignment: TextInput.AlignHCenter
                                            verticalAlignment: TextInput.AlignVCenter
                                            selectByMouse: true
                                            activeFocusOnTab: true
                                            color: Theme.text
                                            selectionColor: Theme.accent
                                            selectedTextColor: Theme.accentText
                                            font.family: Theme.uiFontFamily
                                            font.pixelSize: Theme.settingsTextSize
                                            Accessible.name: "Check interval (seconds)"
                                            Accessible.description: "1 to 3600 seconds"
                                            validator: IntValidator {
                                                bottom: ConfigLib.INTERNET_IP_MIN_SECONDS
                                                top: ConfigLib.INTERNET_IP_MAX_SECONDS
                                            }

                                            Component.onCompleted: text = String(configured)
                                            onConfiguredChanged: if (!activeFocus)
                                                text = String(configured)
                                            onEditingFinished: {
                                                if (acceptableInput && Number(text) !== configured)
                                                    Config.set("widgets.internetIp.intervalSeconds", Number(text));
                                                text = String(configured);
                                            }
                                            onActiveFocusChanged: if (!activeFocus && !acceptableInput)
                                                text = String(configured)
                                        }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            id: batteryPage

                            readonly property var battery: Services.Battery
                            readonly property bool available: battery.ready && battery.device.isPresent
                            readonly property int start: startLevel.value
                            readonly property int stop: stopLevel.value
                            readonly property bool valid: start >= 1 && start < stop && stop <= 100
                            readonly property bool canEdit: available && battery.thresholdHardware && battery.chargeEditingSupported && !battery.chargeBusy
                            readonly property bool changed: start !== battery.reportedStart || stop !== battery.chargeLimit

                            visible: root.page === "battery"
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            onVisibleChanged: {
                                if (!visible) {
                                    startLevel.reset();
                                    stopLevel.reset();
                                }
                            }

                            Connections {
                                target: Services.Battery
                                function onThresholdsSaved() {
                                    startLevel.reset();
                                    stopLevel.reset();
                                }
                            }
                            PageTitle {
                                text: "Battery"
                            }

                            Note {
                                visible: !batteryPage.available
                                text: "No laptop battery detected."
                            }

                            Group {
                                visible: batteryPage.available

                                Repeater {
                                    model: [
                                        { label: "Charge", value: batteryPage.battery.capacity + "%" },
                                        { label: "State", value: [batteryPage.battery.status, BatteryLib.timeLine(batteryPage.battery)].filter(Boolean).join(" · ") },
                                        { label: "Power source", value: batteryPage.battery.onBattery ? "Battery" : "External power" },
                                        { label: "Battery health", value: batteryPage.battery.device.healthSupported
                                            ? Math.round(batteryPage.battery.device.healthPercentage) + "%" : "Unavailable" },
                                        { label: "Energy", value: batteryPage.battery.device.energyCapacity > 0
                                            ? batteryPage.battery.device.energy.toFixed(1) + " / " + batteryPage.battery.device.energyCapacity.toFixed(1) + " Wh" : "Unavailable" },
                                        { label: "Model", value: batteryPage.battery.device.model || "Unavailable" }
                                    ]

                                    RowLayout {
                                        id: batteryInfo

                                        required property var modelData
                                        Layout.fillWidth: true

                                        UiText {
                                            Layout.fillWidth: true
                                            text: batteryInfo.modelData.label
                                            font.pixelSize: Theme.settingsTextSize
                                        }

                                        UiText {
                                            text: batteryInfo.modelData.value
                                            color: Theme.textSecondary
                                            font.pixelSize: Theme.settingsTextSize
                                        }
                                    }
                                }
                            }

                            SectionTitle {
                                visible: batteryPage.available
                                text: "Charging limits"
                            }

                            Group {
                                visible: batteryPage.available

                                Note {
                                    text: !batteryPage.battery.thresholdHardware
                                        ? "This battery does not expose both charge limits."
                                        : "Active limits · Start " + batteryPage.battery.reportedStart + "% · Stop " + batteryPage.battery.chargeLimit + "%"
                                }

                                Note {
                                    visible: batteryPage.battery.thresholdHardware && !batteryPage.battery.chargeEditingSupported
                                    text: "To edit charging limits, install TLP and update the QShell power helper with sudo make install-power-helper."
                                }

                                ChargeLevelRow {
                                    id: startLevel

                                    visible: batteryPage.battery.chargeEditingSupported
                                    enabled: batteryPage.canEdit
                                    title: "Start below (%)"
                                    activeLevel: batteryPage.battery.reportedStart
                                }

                                ChargeLevelRow {
                                    id: stopLevel

                                    visible: batteryPage.battery.chargeEditingSupported
                                    enabled: batteryPage.canEdit
                                    title: "Stop at (%)"
                                    activeLevel: batteryPage.battery.chargeLimit
                                }

                                Note {
                                    visible: batteryPage.canEdit && !batteryPage.valid
                                    text: "Enter limits from 1 to 100. The start level must be below the stop level."
                                }

                                DialogButton {
                                    visible: batteryPage.battery.chargeEditingSupported
                                    Layout.alignment: Qt.AlignRight
                                    label: batteryPage.battery.savingThresholds ? "Applying…" : "Apply charging limits"
                                    primary: true
                                    usable: batteryPage.canEdit && batteryPage.changed && batteryPage.valid
                                    onClicked: batteryPage.battery.setThresholds(batteryPage.start, batteryPage.stop)
                                }

                                Note {
                                    visible: batteryPage.battery.chargeMessage !== ""
                                    color: batteryPage.battery.chargeError ? Theme.warning : Theme.textSecondary
                                    text: batteryPage.battery.chargeMessage
                                }
                            }
                        }

                        ColumnLayout {
                            visible: root.page === "system-monitor"
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            PageTitle {
                                text: "System monitor"
                            }

                            SectionTitle {
                                text: "Tiles"
                            }

                            Group {
                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    columnSpacing: Theme.px(20)
                                    rowSpacing: Theme.px(10)

                                    Repeater {
                                        model: ConfigLib.SYSTEM_TILES

                                        SwitchRow {
                                            required property var modelData
                                            title: modelData.label
                                            key: "systemMonitor.tiles." + modelData.key
                                        }
                                    }
                                }
                            }

                            SectionTitle {
                                text: "GPU Engines"
                            }

                            Group {
                                id: gpuSettings

                                readonly property var names: Services.Gpu.engineNames.split(" ").filter(Boolean)
                                readonly property var engineNames: [...new Set(names.concat(Services.Gpu.hiddenEngines))]

                                Note {
                                    visible: gpuSettings.engineNames.length === 0
                                    text: Services.Gpu.error || "Waiting for GPU engine detection…"
                                }

                                Repeater {
                                    model: gpuSettings.engineNames

                                    RowLayout {
                                        id: engineToggle

                                        required property string modelData
                                        readonly property string label: Services.Gpu.engineLabel(modelData)
                                        Layout.fillWidth: true

                                        UiText {
                                            Layout.fillWidth: true
                                            text: engineToggle.label
                                            font.pixelSize: Theme.settingsTextSize
                                        }

                                        Switch {
                                            accessibleName: engineToggle.label
                                            checked: !Services.Gpu.hiddenEngines.includes(engineToggle.modelData)
                                            onToggled: Config.set("systemMonitor.hiddenGpuEngines", checked
                                                ? Services.Gpu.hiddenEngines.concat(engineToggle.modelData)
                                                : Services.Gpu.hiddenEngines.filter(name => name !== engineToggle.modelData))
                                        }
                                    }
                                }
                            }

                            SectionTitle {
                                text: "Disk folders"
                            }

                            Group {
                                Note {
                                    text: "Choose which folder's filesystem usage to show in the bar."
                                }

                                Repeater {
                                    model: Services.Disk.paths

                                    RowLayout {
                                        id: pathRow

                                        required property string modelData
                                        Layout.fillWidth: true

                                        Controls.RadioButton {
                                            id: diskChoice

                                            Layout.fillWidth: true
                                            text: pathRow.modelData
                                            checked: Services.Disk.barPath === pathRow.modelData
                                            spacing: Theme.px(8)
                                            padding: 0
                                            Accessible.name: diskChoice.text + " in the bar"
                                            onClicked: Config.set("systemMonitor.barDiskPath", pathRow.modelData)

                                            indicator: Rectangle {
                                                x: diskChoice.leftPadding
                                                y: (diskChoice.height - height) / 2
                                                implicitWidth: Theme.px(18)
                                                implicitHeight: implicitWidth
                                                radius: width / 2
                                                color: diskChoice.down ? Theme.pressed : diskChoice.hovered ? Theme.hover : "transparent"
                                                border.width: diskChoice.activeFocus ? 2 : 1
                                                border.color: diskChoice.checked || diskChoice.activeFocus ? Theme.accent : Theme.textSecondary

                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: Theme.px(8)
                                                    height: width
                                                    radius: width / 2
                                                    color: Theme.accent
                                                    visible: diskChoice.checked
                                                }
                                            }

                                            contentItem: UiText {
                                                leftPadding: diskChoice.indicator.width + diskChoice.spacing
                                                text: diskChoice.text
                                                elide: Text.ElideMiddle
                                                verticalAlignment: Text.AlignVCenter
                                                font.pixelSize: Theme.settingsTextSize
                                            }
                                        }

                                        IconButton {
                                            icon: "x"
                                            accessibleName: "Remove " + pathRow.modelData
                                            onClicked: {
                                                const removedPath = pathRow.modelData;
                                                if (Config.values.systemMonitor.barDiskPath === removedPath)
                                                    Config.set("systemMonitor.barDiskPath", "");
                                                Config.set("systemMonitor.diskPaths", Services.Disk.paths.filter(path => path !== removedPath));
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    id: addFolder

                                    readonly property string path: folderInput.text.trim()
                                    readonly property bool canAdd: ConfigLib.diskPath(path) && !Services.Disk.paths.includes(path)

                                    Layout.fillWidth: true

                                    function add() {
                                        if (!canAdd)
                                            return;
                                        Config.set("systemMonitor.diskPaths", Services.Disk.paths.concat(path));
                                        folderInput.clear();
                                    }

                                    Controls.TextField {
                                        id: folderInput

                                        Layout.fillWidth: true
                                        implicitHeight: Theme.settingsRowHeight
                                        leftPadding: Theme.px(10)
                                        placeholderText: "/path/to/folder"
                                        placeholderTextColor: Theme.textSecondary
                                        color: Theme.text
                                        font.family: Theme.uiFontFamily
                                        font.pixelSize: Theme.settingsTextSize
                                        Accessible.name: "Folder path"
                                        onAccepted: addFolder.add()

                                        background: Rectangle {
                                            color: Theme.hover
                                            radius: Theme.px(10)
                                            border.width: 1
                                            border.color: folderInput.activeFocus ? Theme.accentOutline : Theme.divider
                                        }
                                    }

                                    DialogButton {
                                        label: "Add folder"
                                        usable: addFolder.canAdd
                                        onClicked: addFolder.add()
                                    }
                                }
                            }
                        }

                        // ---- Thresholds ----
                        ColumnLayout {
                            visible: root.page === "thresholds"
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            PageTitle {
                                text: "Thresholds"
                            }

                            Note {
                                text: "Where the bar and the status button change color. The dropdowns disable choices that would break the warning and critical order."
                            }

                            SectionTitle {
                                text: "TEMPERATURE"
                            }

                            Group {
                                ThresholdRow {
                                    key: "thresholds.temperature.warning"
                                    presets: Theme.settingsTemperatureWarningPresets
                                    max: Config.values.thresholds.temperature.critical - 1
                                    unit: "°C"
                                    title: "Yellow at or above"
                                    description: "CPU package temperature in the bar and the system panel."
                                }

                                ThresholdRow {
                                    key: "thresholds.temperature.critical"
                                    presets: Theme.settingsTemperaturePresets
                                    min: Config.values.thresholds.temperature.warning + 1
                                    unit: "°C"
                                    title: "Red at or above"
                                }
                            }

                            SectionTitle {
                                text: "DISK"
                            }

                            Group {
                                ThresholdRow {
                                    key: "thresholds.disk.warning"
                                    presets: Theme.settingsDiskWarningPresets
                                    max: Config.values.thresholds.disk.critical - 1
                                    title: "Yellow at or above"
                                    description: "Use of the fuller of / and /home in the bar; each disk in the system panel."
                                }

                                ThresholdRow {
                                    key: "thresholds.disk.critical"
                                    presets: Theme.settingsDiskCriticalPresets
                                    min: Config.values.thresholds.disk.warning + 1
                                    title: "Red at or above"
                                }
                            }

                            SectionTitle {
                                text: "BATTERY"
                            }

                            Group {
                                ThresholdRow {
                                    key: "thresholds.battery.warning"
                                    presets: Theme.settingsBatteryWarningPresets
                                    min: Config.values.thresholds.battery.critical + 1
                                    title: "Blink on white at or below"
                                    description: "The battery in the status button, only on battery power."
                                }

                                ThresholdRow {
                                    key: "thresholds.battery.critical"
                                    presets: Theme.settingsBatteryCriticalPresets
                                    max: Config.values.thresholds.battery.warning - 1
                                    title: "Blink on red at or below"
                                }
                            }
                        }
                    }
                }
            }

            // ---- The open dropdown's list: over the window ----
            Item {
                id: choiceLayer

                readonly property var row: root.choice
                readonly property var options: row ? row.options : []
                readonly property int gap: Theme.px(4)
                // Under the button, or above it when the window has no
                // room below. Set on open: the page does not scroll while
                // the list is open, and a resize closes it.
                property point at: Qt.point(0, 0)

                function place() {
                    const button = row.anchor;
                    const p = button.mapToItem(choiceLayer, 0, 0);
                    const below = p.y + button.height + gap;
                    const fits = below + choiceList.height <= height - Theme.settingsPadding;
                    at = Qt.point(p.x, fits ? below : Math.max(gap, p.y - gap - choiceList.height));
                }

                anchors.fill: parent
                visible: row !== null
                onRowChanged: {
                    if (row)
                        place();
                }
                onWidthChanged: root.choice = null
                onHeightChanged: root.choice = null

                // A click outside the list closes it; the page below does
                // not scroll.
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.choice = null
                    onWheel: wheel => wheel.accepted = true
                }

                Rectangle {
                    id: choiceList

                    x: choiceLayer.at.x
                    y: choiceLayer.at.y
                    width: Theme.settingsChoiceWidth
                    // From the count, not the delegates: place() needs it
                    // before the Repeater has built them.
                    height: choiceLayer.options.length * Theme.settingsRowHeight + 12
                    radius: Theme.px(12)
                    color: Theme.settingsBackground
                    border.width: 1
                    border.color: Theme.glassBorder

                    Column {
                        x: Theme.px(6)
                        y: Theme.px(6)
                        width: parent.width - 12

                        Repeater {
                            model: choiceLayer.options

                            MouseArea {
                                id: option

                                required property var modelData
                                readonly property bool isCurrent: choiceLayer.row !== null && modelData.key === choiceLayer.row.current

                                width: parent.width
                                height: Theme.settingsRowHeight
                                enabled: modelData.enabled !== false
                                opacity: enabled ? 1 : Theme.settingsDisabledOpacity
                                hoverEnabled: true
                                onClicked: {
                                    choiceLayer.row.selected(modelData.key);
                                    root.choice = null;
                                }
                                Accessible.role: Accessible.RadioButton
                                Accessible.name: modelData.label
                                Accessible.checkable: true
                                Accessible.checked: isCurrent
                                Accessible.onPressAction: {
                                    if (!option.enabled)
                                        return;
                                    choiceLayer.row.selected(modelData.key);
                                    root.choice = null;
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.px(8)
                                    color: option.isCurrent ? Theme.accentSoft : option.containsMouse ? Theme.hover : "transparent"
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.px(10)
                                    anchors.rightMargin: Theme.px(10)
                                    spacing: Theme.px(8)

                                    UiText {
                                        Layout.fillWidth: true
                                        text: option.modelData.label
                                        font.pixelSize: Theme.settingsSmallSize
                                        font.weight: option.isCurrent ? Font.DemiBold : Font.Normal
                                        elide: Text.ElideRight
                                    }

                                    Icon {
                                        visible: option.isCurrent
                                        name: "check"
                                        size: Theme.px(16)
                                        color: Theme.accent
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---- Add a time zone: a modal over the window ----
            Rectangle {
                id: dialog

                readonly property var results: Tz.search(search.text, Services.Time.catalog, Services.Time.catalogOffsets, Config.values.clock.zones)

                // Up and Down in the search field move the pick.
                function movePick(step) {
                    const ids = results.map(z => z.id);
                    const i = Math.max(-1, Math.min(ids.length - 1, ids.indexOf(root.pick) + step));
                    if (i < 0)
                        return;
                    root.pick = ids[i];
                    list.positionViewAtIndex(i, ListView.Contain);
                }

                // Enter: the picked zone, or the first match.
                function addPicked() {
                    const id = root.pick !== "" ? root.pick : results.length > 0 ? results[0].id : "";
                    if (id !== "")
                        root.addZone(id);
                }

                anchors.fill: parent
                visible: root.adding
                color: Theme.settingsScrim
                onVisibleChanged: {
                    if (!visible)
                        return;
                    search.text = "";
                    root.pick = "";
                    list.positionViewAtBeginning();
                    Services.Time.loadCatalogOffsets();
                    search.forceActiveFocus();
                }

                // A click outside the card closes the dialog; the page below
                // does not scroll.
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.adding = false
                    onWheel: wheel => wheel.accepted = true
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - Theme.px(48), Theme.settingsDialogWidth)
                    height: Math.min(parent.height - Theme.px(48), Theme.settingsDialogHeight)
                    radius: Theme.px(14)
                    color: Theme.settingsBackground
                    border.width: 1
                    border.color: Theme.glassBorder

                    // Clicks on the card stay on it.
                    MouseArea {
                        anchors.fill: parent
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.px(18)
                        spacing: Theme.px(12)

                        UiText {
                            text: "Add a time zone"
                            font.pixelSize: Theme.settingsTitleSize
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: Theme.px(Math.round(38 * Theme.settingsFontScale))
                            radius: Theme.px(10)
                            color: Theme.tile
                            border.width: 1
                            border.color: search.activeFocus ? Theme.accentOutline : Theme.glassBorder

                            Icon {
                                id: searchIcon
                                anchors.left: parent.left
                                anchors.leftMargin: Theme.px(12)
                                anchors.verticalCenter: parent.verticalCenter
                                name: "search"
                                size: Theme.px(16)
                                color: Theme.textSecondary
                            }

                            TextInput {
                                id: search

                                anchors.left: searchIcon.right
                                anchors.right: parent.right
                                anchors.leftMargin: Theme.px(8)
                                anchors.rightMargin: Theme.px(12)
                                anchors.verticalCenter: parent.verticalCenter
                                color: Theme.text
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.accentText
                                font.family: Theme.uiFontFamily
                                font.pixelSize: Theme.settingsTextSize
                                clip: true
                                selectByMouse: true
                                onTextChanged: root.pick = ""
                                onAccepted: dialog.addPicked()
                                Keys.onDownPressed: dialog.movePick(1)
                                Keys.onUpPressed: dialog.movePick(-1)
                            }

                            UiText {
                                anchors.left: search.left
                                anchors.verticalCenter: parent.verticalCenter
                                visible: search.text === ""
                                text: "City, country or UTC+3"
                                color: Theme.textFaint
                                font.pixelSize: Theme.settingsTextSize
                            }
                        }

                        ListView {
                            id: list

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: dialog.results

                            delegate: MouseArea {
                                id: result

                                required property var modelData
                                readonly property var offset: Services.Time.catalogOffsets[modelData.id]

                                width: list.width
                                implicitHeight: Theme.px(Math.round(46 * Theme.settingsFontScale))
                                hoverEnabled: true
                                onClicked: root.pick = modelData.id
                                Accessible.role: Accessible.ListItem
                                Accessible.name: modelData.city
                                Accessible.description: modelData.id
                                Accessible.onPressAction: root.pick = modelData.id
                                onDoubleClicked: root.addZone(modelData.id)

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.px(8)
                                    color: result.modelData.id === root.pick ? Theme.accentSoft : result.containsMouse ? Theme.hover : "transparent"
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.px(10)
                                    anchors.rightMargin: Theme.px(10)
                                    spacing: Theme.px(12)

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        UiText {
                                            Layout.fillWidth: true
                                            text: result.modelData.city
                                            font.pixelSize: Theme.settingsTextSize
                                            elide: Text.ElideRight
                                        }

                                        Note {
                                            visible: result.modelData.country !== ""
                                            text: result.modelData.country
                                            elide: Text.ElideRight
                                            wrapMode: Text.NoWrap
                                        }
                                    }

                                    UiText {
                                        text: result.offset === undefined ? "" : Tz.utcLabel(result.offset)
                                        color: Theme.textSecondary
                                        font.pixelSize: Theme.settingsSmallSize
                                        tabular: true
                                    }
                                }
                            }
                        }

                        Note {
                            visible: dialog.results.length === 0
                            text: "No city matches."
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.px(8)

                            Item {
                                Layout.fillWidth: true
                            }

                            DialogButton {
                                label: "Cancel"
                                onClicked: root.adding = false
                            }

                            DialogButton {
                                label: "Add"
                                primary: true
                                usable: root.pick !== ""
                                onClicked: root.addZone(root.pick)
                            }
                        }
                    }
                }
            }
        }
    }
}
