import QtQuick
import "../services"

Rectangle {
    radius: N.corner - 4
    Behavior on color {
        ColorAnimation {
            duration: N.ms
        }
    }
    color: N.c.card
    border.color: N.c.edge
}
