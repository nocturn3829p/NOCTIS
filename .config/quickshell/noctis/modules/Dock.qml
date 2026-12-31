pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"
import "ShellMetrics.js" as Metrics

PanelWindow {
    id: dock
    required property var workspace
    required property real limit
    readonly property var ids: Metrics.dockIds(N.p.favorites || [], N.windows.map(w => w.lastIpcObject?.class))
    readonly property int itemSize: N.dockIcon + 16
    property bool hidden: !!N.p.autoHideDock && !!workspace?.toplevels?.values?.length && !hover.hovered
    visible: !!N.p.dock && !workspace?.hasFullscreen
    anchors.bottom: true
    exclusionMode: ExclusionMode.Ignore
    margins.bottom: N.p.bar === "bottom" ? N.barHeight : 0
    color: "transparent"
    implicitWidth: Math.min(limit, row.implicitWidth + 20)
    implicitHeight: hidden ? 4 : N.dockIcon + 40
    Behavior on implicitHeight {
        NumberAnimation {
            duration: Math.min(N.travel, 180)
            easing.type: Easing.OutCubic
        }
    }
    WlrLayershell.namespace: "noctis"
    HoverHandler {
        id: hover
    }
    Card {
        opacity: dock.hidden ? 0 : 1
        enabled: !dock.hidden
        Behavior on opacity {
            NumberAnimation {
                duration: N.ms
                easing.type: Easing.OutCubic
            }
        }
        anchors.centerIn: parent
        width: parent.width
        height: N.dockIcon + 24
        radius: Math.min(height / 2, N.corner + 2)
        border.color: Qt.tint(N.c.edge,Qt.alpha(N.c.accent,.14))
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: parent.width * .55
            height: 1
            color: Qt.alpha(N.c.accent,.24)
        }
        color: Qt.alpha(N.c.base, N.p.opacity)
        Flickable {
            id: strip
            interactive: contentWidth > width
            flickableDirection: Flickable.HorizontalFlick
            WheelHandler {
                enabled: strip.contentWidth > strip.width
                onWheel: event => {
                    const delta = event.pixelDelta.x || event.pixelDelta.y || (event.angleDelta.x || event.angleDelta.y) * (dock.itemSize + row.spacing) / 120;
                    strip.contentX = Metrics.scrollOffset(strip.contentX,delta,strip.contentWidth,strip.width);
                }
            }
            anchors.centerIn: parent
            width: parent.width - 20
            height: N.dockIcon + 20
            contentWidth: row.implicitWidth
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Row {
                id: row
                spacing: 6
                Tile {
                    width: dock.itemSize
                    symbol: "apps"
                    selected: N.page === "launcher" && N.output === dock.screen?.name
                    hint: N.titles.launcher
                    height: N.dockIcon + 20
                    onClicked: N.open("launcher", dock.screen.name)
                }
                Rectangle {
                    width: 1
                    height: N.dockIcon
                    y: 10
                    visible: dock.ids.length > 0
                    color: N.c.edge
                }
                Repeater {
                    model: dock.ids
                    Tile {
                        id: appTile
                        required property string modelData
                        required property int index
                        readonly property string appKey: Metrics.appKey(modelData)
                        readonly property var app: DesktopEntries.byId(modelData) || N.apps.find(a => Metrics.appKey(a.id) === appKey)
                        readonly property int pinIndex: N.p.favorites.indexOf(modelData)
                        property var wins: N.windows.filter(w => Metrics.appKey(w.lastIpcObject?.class) === appTile.appKey)
                        width: dock.itemSize
                        height: N.dockIcon + 20
                        enabled: !!app || wins.length > 0 || N.p.favorites.includes(modelData)
                        selected: !!N.active && wins.includes(N.active)
                        hint: (app?.name || modelData) + (wins.length > 1 ? " · " + wins.length : "")
                        background: Rectangle {
                            radius: Math.min(15, width / 3)
                            color: appTile.down ? N.c.edge : appTile.selected ? Qt.tint(N.c.card,Qt.alpha(N.c.accent,.18)) : appTile.hovered ? N.c.high : "transparent"
                            border.width: appTile.visualFocus || appTile.selected ? 1 : 0
                            border.color: appTile.visualFocus ? N.c.blue : Qt.alpha(N.c.accent,.35)
                            Behavior on color { ColorAnimation { duration: Math.min(N.ms,120) } }
                        }
                        Image {
                            anchors.centerIn: parent
                            transform: Translate {
                                y: appTile.hovered && N.p.zoom && N.travel > 0 ? -3 : -1
                                Behavior on y {
                                    NumberAnimation { duration: Math.min(N.travel,150); easing.type: Easing.OutCubic }
                                }
                            }
                            width: N.dockIcon
                            height: N.dockIcon
                            source: Quickshell.iconPath(appTile.app?.icon || "application-x-executable")
                            scale: appTile.hovered && N.p.zoom && N.travel > 0 ? 1.12 : 1
                            Behavior on scale {
                                NumberAnimation {
                                    duration: Math.min(N.travel,150)
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                        Rectangle {
                            visible: appTile.wins.length > 0
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottomMargin: 3
                            width: appTile.selected ? 18 : 5
                            Behavior on width { NumberAnimation { duration: Math.min(N.travel,140) } }
                            height: 3
                            radius: 2
                            color: appTile.selected ? N.c.accent : N.c.muted
                        }
                        onClicked: if (wins.length)
                            N.focus(wins[(wins.indexOf(N.active) + 1) % wins.length])
                        else if (app)
                            N.launch(app)
                        else
                            N.alert(modelData + " · " + N.unavailable)
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: menu.visible = !menu.visible
                        }
                        DragHandler {
                            id: drag
                            target: null
                            enabled: appTile.pinIndex >= 0
                            property real distance: 0
                            onTranslationChanged: if (active) distance = activeTranslation.x
                            onActiveChanged: if (active) {
                                distance = 0;
                            } else if (appTile.pinIndex >= 0) {
                                let a = N.p.favorites.slice();
                                const j = Metrics.dropIndex(appTile.pinIndex, a.length, distance, appTile.width + row.spacing);
                                if (j === appTile.pinIndex) return;
                                a.splice(appTile.pinIndex, 1);
                                a.splice(j, 0, appTile.modelData);
                                N.save("favorites", a);
                            }
                        }
                        Tile {
                            id: menu
                            visible: false
                            width: parent.width
                            anchors.centerIn: parent
                            selected: true
                            text: N.p.favorites.includes(appTile.modelData) ? "−" : "+"
                            onClicked: {
                                visible = false;
                                N.flip("favorites", appTile.modelData);
                            }
                        }
                    }
                }
                Rectangle {
                    width: 1
                    height: N.dockIcon
                    y: 10
                    visible: dock.ids.length > 0
                    color: N.c.edge
                }
                Tile {
                    width: dock.itemSize
                    symbol: "delete"
                    height: N.dockIcon + 20
                    hint: "Lixeira"
                    onClicked: N.exec("gio", "open", "trash:///")
                }
            }
        }
    }
}
