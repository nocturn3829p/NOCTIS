import QtQuick
import QtQuick.Controls
import "../services"

Slider {
    id: s
    implicitHeight: 32
    opacity: enabled ? 1 : .4
    background: Rectangle {
        x: s.leftPadding
        y: (s.height - height) / 2
        width: s.availableWidth
        height: 5
        color: N.c.high
        radius: 4
        Rectangle {
            height: parent.height
            radius: 4
            width: s.visualPosition * parent.width
            color: N.c.accent
        }
    }
    handle: Rectangle {
        width: 16
        height: 16
        radius: 8
        color: N.c.fg
        border.color: s.visualFocus ? N.c.blue : N.c.accent
        x: s.leftPadding + s.visualPosition * (s.availableWidth - width)
        y: (s.height - height) / 2
    }
}
