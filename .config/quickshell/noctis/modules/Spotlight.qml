pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../components"
import "../services"

FocusScope {
    id: root
    focus: true
    property string q: search.text.trim()
    property var extra: []
    function score(str, term) {
        let pos = -1, total = 0;
        for (let c of term.toLowerCase()) {
            let i = str.toLowerCase().indexOf(c, pos + 1);
            if (i < 0)
                return -1;
            total += i - pos - 1;
            pos = i;
        }
        return total;
    }
    function results() {
        const s = q.slice(1).trim();
        if (N.page === "clipboard")
            return extra.map(line => ({
                        name: line,
                        go: () => N.run("clip", line)
                    }));
        if (q.startsWith(">"))
            return s ? [
                {
                    name: "Executar   " + s,
                    go: () => N.exec("bash", "-lc", s)
                }
            ] : [];
        if (q.startsWith("?"))
            return [
                {
                    name: "Web   " + s,
                    go: () => N.exec("xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(s))
                }
            ];
        if (["#", ":", "="].includes(q[0]))
            return extra.map(x => ({
                        name: x,
                        go: () => N.run(q[0] === "#" ? "file" : "copy", x)
                    }));
        if (q.startsWith("@"))
            return N.windows.filter(w => score(w.title, s) >= 0).map(w => ({
                        name: (w.workspace?.name || "") + "    " + w.title,
                        go: () => w.wayland?.activate()
                    }));
        if (q.startsWith("/"))
            return Object.keys(N.p.stored).filter(k => score(k, s) >= 0).map(k => ({
                        name: k,
                        go: () => {
                            N.open("settings");
                            N.query = k;
                        }
                    }));
        let actions = [["Alternar tema", "theme", "toggle"], ["Play / Pause", "play"], ["Próxima música", "next"], ["Música anterior", "previous"], ["Energia", "power"], ["Configurações", "settings"]];
        let entries = N.apps.map(a => ({
                    name: a.name,
                    app: a,
                    rank: score(a.name, q),
                    go: () => N.launch(a)
                })).filter(i => i.rank >= 0);
        let order = N.p.favorites.concat(N.p.recent);
        function rank(a) {
            const k = order.indexOf(a.app.id);
            return a.rank * 100 + (k < 0 ? 99 : k);
        }
        return actions.filter(a => q && score(a[0], q) >= 0).map(a => ({
                    name: a[0],
                    go: () => N.run(...a.slice(1))
                })).concat(entries.sort((a, b) => rank(a) - rank(b)).slice(0, 70));
    }
    function choose(i) {
        const entry = list.model[i];
        if (!entry || worker.running)
            return;
        const previous = N.page;
        entry.go();
        if (N.page === previous)
            N.close();
    }
    Process {
        id: worker
        property string term
        stdout: StdioCollector {
            onStreamFinished: {
                if (worker.term === root.q)
                    root.extra = text.trim().split("\n").filter(Boolean);
                else
                    debounce.restart();
            }
        }
    }
    Timer {
        id: debounce
        interval: 170
        onTriggered: if (!worker.running && (["#", ":", "="].includes(root.q[0]) || N.page === "clipboard")) {
            worker.term = root.q;
            worker.command = [N.cli, "search", N.page === "clipboard" ? "clip" : root.q[0], N.page === "clipboard" ? root.q : root.q.slice(1).trim()];
            worker.running = true;
        }
    }
    Component.onCompleted: {
        search.forceActiveFocus();
        debounce.restart();
        if (N.page === "switch" && list.count > 1)
            list.currentIndex = 1;
    }
    Field {
        id: search
        focus: true
        width: parent.width
        text: ["overview", "switch"].includes(N.page) ? "@" : ""
        placeholderText: N.page === "clipboard" ? "Filtrar" : N.tr("Pesquisar   ·   >   =   @   #   :   ?   /", "Search   ·   >   =   @   #   :   ?   /")
        onTextChanged: {
            root.extra = [];
            list.currentIndex = 0;
            debounce.restart();
        }
        onAccepted: root.choose(Math.max(0, list.currentIndex))
        Keys.onDownPressed: list.incrementCurrentIndex()
        Keys.onTabPressed: list.incrementCurrentIndex()
        Keys.onUpPressed: list.decrementCurrentIndex()
    }
    ListView {
        id: list
        anchors.fill: parent
        anchors.topMargin: 58
        clip: true
        spacing: 4
        keyNavigationWraps: true
        model: root.results()
        delegate: Tile {
            id: entry
            required property var modelData
            required property int index
            width: list.width
            height: 48
            selected: ListView.isCurrentItem
            onClicked: root.choose(index)
            Image {
                x: 12
                y: 10
                width: 28
                height: 28
                source: entry.modelData.app ? Quickshell.iconPath(entry.modelData.app.icon, "application-x-executable") : ""
            }
            LabelText {
                x: 54
                width: parent.width - 104
                anchors.verticalCenter: parent.verticalCenter
                text: entry.modelData.name
                color: entry.selected ? N.c.bg : N.c.fg
            }
            Tile {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: !!entry.modelData.app
                contentItem: LabelText {
                    horizontalAlignment: Text.AlignHCenter
                    color: entry.selected ? N.c.bg : N.c.accent
                    text: N.p.favorites.includes(entry.modelData.app?.id) ? "★" : "☆"
                }
                onClicked: N.flip("favorites", entry.modelData.app.id)
            }
        }
    }
}
