pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "../services"
import "../components"

Column {
    id: cal
    property date day: N.now
    property string key: Qt.formatDate(day, "yyyy-MM-dd")
    spacing: 4
    Row {
        Tile {
            symbol: "chevron_left"
            onClicked: cal.day = new Date(cal.day.getFullYear(), cal.day.getMonth() - 1, 1)
        }
        Tile {
            text: cal.day.toLocaleDateString(Qt.locale(N.p.language), "MMMM yyyy")
            onClicked: cal.day = new Date()
        }
        Tile {
            symbol: "chevron_right"
            onClicked: cal.day = new Date(cal.day.getFullYear(), cal.day.getMonth() + 1, 1)
        }
    }
    DayOfWeekRow {
        palette.windowText: N.c.muted
        palette.text: N.c.muted
        width: parent.width
        locale: Qt.locale(N.p.language)
    }
    MonthGrid {
        width: parent.width
        height: 192
        locale: Qt.locale(N.p.language)
        month: cal.day.getMonth()
        year: cal.day.getFullYear()
        onClicked: date => cal.day = date
        delegate: LabelText {
            required property var model
            text: model.day + (N.p.notes[Qt.formatDate(model.date, "yyyy-MM-dd")] ? "·" : "")
            horizontalAlignment: Text.AlignHCenter
            color: model.today ? N.c.accent : model.month === cal.day.getMonth() ? N.c.fg : N.c.muted
            font.bold: model.today
            font.underline: Qt.formatDate(model.date, "yyyy-MM-dd") === cal.key
        }
    }
    Field {
        width: parent.width
        placeholderText: "Evento  ·  " + cal.key
        text: N.p.notes[cal.key] || ""
        onAccepted: N.run("note", cal.key, text)
    }
}
