// Control center from the status button: tiles for Wi-Fi, Bluetooth, Do Not
// Disturb and light/dark; power mode; brightness and volume sliders with the
// output device and microphone; now playing; battery with a one-shot full
// charge; session actions (Restart and Shut down ask first). Wi-Fi,
// Bluetooth and the output device open sub-pages.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Widgets
import qs
import qs.components
import qs.services as Services
import "../lib/battery.js" as BatteryLib
import "../lib/iconpaths.js" as IconPaths

Dropdown {
    id: root

    // "main", "wifi", "bluetooth", "output"
    property string page: "main"
    // "", "reboot" or "poweroff" while asking.
    property string confirm: ""

    panelWidth: Theme.controlCenterWidth
    spacing: Theme.px(10)
    onVisibleChanged: {
        page = "main";
        confirm = "";
        if (visible) {
            Services.Wifi.refresh();
            Services.Audio.refreshSinks();
        }
    }

    Binding {
        target: Services.Wifi
        property: "watching"
        value: root.visible && root.page === "wifi"
    }

    component Section: Rectangle {
        default property alias content: sectionColumn.data

        Layout.fillWidth: true
        implicitHeight: sectionColumn.implicitHeight + 24
        radius: Theme.px(14)
        color: Theme.tile

        ColumnLayout {
            id: sectionColumn
            x: 12
            y: 12
            width: parent.width - 24
            spacing: Theme.px(10)
        }
    }

    component Title: UiText {
        font.pixelSize: Theme.panelTextSize
        font.weight: Font.DemiBold
    }

    component ListRow: MouseArea {
        id: listRow

        property string icon: ""
        property string label: ""
        property string detail: ""
        property bool checked: false
        property bool locked: false

        Layout.fillWidth: true
        implicitHeight: Theme.px(42)
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: Theme.px(10)
            color: listRow.pressed ? Theme.pressed : listRow.containsMouse ? Theme.hover : "transparent"
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(10)
            anchors.rightMargin: Theme.px(10)
            spacing: Theme.px(10)

            Icon {
                visible: listRow.icon !== ""
                name: listRow.icon
                size: Theme.px(18)
            }

            UiText {
                Layout.fillWidth: true
                text: listRow.label
                font.pixelSize: Theme.panelTextSize
                font.weight: listRow.checked ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }

            UiText {
                visible: text !== ""
                text: listRow.detail
                color: Theme.textSecondary
                font.pixelSize: Theme.panelSmallSize
            }

            Icon {
                visible: listRow.locked
                name: "lock"
                size: Theme.px(14)
                color: Theme.textSecondary
            }

            Icon {
                visible: listRow.checked
                name: "check"
                size: Theme.px(16)
                strokeWidth: 2.6
                color: Theme.accent
            }
        }
    }

    component ActionButton: MouseArea {
        id: action

        property string icon: ""
        property string label: ""
        property bool danger: false

        Layout.fillWidth: true
        implicitHeight: Theme.px(54)
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: Theme.px(12)
            color: action.danger ? Theme.critical : action.pressed ? Theme.pressed : action.containsMouse ? Theme.hover : Theme.tile
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Theme.px(3)

            Icon {
                visible: action.icon !== ""
                Layout.alignment: Qt.AlignHCenter
                name: action.icon
                size: Theme.px(18)
                color: action.danger ? "#ffffff" : Theme.text
            }

            UiText {
                visible: action.label !== ""
                Layout.alignment: Qt.AlignHCenter
                text: action.label
                color: action.danger ? "#ffffff" : Theme.text
                font.pixelSize: Theme.panelSmallSize
                font.weight: action.danger ? Font.DemiBold : Font.Normal
            }
        }
    }

    component PillButton: MouseArea {
        id: pill

        property string label: ""

        implicitWidth: pillText.implicitWidth + 24
        implicitHeight: Theme.px(28)
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: pill.pressed || pill.containsMouse ? Theme.pressed : Theme.hover
        }

        UiText {
            id: pillText
            anchors.centerIn: parent
            text: pill.label
            font.pixelSize: Theme.panelSmallSize
            font.weight: Font.Medium
        }
    }

    // ---- main page ----

    // Two tiles, then three compact ones of the same height.
    ColumnLayout {
        visible: root.page === "main"
        Layout.fillWidth: true
        spacing: Theme.px(10)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(10)

            Tile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                icon: Services.Network.state === "wifi" ? IconPaths.wifiIcon(Services.Network.signalStrength) : Services.Network.state === "ethernet" ? "ethernet" : "wifi-off"
                title: "Wi-Fi"
                subtitle: Services.Network.state === "wifi" ? Services.Network.essid : Services.Network.state === "ethernet" ? "Wired" : Services.Wifi.powered ? "Not connected" : "Off"
                on: Services.Wifi.powered || Services.Network.state === "wifi"
                chevron: true
                onToggled: Services.Wifi.setPowered(!Services.Wifi.powered)
                onClicked: root.page = "wifi"
            }

            // Loaders: with a feature off (Features.qml), its service is never
            // created (bindings in a hidden item would still create it).
            Loader {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                active: Features.bluetooth
                visible: active && Services.Bluetooth.available
                sourceComponent: Tile {
                    icon: "bluetooth"
                    title: "Bluetooth"
                    subtitle: !Services.Bluetooth.enabled ? "Off" : Services.Bluetooth.connected.length > 0 ? Services.Bluetooth.connected.map(d => d.name).join(", ") : "On"
                    on: Services.Bluetooth.enabled
                    chevron: true
                    onToggled: Services.Bluetooth.setEnabled(!Services.Bluetooth.enabled)
                    onClicked: root.page = "bluetooth"
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(10)

            Loader {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                active: Features.notifications
                visible: active
                sourceComponent: Tile {
                    compact: true
                    icon: "moon"
                    title: "DND"
                    subtitle: Services.Notifications.dnd ? "On" : "Off"
                    on: Services.Notifications.dnd
                    onToggled: Services.Notifications.dnd = !Services.Notifications.dnd
                    onClicked: Services.Notifications.dnd = !Services.Notifications.dnd
                }
            }

            Tile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                compact: true
                icon: "coffee"
                title: "Awake"
                subtitle: Services.KeepAwake.on ? (Services.KeepAwake.automatic ? "On (auto)" : "On") : "Off"
                on: Services.KeepAwake.on
                onToggled: Services.KeepAwake.toggle()
                onClicked: Services.KeepAwake.toggle()
            }

            Tile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                compact: true
                icon: "contrast"
                title: "Theme"
                subtitle: Theme.dark ? "Dark" : "Light"
                on: Theme.dark
                onToggled: Appearance.toggle()
                onClicked: Appearance.toggle()
            }
        }
    }

    Section {
        visible: root.page === "main"
        // Keep hover labels above the neighboring tiles in this popup.
        z: 1

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.panelGap
            Accessible.role: Accessible.Grouping
            Accessible.name: heading.text
            Keys.onEscapePressed: root.dismiss()

            Title {
                id: heading
                Layout.fillWidth: true
                text: "Performance"
            }

            Repeater {
                model: [
                    { key: "low-power", label: "Saver", icon: "leaf", tint: Theme.powerSaverColor },
                    { key: "balanced", label: "Balanced", icon: "gauge", tint: Theme.powerBalancedColor },
                    { key: "performance", label: "Performance", icon: "bolt", tint: Theme.powerPerformanceColor }
                ]

                Item {
                    id: profileOption

                    required property var modelData
                    readonly property bool selected: Services.PowerProfile.profile === modelData.key
                    readonly property string unavailable: !Services.PowerProfile.helperInstalled ? "Power helper required" : modelData.key === "performance" && UPower.onBattery ? "AC power required" : ""

                    implicitWidth: Theme.powerProfileButtonSize
                    implicitHeight: Theme.powerProfileButtonSize

                    HoverHandler {
                        id: profileHover
                        onHoveredChanged: tipDelay.elapsed = false
                    }

                    Controls.Button {
                        id: profileButton

                        anchors.fill: parent
                        enabled: profileOption.unavailable === ""
                        opacity: enabled ? 1 : 0.5
                        padding: 0
                        Accessible.role: Accessible.RadioButton
                        Accessible.name: profileOption.modelData.label
                        Accessible.description: profileOption.unavailable
                        Accessible.checkable: true
                        Accessible.checked: profileOption.selected
                        onClicked: Services.PowerProfile.setProfile(profileOption.modelData.key)

                        background: Rectangle {
                            radius: Theme.powerProfileButtonRadius
                            color: Qt.alpha(profileOption.modelData.tint, profileButton.down ? 0.36 : profileOption.selected ? 0.28 : profileHover.hovered ? 0.22 : 0.12)
                            border.color: profileButton.visualFocus ? Theme.text : profileOption.modelData.tint
                            border.width: profileOption.selected || profileButton.visualFocus ? 2 : 0
                        }

                        contentItem: Item {
                            Icon {
                                anchors.centerIn: parent
                                name: profileOption.modelData.icon
                                size: Theme.powerProfileIconSize
                                color: profileOption.modelData.tint
                            }
                        }
                    }

                    Timer {
                        id: tipDelay
                        property bool elapsed: false
                        interval: Theme.tooltipDelay
                        running: root.visible && profileHover.hovered && !elapsed
                        onTriggered: elapsed = true
                    }

                    Rectangle {
                        // Inline so the label can appear inside the grabbed dropdown.
                        anchors.right: parent.right
                        anchors.bottom: parent.top
                        anchors.bottomMargin: Theme.panelGap
                        width: tipLabel.implicitWidth + 2 * Theme.tooltipPaddingX
                        height: tipLabel.implicitHeight + 2 * Theme.tooltipPaddingY
                        radius: Theme.tooltipRadius
                        color: Qt.alpha(Theme.glassPanel, 1)
                        border.color: Theme.glassBorder
                        border.width: 1
                        visible: root.visible && profileHover.hovered && tipDelay.elapsed

                        UiText {
                            id: tipLabel
                            anchors.centerIn: parent
                            Accessible.ignored: true
                            text: profileOption.unavailable === "" ? profileOption.modelData.label : profileOption.modelData.label + " · " + profileOption.unavailable
                            font.pixelSize: Theme.panelSmallSize
                        }
                    }
                }
            }
        }
    }

    Section {
        visible: root.page === "main"

        Title {
            text: "Display"
        }

        Slider {
            Layout.fillWidth: true
            icon: "sun"
            accessibleName: "Display brightness"
            Accessible.description: Services.Backlight.lidClosed ? "Laptop lid is closed" : ""
            enabled: !Services.Backlight.lidClosed
            opacity: enabled ? 1 : 0.5
            value: Services.Backlight.percent
            onMoved: value => Services.Backlight.setPercent(value)
        }
    }

    Section {
        visible: root.page === "main" && Services.Audio.ready

        RowLayout {
            Layout.fillWidth: true

            Title {
                Layout.fillWidth: true
                text: "Sound"
            }

            MouseArea {
                id: outputButton
                implicitWidth: outputRow.implicitWidth + 12
                implicitHeight: Theme.px(24)
                hoverEnabled: true
                onClicked: {
                    Services.Audio.refreshSinks();
                    root.page = "output";
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.px(6)
                    color: outputButton.containsMouse ? Theme.hover : "transparent"
                }

                RowLayout {
                    id: outputRow
                    anchors.centerIn: parent
                    spacing: Theme.px(4)

                    UiText {
                        text: Services.Audio.sinks.find(s => s.isDefault)?.label ?? Services.Audio.description
                        color: Theme.textSecondary
                        font.pixelSize: Theme.panelSmallSize
                        elide: Text.ElideRight
                        Layout.maximumWidth: 220
                    }

                    Icon {
                        name: "chevron-right"
                        size: Theme.px(13)
                        color: Theme.textSecondary
                    }
                }
            }
        }

        Slider {
            Layout.fillWidth: true
            icon: IconPaths.volumeIcon(Services.Audio.volume, Services.Audio.muted)
            value: Services.Audio.muted ? 0 : Services.Audio.volume
            onMoved: value => {
                if (Services.Audio.muted)
                    Services.Audio.setMuted(false);
                Services.Audio.setVolume(Math.round(value));
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: Services.Audio.sourceReady
            spacing: Theme.px(10)

            Icon {
                name: Services.Audio.sourceMuted ? "mic-off" : "mic"
                size: Theme.px(18)
                color: Services.Audio.sourceMuted ? Theme.textSecondary : Theme.text
            }

            UiText {
                Layout.fillWidth: true
                text: "Microphone"
                font.pixelSize: Theme.panelTextSize
            }

            Switch {
                checked: !Services.Audio.sourceMuted
                onToggled: Services.Audio.setSourceMuted(!Services.Audio.sourceMuted)
            }
        }
    }

    // Now playing (MPRIS), only while a player has something.
    Section {
        id: media

        readonly property var player: Services.Media.player

        visible: root.page === "main" && player !== null

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(12)

            ClippingRectangle {
                implicitWidth: Theme.px(48)
                implicitHeight: Theme.px(48)
                radius: Theme.px(8)
                color: Theme.hover

                Image {
                    id: art

                    anchors.fill: parent
                    visible: status === Image.Ready
                    source: Services.Media.artUrl
                    sourceSize.width: 96
                    sourceSize.height: 96
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }

                Icon {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    name: "media"
                    size: Theme.px(20)
                    color: Theme.textSecondary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                UiText {
                    Layout.fillWidth: true
                    text: media.player?.trackTitle || media.player?.identity || ""
                    font.pixelSize: Theme.panelTextSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                UiText {
                    Layout.fillWidth: true
                    text: [media.player?.trackArtist ?? "", media.player?.identity ?? ""].filter(t => t !== "").join(" · ")
                    color: Theme.textSecondary
                    font.pixelSize: Theme.panelSmallSize
                    elide: Text.ElideRight
                }
            }

            Repeater {
                model: [
                    { icon: "previous", enabled: media.player?.canGoPrevious ?? false, act: () => media.player.previous() },
                    { icon: media.player?.isPlaying ? "pause" : "play", enabled: media.player?.canTogglePlaying ?? false, act: () => media.player.togglePlaying() },
                    { icon: "next", enabled: media.player?.canGoNext ?? false, act: () => media.player.next() }
                ]

                MouseArea {
                    id: control

                    required property var modelData

                    implicitWidth: Theme.px(30)
                    implicitHeight: Theme.px(30)
                    enabled: modelData.enabled
                    hoverEnabled: true
                    onClicked: modelData.act()

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.px(15)
                        color: control.containsMouse ? Theme.hover : "transparent"
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: control.modelData.icon
                        size: Theme.px(16)
                        color: control.enabled ? Theme.text : Theme.textFaint
                    }
                }
            }
        }
    }

    Section {
        visible: root.page === "main" && Services.Battery.ready

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(12)

            BatteryIcon {
                size: Theme.px(14)
                level: Services.Battery.capacity
                pluggedIn: !Services.Battery.onBattery
                charging: Services.Battery.charging
            }

            Title {
                Layout.fillWidth: true
                text: Services.Battery.capacity + "%"
            }

            // Rightmost on battery; before the full-charge button on AC.
            UiText {
                visible: text !== ""
                text: BatteryLib.timeLine({ status: Services.Battery.status, seconds: Services.Battery.seconds })
                color: Theme.textSecondary
                font.pixelSize: Theme.panelSmallSize
            }

            // One-shot full charge on AC; the limit returns on unplug.
            PillButton {
                visible: Services.PowerProfile.helperInstalled && !UPower.onBattery
                label: Services.Battery.fullCharging ? "Keep limit" : "Charge to 100%"
                onClicked: Services.Battery.fullCharging ? Services.Battery.restoreLimit() : Services.Battery.fullCharge()
            }
        }

        UiText {
            Layout.fillWidth: true
            visible: Services.PowerProfile.helperInstalled && Services.Battery.fullCharging
            text: "Charging to 100% until AC is unplugged."
            color: Theme.textSecondary
            font.pixelSize: Theme.panelSmallSize
            wrapMode: Text.Wrap
        }
    }

    RowLayout {
        visible: root.page === "main" && root.confirm === ""
        Layout.fillWidth: true
        spacing: Theme.px(8)

        ActionButton {
            Layout.fillWidth: false
            implicitWidth: implicitHeight
            icon: "settings"
            onClicked: {
                root.dismiss();
                Services.Settings.open = true;
            }
        }

        ActionButton {
            icon: "lock"
            label: "Lock"
            onClicked: {
                root.dismiss();
                Services.Session.lock();
            }
        }

        ActionButton {
            icon: "moon"
            label: "Sleep"
            onClicked: {
                root.dismiss();
                Services.Session.suspend();
            }
        }

        ActionButton {
            icon: "restart"
            label: "Restart"
            onClicked: root.confirm = "reboot"
        }

        ActionButton {
            icon: "power"
            label: "Shut down"
            onClicked: root.confirm = "poweroff"
        }
    }

    // Restart and Shut down: confirm first.
    RowLayout {
        visible: root.page === "main" && root.confirm !== ""
        Layout.fillWidth: true
        spacing: Theme.px(8)

        UiText {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.px(4)
            text: root.confirm === "reboot" ? "Restart now?" : "Shut down now?"
            font.pixelSize: Theme.panelTextSize
            font.weight: Font.DemiBold
        }

        ActionButton {
            Layout.fillWidth: false
            Layout.preferredWidth: Theme.px(100)
            implicitHeight: Theme.px(40)
            label: "Cancel"
            onClicked: root.confirm = ""
        }

        ActionButton {
            Layout.fillWidth: false
            Layout.preferredWidth: Theme.px(110)
            implicitHeight: Theme.px(40)
            danger: true
            label: root.confirm === "reboot" ? "Restart" : "Shut down"
            onClicked: {
                const what = root.confirm;
                root.dismiss();
                if (what === "reboot")
                    Services.Session.reboot();
                else
                    Services.Session.poweroff();
            }
        }
    }

    // ---- Wi-Fi page ----

    PageHeader {
        visible: root.page === "wifi"
        title: "Wi-Fi"
        onBack: root.page = "main"

        Switch {
            checked: Services.Wifi.powered
            onToggled: Services.Wifi.setPowered(!Services.Wifi.powered)
        }
    }

    ColumnLayout {
        visible: root.page === "wifi"
        Layout.fillWidth: true
        spacing: Theme.px(2)

        UiText {
            Layout.leftMargin: Theme.px(4)
            visible: Services.Wifi.powered && Services.Wifi.networks.length === 0
            text: Services.Wifi.scanning ? "Searching…" : "No networks"
            color: Theme.textSecondary
            font.pixelSize: Theme.panelSmallSize
        }

        Repeater {
            model: Services.Wifi.powered ? Services.Wifi.networks : []

            ListRow {
                required property var modelData

                icon: IconPaths.wifiIcon(modelData.signal)
                label: modelData.name
                detail: Services.Wifi.connecting === modelData.path ? "Connecting…" : modelData.known && !modelData.connected ? "Known" : ""
                locked: modelData.secured
                checked: modelData.connected
                onClicked: Services.Wifi.connect(modelData)
            }
        }
    }

    ListRow {
        visible: root.page === "wifi"
        label: "Wi-Fi Settings…"
        onClicked: {
            root.dismiss();
            Quickshell.execDetached(["iwgtk"]);
        }
    }

    // ---- Bluetooth page (a Loader: see the Bluetooth tile) ----

    Loader {
        Layout.fillWidth: true
        active: Features.bluetooth && root.page === "bluetooth"
        visible: active

        sourceComponent: ColumnLayout {
            spacing: Theme.px(10)

            PageHeader {
                title: "Bluetooth"
                onBack: {
                    Services.Bluetooth.setScanning(false);
                    root.page = "main";
                }

                Switch {
                    checked: Services.Bluetooth.enabled
                    onToggled: Services.Bluetooth.setEnabled(!Services.Bluetooth.enabled)
                }
            }

            BluetoothDevices {
                visible: Services.Bluetooth.enabled
                Layout.fillWidth: true
            }

            ListRow {
                label: "Bluetooth Settings…"
                onClicked: {
                    root.dismiss();
                    Quickshell.execDetached(["blueman-manager"]);
                }
            }
        }
    }

    // ---- sound output page ----

    PageHeader {
        visible: root.page === "output"
        title: "Sound Output"
        onBack: root.page = "main"
    }

    ColumnLayout {
        visible: root.page === "output"
        Layout.fillWidth: true
        spacing: Theme.px(2)

        Repeater {
            model: Services.Audio.sinks

            ListRow {
                required property var modelData

                label: modelData.label
                checked: modelData.isDefault
                onClicked: {
                    Services.Audio.setDefaultSink(modelData.name);
                    Services.Audio.refreshSinks();
                    root.page = "main";
                }
            }
        }
    }

    ListRow {
        visible: root.page === "output"
        label: "Sound Settings…"
        onClicked: {
            root.dismiss();
            Quickshell.execDetached(["pavucontrol"]);
        }
    }
}
