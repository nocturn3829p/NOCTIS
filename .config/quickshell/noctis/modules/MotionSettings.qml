pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../components"
import "../services"

Card {
    id: editor
    implicitHeight: content.implicitHeight + 28
    ColumnLayout {
        id: content
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 10
        LabelText {
            Layout.fillWidth: true
            text: N.tr("Movimento", "Motion")
            font.bold: true
            font.pixelSize: 17
        }
        GridLayout {
            Layout.fillWidth: true
            columns: editor.width < 330 ? 1 : 2
            columnSpacing: 6
            rowSpacing: 4
            Repeater {
                model: [["quick",N.tr("Rápido","Quick")],["smooth",N.tr("Suave","Smooth")],
                        ["reduced",N.tr("Reduzido","Reduced")],["off",N.tr("Sem efeitos","Off")],
                        ["custom",N.tr("Personalizado","Custom")]]
                Tile {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 0
                    selected: N.pace === modelData[0]
                    text: modelData[1]
                    onClicked: if (!selected) N.run("effects","preset",modelData[0])
                }
            }
        }
        LabelText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: N.c.muted
            font.pixelSize: N.compact
            text: N.p.game ? N.tr("O modo Gamer suspende os efeitos.","Gaming mode pauses effects.") :
                  N.ms === 0 ? N.tr("Transições instantâneas.","Instant transitions.") :
                  N.travel === 0 ? N.tr("Apenas opacidade · 90 ms","Opacity only · 90 ms") :
                  N.tr("Entrada dos painéis","Panel entrance") + " · " + N.ms + " ms"
        }
        Rectangle {
            id: track
            Layout.fillWidth: true
            implicitHeight: 42
            radius: 12
            color: N.c.base
            clip: true
            Rectangle {
                id: sample
                property real progress: 1
                x: N.travel > 0 ? 8 + (track.width - width - 16) * progress : (track.width - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                height: 24
                radius: 10
                color: N.c.accent
                opacity: .15 + .85 * progress
                NumberAnimation {
                    id: demo
                    target: sample
                    property: "progress"
                    from: 0
                    to: 1
                    duration: N.ms
                    easing.type: Easing.OutCubic
                }
            }
        }
        Tile {
            Layout.fillWidth: true
            filled: true
            enabled: N.ms > 0
            text: N.tr("Testar animação","Preview motion")
            onClicked: demo.restart()
        }
        Tile {
            Layout.fillWidth: true
            selected: N.gestures
            text: N.tr("Gestos no cabeçalho","Header gestures") + (selected ? "  ·  ON" : "  ·  OFF")
            onClicked: N.run("effects","gestures",selected ? "off" : "on")
        }
        LabelText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: N.compact
            color: N.c.muted
            text: N.tr("Arraste o título para baixo para fechar. Na central, arraste para a esquerda para ver notificações. Arraste para a direita para voltar.",
                       "Drag a title down to close. Swipe left from Control Center to see notifications and right to go back.")
        }
    }
}
