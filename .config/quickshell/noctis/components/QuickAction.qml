pragma ComponentBehavior: Bound
import QtQuick
import "../services"

Tile {
    id: button
    required property string glyph
    property string detail: ""
    property bool horizontal: false
    property string reason: N.unavailable
    readonly property string subtitle: enabled ? detail : reason
    readonly property color tint: selected ? N.c.accent : N.c.muted
    hint: text + (subtitle ? " · " + subtitle : "")
    Accessible.description: subtitle
    Accessible.checked: selected
    opacity: enabled ? 1 : 0.72
    height: horizontal ? 56 : 58
    padding: 0
    background: Rectangle {
        radius: Math.min(18,N.corner - 4)
        color: button.down ? N.c.high : button.selected ? Qt.tint(N.c.card, Qt.alpha(N.c.accent, 0.15)) : button.hovered ? N.c.high : N.c.card
        border.color: button.visualFocus ? N.c.blue : button.selected ? Qt.alpha(N.c.accent,0.52) : N.c.edge
        border.width: button.visualFocus ? 2 : 1
        Behavior on color { ColorAnimation { duration: Math.min(N.ms,125) } }
    }
    contentItem: Item {
        Rectangle {
            id: disk
            width: button.horizontal ? 32 : 26
            height: width
            radius: width / 2
            x: button.horizontal ? 10 : (parent.width - width) / 2
            y: button.horizontal ? (parent.height - height) / 2 : 6
            color: button.horizontal ? (button.selected ? N.c.accent : N.c.high) : "transparent"
            LabelText {
                anchors.centerIn: parent
                text: button.glyph
                font.family: "Material Symbols Rounded"
                font.pixelSize: 19
                color: button.horizontal && button.selected ? N.c.bg : button.enabled ? N.c.accent : N.c.muted
            }
        }
        Rectangle {
            visible: !button.horizontal && button.selected
            anchors.right: parent.right
            anchors.rightMargin: 10
            y: 10
            width: 6
            height: 6
            radius: 3
            color: N.c.accent
        }
        LabelText {
            x: button.horizontal ? 50 : 4
            y: button.horizontal ? 9 : 32
            height: 19
            width: Math.max(0,parent.width - x - (button.horizontal ? 8 : 4))
            text: button.text
            font.weight: Font.DemiBold
            font.pixelSize: Math.min(14,N.compact)
            horizontalAlignment: button.horizontal ? Text.AlignLeft : Text.AlignHCenter
            color: N.c.fg
        }
        LabelText {
            visible: button.horizontal
            x: 50
            y: 28
            height: 18
            width: Math.max(0,parent.width - 58)
            text: button.subtitle
            font.pixelSize: 12
            color: button.tint
        }
    }
}
