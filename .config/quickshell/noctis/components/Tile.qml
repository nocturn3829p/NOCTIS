import QtQuick
import QtQuick.Controls
import "../services"

Button {
    id: b
    property bool selected: false
    property string hint: ""
    property string symbol: ""
    property bool danger: false
    property bool filled: false
    implicitHeight: 32
    padding: 4
    scale: down && N.travel > 0 ? .96 : 1
    Behavior on scale {
        NumberAnimation {
            duration: Math.min(N.travel, 85)
        }
    }
    implicitWidth: symbol ? 34 : Math.max(34, contentItem.implicitWidth + 16)
    hoverEnabled: true
    opacity: enabled ? 1 : 0.45
    Accessible.name: hint || text
    background: Rectangle {
        radius: Math.min(N.corner - 6, height / 2)
        color: b.down ? N.c.edge : b.selected ? N.c.accent : b.hovered ? N.c.high : b.filled ? N.c.card : "transparent"
        border.width: b.visualFocus ? 2 : 0
        border.color: N.c.blue
        Behavior on color {
            ColorAnimation {
                duration: Math.min(N.ms, 125)
            }
        }
    }
    contentItem: LabelText {
        text: b.symbol || b.text
        horizontalAlignment: Text.AlignHCenter
        font.family: b.symbol ? "Material Symbols Rounded" : N.p.font
        font.pixelSize: b.symbol ? N.icon : N.p.size
        font.weight: Font.Medium
        color: b.danger ? N.c.error : b.selected ? N.c.bg : N.c.fg
    }
    ToolTip {
        visible: b.hovered && b.hint !== ""
        delay: 450
        contentItem: LabelText {
            text: b.hint
        }
        background: Rectangle {
            color: N.c.high
            radius: 12
            border.color: N.c.edge
        }
    }
}
