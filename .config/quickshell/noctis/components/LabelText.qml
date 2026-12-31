import QtQuick
import "../services"

Text {
    color: N.c.fg
    font.family: N.p.font || "Inter"
    font.pixelSize: N.p.size || 14
    elide: Text.ElideRight
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
