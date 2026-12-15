import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland
import "nmcli.js" as Nmcli

PanelWindow {
    id: root
    signal settingsClicked()
    signal powerClicked()

    property string expanded: "" // "wifi", "bt" or ""
    property bool wifiOn: false
    property var networks: []
    property string connecting: ""
    property string passwordFor: ""
    property int brightness: -1 // -1 means no backlight

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property BluetoothAdapter bt: Bluetooth.defaultAdapter
    readonly property var profiles: [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
    readonly property int profileIndex: Math.max(0, profiles.indexOf(PowerProfiles.profile))
    readonly property var activeNetwork: networks.find(n => n.active)
    readonly property var connectedDevice: Bluetooth.devices.values.find(d => d.connected)

    function toggle() {
        visible = !visible;
        if (visible) {
            expanded = "";
            passwordFor = "";
            wifiState.running = true;
            brightnessRead.running = true;
            keys.forceActiveFocus();
        }
    }

    function toggleExpanded(name) {
        expanded = expanded === name ? "" : name;
        passwordFor = "";
        if (expanded === "wifi" && wifiOn) wifiScan.running = true;
        if (bt?.enabled) bt.discovering = expanded === "bt";
    }

    function cycleProfile() {
        const available = PowerProfiles.hasPerformanceProfile ? profiles : profiles.slice(0, 2);
        PowerProfiles.profile = available[(available.indexOf(PowerProfiles.profile) + 1) % available.length];
    }

    function connectTo(net, password) {
        if (net.active || connecting) return;
        connecting = net.ssid;
        connectProc.ssid = net.ssid;
        // shortcut: the password is on nmcli's command line (briefly visible in ps), switch to an nm secret agent if that matters
        connectProc.command = password ? ["nmcli", "dev", "wifi", "connect", net.ssid, "password", password]
                                       : ["nmcli", "dev", "wifi", "connect", net.ssid];
        connectProc.running = true;
    }

    function setBrightness(v) {
        brightness = Math.round(v);
        Quickshell.execDetached(["brightnessctl", "set", brightness + "%"]);
    }

    visible: false
    onVisibleChanged: if (!visible && bt?.enabled) bt.discovering = false
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "quickshell-controlcenter"

    IpcHandler {
        target: "controlcenter"
        function toggle(): void { root.toggle(); }
    }

    PwObjectTracker { objects: [root.sink, root.source] }

    Process {
        id: wifiState
        command: ["nmcli", "-t", "-f", "WIFI", "general"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.wifiOn = text.trim() === "enabled";
                if (root.wifiOn) wifiScan.running = true;
                else root.networks = [];
            }
        }
    }

    Process {
        id: wifiScan
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]
        stdout: StdioCollector { onStreamFinished: root.networks = Nmcli.parseWifiList(text) }
    }

    Process {
        id: wifiToggle
        onExited: wifiState.running = true
    }

    Process {
        id: connectProc
        property string ssid
        onExited: code => {
            root.connecting = "";
            // a secured network nmcli has no saved password for fails, so ask for one
            root.passwordFor = code === 0 ? "" : ssid;
            wifiScan.running = true;
        }
    }

    Process {
        id: brightnessRead
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",");
                root.brightness = f[1] === "backlight" ? parseInt(f[3]) : -1;
            }
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.visible = false
    }

    MouseArea { anchors.fill: parent; onClicked: root.visible = false }

    component IconButton: Rectangle {
        id: button
        property string icon
        property color tint: Theme.text
        signal clicked()

        width: 34
        height: 34
        radius: 10
        color: buttonArea.containsMouse ? Theme.overlay : Theme.surface

        Text {
            anchors.centerIn: parent
            text: button.icon
            color: button.tint
            font { family: Theme.font; pixelSize: 16 }
        }

        MouseArea {
            id: buttonArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    component Tile: Rectangle {
        id: tile
        property string icon
        property string label
        property string sub
        property bool active
        property bool expandable: false
        property bool open: false
        signal clicked()
        signal expand()

        width: 171
        height: 58
        radius: 12
        color: active ? Theme.cobalt : Theme.surface
        border.color: open ? Theme.magenta : active ? Theme.electric : Theme.overlay
        Behavior on color { ColorAnimation { duration: 120 } }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.clicked()
        }

        Row {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tile.icon
                color: Theme.text
                font { family: Theme.font; pixelSize: 19 }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: tile.width - 54 - (tile.expandable ? 26 : 0)

                Text {
                    width: parent.width
                    text: tile.label
                    color: Theme.text
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: 13; bold: true }
                }

                Text {
                    width: parent.width
                    text: tile.sub
                    color: tile.active ? Theme.text : Theme.muted
                    opacity: tile.active ? 0.8 : 1
                    elide: Text.ElideRight
                    font { family: Theme.font; pixelSize: 11 }
                }
            }
        }

        Rectangle {
            visible: tile.expandable
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 6 }
            width: 26
            radius: 8
            color: chevronArea.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"

            Text {
                anchors.centerIn: parent
                text: tile.open ? "" : ""
                color: Theme.text
                font { family: Theme.font; pixelSize: 12 }
            }

            MouseArea {
                id: chevronArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: tile.expand()
            }
        }
    }

    component SliderRow: Row {
        id: sliderRow
        property string icon
        property real value
        property real from: 0
        property real to: 1
        property real stepSize: 0
        property bool muted: false
        signal moved(real value)
        signal iconClicked()

        spacing: 10

        Text {
            width: 24
            anchors.verticalCenter: parent.verticalCenter
            text: sliderRow.icon
            color: sliderRow.muted ? Theme.muted : Theme.electric
            font { family: Theme.font; pixelSize: 17 }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: sliderRow.iconClicked()
            }
        }

        StyledSlider {
            width: sliderRow.width - 24 - 44 - 2 * sliderRow.spacing
            anchors.verticalCenter: parent.verticalCenter
            value: sliderRow.value
            from: sliderRow.from
            to: sliderRow.to
            stepSize: sliderRow.stepSize
            onMoved: v => sliderRow.moved(v)
        }

        Text {
            width: 44
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: Math.round((sliderRow.value - sliderRow.from) / (sliderRow.to - sliderRow.from) * 100) + "%"
            color: Theme.muted
            font { family: Theme.font; pixelSize: 12 }
        }
    }

    Rectangle {
        id: panel
        x: parent.width - width - 5
        y: 46 // just under the bar
        width: 380
        height: content.implicitHeight + 28
        radius: Theme.radius
        color: Theme.base
        border.color: Theme.cobalt
        border.width: 2

        MouseArea { anchors.fill: parent } // swallow clicks inside the panel

        Column {
            id: content
            x: 14
            y: 14
            width: parent.width - 28
            spacing: 14

            // Header: clock, settings, power
            Item {
                width: parent.width
                height: 44

                Column {
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        text: Qt.formatDateTime(clock.date, "hh:mm")
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 22; bold: true }
                    }

                    Text {
                        text: Qt.formatDateTime(clock.date, "dddd, dd MMMM")
                        color: Theme.violet
                        font { family: Theme.font; pixelSize: 11 }
                    }

                    SystemClock { id: clock; precision: SystemClock.Minutes }
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    IconButton {
                        icon: "󰒓"
                        tint: Theme.electric
                        onClicked: { root.visible = false; root.settingsClicked(); }
                    }

                    IconButton {
                        icon: "⏻"
                        tint: Theme.magenta
                        onClicked: { root.visible = false; root.powerClicked(); }
                    }
                }
            }

            // Quick toggles
            Grid {
                columns: 2
                spacing: 10

                Tile {
                    icon: root.wifiOn ? "󰖩" : "󰖪"
                    label: "Wi-Fi"
                    sub: !root.wifiOn ? "Off" : root.activeNetwork?.ssid ?? "Not connected"
                    active: root.wifiOn
                    expandable: true
                    open: root.expanded === "wifi"
                    onClicked: {
                        wifiToggle.command = ["nmcli", "radio", "wifi", root.wifiOn ? "off" : "on"];
                        wifiToggle.running = true;
                    }
                    onExpand: root.toggleExpanded("wifi")
                }

                Tile {
                    icon: root.bt?.enabled ? "󰂯" : "󰂲"
                    label: "Bluetooth"
                    sub: !root.bt ? "Unavailable" : !root.bt.enabled ? "Off" : root.connectedDevice?.name ?? "On"
                    active: root.bt?.enabled ?? false
                    expandable: !!root.bt
                    open: root.expanded === "bt"
                    onClicked: if (root.bt) root.bt.enabled = !root.bt.enabled
                    onExpand: root.toggleExpanded("bt")
                }

                Tile {
                    icon: ["󰾆", "󰾅", "󰓅"][root.profileIndex]
                    label: "Power"
                    sub: ["Power saver", "Balanced", "Performance"][root.profileIndex]
                    active: root.profileIndex !== 1
                    onClicked: root.cycleProfile()
                }

                Tile {
                    icon: "󰖔"
                    label: "Night light"
                    sub: Settings.values.nightLight ? "On" : "Off"
                    active: Settings.values.nightLight
                    onClicked: Settings.values.nightLight = !Settings.values.nightLight
                }

                Tile {
                    icon: Settings.values.dnd ? "󰂛" : "󰂚"
                    label: "Do Not Disturb"
                    sub: Settings.values.dnd ? "Only critical" : "Off"
                    active: Settings.values.dnd
                    onClicked: Settings.values.dnd = !Settings.values.dnd
                }
            }

            // Wi-Fi network list
            Rectangle {
                visible: root.expanded === "wifi"
                width: parent.width
                height: wifiList.implicitHeight + 12
                radius: 12
                color: Theme.surface

                Column {
                    id: wifiList
                    x: 6
                    y: 6
                    width: parent.width - 12

                    Text {
                        visible: root.networks.length === 0
                        padding: 8
                        text: root.wifiOn ? "Scanning…" : "Wi-Fi is off"
                        color: Theme.muted
                        font { family: Theme.font; pixelSize: 12 }
                    }

                    Repeater {
                        model: root.networks.slice(0, 8)

                        Column {
                            id: netItem
                            required property var modelData
                            width: wifiList.width

                            Rectangle {
                                width: parent.width
                                height: 34
                                radius: 8
                                color: netArea.containsMouse ? Theme.overlay : "transparent"

                                Row {
                                    x: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 10

                                    Text {
                                        text: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"][Math.min(4, Math.floor(netItem.modelData.signal / 20))]
                                        color: netItem.modelData.active ? Theme.magenta : Theme.electric
                                        font { family: Theme.font; pixelSize: 15 }
                                    }

                                    Text {
                                        width: wifiList.width - 90
                                        text: netItem.modelData.ssid
                                        color: Theme.text
                                        elide: Text.ElideRight
                                        font { family: Theme.font; pixelSize: 12; bold: netItem.modelData.active }
                                    }

                                    Text {
                                        text: root.connecting === netItem.modelData.ssid ? "…"
                                            : netItem.modelData.active ? "" : netItem.modelData.secure ? "" : ""
                                        color: Theme.muted
                                        font { family: Theme.font; pixelSize: 12 }
                                    }
                                }

                                MouseArea {
                                    id: netArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.connectTo(netItem.modelData, "")
                                }
                            }

                            Rectangle {
                                visible: root.passwordFor === netItem.modelData.ssid
                                width: parent.width
                                height: 34
                                radius: 8
                                color: Theme.base
                                border.color: Theme.magenta

                                TextInput {
                                    id: password
                                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: TextInput.Password
                                    color: Theme.text
                                    font { family: Theme.font; pixelSize: 12 }
                                    onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
                                    Keys.onReturnPressed: root.connectTo(netItem.modelData, text)
                                    Keys.onEnterPressed: root.connectTo(netItem.modelData, text)
                                    Keys.onEscapePressed: root.passwordFor = ""

                                    Text {
                                        visible: !password.text
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Password, then Enter"
                                        color: Theme.muted
                                        font: password.font
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Bluetooth device list
            Rectangle {
                visible: root.expanded === "bt"
                width: parent.width
                height: btList.implicitHeight + 12
                radius: 12
                color: Theme.surface

                Column {
                    id: btList
                    readonly property var devices: Bluetooth.devices.values.filter(d => d.name).slice(0, 8)
                    x: 6
                    y: 6
                    width: parent.width - 12

                    Text {
                        visible: btList.devices.length === 0
                        padding: 8
                        text: root.bt?.enabled ? "Looking for devices…" : "Bluetooth is off"
                        color: Theme.muted
                        font { family: Theme.font; pixelSize: 12 }
                    }

                    Repeater {
                        model: btList.devices

                        Rectangle {
                            id: devItem
                            required property BluetoothDevice modelData
                            width: btList.width
                            height: 34
                            radius: 8
                            color: devArea.containsMouse ? Theme.overlay : "transparent"

                            Row {
                                x: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 10

                                Text {
                                    text: "󰂱"
                                    color: devItem.modelData.connected ? Theme.magenta : Theme.electric
                                    font { family: Theme.font; pixelSize: 15 }
                                }

                                Text {
                                    width: btList.width - 140
                                    text: devItem.modelData.name
                                    color: Theme.text
                                    elide: Text.ElideRight
                                    font { family: Theme.font; pixelSize: 12; bold: devItem.modelData.connected }
                                }

                                Text {
                                    text: devItem.modelData.connected ? "Connected" : devItem.modelData.paired ? "Paired" : "Pair"
                                    color: Theme.muted
                                    font { family: Theme.font; pixelSize: 11 }
                                }
                            }

                            MouseArea {
                                id: devArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const d = devItem.modelData;
                                    if (d.connected) d.disconnect();
                                    else if (d.paired) d.connect();
                                    else d.pair();
                                }
                            }
                        }
                    }
                }
            }

            // Sliders
            SliderRow {
                visible: !!root.sink?.audio
                width: parent.width
                icon: root.sink?.audio?.muted ? "󰖁" : "󰕾"
                muted: root.sink?.audio?.muted ?? false
                value: root.sink?.audio?.volume ?? 0
                onMoved: v => root.sink.audio.volume = v
                onIconClicked: root.sink.audio.muted = !root.sink.audio.muted
            }

            SliderRow {
                visible: !!root.source?.audio
                width: parent.width
                icon: root.source?.audio?.muted ? "󰍭" : "󰍬"
                muted: root.source?.audio?.muted ?? false
                value: root.source?.audio?.volume ?? 0
                onMoved: v => root.source.audio.volume = v
                onIconClicked: root.source.audio.muted = !root.source.audio.muted
            }

            SliderRow {
                visible: root.brightness >= 0
                width: parent.width
                icon: "󰃟"
                from: 1 // 0% would turn the screen off
                to: 100
                stepSize: 1
                value: root.brightness
                onMoved: v => root.setBrightness(v)
            }
        }
    }
}
