pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import "../components"
import "../services"

Item {
    id: root
    property string preview: N.p.wall
    Row {
        spacing: 7
        Field {
            id: term
            placeholderText: "Pesquisar"
            width: Math.min(220, root.width * .25)
        }
        Tile {
            symbol: "shuffle"
            hint: "Aleatório"
            onClicked: N.run("shuffle")
        }
        Tile {
            id: stars
            text: "★"
            checkable: true
            selected: checked
        }
        Choice {
            id: output
            width: Math.min(180, root.width * .27)
            model: ["Todos"].concat(Quickshell.screens.map(s => s.name))
        }
        Tile {
            text: "Aplicar"
            selected: true
            onClicked: N.run("wall", root.preview, output.currentIndex ? output.currentText : "")
        }
    }
    Image {
        y: 58
        width: parent.width
        height: parent.height * .43
        source: "file://" + root.preview
        asynchronous: true
        fillMode: Image.PreserveAspectFit
    }
    GridView {
        id: grid
        anchors.fill: parent
        anchors.topMargin: 74 + parent.height * .43
        clip: true
        cellWidth: width / Math.max(2, Math.floor(width / 175))
        cellHeight: 138
        model: N.p.gallery.filter(f => (!stars.checked || N.p.stars.includes(f)) && f.split("/").pop().toLowerCase().includes(term.text.toLowerCase()))
        delegate: Item {
            required property string modelData
            width: grid.cellWidth - 8
            height: 130
            Image {
                width: parent.width
                height: 98
                fillMode: Image.PreserveAspectCrop
                source: "file://" + parent.modelData
                sourceSize.width: 340
                asynchronous: true
            }
            TapHandler {
                onTapped: root.preview = parent.modelData
            }
            LabelText {
                y: 104
                width: parent.width - 44
                text: parent.modelData.split("/").pop()
                color: root.preview === parent.modelData ? N.c.accent : N.c.fg
            }
            Tile {
                y: 96
                anchors.right: parent.right
                text: N.p.stars.includes(parent.modelData) ? "★" : "☆"
                onClicked: N.flip("stars", parent.modelData)
            }
        }
    }
}
