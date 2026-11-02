pragma ComponentBehavior: Bound
// Month calendar like waybar's clock tooltip: month header, weekday names,
// week numbers (%W) on the left, today highlighted. Weeks start on the
// locale's first day, as in waybar.
import QtQuick
import qs
import "../lib/calendar.js" as Calendar

Column {
    id: root

    required property date today

    readonly property int firstDow: Qt.locale().firstDayOfWeek
    readonly property real pixelSize: Theme.fontPixelSize * Theme.bigScale
    // Flat list for the 8-column grid: header row, then week number + 7 days per row.
    readonly property var cells: {
        const out = [{ text: "" }];
        for (const dow of Calendar.weekdayOrder(firstDow))
            out.push({ text: Qt.locale().dayName(dow, Locale.ShortFormat).slice(0, 2), kind: "weekday" });
        for (const row of Calendar.monthRows(today.getFullYear(), today.getMonth(), firstDow)) {
            out.push({ text: String(Calendar.weekNumberMonday(row.weekDate)).padStart(2, "0"), kind: "week" });
            for (const day of row.days)
                out.push({ text: day ? String(day) : "", kind: day === today.getDate() ? "today" : "day" });
        }
        return out;
    }

    component Cell: ThemedText {
        font.pixelSize: root.pixelSize
    }

    TextMetrics {
        id: twoChars
        font.family: Theme.fontFamily
        font.pixelSize: root.pixelSize
        text: "00"
    }

    TextMetrics {
        id: oneChar
        font.family: Theme.fontFamily
        font.pixelSize: root.pixelSize
        text: "0"
    }

    Cell {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: Qt.formatDate(root.today, "MMMM yyyy")
    }

    Grid {
        columns: 8
        columnSpacing: oneChar.advanceWidth

        Repeater {
            model: root.cells

            Cell {
                required property var modelData

                width: twoChars.advanceWidth
                horizontalAlignment: Text.AlignRight
                text: modelData.text
                font.bold: modelData.kind !== "day"
                font.underline: modelData.kind === "today"
                color: modelData.kind === "today" ? Theme.calendarToday
                     : modelData.kind === "weekday" ? Theme.calendarWeekdays
                     : modelData.kind === "week" ? Theme.calendarWeeks
                     : Theme.foreground
            }
        }
    }
}
