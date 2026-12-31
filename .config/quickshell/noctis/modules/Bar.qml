pragma ComponentBehavior: Bound
import Quickshell.Networking
import Quickshell.Bluetooth
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import "../components"
import "ShellMetrics.js" as Metrics
import "../services"

PanelWindow {
    id: win
    required property var workspace
    readonly property var ws: workspace
    readonly property var layoutInfo: Metrics.layout(width, N.p.workspaces || 1, ws?.id || 1)
    readonly property bool collapsed: !!N.p.hide && !hover.hovered
    readonly property bool here: N.output === win.screen?.name
    visible: !ws?.hasFullscreen
    anchors {
        left: true
        right: true
        top: N.p.bar === "top"
        bottom: N.p.bar === "bottom"
    }
    implicitHeight: collapsed ? 3 : N.barHeight
    exclusiveZone: N.p.hide ? 0 : N.barHeight
    WlrLayershell.namespace: "noctis"
    color: "transparent"
    HoverHandler {
        id: hover
    }
    Item {
        anchors.fill: parent
        visible: !win.collapsed
        Card {
            id: leftGroup
            anchors.left: parent.left
            anchors.leftMargin: win.layoutInfo.edge
            anchors.verticalCenter: parent.verticalCenter
            height: N.barHeight - 2
            width: shortcuts.implicitWidth + 12
            radius: height / 2
            color: Qt.alpha(N.c.base, N.p.opacity)
            Row {
                id: shortcuts
                anchors.centerIn: parent
                spacing: 4
                Tile {
                    hint: N.titles.dashboard
                    width: 34
                    selected: win.here && N.page === "dashboard"
                    onClicked: N.toggle("dashboard",win.screen.name)
                    Image {
                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        source: "file://" + N.p.root + "/assets/logo/noctis.svg"
                    }
                }
                Row {
                    height: 32
                    WheelHandler {
                        onWheel: event => {
                            const step = event.angleDelta.y > 0 ? -1 : 1;
                            N.workspace(Math.max(1,Math.min(N.p.workspaces,(win.ws?.id || 1)+step)));
                        }
                    }
                    Repeater {
                        model: win.layoutInfo.count
                        Tile {
                            id: spot
                            required property int index
                            readonly property int number: win.layoutInfo.first + index
                            readonly property bool current: win.ws?.id === number
                            readonly property bool used: Hyprland.workspaces.values.some(w => w.id === number && w.toplevels.values.length > 0)
                            width: win.layoutInfo.step
                            height: 32
                            hint: N.tr("Área de trabalho ", "Workspace ") + number
                            onClicked: N.workspace(number)
                            Rectangle {
                                anchors.centerIn: parent
                                width: spot.current ? spot.width - 3 : spot.hovered ? 10 : 7
                                height: spot.current ? 8 : 7
                                radius: height / 2
                                color: spot.current ? N.c.accent : spot.used ? N.c.blue : N.c.edge
                                border.color: spot.current || spot.used ? "transparent" : Qt.alpha(N.c.muted, .55)
                                Behavior on width {
                                    NumberAnimation { duration: Math.min(N.travel,165); easing.type: Easing.OutCubic }
                                }
                            }
                        }
                    }
                }
                Tile {
                    visible: win.layoutInfo.title > 0
                    width: win.layoutInfo.title
                    hint: N.active?.title || N.titles.overview
                    onClicked: N.open("overview",win.screen.name)
                    contentItem: LabelText {
                        text: N.active?.title || N.active?.lastIpcObject?.class || "NOCTIS"
                        font.pixelSize: N.compact
                        color: N.c.muted
                    }
                }
            }
        }
        Tile {
            id: dateButton
            anchors.centerIn: parent
            width: win.layoutInfo.clock
            height: N.barHeight - 2
            visible: width > 0
            hint: Qt.formatDateTime(N.now, "dddd, dd MMMM yyyy")
            onClicked: N.toggle("dashboard", win.screen.name)
            background: Rectangle {
                radius: height / 2
                color: Qt.alpha(dateButton.hovered ? N.c.high : N.c.base, N.p.opacity)
                border.color: dateButton.visualFocus ? N.c.accent : N.c.edge
            }
            contentItem: Row {
                spacing: 6
                LabelText {
                    visible: dateButton.width > 110
                    width: 89
                    height: parent.height
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatDateTime(N.now,"ddd, dd MMM")
                    font.pixelSize: 12
                    color: N.c.muted
                }
                LabelText {
                    width: dateButton.width > 110 ? 92 : 94
                    height: parent.height
                    horizontalAlignment: Text.AlignHCenter
                    text: N.clock
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }
            }
        }
        Card {
            anchors.right: parent.right
            anchors.rightMargin: win.layoutInfo.edge
            anchors.verticalCenter: parent.verticalCenter
            width: statusRow.implicitWidth + 12
            height: N.barHeight - 2
            radius: height / 2
            color: Qt.alpha(N.c.base, N.p.opacity)
        }
        Row {
            id: statusRow
            anchors.right: parent.right
            anchors.rightMargin: win.layoutInfo.edge + 6
            anchors.verticalCenter: parent.verticalCenter
            Flickable {
                id: tray
                visible: win.width > 1200
                height: 32
                width: Math.min(trayRow.implicitWidth, Math.max(0, win.layoutInfo.side - 326))
                clip: true
                contentWidth: trayRow.implicitWidth
                boundsBehavior: Flickable.StopAtBounds
                WheelHandler {
                    onWheel: e => tray.contentX = Math.max(0, Math.min(tray.contentWidth - tray.width, tray.contentX - e.angleDelta.y / 3))
                }
                Row {
                    id: trayRow
                    Repeater {
                        model: tray.visible ? SystemTray.items : null
                        Tile {
                            id: trayButton
                            required property var modelData
                            hint: modelData.tooltipTitle || modelData.title
                            function showMenu() {
                                modelData.display(win, Math.round(mapToItem(null, 0, 0).x), N.p.bar === "top" ? N.barHeight : 0);
                            }
                            Image {
                                anchors.centerIn: parent
                                width: 18
                                height: 18
                                source: trayButton.modelData.icon
                            }
                            onClicked: modelData.onlyMenu ? showMenu() : modelData.activate()
                            TapHandler {
                                acceptedButtons: Qt.RightButton
                                onTapped: trayButton.showMenu()
                            }
                        }
                    }
                }
            }
            Tile {
                visible: win.width > 960
                symbol: Bluetooth.defaultAdapter?.enabled ? "bluetooth" : "bluetooth_disabled"
                hint: Bluetooth.defaultAdapter ? "Bluetooth" : N.unavailable
                onClicked: N.toggle("control", win.screen.name)
            }
            Tile {
                visible: win.width > 900
                symbol: N.stats.net ? (Networking.wifiEnabled && Networking.devices.values.some(d => d.type === DeviceType.Wifi && d.connected) ? "wifi" : "lan") : "wifi_off"
                hint: N.stats.net || "Rede"
                onClicked: N.toggle("control", win.screen.name)
            }
            Tile {
                visible: win.width >= 360
                enabled: !!N.sink?.audio
                symbol: N.sink?.audio?.muted ? "volume_off" : "volume_up"
                hint: Math.round((N.sink?.audio?.volume || 0) * 100) + "%"
                onClicked: N.run("mute")
                WheelHandler {
                    onWheel: e => N.run(e.angleDelta.y > 0 ? "louder" : "quieter")
                }
            }
            Tile {
                visible: win.width > 850
                enabled: !!N.mic?.audio
                symbol: N.mic?.audio?.muted ? "mic_off" : "mic"
                hint: "Microfone"
                onClicked: N.run("mic")
            }
            Tile {
                visible: N.stats.light >= 0 && win.width > 800
                symbol: "light_mode"
                hint: N.stats.light + "%"
                onClicked: N.toggle("control", win.screen.name)
                WheelHandler {
                    onWheel: e => N.run(e.angleDelta.y > 0 ? "lightUp" : "lightDown")
                }
            }
            Tile {
                width: 62
                visible: win.width > 660 && !!N.battery?.isLaptopBattery
                text: Math.round((N.battery?.percentage || 0) * 100) + "%"
                hint: "Bateria"
                onClicked: N.toggle("dashboard", win.screen.name)
            }
            Tile {
                symbol: N.muted ? "notifications_off" : N.live.length ? "notifications_active" : "notifications"
                hint: N.titles.notifications + " · " + N.live.length
                Rectangle {
                    visible: N.live.length > 0
                    anchors.right: parent.right
                    width: 17
                    height: 17
                    radius: 9
                    color: N.c.accent
                    LabelText {
                        anchors.centerIn: parent
                        text: N.live.length > 9 ? "9+" : String(N.live.length)
                        color: N.c.bg
                        font.pixelSize: 10
                    }
                }
                onClicked: N.toggle("notifications", win.screen.name)
            }
            Tile {
                selected: win.here && N.page === "control"
                symbol: "tune"
                hint: N.titles.control
                onClicked: N.toggle("control", win.screen.name)
            }
        }
    }
}
