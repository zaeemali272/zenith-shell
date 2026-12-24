// bar/Right/BatteryTooltip.qml
// Sleek segmented battery telemetry card with animated charging wave and 2x2 stat tiles.
import ".."
import "../.."
import "../../services"
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    implicitWidth: Math.max(Theme.scaled(278), 240)
    implicitHeight: mainCol.implicitHeight + Theme.scaled(24)

    readonly property int pct: Math.max(0, Math.min(100, BatteryService.percentage))
    readonly property bool isCharging: BatteryService.status === "charging"
    readonly property string statusText: {
        if (BatteryService.isConservative) return "CONSERVATIVE";
        if (BatteryService.isFullyCharged) return "FULL";
        if (isCharging) return "CHARGING";
        if (BatteryService.acOnline) return "PLUGGED";
        return "DISCHARGING";
    }
    readonly property color statusColor: {
        if (isCharging || BatteryService.isConservative) return Theme.accentColor;
        if (pct <= 20) return Theme.powerRed;
        return Theme.green;
    }
    readonly property string timeSummary: {
        if (BatteryService.isConservative) return "Limit active";
        if (BatteryService.isFullyCharged) return "Fully charged";
        if (BatteryService.timeRemaining && BatteryService.timeRemaining !== "N/A") {
            return BatteryService.timeRemaining;
        }
        return BatteryService.acOnline ? "On AC power" : "Calculating...";
    }

    ColumnLayout {
        id: mainCol
        anchors.fill: parent
        anchors.margins: Theme.scaled(12)
        spacing: Theme.scaled(10)

        // Header: Glowing Icon Badge + Big % + Status Pill
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(10)

            Rectangle {
                Layout.preferredWidth: Theme.scaled(36)
                Layout.preferredHeight: Theme.scaled(36)
                radius: Theme.scaled(11)
                color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.16)
                border.color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.35)
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: Theme.batteryIcon(root.pct, root.isCharging || BatteryService.acOnline)
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(18)
                    color: root.statusColor
                }
            }

            ColumnLayout {
                spacing: 0
                Text {
                    text: root.pct + "%"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.scaled(20)
                    font.weight: Font.Bold
                    color: Theme.text
                }
                Text {
                    text: root.isCharging ? ("Full in " + root.timeSummary) : (root.timeSummary + " left")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.scaled(10)
                    color: Theme.subtext0
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: pillLabel.implicitWidth + Theme.scaled(12)
                implicitHeight: pillLabel.implicitHeight + Theme.scaled(6)
                radius: height / 2
                color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.16)
                border.color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.38)
                border.width: 1

                Text {
                    id: pillLabel
                    anchors.centerIn: parent
                    text: root.statusText
                    font.family: "JetBrains Mono"
                    font.pixelSize: Theme.scaled(8.5)
                    font.weight: Font.Bold
                    color: root.statusColor
                }
            }
        }

        // Unique 10-Segment Cell Battery Gauge (with subtle charge pulse on active edge)
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(4)

            Repeater {
                model: 10
                Rectangle {
                    required property int index
                    readonly property real cellMin: index * 10
                    readonly property real cellFill: Math.max(0, Math.min(1, (root.pct - cellMin) / 10.0))
                    readonly property bool isEdgeCell: root.isCharging && cellFill > 0 && cellFill < 1

                    Layout.fillWidth: true
                    height: Theme.scaled(8)
                    radius: Theme.scaled(3)
                    color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.10)
                    clip: true

                    Rectangle {
                        width: parent.width * parent.cellFill
                        height: parent.height
                        radius: parent.radius
                        color: root.statusColor
                        Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: isEdgeCell
                            NumberAnimation { from: 1.0; to: 0.35; duration: 700; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.35; to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }
        }

        // 2x2 Telemetry Grid: Power (W/V), Health (%/Cycles), Energy (Wh), Time
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Theme.scaled(7)
            rowSpacing: Theme.scaled(7)

            Repeater {
                model: [
                    {
                        icon: "󱐋",
                        label: root.isCharging ? "Charge Rate" : "Power Draw",
                        value: (BatteryService.wattage > 0 ? BatteryService.wattage.toFixed(1) + " W" : "0.0 W"),
                        sub: (BatteryService.voltage > 0 ? BatteryService.voltage.toFixed(2) + " V" : "AC"),
                        col: Theme.accentColor
                    },
                    {
                        icon: "󰓅",
                        label: "Battery Health",
                        value: (BatteryService.health > 0 ? BatteryService.health.toFixed(0) + "%" : "N/A"),
                        sub: (BatteryService.cycleCount > 0 ? BatteryService.cycleCount + " cycles" : "Good"),
                        col: BatteryService.health > 80 ? Theme.powerGreen : (BatteryService.health > 50 ? Colors.secondary : Theme.powerRed)
                    },
                    {
                        icon: "󰁹",
                        label: "Stored Energy",
                        value: (BatteryService.energyNow > 0 ? BatteryService.energyNow.toFixed(1) + " Wh" : root.pct + "%"),
                        sub: BatteryService.acOnline ? "AC Connected" : "On Battery",
                        col: Theme.blue
                    },
                    {
                        icon: "󰥔",
                        label: root.isCharging ? "Time to Full" : "Time Left",
                        value: root.timeSummary,
                        sub: root.isConservative ? "80% Cap" : "Live Est.",
                        col: Theme.lavender
                    }
                ]

                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: tileCol.implicitHeight + Theme.scaled(12)
                    radius: Theme.scaled(10)
                    color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.58)
                    border.color: Theme.cardBorder
                    border.width: 1

                    ColumnLayout {
                        id: tileCol
                        anchors.fill: parent
                        anchors.margins: Theme.scaled(8)
                        spacing: Theme.scaled(2)

                        RowLayout {
                            spacing: Theme.scaled(4)
                            Text {
                                text: modelData.icon
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(11)
                                color: modelData.col
                            }
                            Text {
                                text: modelData.label
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.scaled(9.5)
                                color: Theme.subtext0
                            }
                        }

                        Text {
                            text: modelData.value
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(12)
                            font.weight: Font.Bold
                            color: Theme.text
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: modelData.sub
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.scaled(9)
                            color: Theme.subtext0
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }
            }
        }
    }
}
