pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services

BarButton {
    id: root

    readonly property var result: Services.InternetIp.result
    readonly property string flag: result?.flag ?? ""
    readonly property string countryName: Services.InternetIp.countryName
    readonly property string error: Services.InternetIp.unavailable ? "Internet IP backend is unavailable. Build it with make build-internet-ip." : result?.error ?? ""
    readonly property string status: error || (result?.ip ? "Public IPv4 available" : "Checking public IPv4…")

    padding: Theme.px(8)
    open: panel.visible
    accessibleName: "Internet IP"
    Accessible.description: countryName || status
    onClicked: Menus.toggle(panel)
    Component.onDestruction: panel.dismiss()

    Icon {
        visible: root.flag === ""
        name: root.error ? "alert-triangle" : "globe"
        size: Theme.barValueIconSize
        color: root.error ? Theme.critical : Theme.textSecondary
    }

    UiText {
        visible: root.flag !== ""
        text: root.flag
        font.pixelSize: Theme.barValueIconSize
    }

    Dropdown {
        id: panel

        anchorItem: root
        panelWidth: Theme.internetIpPanelWidth

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(10)

            UiText {
                Layout.fillWidth: true
                text: "Public IPv4"
                font.pixelSize: Theme.panelTextSize
                font.weight: Font.DemiBold
            }

            UiText {
                visible: !!root.result?.ip
                text: root.result?.ip ?? ""
                font.pixelSize: Theme.panelSmallSize
                color: Theme.textSecondary
                tabular: true
            }
        }

        UiText {
            Layout.fillWidth: true
            visible: root.countryName !== ""
            text: root.flag + " " + root.countryName
            font.pixelSize: Theme.panelSmallSize
            color: Theme.textSecondary
            wrapMode: Text.WordWrap
        }

        Item {
            id: divider

            // The button fits in the spacing around the divider.
            Layout.fillWidth: true
            implicitHeight: 1

            Rectangle {
                width: parent.width - refreshButton.width - Theme.internetIpRefreshGap
                height: parent.height
                color: Theme.divider
            }
        }

        // Use the overlay so the full button receives clicks outside the line.
        overlay: Controls.Button {
            id: refreshButton

            x: divider.x + divider.width - width + Theme.panelPadding
            y: divider.y + (divider.height - height) / 2 + Theme.panelPadding
            width: Theme.internetIpRefreshSize
            height: width
            padding: 0
            enabled: Services.InternetIp.canRefresh
            hoverEnabled: true
            Accessible.name: "Refresh public IP"
            Accessible.description: Services.InternetIp.checking ? "Checking public IPv4" : ""
            onClicked: Services.InternetIp.refresh()

            background: Rectangle {
                radius: height / 2
                color: refreshButton.down ? Theme.pressed : refreshButton.hovered || refreshButton.visualFocus ? Theme.hover : Theme.tile
            }

            contentItem: Item {
                Icon {
                    anchors.centerIn: parent
                    name: "restart"
                    size: Theme.menuIconSize
                    color: refreshButton.enabled ? Theme.text : Theme.textSecondary
                    opacity: refreshButton.enabled ? 1 : 0.5
                }
            }
        }

        UiText {
            Layout.fillWidth: true
            visible: !root.result?.ip
            text: root.status
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.panelSmallSize
            color: root.error ? Theme.critical : Theme.textSecondary
        }

        RowLayout {
            Layout.fillWidth: true
            visible: !!root.result
            spacing: Theme.px(10)

            UiText {
                Layout.fillWidth: true
                text: root.result?.server || "Last check"
                font.pixelSize: Theme.panelSmallSize
                color: Theme.textSecondary
                elide: Text.ElideRight
            }

            UiText {
                text: root.result ? Qt.formatTime(new Date(root.result.checkedAt), "HH:mm:ss") : ""
                font.pixelSize: Theme.panelSmallSize
                color: Theme.textSecondary
                tabular: true
            }
        }

        Repeater {
            model: root.result?.ip ? [
                {
                    label: "DNS",
                    value: root.result.dns
                },
                {
                    label: "TCP connect",
                    value: root.result.tcp
                },
                {
                    label: "TLS handshake",
                    value: root.result.tls
                },
                {
                    label: "HTTP",
                    value: root.result.http
                },
                {
                    label: "Total",
                    value: root.result.total
                }
            ] : []

            RowLayout {
                id: timingRow

                required property var modelData

                Layout.fillWidth: true

                UiText {
                    Layout.fillWidth: true
                    text: timingRow.modelData.label
                    font.pixelSize: Theme.panelSmallSize
                    color: Theme.textSecondary
                }

                UiText {
                    text: timingRow.modelData.value == null ? "—" : timingRow.modelData.value.toFixed(1) + " ms"
                    font.pixelSize: Theme.panelSmallSize
                    tabular: true
                }
            }
        }
    }

    Tooltip {
        target: root
        hovered: root.containsMouse

        TooltipText {
            text: root.error ? "Internet IP check failed" : root.countryName || "Internet IP"
        }
    }
}
