pragma ComponentBehavior: Bound
import QtQuick
import "../services"
import "../components"

FocusScope {
    id: root
    focus: true
    property string pending: ""
    Column {
        anchors.centerIn: parent
        spacing: 16
        LabelText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.pending ? N.tr("Salvou seu trabalho?", "Saved your work?") : "NOCTIS"
            color: N.c.muted
        }
        Flow {
            width: Math.min(root.width, 520)
            spacing: 8
            Repeater {
                model: root.pending ? [[root.pending, "Confirmar"]] : [["lock", "Bloquear"], ["suspend", "Suspender"], ["hibernate", "Hibernar"], ["logout", "Sair"], ["reboot", "Reiniciar"], ["poweroff", "Desligar"]]
                Tile {
                    required property var modelData
                    required property int index
                    visible: modelData[0] !== "hibernate" || !!N.p.hibernate
                    filled: true
                    text: N.en ? (root.pending ? "Confirm" : modelData[0]) : modelData[1]
                    width: Math.floor((Math.min(root.width, 520) - 16) / 3)
                    height: Math.min(56, (root.height - 100) / 2)
                    selected: activeFocus
                    focus: index === 0
                    Keys.onReturnPressed: clicked()
                    onClicked: {
                        if (!root.pending && modelData[0] !== "lock") {
                            root.pending = modelData[0];
                            return;
                        }
                        N.run(modelData[0]);
                        N.close();
                    }
                }
            }
        }
        Tile {
            anchors.horizontalCenter: parent.horizontalCenter
            text: N.tr("Cancelar", "Cancel")
            onClicked: N.close()
        }
    }
}
