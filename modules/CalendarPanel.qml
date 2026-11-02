// Calendar dropdown from the clock: month grid (Monday first, ISO weeks),
// previous / Today / next, then local, Moscow and Shanghai times.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.components
import qs.services as Services
import "../lib/calendar.js" as Calendar
import "../lib/tz.js" as Tz

Dropdown {
    id: root

    readonly property date now: Services.Time.now
    property int viewYear: now.getFullYear()
    property int viewMonth: now.getMonth()
    readonly property bool showingToday: viewYear === now.getFullYear() && viewMonth === now.getMonth()
    readonly property var cells: {
        const out = [{ text: "", kind: "corner" }];
        for (const dow of Calendar.weekdayOrder(1))
            out.push({ text: Qt.locale().dayName(dow, Locale.ShortFormat).slice(0, 2), kind: "weekday" });
        for (const row of Calendar.monthRows(viewYear, viewMonth, 1)) {
            out.push({ text: String(Calendar.isoWeek(row.weekDate)), kind: "week" });
            row.days.forEach((day, i) => {
                const today = showingToday && day === now.getDate();
                out.push({ text: day ? String(day) : "", kind: today ? "today" : i >= 5 ? "weekend" : "day" });
            });
        }
        return out;
    }

    function go(delta) {
        const m = Calendar.shiftMonth(viewYear, viewMonth, delta);
        viewYear = m.year;
        viewMonth = m.month;
    }

    function goToday() {
        viewYear = now.getFullYear();
        viewMonth = now.getMonth();
    }

    panelWidth: Theme.calendarWidth
    onVisibleChanged: {
        if (visible)
            goToday();
    }

    component NavButton: MouseArea {
        id: nav

        property alias icon: navIcon.name
        property alias label: navLabel.text

        implicitWidth: navLabel.text !== "" ? navLabel.implicitWidth + 20 : 30
        implicitHeight: 30
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: nav.pressed ? Theme.pressed : nav.containsMouse ? Theme.hover : Theme.tile
        }

        Icon {
            id: navIcon
            visible: name !== ""
            anchors.centerIn: parent
            size: 16
            strokeWidth: 2.4
        }

        UiText {
            id: navLabel
            visible: text !== ""
            anchors.centerIn: parent
            font.pixelSize: Theme.panelSmallSize
            font.weight: Font.DemiBold
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        UiText {
            Layout.fillWidth: true
            text: Qt.locale().standaloneMonthName(root.viewMonth) + " " + root.viewYear
            font.pixelSize: Theme.panelTitleSize
            font.weight: Font.Bold
        }

        NavButton {
            icon: "chevron-left"
            onClicked: root.go(-1)
        }

        NavButton {
            label: "Today"
            onClicked: root.goToday()
        }

        NavButton {
            icon: "chevron-right"
            onClicked: root.go(1)
        }
    }

    Grid {
        Layout.fillWidth: true
        columns: 8
        rowSpacing: 2

        Repeater {
            model: root.cells

            Item {
                id: cell

                required property var modelData

                width: (root.panelWidth - 2 * Theme.panelPadding) / 8
                height: 34

                Rectangle {
                    visible: cell.modelData.kind === "today"
                    anchors.centerIn: parent
                    width: 32
                    height: 32
                    radius: 16
                    color: Theme.accent
                }

                UiText {
                    anchors.centerIn: parent
                    text: cell.modelData.text
                    tabular: true
                    font.pixelSize: cell.modelData.kind === "week" || cell.modelData.kind === "weekday" ? Theme.panelSmallSize : Theme.panelTextSize
                    font.weight: cell.modelData.kind === "today" || cell.modelData.kind === "weekday" ? Font.Bold : Font.Normal
                    color: cell.modelData.kind === "today" ? Theme.accentText : cell.modelData.kind === "week" ? Theme.textFaint : cell.modelData.kind === "weekday" || cell.modelData.kind === "weekend" ? Theme.textSecondary : Theme.text
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.glassBorder
    }

    // Local time and the other zones (fixed UTC offsets, see lib/tz.js).
    Repeater {
        model: [{ city: "Local", offsetMinutes: -root.now.getTimezoneOffset(), local: true }].concat(Services.Time.zones)

        RowLayout {
            id: zone

            required property var modelData
            readonly property var info: Tz.relative(root.now, modelData.offsetMinutes, -root.now.getTimezoneOffset())

            Layout.preferredWidth: root.panelWidth - 2 * Theme.panelPadding

            ColumnLayout {
                spacing: 0

                UiText {
                    text: zone.modelData.city
                    font.pixelSize: Theme.panelTextSize
                    font.weight: Font.DemiBold
                }

                UiText {
                    text: zone.modelData.local ? zone.info.day + ", " + Qt.formatDateTime(root.now, "t") : zone.info.day + ", " + zone.info.offset
                    color: Theme.textSecondary
                    font.pixelSize: Theme.panelSmallSize
                }
            }

            Item {
                Layout.fillWidth: true
            }

            UiText {
                text: Qt.formatDateTime(zone.modelData.local ? root.now : Tz.inZone(root.now, zone.modelData.offsetMinutes), "HH:mm")
                font.pixelSize: 24
                font.weight: Font.Medium
                tabular: true
            }
        }
    }

    MouseArea {
        Layout.fillWidth: true
        implicitHeight: 34
        hoverEnabled: true
        onClicked: {
            root.dismiss();
            Quickshell.execDetached(["gnome-calendar"]);
        }

        Rectangle {
            anchors.fill: parent
            radius: 10
            color: parent.pressed ? Theme.pressed : parent.containsMouse ? Theme.hover : Theme.tile
        }

        UiText {
            anchors.centerIn: parent
            text: "Open Calendar"
            font.pixelSize: Theme.panelSmallSize + 1
            font.weight: Font.Medium
        }
    }
}
