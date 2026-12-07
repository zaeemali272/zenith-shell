// bar/Right/ResourcesTooltip.qml
import ".."
import "../.."
import "../../services"
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    implicitWidth: Math.max(Theme.scaled(316), 270)
    implicitHeight: mainCol.implicitHeight + Theme.scaled(24)

    function formatSpeed(kb) {
        if (kb <= 0) return "0.0 K/s";
        if (kb < 1000) return kb + " K/s";
        if (kb < 1000000) return (kb / 1024).toFixed(1) + " M/s";
        return (kb / 1048576).toFixed(2) + " G/s";
    }

    function cpuColor(val) {
        if (val >= 80) return Theme.powerRed;
        if (val >= 60) return Colors.secondary;
        return Theme.accentColor;
    }

    function memColor(val) {
        if (val >= 85) return Theme.powerRed;
        if (val >= 70) return Colors.secondary;
        return Theme.blue;
    }

    function tempColor(val) {
        if (val >= 90) return Theme.powerRed;
        if (val >= 75) return Colors.secondary;
        return Theme.green;
    }

    function fsColor(val) {
        if (val >= 90) return Theme.powerRed;
        if (val >= 75) return Colors.secondary;
        return Theme.lavender;
    }

    ColumnLayout {
        id: mainCol
        anchors.fill: parent
        anchors.margins: Theme.scaled(12)
        spacing: Theme.scaled(8)

        // --- BTOP-STYLE HEADER ---
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(6)

            Rectangle {
                width: Theme.scaled(7)
                height: Theme.scaled(7)
                radius: width / 2
                color: Theme.green
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: "SYSTEM MONITOR"
                font.family: "JetBrains Mono"
                font.pixelSize: Theme.scaled(10)
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
                color: Theme.text
                Layout.alignment: Qt.AlignVCenter
            }

            Item { Layout.fillWidth: true }

            Text {
                text: (ResourceService.arch ? ResourceService.arch + "  •  " : "") + (ResourceService.kernel ? ResourceService.kernel.split("-")[0] : "")
                font.family: "JetBrains Mono"
                font.pixelSize: Theme.scaled(9)
                color: Theme.subtext0
                elide: Text.ElideRight
                Layout.maximumWidth: Theme.scaled(150)
                Layout.alignment: Qt.AlignVCenter
            }
        }

        // --- CPU TELEMETRY CARD + SPARKLINE ---
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: cpuCol.implicitHeight + Theme.scaled(16)
            radius: Theme.scaled(10)
            color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.55)
            border.color: Theme.cardBorder
            border.width: 1

            ColumnLayout {
                id: cpuCol
                anchors.fill: parent
                anchors.margins: Theme.scaled(8)
                spacing: Theme.scaled(5)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(6)

                    Text {
                        text: Theme.cpuIcon
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(13)
                        color: root.cpuColor(ResourceService.cpu)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: "CPU"
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        color: Theme.text
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: ResourceService.cpuModel ? ResourceService.cpuModel.replace(/\(R\)|\(TM\)|CPU|Processor/g, "").trim() : ""
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9)
                        color: Theme.subtext0
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: ResourceService.cpu + "%"
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(11)
                        font.weight: Font.DemiBold
                        color: root.cpuColor(ResourceService.cpu)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: Theme.tempIcon + " " + ResourceService.temp + "°C"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        color: root.tempColor(ResourceService.temp)
                        Layout.alignment: Qt.AlignVCenter
                    }
                }

                // Mini btop-style CPU history bar graph
                Item {
                    Layout.fillWidth: true
                    height: Theme.scaled(22)

                    Row {
                        anchors.fill: parent
                        spacing: Theme.scaled(2)

                        Repeater {
                            model: ResourceService.cpuHistory

                            Item {
                                width: Math.max(2, (parent.width - (23 * Theme.scaled(2))) / 24)
                                height: parent.height

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: Math.max(Theme.scaled(2), Math.round((Math.min(100, Math.max(0, modelData)) / 100.0) * parent.height))
                                    radius: Theme.scaled(1.5)
                                    color: root.cpuColor(modelData)
                                    opacity: 0.35 + (index / 24.0) * 0.65

                                    Behavior on height {
                                        NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                                    }
                                }
                            }
                        }
                    }
                }

                // CPU progress bar
                Rectangle {
                    Layout.fillWidth: true
                    height: Theme.scaled(4)
                    radius: height / 2
                    color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.12)

                    Rectangle {
                        width: parent.width * Math.min(1.0, Math.max(0.0, ResourceService.cpu / 100.0))
                        height: parent.height
                        radius: parent.radius
                        color: root.cpuColor(ResourceService.cpu)
                        Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "LOAD " + ResourceService.load.toFixed(2)
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9)
                        color: Theme.subtext0
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "FREQ " + (ResourceService.freq || "N/A")
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9)
                        color: Theme.subtext0
                    }
                }
            }
        }

        // --- MEM & DISK SIDE-BY-SIDE (GLANCES STYLE) ---
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(8)

            // Memory Card
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: memCol.implicitHeight + Theme.scaled(14)
                radius: Theme.scaled(10)
                color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.55)
                border.color: Theme.cardBorder
                border.width: 1

                ColumnLayout {
                    id: memCol
                    anchors.fill: parent
                    anchors.margins: Theme.scaled(8)
                    spacing: Theme.scaled(5)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.scaled(4)

                        Text {
                            text: Theme.memIcon
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(12)
                            color: root.memColor(ResourceService.mem)
                        }

                        Text {
                            text: "MEM"
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(10)
                            font.weight: Font.DemiBold
                            color: Theme.text
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: ResourceService.mem + "%"
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(10)
                            font.weight: Font.DemiBold
                            color: root.memColor(ResourceService.mem)
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: Theme.scaled(4)
                        radius: height / 2
                        color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.12)

                        Rectangle {
                            width: parent.width * Math.min(1.0, Math.max(0.0, ResourceService.mem / 100.0))
                            height: parent.height
                            radius: parent.radius
                            color: root.memColor(ResourceService.mem)
                            Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
                        }
                    }

                    Text {
                        text: ResourceService.memUsedGb.toFixed(1) + " / " + ResourceService.memTotalGb.toFixed(1) + " GB"
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9)
                        color: Theme.subtext0
                    }
                }
            }

            // Disk Card
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: fsCol.implicitHeight + Theme.scaled(14)
                radius: Theme.scaled(10)
                color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.55)
                border.color: Theme.cardBorder
                border.width: 1

                ColumnLayout {
                    id: fsCol
                    anchors.fill: parent
                    anchors.margins: Theme.scaled(8)
                    spacing: Theme.scaled(5)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.scaled(4)

                        Text {
                            text: "󰋊"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(12)
                            color: root.fsColor(ResourceService.fs)
                        }

                        Text {
                            text: "DISK /"
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(10)
                            font.weight: Font.DemiBold
                            color: Theme.text
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: ResourceService.fs + "%"
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(10)
                            font.weight: Font.DemiBold
                            color: root.fsColor(ResourceService.fs)
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: Theme.scaled(4)
                        radius: height / 2
                        color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.12)

                        Rectangle {
                            width: parent.width * Math.min(1.0, Math.max(0.0, ResourceService.fs / 100.0))
                            height: parent.height
                            radius: parent.radius
                            color: root.fsColor(ResourceService.fs)
                            Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
                        }
                    }

                    Text {
                        text: ResourceService.fs >= 90 ? "Low space" : "RootFS OK"
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9)
                        color: ResourceService.fs >= 90 ? Theme.powerRed : Theme.subtext0
                    }
                }
            }
        }

        // --- NETWORK I/O CARD ---
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: netCol.implicitHeight + Theme.scaled(14)
            radius: Theme.scaled(10)
            color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.55)
            border.color: Theme.cardBorder
            border.width: 1

            ColumnLayout {
                id: netCol
                anchors.fill: parent
                anchors.margins: Theme.scaled(8)
                spacing: Theme.scaled(4)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(5)

                    Text {
                        text: Theme.netIcon
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(12)
                        color: Theme.accentColor
                    }

                    Text {
                        text: "NET " + (ResourceService.netIface ? ResourceService.netIface : "offline")
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: ResourceService.ip || "No IP"
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9)
                        color: Theme.subtext0
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(12)

                    RowLayout {
                        spacing: Theme.scaled(4)
                        Text {
                            text: Theme.netDownIcon
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(10)
                            color: Theme.green
                        }
                        Text {
                            text: "RX " + root.formatSpeed(ResourceService.netDown)
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(10)
                            font.weight: Font.DemiBold
                            color: Theme.text
                        }
                    }

                    Item { Layout.fillWidth: true }

                    RowLayout {
                        spacing: Theme.scaled(4)
                        Text {
                            text: Theme.netUpIcon
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(10)
                            color: Theme.lavender
                        }
                        Text {
                            text: "TX " + root.formatSpeed(ResourceService.netUp)
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(10)
                            font.weight: Font.DemiBold
                            color: Theme.text
                        }
                    }
                }
            }
        }

        // --- FOOTER HINT ---
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Middle-click: open btop  •  Click: quick settings"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.scaled(9)
            color: Theme.subtext0
        }
    }
}
