import "../.."
import "../../../"
import "../../../components"
import "../../../services"
import QtQuick
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: root
    spacing: Theme.scaled(12)
    Layout.fillWidth: true
    implicitHeight: mainCard.implicitHeight + infoGrid.implicitHeight + telemetryGrid.implicitHeight + (root.spacing * 2)

    Component.onCompleted: BatteryService.update()
    Timer {
        interval: 2000
        running: root.visible
        repeat: true
        onTriggered: BatteryService.update()
    }

    readonly property bool isCharging: BatteryService.status === "charging"
    readonly property bool isLimitActive: (BatteryService.status === "not charging" || BatteryService.status === "full") && BatteryService.acOnline
    readonly property bool isLow: !BatteryService.acOnline && !isCharging && BatteryService.percentage > 0 && BatteryService.percentage <= 20
    readonly property color statusAccent: isLow ? Theme.powerRed : (isCharging ? Theme.powerGreen : Theme.accentColor)
    readonly property real displayVoltage: BatteryService.voltage > 1000 ? BatteryService.voltage / 1000000 : BatteryService.voltage
    readonly property real displayWatts: BatteryService.energyRate > 1000 ? BatteryService.energyRate / 1000000 : BatteryService.energyRate

    // Hero Battery Status Card
    Rectangle {
        id: mainCard
        Layout.fillWidth: true
        height: Theme.scaled(134)
        implicitHeight: Theme.scaled(134)
        Layout.preferredHeight: Theme.scaled(134)
        color: Theme.cardBackground
        radius: Theme.scaled(16)
        border.color: root.isLow ? Qt.rgba(Theme.powerRed.r, Theme.powerRed.g, Theme.powerRed.b, 0.5) : Theme.glassBorder
        border.width: 1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.scaled(16)
            spacing: Theme.scaled(10)

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(14)

                // Battery / Plug Icon (no background box)
                Item {
                    width: Theme.scaled(40)
                    height: Theme.scaled(40)

                    BatteryGlyph {
                        anchors.centerIn: parent
                        visible: !BatteryService.acOnline && !root.isCharging
                        percentage: Math.max(0, Math.min(100, BatteryService.percentage))
                        charging: false
                        iconColor: root.statusAccent
                        scale: 1.55
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: BatteryService.acOnline || root.isCharging
                        text: Theme.pluggedIcon
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(30)
                        color: root.statusAccent
                        SequentialAnimation on opacity {
                            running: root.isCharging
                            loops: Animation.Infinite
                            NumberAnimation { from: 1.0; to: 0.4; duration: 750; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.4; to: 1.0; duration: 750; easing.type: Easing.InOutSine }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(2)

                    RowLayout {
                        spacing: Theme.scaled(10)

                        Text {
                            text: (BatteryService.percentage >= 0 ? BatteryService.percentage : 0) + "%"
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(30)
                            font.weight: Font.Bold
                            color: Theme.text
                        }

                        Rectangle {
                            height: Theme.scaled(22)
                            width: pillText.implicitWidth + Theme.scaled(16)
                            radius: 999
                            color: Qt.rgba(root.statusAccent.r, root.statusAccent.g, root.statusAccent.b, 0.18)
                            border.color: Qt.rgba(root.statusAccent.r, root.statusAccent.g, root.statusAccent.b, 0.45)
                            border.width: 1

                            Text {
                                id: pillText
                                anchors.centerIn: parent
                                text: root.isLimitActive ? "CONSERVATION" : (BatteryService.acOnline ? (root.isCharging ? "CHARGING" : "PLUGGED") : "DISCHARGING")
                                color: root.statusAccent
                                font.weight: Font.DemiBold
                                font.pixelSize: Theme.scaled(9.5)
                            }
                        }
                    }

                    Text {
                        text: root.isLimitActive
                            ? "Charge limit active for battery health"
                            : (root.displayWatts > 0.1 ? (root.displayWatts.toFixed(1) + "W draw") : (BatteryService.status || "Ready"))
                        font.pixelSize: Theme.scaled(11)
                        color: Theme.subtext0
                    }
                }
            }

            // Modern M3 Charge Progress Bar
            Rectangle {
                Layout.fillWidth: true
                height: Theme.scaled(10)
                radius: height / 2
                color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.10)
                clip: true

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.max(Theme.scaled(8), Math.min(parent.width, parent.width * (Math.max(0, Math.min(100, BatteryService.percentage)) / 100.0)))
                    radius: parent.radius
                    color: root.statusAccent
                    Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
                }
            }
        }
    }

    // Primary Highlights (Cycles & Time Remaining)
    RowLayout {
        id: infoGrid
        Layout.fillWidth: true
        spacing: Theme.scaled(12)
        implicitHeight: Theme.scaled(74)
        Layout.preferredHeight: Theme.scaled(74)

        StatCard {
            label: "CYCLE COUNT"
            value: BatteryService.cycleCount
            icon: "󱂇"
            accent: Theme.accentColor
        }
        StatCard {
            label: "TIME REMAINING"
            value: root.isLimitActive ? "On AC" : (BatteryService.timeRemaining || "Calculating")
            icon: "󰥔"
            accent: Colors.secondary
        }
    }

    component StatCard: Rectangle {
        property string label
        property var value
        property string icon
        property color accent

        Layout.fillWidth: true
        height: Theme.scaled(74)
        implicitHeight: Theme.scaled(74)
        Layout.preferredHeight: Theme.scaled(74)
        color: Theme.cardBackground
        radius: Theme.scaled(14)
        border.color: Theme.glassBorder
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.scaled(14)
            anchors.rightMargin: Theme.scaled(14)
            spacing: Theme.scaled(12)

            Text {
                text: icon
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(22)
                color: accent
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: label
                    color: Theme.subtext0
                    font.pixelSize: Theme.scaled(9)
                    font.weight: Font.DemiBold
                }
                Text {
                    text: value
                    color: Theme.text
                    font.family: "JetBrains Mono"
                    font.weight: Font.DemiBold
                    font.pixelSize: Theme.scaled(14)
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }
    }

    // Telemetry Metric Grid (Voltage, Wattage, Health, Temp)
    GridLayout {
        id: telemetryGrid
        columns: (Theme.isSmallScreen && Theme.isPortrait) ? 2 : 4
        Layout.fillWidth: true
        columnSpacing: Theme.scaled(10)
        rowSpacing: Theme.scaled(10)

        TelemetryTile {
            label: "VOLTAGE"
            value: root.displayVoltage.toFixed(1) + "V"
            valueColor: Theme.text
        }
        TelemetryTile {
            label: "WATTAGE"
            value: root.displayWatts.toFixed(1) + "W"
            valueColor: Theme.accentColor
        }
        TelemetryTile {
            label: "HEALTH"
            value: BatteryService.health.toFixed(0) + "%"
            valueColor: BatteryService.health > 80 ? Theme.powerGreen : (BatteryService.health > 50 ? Theme.powerYellow : Theme.powerRed)
        }
        TelemetryTile {
            label: "TEMP"
            value: (BatteryService.temp > 0 ? BatteryService.temp.toFixed(1) : "35.0") + "°C"
            valueColor: BatteryService.temp > 45 ? Theme.powerRed : Theme.text
        }
    }

    component TelemetryTile: Rectangle {
        property string label
        property string value
        property color valueColor: Theme.text

        Layout.fillWidth: true
        height: Theme.scaled(58)
        implicitHeight: Theme.scaled(58)
        Layout.preferredHeight: Theme.scaled(58)
        color: Theme.cardBackground
        radius: Theme.scaled(12)
        border.color: Theme.glassBorder
        border.width: 1

        Column {
            anchors.centerIn: parent
            spacing: Theme.scaled(2)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: value
                color: valueColor
                font.family: "JetBrains Mono"
                font.weight: Font.Bold
                font.pixelSize: Theme.scaled(14)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: label
                color: Theme.subtext0
                font.pixelSize: Theme.scaled(8.5)
                font.weight: Font.DemiBold
            }
        }
    }
}
