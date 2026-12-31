pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../services"
import "../components"

FocusScope {
    id: root
    focus: true
    property var workspaces: Hyprland.workspaces.values.slice().sort((a, b) => a.id - b.id)
    Row {
        spacing: 6
        Repeater {
            model: N.p.workspaces
            Tile {
                required property int index
                text: String(index + 1)
                selected: Hyprland.focusedWorkspace?.id === index + 1
                onClicked: {
                    N.workspace(index + 1);
                    N.close();
                }
            }
        }
    }
    GridView {
        id: grid
        anchors.fill: parent
        anchors.topMargin: 54
        focus: true
        clip: true
        cellWidth: width / Math.max(1, Math.floor(width / 240))
        cellHeight: 148
        model: root.workspaces.reduce((all, w) => all.concat(w.toplevels.values), [])
        Keys.onReturnPressed: if (currentItem)
            N.focus(model[currentIndex])
        delegate: Card {
            required property var modelData
            width: grid.cellWidth - 10
            height: 138
            border.color: GridView.isCurrentItem ? N.c.accent : N.c.edge
            LabelText {
                x: 16
                y: 14
                color: N.c.blue
                text: "⌘  " + (parent.modelData.workspace?.name || "")
            }
            Image {
                anchors.centerIn: parent
                width: 44
                height: 44
                source: Quickshell.iconPath(parent.modelData.lastIpcObject.class || "application-x-executable", "application-x-executable")
            }
            LabelText {
                x: 16
                y: 100
                width: parent.width - 32
                text: parent.modelData.title
                horizontalAlignment: Text.AlignHCenter
            }
            TapHandler {
                onTapped: N.focus(parent.modelData)
            }
        }
    }
}
