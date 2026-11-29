pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services

BarButton {
    id: root

    readonly property var result: Services.InternetIp.result
    readonly property string flag: result?.flag ?? ""
    readonly property string error: Services.InternetIp.unavailable ? "Internet IP backend is unavailable. Build it with make build-internet-ip." : result?.error ?? ""
    readonly property string status: error || (result?.ip ? "Public IPv4 available" : "Checking public IPv4…")

    padding: 8
    open: panel.visible
    accessibleName: "Internet IP"
    Accessible.description: status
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

        UiText {
            Layout.fillWidth: true
            text: "Public IPv4"
            font.pixelSize: Theme.panelTextSize
            font.weight: Font.DemiBold
        }

        UiText {
            Layout.fillWidth: true
            text: root.result?.ip ?? root.status
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.error ? Theme.critical : Theme.text
            tabular: true
        }

        UiText {
            Layout.fillWidth: true
            visible: !!root.result?.ip
            text: root.result?.server ?? ""
            textFormat: Text.PlainText
            color: Theme.textSecondary
            elide: Text.ElideRight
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
                    color: Theme.textSecondary
                }

                UiText {
                    text: timingRow.modelData.value == null ? "—" : timingRow.modelData.value.toFixed(1) + " ms"
                    tabular: true
                }
            }
        }
    }

    Tooltip {
        target: root
        hovered: root.containsMouse

        TooltipText {
            text: root.error ? "Internet IP check failed" : "Internet IP"
        }
    }
}
