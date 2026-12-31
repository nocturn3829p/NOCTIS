pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../components"
import "../services"

PanelWindow {
    anchors {
        right: true
        top: true
    }
    margins {
        top: 12
        right: 14
    }
    implicitWidth: 350
    implicitHeight: 88
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    visible: box.opacity > 0 && (!N.page || !!N.feedback)
    mask: N.feedback ? empty : null
    Region {
        id: empty
    }
    Card {
        id: box
        anchors.fill: parent
        property string msg: N.feedback || (N.toast?.summary || "")
        transform: Translate {
            x: N.travel > 0 ? (1 - box.opacity) * 15 : 0
        }
        opacity: msg ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: N.ms
            }
        }
        onMsgChanged: timer.restart()
        Timer {
            id: timer
            interval: 5000
            onTriggered: N.toast = null
        }
        LabelText {
            x: 18
            y: 14
            text: N.feedback ? "NOCTIS" : N.toast?.appName || ""
            color: N.c.accent
        }
        LabelText {
            x: 18
            y: 42
            width: parent.width - 36
            text: box.msg
        }
        TapHandler {
            onTapped: {
                N.toast = null;
                N.open("notifications");
            }
        }
    }
}
