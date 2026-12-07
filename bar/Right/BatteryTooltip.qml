// bar/Right/BatteryTooltip.qml
import ".."
import "../.."
import "../../services"
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    implicitWidth: Math.max(Theme.scaled(246), 210)
    implicitHeight: mainCol.implicitHeight + Theme.scaled(24)

    readonly property int pct: Math.max(0, Math.min(100, BatteryService.percentage))
    readonly property string statusText: {
        if (BatteryService.isConservative) return "CONSERVATIVE";
        if (BatteryService.isFullyCharged) return "FULL";
        if (BatteryService.status === "charging") return "CHARGING";
        if (BatteryService.acOnline) return "PLUGGED";
        return "DISCHARGING";
    }
    readonly property color statusColor: {
        if (BatteryService.status === "charging" || BatteryService.isConservative) return Theme.accentColor;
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
        spacing: Theme.scaled(9)

        // Header: Icon + Percentage + Status Pill
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(8)

            Text {
                text: Theme.batteryIcon(root.pct, BatteryService.status === "charging" || BatteryService.acOnline)
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(18)
                color: root.statusColor
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: root.pct + "%"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.scaled(18)
                font.weight: Font.DemiBold
                color: Theme.text
                Layout.alignment: Qt.AlignVCenter
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: pillLabel.implicitWidth + Theme.scaled(12)
                implicitHeight: pillLabel.implicitHeight + Theme.scaled(6)
                radius: height / 2
                color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.16)
                border.color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.35)
                border.width: 1

                Text {
                    id: pillLabel
                    anchors.centerIn: parent
                    text: root.statusText
                    font.family: "JetBrains Mono"
                    font.pixelSize: Theme.scaled(9)
                    font.weight: Font.DemiBold
                    color: root.statusColor
                }
            }
        }

        // Progress Bar
        Rectangle {
            Layout.fillWidth: true
            height: Theme.scaled(5)
            radius: height / 2
            color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.12)

            Rectangle {
                width: parent.width * (root.pct / 100.0)
                height: parent.height
                radius: parent.radius
                color: root.statusColor
                Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
            }
        }

        // Summary Details Card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: detailsCol.implicitHeight + Theme.scaled(14)
            radius: Theme.scaled(10)
            color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.55)
            border.color: Theme.cardBorder
            border.width: 1

            ColumnLayout {
                id: detailsCol
                anchors.fill: parent
                anchors.margins: Theme.scaled(8)
                spacing: Theme.scaled(5)

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: BatteryService.status === "charging" ? "Time to full" : "Time left"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.scaled(11)
                        color: Theme.subtext0
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.timeSummary
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(11)
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Power"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.scaled(11)
                        color: Theme.subtext0
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: BatteryService.wattage > 0 ? BatteryService.wattage.toFixed(1) + " W" : "0.0 W"
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Health"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.scaled(11)
                        color: Theme.subtext0
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: (BatteryService.health > 0 ? BatteryService.health.toFixed(0) + "%" : "N/A")
                              + (BatteryService.cycleCount > 0 ? "  •  " + BatteryService.cycleCount + " cyc" : "")
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        color: BatteryService.health > 80 ? Theme.powerGreen : (BatteryService.health > 50 ? Colors.secondary : Theme.powerRed)
                    }
                }
            }
        }
    }
}
