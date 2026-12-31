import QtQuick
import QtQuick.Controls
import "../services"

ComboBox {
    id: box
    implicitHeight: 40
    implicitWidth: 165
    palette.window: N.c.high
    palette.text: N.c.fg
    palette.buttonText: N.c.fg
    palette.highlight: N.c.accent
    palette.highlightedText: N.c.bg
    background: Rectangle {
        radius: 13
        color: N.c.high
        border.color: box.activeFocus ? N.c.blue : N.c.edge
    }
    contentItem: LabelText {
        leftPadding: 8
        rightPadding: 26
        text: box.displayText || "—"
    }
    indicator: LabelText {
        x: box.width - 26
        y: (box.height - height) / 2
        font.family: "Material Symbols Rounded"
        font.pixelSize: 20
        text: "expand_more"
        color: N.c.accent
    }
}
