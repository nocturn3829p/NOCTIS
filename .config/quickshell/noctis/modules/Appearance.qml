pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../components"
import "../services"
import "../services/Style.js" as Style

Card {
    id: editor
    implicitHeight: content.implicitHeight + 28
    readonly property bool dirty: !Style.same(N.savedStyle, N.styleNow)
    readonly property var saved: N.savedStyle
    property int section: 0
    property int confirmSlot: -1
    readonly property bool narrow: width < 440
    onSectionChanged: confirmSlot = -1
    onSavedChanged: if (Style.same(N.draftStyle,saved)) N.draftStyle = null
    Component.onDestruction: N.draftStyle = null
    function stage(value) {
        confirmSlot = -1;
        N.draftStyle = Style.same(value,N.savedStyle) ? null : value;
    }
    ColumnLayout {
        id: content
        x: 14
        y: 14
        width: parent.width - 28
        spacing: 9
        RowLayout {
            Layout.fillWidth: true
            LabelText {
                Layout.fillWidth: true
                text: N.tr("Estúdio visual","Style studio")
                font.pixelSize: 17
                font.bold: true
            }
            Tile {
                symbol: "undo"
                hint: N.tr("Voltar ao estilo anterior","Restore previous style")
                enabled: !editor.dirty && !!N.p.studio?.previous
                onClicked: N.run("studio","undo")
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: [N.tr("Estilos","Styles"),N.tr("Medidas","Sizing"),N.tr("Salvos","Saved")]
                Tile {
                    required property int index
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 0
                    selected: editor.section === index
                    text: modelData
                    onClicked: editor.section = index
                }
            }
        }
        ColumnLayout {
            visible: editor.section === 0
            Layout.fillWidth: true
            spacing: 8
            GridLayout {
                Layout.fillWidth: true
                columns: editor.narrow ? 1 : 3
                columnSpacing: 6
                rowSpacing: 4
                Repeater {
                    model: [
                        {label:N.tr("Compacto","Compact"),style:{bar:34,dock:24,corner:12,gap:5,tint:"auto"}},
                        {label:N.tr("Clássico","Classic"),style:Style.standard},
                        {label:N.tr("Amplo","Roomy"),style:{bar:44,dock:40,corner:24,gap:11,tint:"auto"}}
                    ]
                    Tile {
                        id: preset
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: editor.narrow ? 36 : 86
                        text: modelData.label
                        selected: Style.same(N.styleNow,modelData.style)
                        onClicked: editor.stage(modelData.style)
                        background: Rectangle {
                            radius: 12
                            color: preset.selected ? Qt.tint(N.c.base,Qt.alpha(N.c.accent,0.14)) : preset.hovered ? N.c.high : N.c.base
                            border.color: preset.selected || preset.visualFocus ? N.c.accent : N.c.edge
                        }
                        contentItem: Item {
                            Column {
                                visible: !editor.narrow
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 8
                                spacing: 8
                                Rectangle {
                                    width: 84
                                    height: Math.round(preset.modelData.style.bar / 5)
                                    radius: 5
                                    color: N.c.high
                                    Rectangle { x: 4; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 4; radius: 2; color: N.c.accent }
                                }
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: preset.modelData.style.gap / 2
                                    Repeater {
                                        model: 4
                                        Rectangle {
                                            required property int index
                                            width: preset.modelData.style.dock / 3
                                            height: width
                                            radius: width * .3
                                            color: index === 1 ? N.c.accent : N.c.muted
                                        }
                                    }
                                }
                            }
                            LabelText {
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: editor.narrow ? 0 : 4
                                horizontalAlignment: Text.AlignHCenter
                                width: parent.width
                                height: editor.narrow ? parent.height : 22
                                font.pixelSize: N.compact
                                text: preset.text
                            }
                        }
                    }
                }
            }
            LabelText {
                Layout.fillWidth: true
                text: N.tr("Destaque da interface","Shell accent")
                font.pixelSize: N.compact
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [["auto",N.tr("Tema","Theme")],["iris","Iris"],["ocean",N.tr("Oceano","Ocean")],["mint",N.tr("Menta","Mint")],["rose",N.tr("Rosa","Rose")],["amber",N.tr("Âmbar","Amber")]]
                    Tile {
                        id: swatch
                        required property var modelData
                        width: 36
                        height: 36
                        hint: modelData[1]
                        selected: N.styleNow.tint === modelData[0]
                        onClicked: editor.stage(Style.change(N.styleNow,"tint",modelData[0]))
                        background: Rectangle {
                            radius: 18
                            color: "transparent"
                            border.width: 2
                            border.color: swatch.selected || swatch.visualFocus ? N.c.fg : swatch.hovered ? N.c.muted : "transparent"
                        }
                        contentItem: Rectangle {
                            radius: 14
                            color: Style.palette(N.basePalette,swatch.modelData[0],N.preview || N.p.mode).accent
                            LabelText {
                                anchors.centerIn: parent
                                text: swatch.selected ? "check" : swatch.modelData[0] === "auto" ? "auto_awesome" : ""
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 17
                                color: N.c.bg
                            }
                        }
                    }
                }
            }
        }
        GridLayout {
            visible: editor.section === 1
            Layout.fillWidth: true
            columns: editor.narrow ? 1 : 2
            columnSpacing: 16
            rowSpacing: 6
            Repeater {
                model: [["bar",34,46,N.tr("Altura da barra","Bar height")],["dock",24,44,N.tr("Ícones do dock","Dock icons")],["corner",8,26,N.tr("Cantos","Corners")],["gap",4,12,N.tr("Espaçamento","Spacing")]]
                ColumnLayout {
                    id: setting
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        LabelText { Layout.fillWidth: true; text: setting.modelData[3]; font.pixelSize: N.compact }
                        LabelText { text: N.styleNow[setting.modelData[0]] + " px"; color: N.c.accent; font.pixelSize: N.compact }
                    }
                    Level {
                        Layout.fillWidth: true
                        Accessible.name: setting.modelData[3]
                        from: setting.modelData[1]
                        to: setting.modelData[2]
                        stepSize: 1
                        value: N.styleNow[setting.modelData[0]]
                        onMoved: editor.stage(Style.change(N.styleNow,setting.modelData[0],Math.round(value)))
                    }
                }
            }
        }
        ColumnLayout {
            visible: editor.section === 2
            Layout.fillWidth: true
            Repeater {
                model: 3
                RowLayout {
                    id: slotRow
                    required property int index
                    readonly property var entry: N.p.studio?.slots?.[index] || null
                    Layout.fillWidth: true
                    Rectangle {
                        width: 14
                        height: 14
                        radius: 7
                        color: slotRow.entry ? Style.palette(N.basePalette,slotRow.entry.tint,N.p.mode).accent : N.c.edge
                    }
                    LabelText {
                        Layout.fillWidth: true
                        font.pixelSize: N.compact
                        text: (slotRow.index+1) + "   " + (slotRow.entry ? slotRow.entry.bar + " / " + slotRow.entry.dock + " px" : N.tr("Livre","Empty"))
                    }
                    Tile {
                        enabled: !!slotRow.entry
                        symbol: "visibility"
                        hint: N.tr("Pré-visualizar","Preview")
                        onClicked: editor.stage(slotRow.entry)
                    }
                    Tile {
                        text: editor.confirmSlot === slotRow.index ? N.tr("Confirmar","Confirm") : N.tr("Salvar","Save")
                        selected: editor.confirmSlot === slotRow.index
                        onClicked: {
                            if (slotRow.entry && editor.confirmSlot !== slotRow.index) {
                                editor.confirmSlot = slotRow.index;
                                return;
                            }
                            N.run("studio","save",slotRow.index,JSON.stringify(N.styleNow));
                            editor.confirmSlot = -1;
                        }
                    }
                }
            }
        }
        LabelText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: N.compact
            color: N.c.muted
            text: editor.confirmSlot >= 0 ? N.tr("Substituir o estilo salvo?","Replace saved style?") :
                  editor.dirty ? N.tr("Prévia ativa. Aplique para manter.","Live preview. Apply to keep.") :
                  N.tr("Estilo atual","Current style") + "  ·  " + N.barHeight + " / " + N.dockIcon + " px"
        }
        RowLayout {
            Layout.fillWidth: true
            Tile {
                Layout.fillWidth: true
                enabled: editor.dirty || editor.confirmSlot >= 0
                text: N.tr("Cancelar","Cancel")
                onClicked: editor.stage(N.savedStyle)
            }
            Tile {
                Layout.fillWidth: true
                enabled: editor.dirty
                selected: enabled
                text: N.tr("Aplicar","Apply")
                onClicked: {
                    editor.confirmSlot = -1;
                    N.run("studio","apply",JSON.stringify(N.styleNow));
                }
            }
        }
    }
}
