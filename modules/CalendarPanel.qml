// Calendar dropdown from the clock: continuous Monday-first weeks (ISO numbers),
// range marking and the clocks for zones not shown in the bar.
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
    readonly property int todayKey: Calendar.dayKey(now.getFullYear(), now.getMonth(), now.getDate())
    readonly property int firstWeek: Calendar.weekStart(Calendar.dayKey(1900, 0, 1))
    readonly property int lastMonthWeek: Calendar.weekStart(Calendar.dayKey(2199, 11, 1))
    readonly property int visibleWeeks: 6
    readonly property real cellWidth: (panelWidth - 2 * Theme.panelPadding) / 8
    readonly property real topRow: (weekList.contentY - weekList.originY) / Theme.calendarWeekHeight
    readonly property var view: Calendar.visibleMonth(firstWeek, topRow, visibleWeeks)

    // Keep the endpoints as dates so the range survives scrolling.
    property var markStart: null
    property var markEnd: null
    readonly property int markFirst: markStart === null ? firstWeek - 1 : Math.min(markStart, markEnd)
    readonly property int markLast: markStart === null ? firstWeek - 1 : Math.max(markStart, markEnd)

    function showMonth(year, month) {
        const week = Calendar.weekStart(Calendar.dayKey(year, month, 1));
        const index = (Math.max(firstWeek, Math.min(week, lastMonthWeek)) - firstWeek) / 7;
        weekList.cancelFlick();
        weekList.positionViewAtIndex(index, ListView.Beginning);
    }

    function go(delta) {
        const month = Calendar.shiftMonth(view.year, view.month, delta);
        showMonth(month.year, month.month);
    }

    function goToday() {
        showMonth(now.getFullYear(), now.getMonth());
    }

    panelWidth: Theme.calendarWidth
    onVisibleChanged: {
        if (visible) {
            goToday();
            markStart = markEnd = null;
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
            text: Qt.locale().standaloneMonthName(root.view.month) + " " + root.view.year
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

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        MouseArea {
            Layout.fillWidth: true
            implicitHeight: Theme.calendarWeekHeight
            onClicked: root.markStart = root.markEnd = null

            Row {
                x: root.cellWidth

                Repeater {
                    model: Calendar.weekdayOrder(1)

                    Item {
                        id: heading

                        required property int modelData

                        width: root.cellWidth
                        height: Theme.calendarWeekHeight

                        UiText {
                            anchors.centerIn: parent
                            text: Qt.locale().dayName(heading.modelData, Locale.ShortFormat).slice(0, 2)
                            color: Theme.textSecondary
                            font.pixelSize: Theme.panelSmallSize
                            font.weight: Font.Bold
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: root.visibleWeeks * Theme.calendarWeekHeight

            ListView {
                id: weekList

                anchors.fill: parent
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                reuseItems: true
                model: (root.lastMonthWeek - root.firstWeek) / 7 + root.visibleWeeks

                delegate: Item {
                    id: week

                    required property int index
                    readonly property int monday: root.firstWeek + index * 7
                    readonly property int firstMarkedKey: Math.max(monday, root.markFirst)
                    readonly property int lastMarkedKey: Math.min(monday + 6, root.markLast)

                    width: weekList.width
                    height: Theme.calendarWeekHeight

                    // A single band behind the row avoids seams between cells.
                    Rectangle {
                        visible: week.firstMarkedKey <= week.lastMarkedKey
                        x: (week.firstMarkedKey - week.monday + 1.5) * root.cellWidth - height / 2
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, week.lastMarkedKey - week.firstMarkedKey) * root.cellWidth + height
                        height: Theme.calendarDayMarkerSize
                        radius: height / 2
                        color: Theme.accentSoft
                    }

                    Row {
                        Item {
                            width: root.cellWidth
                            height: week.height

                            UiText {
                                anchors.centerIn: parent
                                text: String(Calendar.isoWeek(week.monday))
                                tabular: true
                                font.pixelSize: Theme.panelSmallSize
                                color: Theme.textFaint
                            }
                        }

                        Repeater {
                            model: 7

                            Item {
                                id: cell

                                required property int index
                                readonly property int key: week.monday + index
                                readonly property date date: Calendar.dateFromKey(key)
                                readonly property bool inMonth: date.getUTCFullYear() === root.view.year && date.getUTCMonth() === root.view.month
                                readonly property bool today: inMonth && key === root.todayKey
                                readonly property bool marked: key >= week.firstMarkedKey && key <= week.lastMarkedKey

                                width: root.cellWidth
                                height: week.height

                                Rectangle {
                                    visible: cell.today || (cell.key === days.hoverKey && !cell.marked && !days.pressed)
                                    anchors.centerIn: parent
                                    width: cell.today && cell.marked ? Theme.calendarMarkedTodaySize : Theme.calendarDayMarkerSize
                                    height: width
                                    radius: width / 2
                                    color: cell.today ? Theme.accent : Theme.hover
                                }

                                UiText {
                                    anchors.centerIn: parent
                                    text: String(cell.date.getUTCDate())
                                    tabular: true
                                    font.pixelSize: Theme.panelTextSize
                                    font.weight: cell.today ? Font.Bold : Font.Normal
                                    color: cell.today ? Theme.accentText : !cell.inMonth ? Theme.textFaint : cell.index >= 5 ? Theme.textSecondary : Theme.text
                                }
                            }
                        }
                    }
                }
            }

            MouseArea {
                id: days

                readonly property var hoverKey: containsMouse ? keyAt(mouseX, mouseY) : null
                property bool wasSingle: false
                property bool moved: false

                anchors.fill: parent
                hoverEnabled: true

                function keyAt(x, y) {
                    const col = Math.floor(x / root.cellWidth);
                    if (col < 1 || col > 7 || y < 0 || y >= height)
                        return null;
                    const row = Math.floor(root.topRow + y / Theme.calendarWeekHeight);
                    return root.firstWeek + row * 7 + col - 1;
                }

                // Keep selecting the closest visible date when a drag leaves the grid.
                onPositionChanged: mouse => {
                    if (!pressed || root.markStart === null)
                        return;
                    const key = keyAt(Math.max(root.cellWidth, Math.min(mouse.x, width - 1)), Math.max(0, Math.min(mouse.y, height - 1)));
                    if (key !== root.markEnd) {
                        root.markEnd = key;
                        moved = true;
                    }
                }
                onPressed: mouse => {
                    const key = keyAt(mouse.x, mouse.y);
                    wasSingle = key !== null && root.markStart === key && root.markEnd === key;
                    moved = false;
                    root.markStart = root.markEnd = key;
                }
                onReleased: {
                    if (wasSingle && !moved)
                        root.markStart = root.markEnd = null;
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.glassBorder
    }

    // Every zone but the bar's; day and offset relative to the bar's zone
    // (fixed UTC offsets, see lib/tz.js).
    Repeater {
        model: Services.Time.clockZones.others

        RowLayout {
            id: zone

            required property var modelData
            readonly property var info: Tz.relative(root.now, Tz.offsetOf(modelData, root.now), Tz.offsetOf(Services.Time.barZone, root.now))

            Layout.preferredWidth: root.panelWidth - 2 * Theme.panelPadding

            ColumnLayout {
                spacing: 0

                UiText {
                    text: zone.modelData.city
                    font.pixelSize: Theme.panelTextSize
                    font.weight: Font.DemiBold
                }

                UiText {
                    text: zone.info.day + ", " + zone.info.offset + (zone.modelData.local ? " · " + Qt.formatDateTime(root.now, "t") : "")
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
