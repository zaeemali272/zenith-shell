// windows/SystemMonitorWindow.qml
// Full btop-style System Monitor popup window showing CPU, GPU, RAM/Swap,
// Storage, Network, and live sortable per-package/process CPU & RAM usage.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../" as Shell
import "../services" as Services
import "../bar/Menu"
import "../bar/Menu/components"

MenuWindow {
    id: root

    card: monCard
    cardOrigin: Item.Center
    namespaceName: "zenith-system-monitor"

    readonly property var mon: Services.ResourceService.monitorData || ({})
    readonly property var gpuInfo: mon.gpu || ({ available: false, name: "GPU", util: 0, vramUsedMb: 0, vramTotalMb: 0, temp: 0 })
    readonly property var memInfo: mon.mem || ({ usedGb: Services.ResourceService.memUsedGb, totalGb: Services.ResourceService.memTotalGb, percent: Services.ResourceService.mem, swapUsedGb: 0, swapTotalGb: 0, swapPercent: 0 })
    readonly property var diskList: mon.disks || []
    readonly property var procList: mon.processes || []

    function fmtSpeed(kb) {
        if (!kb || kb <= 0) return "0 KB/s";
        if (kb >= 1024) return (kb / 1024).toFixed(1) + " MB/s";
        return kb + " KB/s";
    }

    Rectangle {
        id: monCard
        anchors.centerIn: parent
        width: Math.min(parent.width - Shell.Theme.scaled(48), Shell.Theme.scaled(760))
        height: Math.min(parent.height - Shell.Theme.scaled(64), Shell.Theme.scaled(620))
        radius: Shell.Theme.scaled(22)
        color: Shell.Theme.glassBackground
        border.color: Shell.Theme.glassBorder
        border.width: 1

        MouseArea {
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.AllButtons
            onPressed: (mouse) => mouse.accepted = true
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Shell.Theme.scaled(18)
            spacing: Shell.Theme.scaled(12)

            // --- HEADER ---
            RowLayout {
                Layout.fillWidth: true
                spacing: Shell.Theme.scaled(10)

                Rectangle {
                    Layout.preferredWidth: Shell.Theme.scaled(34)
                    Layout.preferredHeight: Shell.Theme.scaled(34)
                    radius: Shell.Theme.scaled(10)
                    color: Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.16)
                    border.color: Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.30)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "󰍛"
                        font.family: Shell.Theme.iconFont
                        font.pixelSize: Shell.Theme.scaled(17)
                        color: Shell.Colors.primary
                    }
                }

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Text {
                        text: "System Monitor"
                        color: Shell.Theme.text
                        font.pixelSize: Shell.Theme.scaled(15)
                        font.weight: Font.Bold
                    }
                    Text {
                        text: (Services.ResourceService.cpuModel || "System Telemetry") + (Services.ResourceService.kernel ? "  •  " + Services.ResourceService.kernel : "")
                        color: Shell.Theme.subtext0
                        font.pixelSize: Shell.Theme.scaled(10)
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                // Launch full terminal btop
                Rectangle {
                    implicitWidth: btopBtnRow.implicitWidth + Shell.Theme.scaled(16)
                    implicitHeight: Shell.Theme.scaled(28)
                    radius: 999
                    color: btopBtnMouse.containsMouse ? Shell.Theme.cardBackgroundHover : Shell.Theme.cardBackground
                    border.color: Shell.Theme.glassBorder
                    border.width: 1

                    Row {
                        id: btopBtnRow
                        anchors.centerIn: parent
                        spacing: Shell.Theme.scaled(5)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰆍"
                            font.family: Shell.Theme.iconFont
                            font.pixelSize: Shell.Theme.scaled(12)
                            color: Shell.Colors.primary
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "btop"
                            font.pixelSize: Shell.Theme.scaled(10.5)
                            font.weight: Font.DemiBold
                            color: Shell.Theme.text
                        }
                    }

                    MouseArea {
                        id: btopBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.dismissed();
                            Services.ResourceService.openBtop();
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: Shell.Theme.scaled(28)
                    Layout.preferredHeight: Shell.Theme.scaled(28)
                    radius: 999
                    color: closeMouse.containsMouse ? Shell.Theme.cardBackgroundHover : Shell.Theme.cardBackground
                    border.color: Shell.Theme.glassBorder
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: Shell.Theme.iconFont
                        font.pixelSize: Shell.Theme.scaled(13)
                        color: closeMouse.containsMouse ? Shell.Theme.text : Shell.Theme.subtext0
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.dismissed()
                    }
                }
            }

            // --- TELEMETRY CARDS GRID (CPU, GPU, RAM/SWAP, STORAGE & NET) ---
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Shell.Theme.scaled(10)
                rowSpacing: Shell.Theme.scaled(10)

                // 1. CPU CARD
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Shell.Theme.scaled(96)
                    radius: Shell.Theme.scaled(14)
                    color: Shell.Theme.cardBackground
                    border.color: Shell.Theme.glassBorder
                    border.width: 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(12)
                        spacing: Shell.Theme.scaled(6)

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "󰍛"; font.family: Shell.Theme.iconFont; font.pixelSize: Shell.Theme.scaled(13); color: Shell.Theme.cpuColor }
                            Text { text: "CPU"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10); font.weight: Font.Bold; font.letterSpacing: 0.8 }
                            Item { Layout.fillWidth: true }
                            Text { text: Services.ResourceService.cpu + "%"; color: Shell.Theme.cpuColor; font.family: "JetBrains Mono"; font.pixelSize: Shell.Theme.scaled(14); font.weight: Font.Bold }
                        }

                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: Shell.Theme.scaled(5); radius: 999; color: Qt.rgba(255, 255, 255, 0.08)
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, Services.ResourceService.cpu / 100))
                                height: parent.height; radius: 999; color: Shell.Theme.cpuColor
                                Behavior on width { NumberAnimation { duration: Shell.Theme.animNormal; easing.type: Easing.OutCubic } }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: Services.ResourceService.freq || "—"; color: Shell.Theme.subtext1; font.pixelSize: Shell.Theme.scaled(10) }
                            Item { Layout.fillWidth: true }
                            Text { text: "Temp " + Services.ResourceService.temp + "°C  •  Load " + Services.ResourceService.load.toFixed(2); color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10) }
                        }
                    }
                }

                // 2. GPU CARD
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Shell.Theme.scaled(96)
                    radius: Shell.Theme.scaled(14)
                    color: Shell.Theme.cardBackground
                    border.color: Shell.Theme.glassBorder
                    border.width: 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(12)
                        spacing: Shell.Theme.scaled(6)

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "󰢮"; font.family: Shell.Theme.iconFont; font.pixelSize: Shell.Theme.scaled(13); color: Shell.Colors.secondary }
                            Text { text: root.gpuInfo.name || "GPU"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10); font.weight: Font.Bold; font.letterSpacing: 0.8; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: (root.gpuInfo.util || 0) + "%"; color: Shell.Colors.secondary; font.family: "JetBrains Mono"; font.pixelSize: Shell.Theme.scaled(14); font.weight: Font.Bold }
                        }

                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: Shell.Theme.scaled(5); radius: 999; color: Qt.rgba(255, 255, 255, 0.08)
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, (root.gpuInfo.util || 0) / 100))
                                height: parent.height; radius: 999; color: Shell.Colors.secondary
                                Behavior on width { NumberAnimation { duration: Shell.Theme.animNormal; easing.type: Easing.OutCubic } }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: root.gpuInfo.vramTotalMb > 0 ? ("VRAM " + root.gpuInfo.vramUsedMb + " / " + root.gpuInfo.vramTotalMb + " MB") : "Shared Memory"
                                color: Shell.Theme.subtext1; font.pixelSize: Shell.Theme.scaled(10)
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                visible: (root.gpuInfo.temp || 0) > 0
                                text: "Temp " + root.gpuInfo.temp + "°C"
                                color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10)
                            }
                        }
                    }
                }

                // 3. RAM & SWAP CARD
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Shell.Theme.scaled(96)
                    radius: Shell.Theme.scaled(14)
                    color: Shell.Theme.cardBackground
                    border.color: Shell.Theme.glassBorder
                    border.width: 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(12)
                        spacing: Shell.Theme.scaled(6)

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "󰘚"; font.family: Shell.Theme.iconFont; font.pixelSize: Shell.Theme.scaled(13); color: Shell.Theme.memColor }
                            Text { text: "MEMORY (RAM)"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10); font.weight: Font.Bold; font.letterSpacing: 0.8 }
                            Item { Layout.fillWidth: true }
                            Text { text: (root.memInfo.percent || 0) + "%"; color: Shell.Theme.memColor; font.family: "JetBrains Mono"; font.pixelSize: Shell.Theme.scaled(14); font.weight: Font.Bold }
                        }

                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: Shell.Theme.scaled(5); radius: 999; color: Qt.rgba(255, 255, 255, 0.08)
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, (root.memInfo.percent || 0) / 100))
                                height: parent.height; radius: 999; color: Shell.Theme.memColor
                                Behavior on width { NumberAnimation { duration: Shell.Theme.animNormal; easing.type: Easing.OutCubic } }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: (root.memInfo.usedGb || 0).toFixed(2) + " / " + (root.memInfo.totalGb || 0).toFixed(1) + " GB"; color: Shell.Theme.subtext1; font.pixelSize: Shell.Theme.scaled(10) }
                            Item { Layout.fillWidth: true }
                            Text { text: "Swap " + (root.memInfo.swapUsedGb || 0).toFixed(2) + " / " + (root.memInfo.swapTotalGb || 0).toFixed(1) + " GB"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10) }
                        }
                    }
                }

                // 4. STORAGE & NETWORK CARD
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Shell.Theme.scaled(96)
                    radius: Shell.Theme.scaled(14)
                    color: Shell.Theme.cardBackground
                    border.color: Shell.Theme.glassBorder
                    border.width: 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(12)
                        spacing: Shell.Theme.scaled(6)

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "󰋊"; font.family: Shell.Theme.iconFont; font.pixelSize: Shell.Theme.scaled(13); color: Shell.Colors.primary }
                            Text { text: "STORAGE & NET"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10); font.weight: Font.Bold; font.letterSpacing: 0.8 }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: root.diskList.length > 0 ? (root.diskList[0].usedGb + " / " + root.diskList[0].totalGb + " GB") : (Services.ResourceService.fs + "%")
                                color: Shell.Colors.primary; font.family: "JetBrains Mono"; font.pixelSize: Shell.Theme.scaled(11.5); font.weight: Font.Bold
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: Shell.Theme.scaled(5); radius: 999; color: Qt.rgba(255, 255, 255, 0.08)
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, (root.diskList.length > 0 ? root.diskList[0].percent : Services.ResourceService.fs) / 100))
                                height: parent.height; radius: 999; color: Shell.Colors.primary
                                Behavior on width { NumberAnimation { duration: Shell.Theme.animNormal; easing.type: Easing.OutCubic } }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "↓ " + root.fmtSpeed(Services.ResourceService.netDown) + "   ↑ " + root.fmtSpeed(Services.ResourceService.netUp); color: Shell.Theme.subtext1; font.pixelSize: Shell.Theme.scaled(10) }
                            Item { Layout.fillWidth: true }
                            Text { text: Services.ResourceService.netIface || "offline"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10) }
                        }
                    }
                }
            }

            // --- PROCESSES / PACKAGES HEADER + SORT ---
            RowLayout {
                Layout.fillWidth: true
                spacing: Shell.Theme.scaled(8)

                Text {
                    text: "PACKAGES / PROCESSES"
                    color: Shell.Theme.subtext0
                    font.pixelSize: Shell.Theme.scaled(10)
                    font.weight: Font.Bold
                    font.letterSpacing: 1
                }

                Item { Layout.fillWidth: true }

                Repeater {
                    model: [
                        { id: "cpu", label: "Sort: CPU" },
                        { id: "mem", label: "Sort: RAM" }
                    ]
                    Rectangle {
                        required property var modelData
                        readonly property bool active: Services.ResourceService.monitorSortBy === modelData.id
                        implicitWidth: sLbl.implicitWidth + Shell.Theme.scaled(14)
                        implicitHeight: Shell.Theme.scaled(22)
                        radius: 999
                        color: active ? Shell.Colors.primary : (sMouse.containsMouse ? Shell.Theme.cardBackgroundHover : Shell.Theme.cardBackground)
                        border.color: active ? Shell.Colors.primary : Shell.Theme.glassBorder
                        border.width: 1

                        Text {
                            id: sLbl
                            anchors.centerIn: parent
                            text: modelData.label
                            font.pixelSize: Shell.Theme.scaled(9.5)
                            font.weight: active ? Font.Bold : Font.Medium
                            color: active ? Shell.Colors.on_primary : Shell.Theme.subtext1
                        }

                        MouseArea {
                            id: sMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.ResourceService.monitorSortBy = modelData.id
                        }
                    }
                }
            }

            // --- PROCESS TABLE HEADER ---
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Shell.Theme.scaled(10)
                Layout.rightMargin: Shell.Theme.scaled(10)
                spacing: Shell.Theme.scaled(8)

                Text { text: "PID"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(9.5); font.weight: Font.Bold; Layout.preferredWidth: Shell.Theme.scaled(56) }
                Text { text: "PACKAGE"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(9.5); font.weight: Font.Bold; Layout.fillWidth: true }
                Text { text: "CPU"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(9.5); font.weight: Font.Bold; Layout.preferredWidth: Shell.Theme.scaled(58); horizontalAlignment: Text.AlignRight }
                Text { text: "RAM"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(9.5); font.weight: Font.Bold; Layout.preferredWidth: Shell.Theme.scaled(88); horizontalAlignment: Text.AlignRight }
                Item { Layout.preferredWidth: Shell.Theme.scaled(26) }
            }

            // --- PROCESS LIST ---
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: procView
                    anchors.fill: parent
                    clip: true
                    spacing: Shell.Theme.scaled(4)
                    boundsBehavior: Flickable.StopAtBounds
                    FastWheel {}
                    model: root.procList

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        width: 3
                        contentItem: Rectangle { radius: 999; color: Shell.Theme.accentColor; opacity: 0.6 }
                    }

                    delegate: Rectangle {
                        required property var modelData
                        width: procView.width
                        height: Shell.Theme.scaled(32)
                        radius: Shell.Theme.scaled(8)
                        color: rowMouse.containsMouse ? Shell.Theme.cardBackgroundHover : Shell.Theme.cardBackground
                        border.color: Shell.Theme.glassBorder
                        border.width: 1

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Shell.Theme.scaled(10)
                            anchors.rightMargin: Shell.Theme.scaled(8)
                            spacing: Shell.Theme.scaled(8)

                            Text {
                                text: String(modelData.pid || "")
                                color: Shell.Theme.subtext0
                                font.family: "JetBrains Mono"
                                font.pixelSize: Shell.Theme.scaled(10)
                                Layout.preferredWidth: Shell.Theme.scaled(56)
                            }

                            Text {
                                text: modelData.name || "unknown"
                                color: Shell.Theme.text
                                font.pixelSize: Shell.Theme.scaled(11.5)
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: (modelData.cpu || 0).toFixed(1) + "%"
                                color: (modelData.cpu >= 25) ? Shell.Theme.powerRed : Shell.Theme.cpuColor
                                font.family: "JetBrains Mono"
                                font.pixelSize: Shell.Theme.scaled(10.5)
                                font.weight: Font.DemiBold
                                Layout.preferredWidth: Shell.Theme.scaled(58)
                                horizontalAlignment: Text.AlignRight
                            }

                            Text {
                                text: (modelData.memMb || 0).toFixed(0) + " MB (" + (modelData.memPct || 0).toFixed(1) + "%)"
                                color: Shell.Theme.memColor
                                font.family: "JetBrains Mono"
                                font.pixelSize: Shell.Theme.scaled(10)
                                Layout.preferredWidth: Shell.Theme.scaled(88)
                                horizontalAlignment: Text.AlignRight
                            }

                            Rectangle {
                                Layout.preferredWidth: Shell.Theme.scaled(22)
                                Layout.preferredHeight: Shell.Theme.scaled(22)
                                radius: 999
                                color: killMouse.containsMouse ? Qt.rgba(Shell.Theme.powerRed.r, Shell.Theme.powerRed.g, Shell.Theme.powerRed.b, 0.25) : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰅖"
                                    font.family: Shell.Theme.iconFont
                                    font.pixelSize: Shell.Theme.scaled(11)
                                    color: killMouse.containsMouse ? Shell.Theme.powerRed : Shell.Theme.subtext0
                                }

                                MouseArea {
                                    id: killMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.ResourceService.killProcess(modelData.pid)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
