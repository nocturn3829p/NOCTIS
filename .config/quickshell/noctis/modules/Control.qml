pragma ComponentBehavior: Bound
import Quickshell.Networking
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Controls
import Quickshell.Services.Pipewire
import "../components"
import "../services"

ScrollView {
    id: scroll
    contentWidth: availableWidth
    clip: true
    implicitHeight: stack.implicitHeight
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    contentHeight: stack.implicitHeight
    property bool extra: false
    property bool energy: false
    onExtraChanged: {
        if (!extra) {
            radio.mode = "";
            devices.visible = false;
        }
    }
    Behavior on implicitHeight {
        NumberAnimation {
            duration: Math.min(N.travel, 190)
            easing.type: Easing.OutCubic
        }
    }
    readonly property string profileKey: (N.stats.profiles || []).join(",")
    readonly property int countAcross: availableWidth < (288 + 2 * N.gap) ? 2 : 3
    readonly property real cell: (availableWidth - (countAcross - 1) * N.gap) / countAcross
    readonly property real half: (availableWidth - N.gap) / 2
    function energyTitle(profile) {
        switch (profile) {
        case "power-saver": return N.tr("Economia", "Saver");
        case "balanced": return N.tr("Equilibrado", "Balanced");
        case "performance": return N.tr("Desempenho", "Performance");
        default: return N.titles.power;
        }
    }
    readonly property var network: radio.wifi?.networks.values.find(ap => ap.connected)
    Column {
        id: stack
        width: scroll.availableWidth
        spacing: N.gap
        Grid {
            columns: stack.width < 286 ? 1 : 2
            spacing: N.gap
            QuickAction {
                width: stack.width < 286 ? stack.width : scroll.half
                horizontal: true
                glyph: "wifi"
                text: "Wi-Fi"
                enabled: !!radio.wifi && Networking.wifiHardwareEnabled && !N.p.airplane
                selected: enabled && Networking.wifiEnabled
                detail: scroll.network?.name || (selected ? N.tr("Sem conexão", "Disconnected") : "Off")
                onClicked: N.run("wifi")
            }
            QuickAction {
                width: stack.width < 286 ? stack.width : scroll.half
                horizontal: true
                glyph: "bluetooth"
                text: "Bluetooth"
                enabled: !!radio.adapter && !N.p.airplane
                selected: enabled && !!radio.adapter?.enabled
                detail: Bluetooth.devices.values.find(d => d.connected)?.name || (selected ? "On" : "Off")
                onClicked: N.run("bluetooth")
            }
        }
        Grid {
            columns: scroll.countAcross
            spacing: N.gap
            QuickAction {
                width: scroll.cell
                glyph: selected ? "dark_mode" : "light_mode"
                text: selected ? "Midnight" : "Dawn"
                selected: N.p.mode === "dark"
                onClicked: N.run("theme", "toggle")
            }
            QuickAction {
                width: scroll.cell
                glyph: "bedtime"
                text: N.tr("Luz noturna", "Night light")
                selected: !!N.stats.night
                onClicked: N.save("nightLight", !selected)
            }
            QuickAction {
                width: scroll.cell
                glyph: "do_not_disturb_on"
                text: N.tr("Silêncio", "DND")
                enabled: N.canMute
                reason: N.p.game ? N.tr("Modo Gamer ativo", "Gaming mode active") : N.unavailable
                selected: N.muted
                onClicked: N.save("dnd", !N.muted)
            }
            QuickAction {
                width: scroll.cell
                glyph: "sports_esports"
                text: "Gamer"
                selected: !!N.p.game
                onClicked: N.run("gamemode", "toggle")
            }
            QuickAction {
                width: scroll.cell
                glyph: "screenshot"
                text: N.tr("Capturar", "Screenshot")
                detail: N.tr("Tela inteira", "Full screen")
                onClicked: {
                    N.exec(N.cli, "capture");
                    N.close();
                }
            }
            QuickAction {
                width: scroll.cell
                glyph: "bolt"
                text: scroll.energyTitle(N.stats.profile)
                enabled: !!N.stats.profiles?.length
                selected: scroll.energy && enabled
                onClicked: {
                    scroll.energy = !scroll.energy;
                    if (scroll.energy) scroll.extra = false;
                }
            }
        }
        Card {
            visible: scroll.energy && !!N.stats.profiles?.length
            width: stack.width
            height: energyList.implicitHeight + 12
            Column {
                id: energyList
                x: 6
                y: 6
                width: parent.width - 12
                spacing: 3
                Repeater {
                    model: scroll.profileKey ? scroll.profileKey.split(",") : []
                    Tile {
                        required property string modelData
                        width: energyList.width
                        text: scroll.energyTitle(modelData)
                        selected: N.stats.profile === modelData
                        onClicked: {
                            if (!selected) N.run("energy", modelData);
                            scroll.energy = false;
                        }
                    }
                }
            }
        }
        Card {
            width: stack.width
            height: levels.implicitHeight + 16
            Column {
                id: levels
                x: 10
                y: 8
                width: parent.width - 20
                spacing: 2
                Repeater {
                    model: 3
                    Row {
                        id: channel
                        required property int index
                        readonly property var audio: (index === 1 ? N.sink : N.mic)?.audio
                        readonly property bool ready: index === 0 ? N.stats.light >= 0 : !!audio
                        readonly property string title: [N.tr("Brilho","Brightness"),N.tr("Volume","Volume"),N.tr("Microfone","Microphone")][index]
                        width: levels.width
                        spacing: 6
                        Tile {
                            width: 34
                            symbol: channel.index === 0 ? "light_mode" : channel.index === 1 ? (selected ? "volume_off" : "volume_up") : (selected ? "mic_off" : "mic")
                            enabled: channel.index > 0 && channel.ready
                            selected: enabled && !!channel.audio?.muted
                            hint: channel.title
                            onClicked: N.run(channel.index === 1 ? "mute" : "mic")
                        }
                        Level {
                            id: slider
                            Accessible.name: channel.title
                            enabled: channel.ready
                            width: Math.max(0,channel.width - 46 - readout.width)
                            value: channel.index === 0 ? Math.max(0, N.stats.light || 0) / 100 : channel.audio?.volume || 0
                            onMoved: {
                                if (channel.index === 0)
                                    commit.restart();
                                else if (channel.audio)
                                    channel.audio.volume = value;
                            }
                            Timer {
                                id: commit
                                interval: 120
                                onTriggered: N.run("brightness", Math.max(1,Math.round(slider.value * 100)))
                            }
                        }
                        LabelText {
                            id: readout
                            height: 32
                            width: channel.ready ? 42 : 84
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: slider.pressed ? N.c.accent : N.c.muted
                            horizontalAlignment: Text.AlignRight
                            text: channel.ready ? Math.round(slider.value * 100) + "%" : N.unavailable
                        }
                    }
                }
            }
        }
        Row {
            spacing: N.gap
            Tile {
                width: scroll.half
                text: N.tr("Personalizar", "Customize")
                hint: N.tr("Abrir Aparência", "Open Appearance")
                filled: true
                onClicked: N.open("settings")
            }
            Tile {
                width: scroll.half
                text: N.tr("Avançado", "Advanced")
                filled: true
                selected: scroll.extra
                onClicked: {
                    scroll.extra = !scroll.extra;
                    if (scroll.extra) scroll.energy = false;
                }
            }
        }
        Grid {
            columns: stack.width < 268 ? 1 : 2
            visible: scroll.extra
            width: stack.width
            spacing: N.gap
            Tile {
                width: stack.width < 268 ? stack.width : scroll.half
                filled: true
                text: N.tr("Papéis de parede", "Wallpapers")
                onClicked: N.open("wallpaper")
            }
            Tile {
                width: stack.width < 268 ? stack.width : scroll.half
                filled: true
                text: N.tr("Notificações", "Notifications")
                onClicked: N.open("notifications")
            }
            Tile {
                width: stack.width < 268 ? stack.width : scroll.half
                filled: true
                text: N.tr("Redes", "Networks")
                enabled: !!radio.wifi && Networking.wifiEnabled && !N.p.airplane
                selected: radio.mode === "wifi"
                onClicked: { devices.visible = false; radio.mode = selected ? "" : "wifi"; }
            }
            Tile {
                width: stack.width < 268 ? stack.width : scroll.half
                filled: true
                text: N.tr("Parear", "Pair")
                enabled: !!radio.adapter?.enabled
                selected: radio.mode === "bt"
                onClicked: { devices.visible = false; radio.mode = selected ? "" : "bt"; }
            }
            Tile {
                width: stack.width < 268 ? stack.width : scroll.half
                filled: true
                text: "Mixer"
                onClicked: {
                    N.close();
                    N.exec("pavucontrol");
                }
            }
            Tile {
                width: stack.width < 268 ? stack.width : scroll.half
                filled: true
                text: N.tr("Saídas", "Outputs")
                selected: devices.visible
                onClicked: { radio.mode = ""; devices.visible = !devices.visible; }
            }
            Tile {
                width: stack.width < 268 ? stack.width : scroll.half
                filled: true
                text: N.tr("Modo avião", "Airplane")
                selected: !!N.p.airplane && !Networking.wifiEnabled && !radio.adapter?.enabled
                enabled: !!N.p.airplane || !!radio.adapter || !!radio.wifi
                onClicked: { radio.mode = ""; N.save("airplane", !N.p.airplane); }
            }
            Tile {
                width: stack.width < 268 ? stack.width : scroll.half
                filled: true
                text: N.tr("Manter ativo", "Stay awake")
                selected: !N.p.idle
                enabled: !N.p.game
                onClicked: N.save("idle", N.p.idle)
            }
            Tile {
                width: stack.width < 268 ? stack.width : scroll.half
                filled: true
                text: N.tr("Selecionar região", "Select region")
                onClicked: {
                    N.exec(N.cli, "region");
                    N.close();
                }
            }
            Tile {
                width: stack.width < 268 ? stack.width : scroll.half
                filled: true
                text: N.stats.record ? N.tr("Parar", "Stop") : N.tr("Gravar", "Record")
                onClicked: {
                    N.close();
                    N.run("record");
                }
            }
        }
        ConnectionsPanel {
            id: radio
            width: stack.width
            visible: scroll.extra
        }
        Column {
            id: devices
            visible: false
            Repeater {
                model: devices.visible ? Pipewire.nodes.values.filter(x => x.audio && (x.isSink || x.isStream)) : []
                Column {
                    id: nodeRow
                    required property var modelData
                    PwObjectTracker {
                        objects: [nodeRow.modelData]
                    }
                    Tile {
                        width: scroll.availableWidth
                        text: nodeRow.modelData.description || nodeRow.modelData.name
                        selected: nodeRow.modelData === N.sink
                        enabled: !nodeRow.modelData.isStream
                        onClicked: Pipewire.preferredDefaultAudioSink = nodeRow.modelData
                    }
                    Level {
                        width: scroll.availableWidth
                        value: nodeRow.modelData.audio?.volume || 0
                        onMoved: nodeRow.modelData.audio.volume = value
                    }
                }
            }
        }
        Player {
            width: stack.width
            visible: !!N.player
        }
    }
}
