pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../services"
import "../components"

Item {
    Row {
        Tile {
            text: N.tr("Silenciar", "Mute")
            enabled: N.canMute
            selected: N.muted
            onClicked: N.save("dnd", !N.muted)
        }
        Tile {
            text: N.tr("Limpar tudo", "Clear all")
            onClicked: {
                N.live.slice().forEach(a => a.dismiss());
                N.run("clear");
            }
        }
        Tile {
            text: N.tr("Histórico", "History")
            selected: N.p.history
            onClicked: N.save("history", !N.p.history)
        }
    }
    LabelText {
        visible: list.count === 0
        anchors.centerIn: parent
        text: N.external ? N.tr("Servidor externo","External server") : N.tr("Nenhuma notificação", "No notifications")
        color: N.c.muted
    }
    ListView {
        id: list
        anchors.fill: parent
        anchors.topMargin: 48
        spacing: 8
        clip: true
        model: N.live.slice().concat(N.p.history ? N.p.archive.filter(a => !N.live.some(x => x.summary === a.summary && x.appName === a.appName)) : []).sort((a, b) => a.appName.localeCompare(b.appName))
        delegate: Card {
            id: note
            required property var modelData
            width: list.width
            height: body.implicitHeight + 24
            Column {
                id: body
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 6
                Row {
                    Image {
                        width: 25
                        height: 25
                        source: note.modelData.appIcon ? Quickshell.iconPath(note.modelData.appIcon, true) : ""
                    }
                    LabelText {
                        text: note.modelData.appName
                        color: N.c.accent
                        width: body.width - 115
                        height: 34
                    }
                    Tile {
                        symbol: "block"
                        hint: "Bloquear"
                        onClicked: N.flip("blocked", note.modelData.appName)
                    }
                    Tile {
                        symbol: "close"
                        onClicked: {
                            if (note.modelData.dismiss) {
                                const a = N.p.archive.find(x => x.summary === note.modelData.summary && x.appName === note.modelData.appName);
                                if (a)
                                    N.run("clear", a.stamp);
                                note.modelData.dismiss();
                            } else
                                N.run("clear", note.modelData.stamp);
                        }
                    }
                }
                LabelText {
                    width: body.width
                    font.bold: true
                    text: note.modelData.summary
                }
                LabelText {
                    width: body.width
                    text: note.modelData.body
                    wrapMode: Text.Wrap
                    maximumLineCount: 8
                }
                Image {
                    visible: !!note.modelData.image
                    width: body.width
                    height: 96
                    fillMode: Image.PreserveAspectFit
                    source: note.modelData.image || ""
                }
                Flow {
                    width: body.width
                    Repeater {
                        model: note.modelData.actions || []
                        Tile {
                            required property var modelData
                            text: modelData.text
                            onClicked: modelData.invoke()
                        }
                    }
                }
            }
        }
    }
}
