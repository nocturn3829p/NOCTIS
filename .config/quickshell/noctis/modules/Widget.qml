pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../services"
import "../components"

Card {
    id: root
    required property string kind
    height: widget.item ? (widget.item as Item).implicitHeight + 32 : 60
    Loader {
        id: widget
        x: 16
        y: 16
        width: parent.width - 32
        sourceComponent: ({
                clock: clock,
                system: system,
                weather: weather,
                music: music,
                calendar: calendar,
                notes: notes,
                battery: battery,
                tools: tools
            })[root.kind] || null
    }
    Component {
        id: clock
        Column {
            spacing: 6
            LabelText {
                text: (N.now.getHours() < 12 ? N.tr("Bom dia", "Good morning") : N.now.getHours() < 18 ? N.tr("Boa tarde", "Good afternoon") : N.tr("Boa noite", "Good evening")) + ", " + Quickshell.env("USER")
                color: N.c.accent
            }
            LabelText {
                visible: !N.p.analog
                text: N.clock
                font.pixelSize: 50
                font.weight: Font.Light
            }
            Rectangle {
                visible: N.p.analog
                width: 92
                height: 92
                radius: 46
                color: N.c.high
                Repeater {
                    model: [N.now.getHours() * 30 + N.now.getMinutes() / 2, N.now.getMinutes() * 6]
                    Rectangle {
                        required property int index
                        required property real modelData
                        width: 3
                        height: index ? 36 : 23
                        color: index ? N.c.accent : N.c.fg
                        x: 45
                        y: 46 - height
                        transformOrigin: Item.Bottom
                        rotation: modelData
                    }
                }
            }
            LabelText {
                text: N.now.toLocaleDateString(Qt.locale(N.p.language), "dddd, dd MMMM yyyy")
                color: N.c.muted
            }
        }
    }
    Component {
        id: system
        Column {
            property var s: N.stats
            spacing: 6
            LabelText {
                text: "CPU   " + (parent.s.cpu ?? "—") + "%    ·    " + (parent.s.temp ?? "—") + " °C"
                color: N.c.blue
            }
            Row {
                height: 42
                spacing: 2
                Repeater {
                    model: N.stats.graph || []
                    Rectangle {
                        required property real modelData
                        width: Math.max(2, (widget.width - 96) / 48)
                        height: 2 + modelData * .4
                        y: 42 - height
                        radius: 2
                        color: N.c.accent
                    }
                }
            }
            LabelText {
                text: "RAM  " + (parent.s.ram ?? "—") + " GiB    ·    Swap  " + (parent.s.swap ?? "—") + " GiB"
            }
            LabelText {
                text: (parent.s.disk ?? "—") + " GiB livres    ·    " + (parent.s.up ?? "—") + " min online"
            }
            LabelText {
                text: "↓ " + (parent.s.rx ?? "—") + "    ↑ " + (parent.s.tx ?? "—") + " KiB/s"
                color: N.c.muted
            }
            LabelText {
                width: parent.width
                text: parent.s.gpu || ""
                wrapMode: Text.Wrap
            }
        }
    }
    Component {
        id: weather
        Column {
            property var w: N.forecast.current
            spacing: 8
            LabelText {
                text: "Open-Meteo    ·    " + N.p.latitude + "   " + N.p.longitude
                color: N.c.muted
            }
            Tile {
                visible: !N.p.weather
                text: "Ativar clima"
                onClicked: N.save("weather", true)
            }
            LabelText {
                visible: N.p.weather
                text: parent.w ? ((parent.w.weather_code === 0 ? "☀" : parent.w.weather_code < 50 ? "☁" : "☂") + "  " + parent.w.temperature_2m + " °C") : "Sem previsão disponível"
                font.pixelSize: 23
            }
            LabelText {
                visible: N.p.weather
                text: parent.w ? "Sensação " + parent.w.apparent_temperature + "°   ·   " + parent.w.relative_humidity_2m + "%   ·   " + parent.w.wind_speed_10m + " km/h" : ""
            }
            Row {
                spacing: 14
                Repeater {
                    model: N.p.weather && N.forecast.daily ? 3 : 0
                    LabelText {
                        required property int index
                        text: Qt.formatDate(new Date(N.forecast.daily.time[index + 1] * 1000), "ddd") + " " + Math.round(N.forecast.daily.temperature_2m_min[index + 1]) + "°/" + Math.round(N.forecast.daily.temperature_2m_max[index + 1]) + "°"
                        font.pixelSize: 12
                        color: N.c.blue
                    }
                }
            }
        }
    }
    Component {
        id: music
        Player {
            implicitHeight: 146
        }
    }
    Component {
        id: calendar
        Calendar {}
    }
    Component {
        id: notes
        Notes {}
    }
    Component {
        id: battery
        Column {
            spacing: 6
            LabelText {
                text: "Energia   ·   " + (N.stats.profile || "—")
                color: N.c.accent
            }
            LabelText {
                text: N.battery?.isPresent ? Math.round(N.battery.percentage * 100) + "%    ·    " + N.battery.changeRate.toFixed(1) + " W    ·    " + Math.round((N.battery.timeToEmpty || N.battery.timeToFull) / 60) + " min" : "Sem bateria detectada"
            }
            LabelText {
                text: N.battery?.healthSupported ? "Saúde   " + Math.round(N.battery.healthPercentage * 100) + "%" : ""
            }
        }
    }
    Component {
        id: tools
        Flow {
            Repeater {
                model: N.p.favorites
                Tile {
                    required property string modelData
                    property var app: DesktopEntries.byId(modelData)
                    text: app?.name || modelData
                    enabled: !!app
                    onClicked: N.launch(app)
                }
            }
            Tile {
                text: "Clipes"
                onClicked: N.open("clipboard")
            }
            Tile {
                text: "Cor"
                onClicked: {
                    N.close();
                    N.run("color");
                }
            }
            Tile {
                text: "Fundos"
                onClicked: N.open("wallpaper")
            }
            Tile {
                text: "Pacotes"
                onClicked: N.run("updates")
            }
            Tile {
                text: "Bluetooth"
                onClicked: N.exec("blueman-manager")
            }
            Tile {
                text: "Sistema"
                onClicked: N.run("info")
            }
        }
    }
}
