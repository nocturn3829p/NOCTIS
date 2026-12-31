import QtQuick
import QtQuick.Controls
import "../services"

TextField {
    color: N.c.fg
    font.family: N.p.font
    font.pixelSize: N.p.size
    selectionColor: N.c.accent
    selectedTextColor: N.c.bg
    placeholderTextColor: N.c.muted
    padding: 12
    background: Rectangle {
        radius: 14
        color: N.c.base
        border.color: parent.activeFocus ? N.c.accent : N.c.edge
    }
}
