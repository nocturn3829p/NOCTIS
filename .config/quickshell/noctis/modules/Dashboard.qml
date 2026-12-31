pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "../services"
import "../components"

ScrollView {
    id: view
    clip: true
    contentWidth: availableWidth
    Flow {
        width: view.availableWidth
        spacing: 12
        Repeater {
            model: N.p.widgets
            Widget {
                required property string modelData
                kind: modelData
                width: Math.min(view.availableWidth, N.p.widgetSizes[modelData] || N.p.width, !N.p.widgetSizes[modelData] && view.availableWidth > 710 ? (view.availableWidth - 12) / 2 : view.availableWidth)
            }
        }
        Tile {
            text: "+  Widgets"
            onClicked: {
                N.open("settings");
                N.query = "widgets";
            }
        }
    }
}
