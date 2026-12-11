pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services
import "../lib/monitors.js" as LayoutLib

ColumnLayout {
    id: root

    required property var status
    readonly property var draft: Services.Monitors.layoutDraft?.profile ?? null
    readonly property var original: Services.Monitors.layoutDraft?.original ?? null
    readonly property var initialOutputs: Services.Monitors.layoutDraft?.outputs ?? null
    readonly property var initialProfile: Services.Monitors.layoutDraft?.baseProfile ?? null
    readonly property int selected: Math.min(Services.Monitors.selectedDisplay, Math.max(0, monitors.length - 1))
    property bool confirmingDelete: false
    property bool namingProfile: false
    readonly property var live: status?.outputs ?? []
    readonly property var outputs: initialOutputs ?? live
    readonly property var appliedProfile: status?.trial ? null : Services.Monitors.appliedProfile
    readonly property var layout: draft ?? LayoutLib.fromOutputs(live, status?.profiles ?? [], appliedProfile)
    readonly property var monitors: layout.outputs ?? []
    readonly property var rectangles: monitors.map((entry, index) => LayoutLib.display(entry, LayoutLib.connected(entry, outputs), index))
    readonly property var overlapping: LayoutLib.overlappingDisplays(rectangles)
    readonly property var entry: monitors[selected]
    readonly property var output: entry ? LayoutLib.connected(entry, outputs) : null
    readonly property var rect: rectangles[selected]
    readonly property var modes: output?.modes.map(LayoutLib.modeName) ?? []
    readonly property bool busy: Services.Monitors.changing || status?.trial != null
    readonly property bool canApply: !busy && status !== null && (Services.Monitors.active || !Services.Monitors.automatic)
    readonly property bool stale: initialOutputs !== null && !LayoutLib.sameLayout(initialOutputs, live)
    readonly property bool missingOutputs: monitors.some(entry => LayoutLib.connected(entry, live) === null)
    readonly property bool leavesOutputEnabled: LayoutLib.leavesOutputEnabled(monitors, live)
    readonly property bool splitWorkspace: width >= Theme.px(640)
    readonly property bool dirty: draft !== null && JSON.stringify(layout.outputs ?? []) !== JSON.stringify((original ?? LayoutLib.fromOutputs(outputs, status?.profiles ?? [], initialProfile)).outputs ?? [])
    readonly property bool canApplyLayout: canApply && !stale && !missingOutputs && leavesOutputEnabled && monitors.length > 0

    spacing: Theme.px(12)

    function edit(profile): void {
        Services.Monitors.editProfile(profile);
        resetForm();
    }

    function reset(): void {
        edit(null);
    }

    function resetForm(): void {
        confirmingDelete = false;
        namingProfile = false;
        nameField.text = "";
    }

    function change(index: int, key: string, value: var): void {
        if (!monitors[index] || JSON.stringify(monitors[index][key]) === JSON.stringify(value))
            return;
        const next = JSON.parse(JSON.stringify(layout));
        next.outputs[index][key] = value;
        Services.Monitors.layoutDraft = {
            profile: next,
            original: original,
            outputs: draft ? initialOutputs : live,
            baseProfile: draft ? initialProfile : appliedProfile
        };
        confirmingDelete = false;
        Services.Monitors.preview = "";
    }

    function apply(preview: bool): void {
        Services.Monitors.request({
            type: preview ? "preview_trial" : "begin_trial",
            target: original && !dirty ? {
                kind: "saved",
                name: original.name
            } : {
                kind: "draft",
                profile: layout,
                expected_outputs: initialOutputs
            }
        });
    }

    Connections {
        target: Services.Monitors

        function onOperationSucceeded(request): void {
            if (request.type === "save_profile")
                root.resetForm();
        }
    }

    function save(name: string): void {
        const profile = Object.assign({}, layout, {
            name: name
        });
        Services.Monitors.request({
            type: "save_profile",
            previous: original,
            replacement: profile
        });
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.px(8)

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(3)

            UiText {
                Layout.fillWidth: true
                text: root.original?.name ?? "Current layout"
                font.pixelSize: Theme.settingsTitleSize
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            UiText {
                Layout.fillWidth: true
                text: root.dirty ? "Unsaved layout" : root.monitors.length === 0 ? "No displays to arrange" : "Drag displays to arrange them"
                color: root.dirty ? Theme.accent : Theme.textSecondary
                font.pixelSize: Theme.settingsSmallSize
                elide: Text.ElideRight
            }
        }

        SettingsAction {
            text: "Current layout"
            quiet: true
            visible: root.original !== null
            enabled: !root.busy
            onClicked: root.reset()
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.splitWorkspace ? 2 : 1
        columnSpacing: Theme.px(12)
        rowSpacing: Theme.px(12)
        enabled: !root.busy

        MonitorLayoutCanvas {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.px(root.splitWorkspace ? 350 : 270)
            Layout.alignment: Qt.AlignTop
            displays: root.rectangles
            overlapping: root.overlapping
            selectedDisplay: root.selected
            barOutputs: Services.BarDisplays.barScreens.map(screen => screen.name)
            onDisplaySelected: index => Services.Monitors.selectedDisplay = index
            onDisplayMoved: (index, x, y) => root.change(index, "position", {
                    x: x,
                    y: y
                })
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.minimumWidth: root.splitWorkspace ? Theme.px(282) : 0
            Layout.preferredWidth: root.splitWorkspace ? Theme.px(282) : -1
            Layout.maximumWidth: root.splitWorkspace ? Theme.px(282) : Number.POSITIVE_INFINITY
            Layout.alignment: Qt.AlignTop
            visible: root.entry != null
            implicitHeight: inspector.implicitHeight + Theme.px(28)
            radius: Theme.px(12)
            color: Theme.tile
            border.color: Theme.groupBorder

            ColumnLayout {
                id: inspector

                x: Theme.px(14)
                y: Theme.px(14)
                width: parent.width - 2 * x
                spacing: Theme.px(10)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(8)

                    Icon {
                        name: "window"
                        size: Theme.px(20)
                        color: Theme.textSecondary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.px(2)

                        UiText {
                            Layout.fillWidth: true
                            text: root.output?.model && root.output.model !== "Unknown" ? root.output.model : root.rect?.label ?? ""
                            font.pixelSize: Theme.settingsTextSize
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        UiText {
                            Layout.fillWidth: true
                            text: root.rect?.connected ? root.rect.label + (root.rect.enabled ? "" : " · Off") : "Disconnected"
                            font.pixelSize: Theme.settingsSmallSize
                            color: Theme.textSecondary
                            elide: Text.ElideRight
                        }
                    }

                    Switch {
                        accessibleName: "Enable selected display"
                        checked: root.rect?.enabled ?? false
                        onToggled: root.change(root.selected, "enabled", !checked)
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(4)

                    FieldLabel {
                        text: "Display"
                    }
                    ThemeChoice {
                        Accessible.name: "Select display"
                        model: root.rectangles.map(rect => rect.label)
                        currentIndex: root.selected
                        onActivated: index => Services.Monitors.selectedDisplay = index
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(4)

                    FieldLabel {
                        text: "Resolution and refresh rate"
                    }
                    ThemeChoice {
                        visible: root.modes.length > 0
                        Accessible.name: "Resolution and refresh rate"
                        model: root.modes.map(key => ({
                                    key: key,
                                    label: key.replace("x", " × ").replace("@", " · ") + " Hz"
                                }))
                        textRole: "label"
                        valueRole: "key"
                        currentIndex: root.modes.indexOf(root.entry?.mode ?? LayoutLib.modeName(root.output?.modes[root.output.current_mode]))
                        onActivated: index => root.change(root.selected, "mode", root.modes[index])
                    }

                    ThemeField {
                        visible: root.modes.length === 0
                        Accessible.name: "Resolution and refresh rate"
                        placeholderText: "1920x1080@60"
                        text: root.entry?.mode ?? ""
                        onEditingFinished: root.change(root.selected, "mode", text.trim() || null)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(8)

                    ColumnLayout {
                        Layout.preferredWidth: Theme.px(75)
                        spacing: Theme.px(4)

                        FieldLabel {
                            text: "Scale"
                        }
                        ThemeField {
                            Accessible.name: "Scale"
                            text: String(root.entry?.scale ?? root.output?.logical?.scale ?? 1)
                            validator: DoubleValidator {
                                bottom: 0.1
                                top: 10
                            }
                            onEditingFinished: if (acceptableInput)
                                root.change(root.selected, "scale", Number.fromLocaleString(Qt.locale(), text))
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.px(4)

                        FieldLabel {
                            text: "Rotation"
                        }
                        ThemeChoice {
                            Accessible.name: "Rotation"
                            readonly property var transforms: ["normal", "90", "180", "270", "flipped", "flipped-90", "flipped-180", "flipped-270"]
                            model: ["0°", "90°", "180°", "270°", "Mirrored", "Mirrored 90°", "Mirrored 180°", "Mirrored 270°"]
                            currentIndex: Math.max(0, transforms.indexOf(root.entry?.transform ?? root.output?.logical?.transform ?? "normal"))
                            onActivated: index => root.change(root.selected, "transform", transforms[index])
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(4)

                    FieldLabel {
                        text: "Position"
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.px(8)

                        FieldLabel {
                            text: "X"
                        }
                        ThemeField {
                            Accessible.name: "Horizontal position"
                            text: String(root.rect?.x ?? 0)
                            validator: IntValidator {}
                            onEditingFinished: if (acceptableInput && root.rect)
                                root.change(root.selected, "position", {
                                    x: Number(text),
                                    y: root.rect.y
                                })
                        }

                        FieldLabel {
                            text: "Y"
                        }
                        ThemeField {
                            Accessible.name: "Vertical position"
                            text: String(root.rect?.y ?? 0)
                            validator: IntValidator {}
                            onEditingFinished: if (acceptableInput && root.rect)
                                root.change(root.selected, "position", {
                                    x: root.rect.x,
                                    y: Number(text)
                                })
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.output?.vrr_supported ?? root.original != null

                    FieldLabel {
                        Layout.fillWidth: true
                        text: "Variable refresh rate"
                    }

                    Switch {
                        accessibleName: "Variable refresh rate"
                        checked: root.entry?.vrr ?? root.output?.vrr_enabled ?? false
                        onToggled: root.change(root.selected, "vrr", !checked)
                    }
                }
            }
        }
    }

    UiText {
        Layout.fillWidth: true
        visible: text !== "" && !root.status?.trial
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.settingsSmallSize
        color: Theme.warning
        text: root.stale ? "Displays changed while you were editing. Reset to use the current layout." : root.missingOutputs ? "Connect the displays in this layout before applying it. You can still save the profile." : root.monitors.length > 0 && !root.leavesOutputEnabled ? "Keep at least one display enabled to apply this layout." : root.overlapping.some(value => value) ? "Displays overlap. Move them apart before applying." : ""
    }

    GridLayout {
        id: actions
        Layout.fillWidth: true
        columns: root.width >= Theme.px(520) ? 5 : 2
        columnSpacing: Theme.px(8)
        rowSpacing: Theme.px(8)

        SettingsAction {
            text: "Reset"
            quiet: true
            enabled: root.dirty && !root.busy
            onClicked: root.original ? root.edit(root.original) : root.reset()
        }

        SettingsAction {
            text: "Preview"
            enabled: root.canApplyLayout
            onClicked: root.apply(true)
        }

        Item {
            visible: actions.columns > 2
            Layout.fillWidth: true
        }

        SettingsAction {
            text: "Save profile"
            enabled: root.canApply && root.monitors.length > 0 && (!root.original || root.dirty)
            onClicked: {
                if (root.original) {
                    root.save(root.original.name);
                } else {
                    root.namingProfile = !root.namingProfile;
                    if (root.namingProfile)
                        nameField.forceActiveFocus();
                }
            }
        }

        SettingsAction {
            text: "Apply layout"
            primary: true
            enabled: root.canApplyLayout && (root.dirty || root.original !== null)
            onClicked: root.apply(false)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: root.original !== null && !root.namingProfile
        spacing: Theme.px(8)

        SettingsAction {
            text: "Rename"
            quiet: true
            enabled: root.canApply
            onClicked: {
                root.namingProfile = true;
                root.confirmingDelete = false;
                nameField.text = root.original.name;
                nameField.forceActiveFocus();
                nameField.selectAll();
            }
        }

        SettingsAction {
            text: root.confirmingDelete ? "Confirm delete" : "Delete"
            quiet: true
            foreground: Theme.critical
            enabled: root.canApply
            onClicked: {
                if (root.confirmingDelete)
                    Services.Monitors.request({
                        type: "save_profile",
                        previous: root.original,
                        replacement: null
                    });
                else
                    root.confirmingDelete = true;
            }
        }

        SettingsAction {
            text: "Cancel"
            quiet: true
            visible: root.confirmingDelete
            onClicked: root.confirmingDelete = false
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: root.namingProfile
        spacing: Theme.px(8)

        ThemeField {
            id: nameField
            Accessible.name: "Profile name"
            placeholderText: "Profile name"
            onAccepted: if (saveName.enabled)
                root.save(text.trim())
        }

        SettingsAction {
            id: saveName
            text: root.original ? "Save name" : "Save profile"
            enabled: nameField.text.trim() !== "" && root.canApply
            onClicked: root.save(nameField.text.trim())
        }

        SettingsAction {
            text: "Cancel"
            quiet: true
            onClicked: root.namingProfile = false
        }
    }

    Rectangle {
        Layout.fillWidth: true
        visible: Services.Monitors.preview !== ""
        implicitHeight: previewColumn.implicitHeight + Theme.px(24)
        radius: Theme.px(10)
        color: Theme.tile
        border.color: Theme.groupBorder

        ColumnLayout {
            id: previewColumn
            x: Theme.px(12)
            y: Theme.px(12)
            width: parent.width - 2 * x
            spacing: Theme.px(5)

            UiText {
                text: "Planned changes"
                font.pixelSize: Theme.settingsTextSize
                font.weight: Font.DemiBold
            }

            UiText {
                Layout.fillWidth: true
                text: Services.Monitors.preview
                font.pixelSize: Theme.settingsSmallSize
                wrapMode: Text.WordWrap
            }
        }
    }

    component FieldLabel: UiText {
        font.pixelSize: Theme.settingsSmallSize
        color: Theme.textSecondary
    }

    component ThemeField: Controls.TextField {
        id: field

        Layout.fillWidth: true
        implicitHeight: Theme.px(34)
        leftPadding: Theme.px(10)
        rightPadding: leftPadding
        font.family: Theme.uiFontFamily
        font.pixelSize: Theme.settingsSmallSize
        color: Theme.text
        placeholderTextColor: Theme.textSecondary
        selectionColor: Theme.accent
        selectedTextColor: Theme.accentText
        background: Rectangle {
            radius: Theme.px(7)
            color: Theme.settingsBackground
            border.color: field.activeFocus ? Theme.accent : Theme.groupBorder
        }
    }

    component ThemeChoice: Controls.ComboBox {
        id: choice

        Layout.fillWidth: true
        implicitHeight: Theme.px(34)
        leftPadding: Theme.px(10)
        rightPadding: Theme.px(28)
        hoverEnabled: true
        font.family: Theme.uiFontFamily
        font.pixelSize: Theme.settingsSmallSize
        palette.base: Theme.settingsBackground
        palette.window: Theme.settingsBackground
        palette.text: Theme.text
        palette.button: Theme.settingsBackground
        palette.buttonText: Theme.text
        palette.highlight: Theme.accent
        palette.highlightedText: Theme.accentText

        background: Rectangle {
            radius: Theme.px(7)
            color: choice.hovered ? Theme.tile : Theme.settingsBackground
            border.color: choice.activeFocus || choice.down ? Theme.accent : Theme.groupBorder
        }

        indicator: Icon {
            x: choice.width - width - Theme.px(8)
            y: (choice.height - height) / 2
            name: "chevron-down"
            size: Theme.px(14)
            color: Theme.textSecondary
        }

        contentItem: UiText {
            text: choice.displayText || "Choose…"
            elide: Text.ElideRight
            font.pixelSize: Theme.settingsSmallSize
        }
    }
}
