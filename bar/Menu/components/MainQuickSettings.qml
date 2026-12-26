import "../.."
import "../../../"
import "../../../components"
import "../../../services"
import "../../../Settings"
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: root
    spacing: Theme.scaled(12)
    Layout.fillWidth: true

    Component.onCompleted: {
        if (HardwareService.hasBattery) BatteryService.update();
        if (HardwareService.hasBacklight) BrightnessService.update();
    }

    // 1. COMPACT STATUS + UTILITY HEADER
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.scaled(8)

        // Battery chip (clickable -> battery submenu)
        Rectangle {
            visible: HardwareService.hasBattery
            implicitWidth: battLayout.implicitWidth + Theme.scaled(18)
            implicitHeight: Theme.scaled(28)
            radius: height / 2
            color: battMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground
            border.color: (BatteryService.acOnline || battMouse.containsMouse) ? Theme.accentColor : Theme.glassBorder
            border.width: 1
            scale: battMouse.pressed ? 0.95 : 1.0
            Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

            RowLayout {
                id: battLayout
                anchors.centerIn: parent
                spacing: Theme.scaled(5)

                BatteryGlyph {
                    visible: !BatteryService.acOnline && BatteryService.status !== "charging"
                    percentage: Math.max(0, Math.min(100, BatteryService.percentage))
                    charging: false
                    iconColor: BatteryService.percentage <= 15 ? Theme.red : Theme.accentColor
                }

                Text {
                    visible: BatteryService.acOnline || BatteryService.status === "charging"
                    text: Theme.pluggedIcon
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(14)
                    color: Theme.accentColor

                    SequentialAnimation on opacity {
                        running: BatteryService.status === "charging"
                        loops: Animation.Infinite
                        NumberAnimation { from: 1.0; to: 0.35; duration: 750; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.35; to: 1.0; duration: 750; easing.type: Easing.InOutSine }
                    }
                }

                Text {
                    text: {
                        let pct = (BatteryService.percentage >= 0 ? BatteryService.percentage : 0) + "%";
                        if (BatteryService.acOnline && BatteryService.wattage > 0.5 && !BatteryService.isFullyCharged) {
                            return pct + " · " + BatteryService.wattage.toFixed(0) + "W";
                        }
                        return pct;
                    }
                    font.pixelSize: Theme.scaled(11)
                    font.weight: Font.DemiBold
                    color: Theme.text
                }
            }

            MouseArea {
                id: battMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: QuickSettingsService.open("battery")
            }
        }

        Item { Layout.fillWidth: true }

        // Settings Button
        Rectangle {
            width: Theme.scaled(28)
            height: Theme.scaled(28)
            radius: width / 2
            color: setMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground
            border.color: setMouse.containsMouse ? Theme.accentColor : Theme.glassBorder
            border.width: 1
            scale: setMouse.pressed ? 0.94 : 1.0
            Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

            Text {
                anchors.centerIn: parent
                text: "󰒓"
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(14)
                color: setMouse.containsMouse ? Theme.accentColor : Theme.subtext0
            }

            MouseArea {
                id: setMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    QuickSettingsService.close();
                    CenterState.open("Settings");
                }
            }
        }

        // Power Submenu Button
        Rectangle {
            width: Theme.scaled(28)
            height: Theme.scaled(28)
            radius: width / 2
            color: pwrMouse.containsMouse ? Qt.rgba(Theme.powerRed.r, Theme.powerRed.g, Theme.powerRed.b, 0.22) : Theme.cardBackground
            border.color: pwrMouse.containsMouse ? Theme.powerRed : Theme.glassBorder
            border.width: 1
            scale: pwrMouse.pressed ? 0.94 : 1.0
            Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

            Text {
                anchors.centerIn: parent
                text: "󰐥"
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(14)
                color: pwrMouse.containsMouse ? Theme.powerRed : Theme.subtext0
            }

            MouseArea {
                id: pwrMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: QuickSettingsService.open("power")
            }
        }
    }

    // 2. HERO CONNECTIVITY PILLS (Network & Bluetooth)
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.scaled(8)
        visible: HardwareService.hasNetworking || HardwareService.hasBluetooth

        // Network Hero Pill
        Rectangle {
            visible: HardwareService.hasNetworking
            Layout.fillWidth: true
            implicitHeight: Theme.scaled(54)
            radius: Theme.scaled(18)
            readonly property bool active: !WifiService.isAirplane && WifiService.currentState === "connected"
            color: active ? Theme.accentColor : (wifiTileMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground)
            border.color: active ? "transparent" : Theme.glassBorder
            border.width: 1
            scale: wifiTileMouse.pressed ? 0.97 : 1.0
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
            Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.scaled(12)
                anchors.rightMargin: Theme.scaled(8)
                spacing: Theme.scaled(8)

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    RowLayout {
                        anchors.fill: parent
                        spacing: Theme.scaled(9)

                        Text {
                            text: WifiService.isAirplane ? "󰀞" : (WifiService.currentState !== "connected" ? "󰤮" : Theme.wifiIconForTier(ResourceService.netSpeedTier))
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(19)
                            color: parent.parent.parent.parent.active ? Colors.on_primary : Theme.subtext0
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: "Wi-Fi"
                                font.pixelSize: Theme.scaled(12)
                                font.weight: Font.Bold
                                color: parent.parent.parent.parent.parent.active ? Colors.on_primary : Theme.text
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: WifiService.isAirplane ? "Airplane" : (WifiService.currentSsid ? WifiService.currentSsid : (WifiService.currentState === "connected" ? "Connected" : "Off"))
                                font.pixelSize: Theme.scaled(10)
                                color: parent.parent.parent.parent.parent.active ? Qt.alpha(Colors.on_primary, 0.82) : Theme.subtext0
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }

                    MouseArea {
                        id: wifiTileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WifiService.toggleAirplane(!WifiService.isAirplane)
                    }
                }

                Rectangle {
                    width: Theme.scaled(26)
                    height: Theme.scaled(36)
                    radius: Theme.scaled(12)
                    color: wifiChevronMouse.containsMouse
                        ? (parent.parent.active ? Qt.alpha(Colors.on_primary, 0.16) : Qt.rgba(1, 1, 1, 0.10))
                        : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "󰅂"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(15)
                        color: parent.parent.parent.active ? Colors.on_primary : Theme.subtext0
                    }

                    MouseArea {
                        id: wifiChevronMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: QuickSettingsService.open("network")
                    }
                }
            }
        }

        // Bluetooth Hero Pill
        Rectangle {
            visible: HardwareService.hasBluetooth
            Layout.fillWidth: true
            implicitHeight: Theme.scaled(54)
            radius: Theme.scaled(18)
            readonly property bool active: BluetoothService.powered
            color: active ? Theme.bluetoothColor : (btTileMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground)
            border.color: active ? "transparent" : Theme.glassBorder
            border.width: 1
            scale: btTileMouse.pressed ? 0.97 : 1.0
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
            Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.scaled(12)
                anchors.rightMargin: Theme.scaled(8)
                spacing: Theme.scaled(8)

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    RowLayout {
                        anchors.fill: parent
                        spacing: Theme.scaled(9)

                        Text {
                            text: BluetoothService.powered ? (BluetoothService.connected ? "󰂱" : "󰂯") : "󰂲"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(19)
                            color: parent.parent.parent.parent.active ? Colors.on_primary : Theme.subtext0
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: "Bluetooth"
                                font.pixelSize: Theme.scaled(12)
                                font.weight: Font.Bold
                                color: parent.parent.parent.parent.parent.active ? Colors.on_primary : Theme.text
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: BluetoothService.connected ? (BluetoothService.connectedName || "Connected") : (BluetoothService.powered ? "On" : "Off")
                                font.pixelSize: Theme.scaled(10)
                                color: parent.parent.parent.parent.parent.active ? Qt.alpha(Colors.on_primary, 0.82) : Theme.subtext0
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }

                    MouseArea {
                        id: btTileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: BluetoothService.togglePower()
                    }
                }

                Rectangle {
                    width: Theme.scaled(26)
                    height: Theme.scaled(36)
                    radius: Theme.scaled(12)
                    color: btChevronMouse.containsMouse
                        ? (parent.parent.active ? Qt.alpha(Colors.on_primary, 0.16) : Qt.rgba(1, 1, 1, 0.10))
                        : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "󰅂"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(15)
                        color: parent.parent.parent.active ? Colors.on_primary : Theme.subtext0
                    }

                    MouseArea {
                        id: btChevronMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            BluetoothService.refresh();
                            QuickSettingsService.open("bluetooth");
                        }
                    }
                }
            }
        }
    }

    // 3. COMPACT SQUIRCLE UTILITY DOCK
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.scaled(6)

        Repeater {
            model: [
                {
                    id: "profile",
                    icon: PowerProfileService.currentProfile === "performance" ? "󰓅" : (PowerProfileService.currentProfile === "power-saver" ? "󰌪" : "󰾅"),
                    label: PowerProfileService.currentProfile === "power-saver" ? "Saver" : (PowerProfileService.currentProfile === "performance" ? "Perf" : "Bal"),
                    active: PowerProfileService.currentProfile === "performance",
                    col: Theme.accentColor
                },
                {
                    id: "nightlight",
                    icon: PowerToolsService.nightLight ? "󰖔" : "󰖙",
                    label: PowerToolsService.nightLight ? (PowerToolsService.nightLightTemp + "K") : "Warm",
                    active: PowerToolsService.nightLight,
                    col: Theme.powerYellow
                },
                {
                    id: "caffeine",
                    icon: CaffeineService.active ? "󰅶" : "󰛊",
                    label: "Awake",
                    active: CaffeineService.active,
                    col: Theme.accentColor
                },
                {
                    id: "dnd",
                    icon: PowerToolsService.dnd ? "󰂛" : "󰂚",
                    label: "DND",
                    active: PowerToolsService.dnd,
                    col: Theme.powerRed
                },
                {
                    id: "display",
                    icon: "󰍹",
                    label: "Display",
                    active: false,
                    col: Theme.accentColor
                },
                {
                    id: "scheme",
                    icon: "󰏘",
                    label: "Theme",
                    active: false,
                    col: Theme.accentColor
                }
            ]

            delegate: ColumnLayout {
                id: dockItem
                required property var modelData
                Layout.fillWidth: true
                spacing: Theme.scaled(4)

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.scaled(44)
                    radius: dockItem.modelData.active ? Theme.scaled(16) : Theme.scaled(13)
                    readonly property color col: dockItem.modelData ? dockItem.modelData.col : Theme.accentColor
                    color: dockItem.modelData.active
                        ? col
                        : (dockM.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground)
                    border.color: dockItem.modelData.active ? "transparent" : Theme.glassBorder
                    border.width: 1
                    scale: dockM.pressed ? 0.92 : 1.0
                    Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    Behavior on scale { NumberAnimation { duration: Theme.animInstant } }

                    Text {
                        anchors.centerIn: parent
                        text: dockItem.modelData ? dockItem.modelData.icon : ""
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(18)
                        color: dockItem.modelData.active
                            ? Colors.on_primary
                            : (dockM.containsMouse ? dockItem.modelData.col : Theme.subtext0)
                    }

                    MouseArea {
                        id: dockM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            let id = dockItem.modelData.id;
                            if (id === "profile") QuickSettingsService.open("powerprofile");
                            else if (id === "nightlight") PowerToolsService.toggleNightLight();
                            else if (id === "caffeine") CaffeineService.toggle();
                            else if (id === "dnd") PowerToolsService.toggleDnd();
                            else if (id === "display") { QuickSettingsService.close(); DisplayService.openDisplaySettings(); }
                            else if (id === "scheme") ThemeService.cycleSchemeType();
                        }
                        onWheel: (wheel) => {
                            if (dockItem.modelData.id === "nightlight" && PowerToolsService.nightLight) {
                                PowerToolsService.setNightLightIntensity(PowerToolsService.nightLightIntensity + (wheel.angleDelta.y > 0 ? 5 : -5));
                            }
                        }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: dockItem.modelData ? dockItem.modelData.label : ""
                    font.pixelSize: Theme.scaled(9.5)
                    font.weight: dockItem.modelData.active ? Font.DemiBold : Font.Normal
                    color: dockItem.modelData.active ? Theme.text : Theme.subtext0
                }
            }
        }
    }

    // 4. MEDIA PLAYER
    MprisPlayer {
        visible: MediaPlayerService.trackedPlayer !== null
        Layout.fillWidth: true
    }

    // 5. TACTILE FULL-FILL CAPSULE SLIDERS
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.scaled(8)

        // Volume Capsule Slider
        Rectangle {
            id: volCap
            Layout.fillWidth: true
            implicitHeight: Theme.scaled(38)
            radius: Theme.scaled(14)
            color: Theme.cardBackground
            border.color: Theme.glassBorder
            border.width: 1
            clip: true

            readonly property real ratio: VolumeService.muted ? 0.0 : Math.max(0, Math.min(1, VolumeService.outputVolume / 100.0))

            // Fill bar
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(Theme.scaled(38), parent.width * volCap.ratio)
                radius: parent.radius
                color: VolumeService.muted
                    ? Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.28)
                    : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.28)
                Behavior on width { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                id: volDragArea
                anchors.fill: parent
                anchors.rightMargin: Theme.scaled(36)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                function applyX(mx) {
                    let frac = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                    VolumeService.setOutputVolume(Math.round(frac * 100));
                }
                onPressed: (mouse) => applyX(mouse.x)
                onPositionChanged: (mouse) => { if (pressed) applyX(mouse.x); }
                onWheel: (wheel) => {
                    let delta = wheel.angleDelta.y > 0 ? 5 : -5;
                    VolumeService.setOutputVolume(Math.max(0, Math.min(100, VolumeService.outputVolume + delta)));
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.scaled(10)
                anchors.rightMargin: Theme.scaled(8)
                spacing: Theme.scaled(8)

                Rectangle {
                    width: Theme.scaled(26)
                    height: Theme.scaled(26)
                    radius: width / 2
                    color: volIcoMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: VolumeService.muted ? "󰖁" : (VolumeService.outputVolume >= 60 ? "󰕾" : (VolumeService.outputVolume >= 20 ? "󰖀" : "󰕿"))
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(17)
                        color: VolumeService.muted ? Theme.red : Theme.accentColor
                    }
                    MouseArea {
                        id: volIcoMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: VolumeService.toggleMute()
                    }
                }

                Text {
                    text: "Volume"
                    font.pixelSize: Theme.scaled(11.5)
                    font.weight: Font.Medium
                    color: Theme.text
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: VolumeService.muted ? "Muted" : (VolumeService.outputVolume + "%")
                    font.pixelSize: Theme.scaled(11)
                    font.family: "JetBrains Mono"
                    font.weight: Font.DemiBold
                    color: VolumeService.muted ? Theme.red : Theme.text
                }

                Rectangle {
                    width: Theme.scaled(24)
                    height: Theme.scaled(26)
                    radius: Theme.scaled(8)
                    color: volChevMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "󰅂"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(14)
                        color: volChevMouse.containsMouse ? Theme.text : Theme.subtext0
                    }
                    MouseArea {
                        id: volChevMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: QuickSettingsService.open("volume")
                    }
                }
            }
        }

        // Brightness Capsule Slider
        Rectangle {
            id: brightCap
            visible: HardwareService.hasBacklight
            Layout.fillWidth: true
            implicitHeight: Theme.scaled(38)
            radius: Theme.scaled(14)
            color: Theme.cardBackground
            border.color: Theme.glassBorder
            border.width: 1
            clip: true

            readonly property real ratio: Math.max(0.01, Math.min(1, BrightnessService.percentage / 100.0))

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(Theme.scaled(38), parent.width * brightCap.ratio)
                radius: parent.radius
                color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.28)
                Behavior on width { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                id: brightDragArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                function applyX(mx) {
                    let frac = Math.max(0.01, Math.min(1, mx / Math.max(1, width)));
                    BrightnessService.setBrightness(Math.round(frac * 100));
                }
                onPressed: (mouse) => applyX(mouse.x)
                onPositionChanged: (mouse) => { if (pressed) applyX(mouse.x); }
                onWheel: (wheel) => {
                    let delta = wheel.angleDelta.y > 0 ? 5 : -5;
                    BrightnessService.setBrightness(Math.max(1, Math.min(100, BrightnessService.percentage + delta)));
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.scaled(14)
                anchors.rightMargin: Theme.scaled(14)
                spacing: Theme.scaled(10)

                Text {
                    text: BrightnessService.percentage >= 60 ? "󰃠" : (BrightnessService.percentage >= 30 ? "󰃟" : "󰃞")
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(17)
                    color: Theme.accentColor
                }

                Text {
                    text: "Brightness"
                    font.pixelSize: Theme.scaled(11.5)
                    font.weight: Font.Medium
                    color: Theme.text
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: BrightnessService.percentage + "%"
                    font.pixelSize: Theme.scaled(11)
                    font.family: "JetBrains Mono"
                    font.weight: Font.DemiBold
                    color: Theme.text
                }
            }
        }

        // Night Light Warmth Capsule Slider (only when Night Light is ON)
        Rectangle {
            id: nlCap
            visible: PowerToolsService.nightLight
            Layout.fillWidth: true
            implicitHeight: Theme.scaled(36)
            radius: Theme.scaled(14)
            color: Theme.cardBackground
            border.color: Qt.rgba(Theme.powerYellow.r, Theme.powerYellow.g, Theme.powerYellow.b, 0.35)
            border.width: 1
            clip: true

            readonly property real ratio: Math.max(0.05, Math.min(1, PowerToolsService.nightLightIntensity / 100.0))

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(Theme.scaled(36), parent.width * nlCap.ratio)
                radius: parent.radius
                color: Qt.rgba(Theme.powerYellow.r, Theme.powerYellow.g, Theme.powerYellow.b, 0.25)
                Behavior on width { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                function applyX(mx) {
                    let frac = Math.max(0.05, Math.min(1, mx / Math.max(1, width)));
                    PowerToolsService.setNightLightIntensity(Math.round(frac * 100));
                }
                onPressed: (mouse) => applyX(mouse.x)
                onPositionChanged: (mouse) => { if (pressed) applyX(mouse.x); }
                onWheel: (wheel) => {
                    PowerToolsService.setNightLightIntensity(PowerToolsService.nightLightIntensity + (wheel.angleDelta.y > 0 ? 5 : -5));
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.scaled(14)
                anchors.rightMargin: Theme.scaled(14)
                spacing: Theme.scaled(10)

                Text {
                    text: "󰖔"
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(16)
                    color: Theme.powerYellow
                }
                Text {
                    text: "Warmth"
                    font.pixelSize: Theme.scaled(11.5)
                    font.weight: Font.Medium
                    color: Theme.text
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: PowerToolsService.nightLightTemp + "K"
                    font.pixelSize: Theme.scaled(11)
                    font.family: "JetBrains Mono"
                    font.weight: Font.DemiBold
                    color: Theme.powerYellow
                }
            }
        }
    }

    // 6. SCREEN TIME SECTION
    Rectangle {
        id: qsScreenTimeCard
        visible: WidgetSettings.enableScreenTime
        Layout.fillWidth: true
        implicitHeight: qsStCol.implicitHeight + Theme.scaled(22)
        radius: Theme.scaled(16)
        color: qsStMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground
        border.color: qsStMouse.containsMouse ? Theme.accentColor : Theme.glassBorder
        border.width: 1

        MouseArea {
            id: qsStMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                QuickSettingsService.close();
                ScreenTimeService.windowOpen = true;
            }
        }

        ColumnLayout {
            id: qsStCol
            anchors.fill: parent
            anchors.margins: Theme.scaled(11)
            spacing: Theme.scaled(8)

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(7)

                Text {
                    text: "󰔟"
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(14)
                    color: Theme.accentColor
                }
                Text {
                    text: "Screen Time"
                    color: Theme.text
                    font.pixelSize: Theme.scaled(11.5)
                    font.weight: Font.DemiBold
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: ScreenTimeService.todayFormatted
                    color: Theme.accentColor
                    font.pixelSize: Theme.scaled(12.5)
                    font.weight: Font.Bold
                    font.family: "JetBrains Mono"
                }
                Text {
                    text: "· " + Math.round(ScreenTimeService.dailyProgress * 100) + "%"
                    color: Theme.subtext0
                    font.pixelSize: Theme.scaled(10)
                    font.family: "JetBrains Mono"
                }
            }

            SquigglyLine {
                Layout.fillWidth: true
                implicitHeight: Theme.scaled(10)
                progress: Math.max(0, Math.min(1, ScreenTimeService.dailyProgress))
                active: root.visible && ScreenTimeService.dailyProgress > 0
                activeColor: Theme.accentColor
                trackColor: Qt.rgba(1, 1, 1, 0.10)
                strokeWidth: Theme.scaled(2.4)
                trackWidth: Theme.scaled(2.0)
                waveAmplitude: Theme.scaled(1.3)
                waveFrequency: 0.22
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(8)

                Repeater {
                    model: [
                        { icon: "󰍹", label: "Session", val: ScreenTimeService.sessionFormatted, col: Theme.lavender },
                        { icon: "󰅐", label: "Uptime",  val: ScreenTimeService.uptimeFormatted,  col: Theme.blue }
                    ]

                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: Theme.scaled(28)
                        radius: Theme.scaled(9)
                        color: Qt.rgba(1, 1, 1, 0.05)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.scaled(9)
                            anchors.rightMargin: Theme.scaled(9)
                            spacing: Theme.scaled(6)
                            Text {
                                text: modelData ? modelData.icon : ""
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(12)
                                color: modelData ? modelData.col : Theme.accentColor
                            }
                            Text {
                                text: modelData ? modelData.label : ""
                                color: Theme.subtext0
                                font.pixelSize: Theme.scaled(10)
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: modelData ? modelData.val : ""
                                color: Theme.text
                                font.pixelSize: Theme.scaled(10.5)
                                font.weight: Font.DemiBold
                                font.family: "JetBrains Mono"
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(5)
                visible: ScreenTimeService.appBreakdown && ScreenTimeService.appBreakdown.length > 0

                Repeater {
                    model: ScreenTimeService.appBreakdown.slice(0, 3)

                    ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: Theme.scaled(2)

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: modelData ? (modelData.name || modelData.appId || "App") : ""
                                color: Theme.text
                                font.pixelSize: Theme.scaled(10.5)
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: modelData ? (modelData.formatted || "") : ""
                                color: Theme.subtext0
                                font.pixelSize: Theme.scaled(10)
                                font.family: "JetBrains Mono"
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: Theme.scaled(4)
                            radius: height / 2
                            color: Qt.rgba(1, 1, 1, 0.08)

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: parent.width * (modelData ? Math.max(0.04, Math.min(1, modelData.ratio || 0)) : 0)
                                radius: height / 2
                                color: Theme.accentColor
                            }
                        }
                    }
                }
            }
        }
    }
}
