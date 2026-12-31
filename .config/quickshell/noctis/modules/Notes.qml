pragma ComponentBehavior: Bound
import QtQuick
import "../services"
import "../components"

Column {
    id: box
    spacing: 5
    property var tasks: N.p.notes.tasks || []
    property int tick: 0
    property double start: N.p.notes.start || 0
    Timer {
        interval: 1000
        running: box.start > 0
        repeat: true
        onTriggered: box.tick++
    }
    Field {
        width: parent.width
        placeholderText: N.tr("Nota rápida   ↵", "Note   ↵")
        text: N.p.notes.memo || ""
        onAccepted: N.run("note", "memo", text)
    }
    Repeater {
        model: box.tasks
        Tile {
            required property string modelData
            required property int index
            width: box.width
            text: "○   " + modelData
            hint: "Concluir"
            onClicked: {
                let a = box.tasks.slice();
                a.splice(index, 1);
                N.run("note", "tasks", JSON.stringify(a));
            }
        }
    }
    Field {
        width: parent.width
        placeholderText: N.tr("Adicionar tarefa   ↵", "New task   ↵")
        onAccepted: if (text) {
            N.run("note", "tasks", JSON.stringify(box.tasks.concat(text)));
            clear();
        }
    }
    Flow {
        width: parent.width
        Tile {
            text: "Pomodoro"
            onClicked: N.run("alarm", "25")
        }
        Tile {
            text: box.start ? "Parar  " + (Math.floor((Date.now() - box.start) / 1000) + box.tick * 0) + " s" : "Cronômetro"
            onClicked: N.run("note", "start", box.start ? 0 : Date.now())
        }
        Field {
            width: 140
            placeholderText: "min ou HH:mm"
            onAccepted: N.run("alarm", text)
        }
        Tile {
            visible: !!N.p.notes.alarm
            text: "Cancelar " + Qt.formatTime(new Date((N.p.notes.alarm || 0) * 1000), "HH:mm")
            onClicked: N.run("alarm", "0")
        }
    }
}
