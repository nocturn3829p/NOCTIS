pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: desk
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }
    WlrLayershell.layer: WlrLayer.Background
    exclusionMode: ExclusionMode.Ignore
    color: N.c.bg
    property string path: N.p.outputs[screen.name] || N.p.wall
    Image {
        id: old
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Image {
        id: photo
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        source: "file://" + desk.path
        sourceSize.width: Math.round(desk.width * desk.screen.devicePixelRatio)
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: N.ms
            }
        }
        onOpacityChanged: if (opacity === 1)
            old.source = source
    }
    Repeater {
        model: N.p.game ? [] : Object.keys(N.p.pins).concat(N.p.pinned && !N.p.pins[N.p.pinned] ? [N.p.pinned] : [])
        Widget {
            id: pin
            required property string modelData
            property var coords: N.p.pins[modelData] || [N.p.pinX, N.p.pinY]
            kind: modelData
            width: Math.min(desk.width, N.p.widgetSizes[modelData] || N.p.width)
            x: Math.max(0, Math.min(coords[0], desk.width - width))
            y: Math.max(0, Math.min(coords[1], desk.height - height))
            DragHandler {
                enabled: !N.p.locked
                onActiveChanged: if (!active) {
                    let positions = Object.assign({}, N.p.pins);
                    positions[pin.kind] = [Math.max(0, Math.round(pin.x)), Math.max(0, Math.round(pin.y))];
                    N.save("pins", positions);
                }
            }
        }
    }
}
