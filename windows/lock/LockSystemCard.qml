import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components"
import "../../services"
import "../../Settings"

Rectangle {
    id: resCard
    required property int panelRadius
    required property color panelColor

    visible: IdleSettings.lockShowSystem
    implicitHeight: resCol.implicitHeight + Theme.scaled(28)
    radius: panelRadius
    color: panelColor
    border.color: Theme.glassBorder
    border.width: 1

    ColumnLayout {
        id: resCol
        anchors.fill: parent
        anchors.margins: Theme.scaled(14)
        spacing: Theme.scaled(10)

        // Header with RAM & Load summary
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(6)

            Text {
                text: "󰍛"
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(14)
                color: Colors.primary
            }

            Text {
                text: "SYSTEM"
                color: Theme.subtext0
                font.pixelSize: Theme.scaled(10)
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Item { Layout.fillWidth: true }

            Text {
                visible: ResourceService.memTotalGb > 0
                text: ResourceService.memUsedGb.toFixed(1) + " / " + ResourceService.memTotalGb.toFixed(0) + " GB"
                color: Theme.subtext1
                font.pixelSize: Theme.scaled(9.5)
                font.weight: Font.DemiBold
            }
        }

        // Clean Sleek Progress Rows
        Repeater {
            model: [
                { key: "cpu", icon: "󰍛", label: "CPU", unit: "%", col: Theme.cpuColor, max: 100 },
                { key: "mem", icon: "󰘚", label: "Memory", unit: "%", col: Theme.memColor, max: 100 },
                { key: "temp", icon: "󰔏", label: "Temp", unit: "°C", col: Theme.tempColor, max: 100 },
                { key: "fs", icon: "󰋊", label: "Disk", unit: "%", col: Colors.secondary, max: 100 }
            ]

            ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Theme.scaled(4)

                readonly property real liveValue: {
                    if (modelData.key === "cpu") return ResourceService.cpu;
                    if (modelData.key === "mem") return ResourceService.mem;
                    if (modelData.key === "temp") return ResourceService.temp;
                    if (modelData.key === "fs") return ResourceService.fs;
                    return 0;
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(6)

                    Text {
                        text: modelData.icon
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(13)
                        color: modelData.col
                    }

                    Text {
                        text: modelData.label
                        color: Theme.text
                        font.pixelSize: Theme.scaled(11)
                        font.weight: Font.DemiBold
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: Math.round(liveValue) + modelData.unit
                        color: Theme.text
                        font.pixelSize: Theme.scaled(11)
                        font.weight: Font.DemiBold
                    }
                }

                SquigglyLine {
                    Layout.fillWidth: true
                    implicitHeight: Theme.scaled(10)
                    progress: Math.max(0, Math.min(1, liveValue / modelData.max))
                    active: LockService.locked && liveValue > 0
                    activeColor: modelData.col
                    trackColor: Qt.rgba(255, 255, 255, 0.10)
                    strokeWidth: Theme.scaled(2.4)
                    trackWidth: Theme.scaled(2.0)
                    waveAmplitude: Theme.scaled(1.3)
                    waveFrequency: 0.22
                }
            }
        }
    }
}
