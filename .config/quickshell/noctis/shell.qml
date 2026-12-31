//@ pragma UseQApplication
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "services"
import "services/Motion.js" as Motion
import "modules"
import "components"

ShellRoot {
    IpcHandler {
        target: "noctis"
        function refresh(): void {
            Quickshell.reload(true);
        }
        function show(name: string): void {
            N.toggle(name);
        }
        function message(value: string): void {
            N.alert(value);
        }
        function ready(): string {
            return N.p.colors && Quickshell.screens.length > 0 ? (N.p.version || "") : "";
        }
        function ping(): string {
            return "NOCTIS";
        }
    }
    Loader {
        active: !!N.p.colors && !N.external
        sourceComponent: Alerts {}
    }
    Variants {
        model: N.p.colors ? Quickshell.screens : []
        Scope {
            id: display
            required property var modelData
            property var ws: Hyprland.monitorFor(modelData)?.activeWorkspace
            Desktop {
                screen: display.modelData
            }
            Bar {
                workspace: display.ws
                screen: display.modelData
            }
            Dock {
                workspace: display.ws
                limit: display.modelData.width - 24
                screen: display.modelData
            }
            Toast {
                screen: display.modelData
            }
            PanelWindow {
                id: panel
                screen: display.modelData
                visible: N.page !== "" && N.output === display.modelData.name
                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
                WlrLayershell.namespace: "noctis"
                color: "#50060910"
                MouseArea {
                    anchors.fill: parent
                    onClicked: N.close()
                }
                Card {
                    id: sheet
                    property real reveal: 1
                    readonly property real lift: N.travel > 0 ? 1 - reveal : 0
                    transform: Translate {
                        x: sheet.side ? 18 * sheet.lift : 0
                        y: sheet.side ? 0 : 13 * sheet.lift
                    }
                    opacity: reveal
                    NumberAnimation {
                        id: entrance
                        target: sheet
                        property: "reveal"
                        from: 0.15
                        to: 1
                        duration: N.ms
                        easing.type: Easing.OutCubic
                    }
                    property bool control: N.page === "control"
                    property bool side: ["control", "notifications"].includes(N.page)
                    width: Math.min(parent.width - 28, control ? 368 : side ? 426 : N.page === "launcher" ? 660 : 860)
                    height: control ? Math.min((parent.height - N.barHeight) * .85, ((body.item as Item)?.implicitHeight || 0) + 64) : Math.min(parent.height - 76, ["power", "switch"].includes(N.page) ? 340 : N.page === "launcher" ? 500 : 700)
                    x: side ? parent.width - width - 14 : (parent.width - width) / 2
                    y: side ? (N.p.bar === "top" ? N.barHeight + 12 : parent.height - height - N.barHeight - 12) : (parent.height - height) / 2
                    color: Qt.alpha(N.c.base, N.p.opacity)
                    radius: N.corner
                    MouseArea {
                        anchors.fill: parent
                    }
                    Image {
                        x: 20
                        y: 16
                        width: 24
                        height: 24
                        source: "file://" + N.p.root + "/assets/logo/noctis.svg"
                    }
                    LabelText {
                        x: 54
                        y: 16
                        width: Math.max(1,sheet.width - (sheet.control ? 185 : 110))
                        text: sheet.control ? "NOCTIS   ·   " + N.clock : N.titles[N.page] || ""
                        font.pixelSize: 16
                        font.bold: true
                    }
                    MouseArea {
                        id: swipeZone
                        x: 8
                        width: Math.max(0,sheet.width - (sheet.control ? 144 : 60))
                        height: 48
                        enabled: N.gestures
                        acceptedButtons: Qt.LeftButton
                        preventStealing: true
                        property point origin
                        property string startPage: ""
                        onPressed: mouse => {
                            origin = mapToItem(null,mouse.x,mouse.y);
                            startPage = N.page;
                        }
                        onCanceled: startPage = ""
                        onReleased: mouse => {
                            const point = mapToItem(null,mouse.x,mouse.y);
                            const target = Motion.gesture(startPage,point.x-origin.x,point.y-origin.y,N.gestures && startPage === N.page);
                            startPage = "";
                            if (target === "close") N.close();
                            else if (target) N.open(target,display.modelData.name);
                        }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 5
                            width: 32
                            height: 3
                            radius: 2
                            color: swipeZone.pressed ? N.c.accent : Qt.alpha(N.c.muted,0.48)
                        }
                    }
                    Row {
                        visible: sheet.control
                        anchors.right: parent.right
                        anchors.rightMargin: 52
                        y: 10
                        Tile {
                            symbol: "settings"
                            hint: N.tr("Configurações", "Settings")
                            onClicked: N.open("settings")
                        }
                        Tile {
                            symbol: "power_settings_new"
                            hint: N.titles.power
                            onClicked: N.open("power")
                        }
                    }
                    Tile {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        y: 10
                        symbol: "close"
                        hint: "Esc"
                        onClicked: N.close()
                    }
                    Loader {
                        id: body
                        anchors.fill: parent
                        anchors.margins: N.inset
                        anchors.topMargin: 50
                        focus: true
                        active: panel.visible
                        source: active ? "modules/" + ({
                                overview: "Overview",
                                control: "Control",
                                dashboard: "Dashboard",
                                notifications: "Inbox",
                                settings: "Settings",
                                shortcuts: "Settings",
                                wallpaper: "Gallery",
                                power: "Power"
                            }[N.page] || "Spotlight") + ".qml" : ""
                        onLoaded: {
                            entrance.stop();
                            if (N.ms > 0) entrance.restart();
                            else sheet.reveal = 1;
                        }
                        Keys.onEscapePressed: N.close()
                    }
                }
                Shortcut {
                    sequence: "Escape"
                    onActivated: N.close()
                }
            }
        }
    }
}
