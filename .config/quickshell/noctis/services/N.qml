pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import "Style.js" as Style
import "Motion.js" as Motion
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.UPower

Singleton {
    id: n
    readonly property string home: Quickshell.env("HOME")
    readonly property string cli: home + "/.local/bin/noctis"
    property var p: ({})
    property string preview: ""
    readonly property var savedStyle: p.studio?.active || Object.assign({}, Style.standard, p.appearance || {})
    property var draftStyle: null
    readonly property var styleNow: draftStyle || savedStyle
    readonly property var basePalette: preview && p.preview ? p.preview[preview] : p.colors || {}
    readonly property var c: Style.palette(basePalette, styleNow.tint, preview || p.mode)
    property string page: ""
    property string output: ""
    property string query: ""
    property string feedback: ""
    property var stats: ({})
    readonly property bool canMute: !p.game && (!external || typeof stats.dunst === "boolean")
    readonly property bool muted: typeof stats.dunst === "boolean" ? stats.dunst : !!p.dnd
    property var forecast: ({})
    readonly property int gap: styleNow.gap
    readonly property int inset: 14
    readonly property int corner: styleNow.corner
    readonly property int icon: 19
    readonly property int barHeight: styleNow.bar
    readonly property int dockIcon: styleNow.dock
    readonly property int compact: Math.max(12, Math.min(16, (p.size || 14) - 1))
    readonly property bool external: Quickshell.env("NOCTIS_EXTERNAL_NOTIFICATIONS") === "1"
    readonly property string unavailable: tr("Indisponível", "Unavailable")
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (n.page && !Quickshell.screens.some(s => s.name === n.output))
                n.close();
        }
    }
    property var toast: null
    property var live: []
    property var sink: Pipewire.defaultAudioSink
    property var mic: Pipewire.defaultAudioSource
    property var player: Mpris.players.values.find(x => x.isPlaying) || Mpris.players.values[0] || null
    property var battery: UPower.displayDevice
    property var active: Hyprland.activeToplevel
    property var windows: Hyprland.toplevels.values
    property var apps: DesktopEntries.applications.values
    readonly property string pace: p.effects?.preset || "custom"
    readonly property bool gestures: p.effects?.gestures !== false
    readonly property var timing: Motion.timing(!!p.motion && !p.game, p.duration, pace === "reduced")
    readonly property int ms: timing.fade
    readonly property int travel: timing.travel
    property bool en: p.language === "en_US"
    property var now: time.date
    property string clock: Qt.formatDateTime(now, p.clock12 ? "hh:mm AP" : "HH:mm")
    property var titles: ({
            dashboard: tr("Painel", "Dashboard"),
            launcher: "Noctis Spotlight",
            control: tr("Central de controle", "Control center"),
            notifications: tr("Notificações", "Notifications"),
            power: tr("Energia", "Power"),
            settings: "Noctis Settings",
            wallpaper: tr("Papéis de parede", "Wallpapers"),
            clipboard: tr("Área de transferência", "Clipboard"),
            overview: tr("Visão geral", "Overview"),
            switch: tr("Janelas", "Windows"),
            shortcuts: tr("Atalhos", "Shortcuts")
        })
    function tr(pt, english) {
        return en ? english : pt;
    }
    function exec(...args) {
        Quickshell.execDetached(args.map(String));
    }
    function run(...args) {
        if (["lock", "terminal", "browser", "files", "file", "info", "updates"].includes(args[0])) {
            exec(cli, ...args);
            return;
        }
        action.createObject(n, {
            running: true,
            command: [cli, "--qml", ...args.map(String)]
        });
    }
    property Component action: Component {
        Process {
            id: job
            stderr: StdioCollector {
                id: errors
            }
            onExited: (code, status) => {
                if (code || status) {
                    const message = errors.text.trim().split("\n").pop() || command[2] + " · " + code;
                    console.error(message);
                    n.alert(message);
                }
                if (["energy", "brightness", "record", "gamemode", "lightUp", "lightDown"].includes(command[2]) || ["nightLight", "dnd"].includes(command[3]))
                    n.refreshStats();
                destroy();
            }
        }
    }
    function save(k, v) {
        run("set", k, JSON.stringify(v));
    }
    function open(name, screen = "") {
        output = screen || (page && output) || Hyprland.focusedMonitor?.name || Quickshell.screens[0]?.name || "";
        query = "";
        page = name;
        if (["control", "dashboard", "settings", "notifications"].includes(name))
            refreshStats();
    }
    function captureScreen(kind) {
        close();
        // A central pode ser destruída, o singleton permanece ativo.
        Qt.callLater(() => n.run(kind));
    }
    function close() {
        page = "";
    }
    function toggle(name, screen = "") {
        if (page === name && (!screen || output === screen))
            close();
        else
            open(name, screen);
    }
    function focus(w) {
        w.wayland?.activate();
        close();
    }
    function workspace(i) {
        Hyprland.dispatch("hl.dsp.focus({workspace=" + Math.max(1, Math.min(10, i)) + "})");
    }
    function flip(key, item) {
        let a = p[key].slice();
        let i = a.indexOf(item);
        if (i < 0)
            a.push(item);
        else
            a.splice(i, 1);
        save(key, a);
    }
    function launch(app) {
        if (app) {
            app.execute();
            run("recent", app.id);
            close();
        }
    }
    function alert(msg) {
        feedback = msg;
        clear.restart();
    }
    Timer {
        id: clear
        interval: 3500
        onTriggered: n.feedback = ""
    }
    SystemClock {
        id: time
        precision: SystemClock.Minutes
    }
    PwObjectTracker {
        objects: [n.sink, n.mic]
    }
    FileView {
        id: state
        path: n.home + "/.config/noctis/state.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const next = JSON.parse(text());
                if (!next?.colors?.bg || !Array.isArray(next.favorites) || !next.keys)
                    throw new Error("Estado incompleto. Mantendo a configuração anterior.");
                n.p = next;
            } catch (error) {
                console.error(error);
                n.alert(String(error));
            }
        }
        onLoadFailed: error => console.error("state.json", error)
    }
    readonly property bool needsSystem: page === "dashboard" || p.pinned === "system" || !!p.pins?.system
    property bool refreshPending: false
    function refreshStats() {
        if (monitor.running) {
            refreshPending = true;
            return;
        }
        refreshPending = false;
        const controls = page === "control" || p.pinned === "battery" || !!p.pins?.battery;
        monitor.command = [cli, "metrics", needsSystem ? "full" : controls ? "control" : "idle"];
        monitor.running = true;
    }
    Process {
        id: monitor
        onExited: {
            if (n.refreshPending)
                Qt.callLater(n.refreshStats);
        }
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim())
                    return;
                try {
                    const payload = JSON.parse(text);
                    if (payload && typeof payload === "object")
                        n.stats = Object.assign({}, n.stats, payload);
                } catch (error) {
                    console.warn("NOCTIS · stats", String(error));
                }
            }
        }
    }
    Process {
        id: weather
        command: [n.cli, "weather"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim())
                    return;
                try {
                    const payload = JSON.parse(text);
                    if (payload && typeof payload === "object")
                        n.forecast = payload;
                } catch (error) {
                    console.warn("NOCTIS · forecast", String(error));
                }
            }
        }
    }
    Timer {
        interval: n.needsSystem || n.page === "control" ? 3000 : 30000
        running: !!n.p.colors && (!n.p.game || n.page === "control")
        repeat: true
        triggeredOnStart: true
        onTriggered: n.refreshStats()
    }
    Timer {
        interval: 1800000
        running: !!n.p.weather || n.p.schedule === "sun"
        repeat: true
        triggeredOnStart: true
        onTriggered: weather.running = true
    }
    Timer {
        interval: 60000
        repeat: true
        running: !!n.p.colors && (n.p.schedule !== "manual" || !!n.p.notes?.alarm || !!n.p.notes?.[Qt.formatDate(n.now, "yyyy-MM-dd")])
        onTriggered: n.run("tick")
    }
    Timer {
        interval: Math.max(1, n.p.interval || 0) * 60000
        repeat: true
        running: n.p.interval > 0 && !n.p.game
        onTriggered: n.run("shuffle")
    }
    property bool playingGame: !!p.games?.length && windows.some(w => p.games.includes(w.lastIpcObject.class))
    onPlayingGameChanged: run("auto", playingGame ? "on" : "off")
}
