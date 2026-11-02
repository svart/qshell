// Calendar dropdown from the clock: month grid (Monday first, ISO weeks),
// previous / Today / next, then local, Moscow and Shanghai times.
// Click or drag over days to mark a range for planning (cleared on reopen,
// by a click on a blank cell, or a click on the single marked day).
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
        const out = [
            {
                text: "",
                kind: "corner"
            }
        ];
        for (const dow of Calendar.weekdayOrder(1))
            out.push({
                text: Qt.locale().dayName(dow, Locale.ShortFormat).slice(0, 2),
                kind: "weekday"
            });
        for (const row of Calendar.monthRows(viewYear, viewMonth, 1)) {
            out.push({
                text: String(Calendar.isoWeek(row.weekDate)),
                kind: "week"
            });
            row.days.forEach((day, i) => {
                const today = showingToday && day === now.getDate();
                out.push({
                    text: day ? String(day) : "",
                    kind: !day ? "blank" : today ? "today" : i >= 5 ? "weekend" : "day",
                    key: day ? Calendar.dayKey(viewYear, viewMonth, day) : -1
                });
            });
        }
        return out;
    }

    // Marked days: Calendar.dayKey of where the drag started and where it is
    // now; -1 = none. Kept as dates, so they survive month navigation.
    property int markStart: -1
    property int markEnd: -1
    readonly property int markFirst: Math.min(markStart, markEnd)
    readonly property int markLast: Math.max(markStart, markEnd)
    readonly property var markBands: Calendar.rangeSegments(Calendar.monthRows(viewYear, viewMonth, 1).map(row => row.days.map(day => day ? Calendar.dayKey(viewYear, viewMonth, day) : -1)), markFirst, markLast)
    readonly property real cellWidth: (panelWidth - 2 * Theme.panelPadding) / 8
    readonly property int cellHeight: 34
    readonly property int rowSpacing: 2

    function keyAt(x, y) {
        const i = Calendar.cellIndexAt(x, y, cellWidth, cellHeight + rowSpacing, 8, cells.length);
        return i < 0 || cells[i].key === undefined ? -1 : cells[i].key;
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
        if (visible) {
            goToday();
            markStart = markEnd = -1;
        }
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

    MouseArea {
        id: days

        property int hoverKey: -1
        property bool wasSingle: false
        property bool moved: false

        Layout.fillWidth: true
        implicitHeight: grid.implicitHeight
        hoverEnabled: true
        preventStealing: true

        // Past the grid edge the drag sticks to the nearest row or Monday.
        onPositionChanged: mouse => {
            hoverKey = root.keyAt(mouse.x, mouse.y);
            if (!pressed || root.markStart < 0)
                return;
            const k = root.keyAt(Math.max(root.cellWidth, Math.min(mouse.x, width - 1)), Math.max(0, Math.min(mouse.y, height - 1)));
            if (k >= 0 && k !== root.markEnd) {
                root.markEnd = k;
                moved = true;
            }
        }
        onExited: hoverKey = -1
        onPressed: mouse => {
            const k = root.keyAt(mouse.x, mouse.y);
            wasSingle = k >= 0 && root.markStart === k && root.markEnd === k;
            moved = false;
            root.markStart = root.markEnd = k;
        }
        onReleased: {
            if (wasSingle && !moved)
                root.markStart = root.markEnd = -1;
        }

        // Marked range: one band per row behind the days (per-cell pieces
        // show seams at fractional cell widths). Grid row 0 is the weekdays,
        // column 0 the week numbers.
        Repeater {
            model: root.markBands

            Rectangle {
                required property var modelData

                x: (modelData.from + 1.5) * root.cellWidth - height / 2
                y: (modelData.row + 1) * (root.cellHeight + root.rowSpacing) + (root.cellHeight - height) / 2
                width: (modelData.to - modelData.from) * root.cellWidth + height
                height: 32
                radius: height / 2
                color: Theme.accentSoft
            }
        }

        Grid {
            id: grid

            width: parent.width
            columns: 8
            rowSpacing: root.rowSpacing

            Repeater {
                model: root.cells

                Item {
                    id: cell

                    required property var modelData
                    readonly property int key: modelData.key === undefined ? -1 : modelData.key
                    readonly property bool marked: key >= 0 && key >= root.markFirst && key <= root.markLast

                    width: root.cellWidth
                    height: root.cellHeight

                    Rectangle {
                        visible: cell.key >= 0 && cell.key === days.hoverKey && !cell.marked && !days.pressed && cell.modelData.kind !== "today"
                        anchors.centerIn: parent
                        width: 32
                        height: 32
                        radius: 16
                        color: Theme.hover
                    }

                    // Today stays a filled accent circle; inside the band it
                    // shrinks so the band shows around it.
                    Rectangle {
                        visible: cell.modelData.kind === "today"
                        anchors.centerIn: parent
                        width: cell.marked ? 26 : 32
                        height: width
                        radius: width / 2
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
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.glassBorder
    }

    // Local time and the other zones (fixed UTC offsets, see lib/tz.js).
    Repeater {
        model: [
            {
                city: "Local",
                offsetMinutes: -root.now.getTimezoneOffset(),
                local: true
            }
        ].concat(Services.Time.zones)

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
