pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../services"
import "../components"

Item {
    id: root
    property var english: ["Appearance", "Themes", "Colors", "Wallpapers", "Typography", "Icons", "Cursor", "Bar", "Dock", "Widgets", "Dashboard", "Notifications", "Control center", "Motion", "Transparency", "Shadows", "Blur", "Windows", "Workspaces", "Monitors", "Keyboard", "Mouse", "Touchpad", "Shortcuts", "Audio", "Network", "Bluetooth", "Power", "Lock screen", "Default apps", "Autostart", "Gaming", "Privacy", "Updates", "About"]
    property var groups: [["Aparência", "language contrast size"], ["Temas", "theme schedule day night dynamic"], ["Cores", "accent"], ["Wallpapers", "directory wallDark wallLight interval outputs stars"], ["Tipografia", "font size"], ["Ícones", "icons"], ["Cursor", "cursor"], ["Barra superior", "bar hide clock12"], ["Dock", "dock autoHideDock zoom favorites"], ["Widgets", "widgets pinned pinX pinY width locked"], ["Dashboard", "weather latitude longitude analog clock12"], ["Notificações", "history blocked dnd"], ["Central de controle", "nightLight airplane"], ["Animações", "motion duration software"], ["Transparência", "opacity"], ["Sombras", "shadow"], ["Blur", "blur"], ["Janelas", "layout gaps"], ["Workspaces", "workspaces"], ["Monitores", "screen scale"], ["Teclado", "keyboard"], ["Mouse", "pointer"], ["Touchpad", "natural"], ["Atalhos", "bindings"], ["Áudio", "control"], ["Rede", "control"], ["Bluetooth", "control"], ["Energia", "idle sleep"], ["Tela de bloqueio", "lock"], ["Aplicativos padrão", "terminal browser files"], ["Inicialização automática", "autostart"], ["Modo gamer", "games vrr"], ["Privacidade", "clipboard history weather"], ["Atualizações", "updates"], ["Sobre a NOCTIS", "version"]]
    property int group: N.page === "shortcuts" ? 23 : 0
    property var names: ({
            language: "Idioma",
            contrast: "Alto contraste",
            size: "Fonte · px",
            theme: "Tema",
            schedule: "Alternância",
            day: "Início do dia",
            night: "Início da noite",
            dynamic: "Matugen",
            accent: "Destaque #RRGGBB",
            directory: "Pasta de imagens",
            interval: "Troca · min",
            font: "Família",
            icons: "Tema de ícones",
            cursor: "Cursor",
            bar: "Posição",
            hide: "Ocultar",
            clock12: "Relógio de 12 h",
            dock: "Exibir dock",
            software: "Software · reiniciar",
        autoHideDock: "Ocultar dock",
        zoom: "Ampliar ícones",
            favorites: "Favoritos",
            pinned: "Fixar no desktop",
            locked: "Fixar posição",
            width: "Largura",
            weather: "Open-Meteo",
            latitude: "Latitude",
            longitude: "Longitude",
            analog: "Analógico",
            history: "Salvar histórico",
            blocked: "Bloqueados",
            dnd: "Não perturbe",
            nightLight: "Luz noturna",
            airplane: "Modo avião",
            motion: "Movimento",
            duration: "Duração · ms",
            opacity: "Opacidade",
            shadow: "Sombras",
            blur: "Desfoque",
            layout: "Layout",
            gaps: "Espaçamento",
            workspaces: "Indicadores",
            screen: "Saída",
            scale: "Escala",
            keyboard: "Layout",
            pointer: "Sensibilidade",
            natural: "Rolagem natural",
            idle: "Bloqueio por inatividade",
            sleep: "Suspensão · min",
            browser: "Navegador",
            files: "Arquivos",
            games: "Classes de jogos",
            clipboard: "Registrar clipes",
            autostart: "Programas",
            wallDark: "Fundo escuro",
            wallLight: "Fundo claro",
            outputs: "Por monitor",
            stars: "Fundos favoritos"
        })
    property var entries: {
        let a = [];
        groups.forEach((g, i) => g[1].split(" ").forEach(k => {
                if (k === "bindings")
                    Object.keys(N.p.keys).forEach(b => a.push({
                            k: b,
                            i: i,
                            bind: true
                        }));
                else
                    a.push({
                        k: k,
                        i: i,
                        bind: false
                    });
            }));
        return a;
    }
    function label(e) {
        return e.bind || N.en ? e.k : names[e.k] || e.k;
    }
    function set(e, v) {
        if (e.bind) {
            let a = Object.assign({}, N.p.bindings);
            a[e.k] = v;
            N.save("bindings", a);
        } else
            N.save(e.k, v);
    }
    Field {
        id: filter
        width: parent.width
        placeholderText: N.tr("Buscar configuração", "Search settings")
        text: N.query
    }
    RowLayout {
        anchors.fill: parent
        anchors.topMargin: 56
        spacing: 14
        ListView {
            Layout.preferredWidth: Math.min(210, root.width * .32)
            Layout.fillHeight: true
            clip: true
            model: root.groups
            currentIndex: root.group
            delegate: Tile {
                required property int index
                required property var modelData
                width: ListView.view.width
                text: N.en ? root.english[index] : modelData[0]
                selected: index === root.group
                onClicked: {
                    filter.clear();
                    root.group = index;
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Row {
                spacing: 6
                Repeater {
                    model: ["dark", "light"]
                    Tile {
                        required property string modelData
                        selected: N.p.mode === modelData
                        text: modelData === "dark" ? "Midnight" : "Dawn"
                        onClicked: N.run("theme", modelData)
                        onHoveredChanged: N.preview = hovered ? modelData : ""
                        Component.onDestruction: N.preview = ""
                    }
                }
                Tile {
                    text: N.tr("Confirmar monitor", "Keep display")
                    visible: N.p.pending === true
                    onClicked: N.run("confirm")
                }
            }
            ListView {
                id: list
                Component { id: appearanceHeader; Appearance {} }
                Component { id: motionHeader; MotionSettings {} }
                header: Loader {
                    width: list.width
                    active: (root.group === 0 || root.group === 12) && !filter.text
                    height: active && item ? item.implicitHeight : 0
                    sourceComponent: root.group === 12 ? motionHeader : appearanceHeader
                }
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6
                clip: true
                model: root.entries.filter(e => N.pace === "custom" || !["motion","duration"].includes(e.k)).filter(e => filter.text ? (root.groups[e.i][0] + " " + e.k + " " + root.label(e)).toLowerCase().includes(filter.text.toLowerCase()) : root.group === e.i)
                delegate: Card {
                    id: line
                    required property var modelData
                    property string k: modelData.k
                    property var v: modelData.bind ? N.p.keys[k] : N.p.stored[k]
                    width: list.width
                    height: k === "widgets" && !modelData.bind ? 335 : 60
                    LabelText {
                        x: 12
                        y: 19
                        visible: line.k !== "widgets"
                        width: parent.width * .4
                        text: root.label(line.modelData)
                    }
                    Loader {
                        x: line.k === "widgets" ? 8 : parent.width * .43
                        y: 8
                        width: line.k === "widgets" ? parent.width - 16 : parent.width * .54
                        sourceComponent: line.modelData.bind ? input : line.k === "widgets" ? widgets : line.v === undefined ? command : typeof line.v === "boolean" ? toggle : N.p.options[line.k] || line.k === "screen" ? choice : input
                    }
                    Component {
                        id: toggle
                        Tile {
                            selected: line.k === "dnd" ? N.muted : !!line.v
                            enabled: (line.k !== "dnd" || N.canMute) && (line.k !== "idle" || !N.p.game)
                            text: selected ? "On" : "Off"
                            onClicked: N.save(line.k, !selected)
                        }
                    }
                    Component {
                        id: choice
                        Choice {
                            model: line.k === "screen" ? [""].concat(Quickshell.screens.map(s => s.name)) : N.p.options[line.k] || []
                            currentIndex: model.indexOf(line.v)
                            onActivated: N.save(line.k, currentText)
                        }
                    }
                    Component {
                        id: input
                        Field {
                            text: Array.isArray(line.v) ? line.v.join(", ") : typeof line.v === "object" ? JSON.stringify(line.v) : String(line.v)
                            onAccepted: {
                                try {
                                    let v = Array.isArray(line.v) ? text.split(",").map(s => s.trim()).filter(Boolean) : typeof line.v === "object" ? JSON.parse(text) : typeof line.v === "number" ? Number(text) : text;
                                    root.set(line.modelData, v);
                                } catch (e) {
                                    N.alert(String(e));
                                }
                            }
                        }
                    }
                    Component {
                        id: command
                        Tile {
                            text: line.k === "version" ? "NOCTIS " + (N.p.version || "—") + " · MIT" : "Abrir"
                            enabled: line.k !== "version"
                            onClicked: if (line.k === "control")
                                N.open("control")
                            else
                                N.run(line.k)
                        }
                    }
                    Component {
                        id: widgets
                        Column {
                            Repeater {
                                model: N.p.widgets.concat(N.p.defaults.widgets.filter(w => !N.p.widgets.includes(w)))
                                Row {
                                    id: widgetRow
                                    required property string modelData
                                    required property int index
                                    Tile {
                                        width: 96
                                        text: widgetRow.modelData
                                        selected: N.p.widgets.includes(widgetRow.modelData)
                                        onClicked: N.flip("widgets", widgetRow.modelData)
                                    }
                                    Tile {
                                        symbol: "push_pin"
                                        hint: N.tr("Fixar no desktop", "Pin to desktop")
                                        selected: !!N.p.pins[widgetRow.modelData]
                                        onClicked: {
                                            let pins = Object.assign({}, N.p.pins);
                                            if (selected)
                                                delete pins[widgetRow.modelData];
                                            else
                                                pins[widgetRow.modelData] = [N.p.pinX + 20 * widgetRow.index, N.p.pinY + 30 * widgetRow.index];
                                            N.save("pins", pins);
                                        }
                                    }
                                    Tile {
                                        symbol: "aspect_ratio"
                                        hint: N.tr("Alterar largura", "Resize")
                                        onClicked: {
                                            let sizes = Object.assign({}, N.p.widgetSizes);
                                            let current = sizes[widgetRow.modelData] || N.p.width;
                                            sizes[widgetRow.modelData] = current >= 600 ? 340 : current + 80;
                                            N.save("widgetSizes", sizes);
                                        }
                                    }
                                    Tile {
                                        text: "↑"
                                        enabled: widgetRow.index > 0 && widgetRow.index < N.p.widgets.length
                                        onClicked: {
                                            let a = N.p.widgets.slice();
                                            a.splice(widgetRow.index, 1);
                                            a.splice(widgetRow.index - 1, 0, widgetRow.modelData);
                                            N.save("widgets", a);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Flow {
                Layout.fillWidth: true
                Tile {
                    text: N.tr("Exportar", "Export")
                    onClicked: N.run("backup")
                }
                Tile {
                    text: N.tr("Importar", "Import")
                    onClicked: N.run("restore")
                }
                Tile {
                    text: N.tr("Padrões", "Reset")
                    onClicked: reset.open()
                }
                Tile {
                    text: N.tr("Galeria", "Gallery")
                    onClicked: N.open("wallpaper")
                }
            }
        }
    }
    Dialog {
        id: reset
        title: "Restaurar preferências?"
        modal: true
        anchors.centerIn: parent
        standardButtons: Dialog.Ok | Dialog.Cancel
        onAccepted: N.run("reset")
    }
}
