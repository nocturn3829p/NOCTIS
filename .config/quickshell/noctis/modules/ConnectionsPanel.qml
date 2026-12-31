pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Networking
import Quickshell.Bluetooth
import "../components"
import "../services"

Column {
    id: root
    property string mode: ""
    property var adapter: Bluetooth.defaultAdapter
    property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    spacing: 4
    Binding {
        target: root.wifi
        property: "scannerEnabled"
        value: true
        when: root.visible && !!root.wifi && root.mode === "wifi"
        restoreMode: Binding.RestoreBindingOrValue
    }
    Binding {
        target: root.adapter
        property: "discovering"
        value: true
        when: root.visible && !!root.adapter?.enabled && root.mode === "bt"
        restoreMode: Binding.RestoreBindingOrValue
    }
    Repeater {
        model: root.mode === "wifi" && root.wifi ? root.wifi.networks.values : []
        Column {
            id: network
            required property var modelData
            width: root.width
            Tile {
                width: parent.width
                filled: true
                selected: network.modelData.connected
                text: network.modelData.name || "SSID"
                enabled: !network.modelData.stateChanging
                onClicked: {
                    let ap = network.modelData;
                    if (ap.connected)
                        ap.disconnect();
                    else if (ap.known || ap.security === WifiSecurityType.Open)
                        ap.connect();
                    else if ([WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(ap.security)) {
                        pwd.visible = !pwd.visible;
                        if (pwd.visible)
                            pwd.forceActiveFocus();
                    } else
                        N.exec("nm-connection-editor");
                }
            }
            Field {
                id: pwd
                visible: false
                width: parent.width
                placeholderText: N.tr("Senha de rede   ↵", "Password   ↵")
                echoMode: TextInput.Password
                onAccepted: {
                    network.modelData.connectWithPsk(text);
                    clear();
                    visible = false;
                }
            }
            Connections {
                target: network.modelData
                function onConnectionFailed(reason) {
                    N.alert(N.tr("Não foi possível conectar", "Connection failed"));
                }
            }
        }
    }
    Repeater {
        model: root.mode === "bt" ? Bluetooth.devices.values : []
        Tile {
            required property var modelData
            width: root.width
            filled: true
            text: modelData.name || modelData.address
            selected: modelData.connected
            enabled: !modelData.pairing
            onClicked: if (modelData.connected)
                modelData.disconnect()
            else if (modelData.paired)
                modelData.connect()
            else
                modelData.pair()
        }
    }
    Tile {
        visible: root.mode !== ""
        text: N.tr("Opções avançadas", "Advanced options")
        onClicked: {
            N.close();
            N.exec(root.mode === "bt" ? "blueman-manager" : "nm-connection-editor");
        }
    }
}
