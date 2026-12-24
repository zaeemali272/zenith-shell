// windows/SystemMonitorWindow.qml
// Polished Zenith-themed System Monitor with CPU sparkline, GPU, RAM/Swap,
// Storage/Network, open Brave websites strip, and grouped package usage.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "components"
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
    readonly property var sysInfo: mon.system || ({})
    readonly property var gpuInfo: mon.gpu || ({ available: false, name: "GPU", util: 0, vramUsedMb: 0, vramTotalMb: 0, temp: 0 })
    readonly property var memInfo: mon.mem || ({ usedGb: Services.ResourceService.memUsedGb, totalGb: Services.ResourceService.memTotalGb, percent: Services.ResourceService.mem, swapUsedGb: 0, swapTotalGb: 0, swapPercent: 0 })
    readonly property var diskList: mon.disks || []
    readonly property var websitesList: mon.websites || []
    readonly property var procList: mon.processes || []

    function fmtSpeed(kb) {
        if (!kb || kb <= 0) return "0 KB/s";
        if (kb >= 1024) return (kb / 1024).toFixed(1) + " MB/s";
        return kb + " KB/s";
    }

    Rectangle {
        id: monCard
        anchors.centerIn: parent
        width: Math.min(parent.width - Shell.Theme.scaled(48), Shell.Theme.scaled(780))
        height: Math.min(parent.height - Shell.Theme.scaled(56), Shell.Theme.scaled(650))
        radius: Shell.Theme.scaled(22)
        color: Shell.Theme.glassBackground
        border.color: Shell.Theme.glassBorder
        border.width: 1
        clip: true

        // Top subtle accent glow rim
        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width * 0.5, Shell.Theme.scaled(300))
            height: 2
            radius: 1
            opacity: 0.85
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Shell.Colors.primary }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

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
                    Layout.preferredWidth: Shell.Theme.scaled(36)
                    Layout.preferredHeight: Shell.Theme.scaled(36)
                    radius: Shell.Theme.scaled(11)
                    color: Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.16)
                    border.color: Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.32)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "󰍛"
                        font.family: Shell.Theme.iconFont
                        font.pixelSize: Shell.Theme.scaled(18)
                        color: Shell.Colors.primary
                    }
                }

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Text {
                        text: "System Monitor"
                        color: Shell.Theme.text
                        font.pixelSize: Shell.Theme.scaled(15.5)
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

                Rectangle {
                    implicitWidth: btopBtnRow.implicitWidth + Shell.Theme.scaled(16)
                    implicitHeight: Shell.Theme.scaled(28)
                    radius: 999
                    color: btopBtnMouse.containsMouse ? Shell.Theme.cardBackgroundHover : Shell.Theme.cardBackground
                    border.color: btopBtnMouse.containsMouse ? Shell.Colors.primary : Shell.Theme.glassBorder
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
                            text: "Open btop"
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
                    color: closeMouse.containsMouse ? Qt.rgba(Shell.Theme.powerRed.r, Shell.Theme.powerRed.g, Shell.Theme.powerRed.b, 0.22) : Shell.Theme.cardBackground
                    border.color: closeMouse.containsMouse ? Shell.Theme.powerRed : Shell.Theme.glassBorder
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: Shell.Theme.iconFont
                        font.pixelSize: Shell.Theme.scaled(13)
                        color: closeMouse.containsMouse ? Shell.Theme.powerRed : Shell.Theme.subtext0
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

            // --- DYNAMIC SYSTEM IDENTITY STRIP ---
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: sysDetailsFlow.implicitHeight + Shell.Theme.scaled(16)
                radius: Shell.Theme.scaled(12)
                color: Shell.Theme.cardBackground
                border.color: Shell.Theme.glassBorder
                border.width: 1

                Flow {
                    id: sysDetailsFlow
                    anchors.fill: parent
                    anchors.margins: Shell.Theme.scaled(8)
                    spacing: Shell.Theme.scaled(6)

                    Repeater {
                        model: {
                            let s = root.sysInfo || {};
                            let items = [];
                            if (s.user || s.hostname) items.push({ icon: "󰀄", text: (s.user || "user") + "@" + (s.hostname || "linux"), col: Shell.Colors.primary });
                            if (s.device) items.push({ icon: "󰌢", text: s.device, col: Shell.Colors.secondary });
                            if (s.os) items.push({ icon: "󰣨", text: s.os + (s.arch ? " (" + s.arch + ")" : ""), col: Shell.Theme.blue });
                            if (s.desktop) items.push({ icon: "󰖯", text: s.desktop, col: Shell.Theme.lavender });
                            if (s.uptime) items.push({ icon: "󰔟", text: "Up " + s.uptime, col: Shell.Theme.subtext1 });
                            if (s.battery) items.push({ icon: "󰁹", text: s.battery.percent + "% (" + s.battery.status + ")", col: Shell.Theme.cpuColor });
                            return items;
                        }

                        Rectangle {
                            required property var modelData
                            implicitWidth: chipRow.implicitWidth + Shell.Theme.scaled(12)
                            implicitHeight: Shell.Theme.scaled(22)
                            radius: 999
                            color: Qt.rgba(255, 255, 255, 0.05)
                            border.color: Qt.rgba(255, 255, 255, 0.08)
                            border.width: 1

                            Row {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: Shell.Theme.scaled(4)
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.icon
                                    font.family: Shell.Theme.iconFont
                                    font.pixelSize: Shell.Theme.scaled(10.5)
                                    color: modelData.col
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.text
                                    color: Shell.Theme.text
                                    font.pixelSize: Shell.Theme.scaled(10)
                                    font.weight: Font.Medium
                                }
                            }
                        }
                    }
                }
            }

            // --- TELEMETRY CARDS GRID ---
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Shell.Theme.scaled(10)
                rowSpacing: Shell.Theme.scaled(10)

                // 1. CPU CARD WITH SPARKLINE
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Shell.Theme.scaled(106)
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
                            spacing: Shell.Theme.scaled(6)
                            Rectangle {
                                width: Shell.Theme.scaled(20); height: Shell.Theme.scaled(20); radius: Shell.Theme.scaled(6)
                                color: Qt.rgba(Shell.Theme.cpuColor.r, Shell.Theme.cpuColor.g, Shell.Theme.cpuColor.b, 0.16)
                                Text { anchors.centerIn: parent; text: "󰍛"; font.family: Shell.Theme.iconFont; font.pixelSize: Shell.Theme.scaled(12); color: Shell.Theme.cpuColor }
                            }
                            Text { text: "CPU"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10); font.weight: Font.Bold; font.letterSpacing: 0.8 }
                            Item { Layout.fillWidth: true }
                            Text { text: Services.ResourceService.cpu + "%"; color: Shell.Theme.cpuColor; font.family: "JetBrains Mono"; font.pixelSize: Shell.Theme.scaled(15); font.weight: Font.Bold }
                        }

                        // Mini CPU Sparkline
                        Row {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Shell.Theme.scaled(18)
                            spacing: 2
                            Repeater {
                                model: Services.ResourceService.cpuHistory
                                Rectangle {
                                    required property int modelData
                                    width: Math.max(2, (parent.width - (23 * 2)) / 24)
                                    height: Math.max(3, Math.round(parent.height * Math.min(1, modelData / 100)))
                                    anchors.bottom: parent.bottom
                                    radius: 2
                                    color: Shell.Theme.cpuColor
                                    opacity: 0.35 + 0.65 * Math.min(1, modelData / 100)
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: (Services.ResourceService.freq || "—") + (root.sysInfo.threads ? ("  •  " + root.sysInfo.threads + "T") : ""); color: Shell.Theme.subtext1; font.pixelSize: Shell.Theme.scaled(10) }
                            Item { Layout.fillWidth: true }
                            Text { text: "Temp " + Services.ResourceService.temp + "°C  •  Load " + Services.ResourceService.load.toFixed(2); color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10) }
                        }
                    }
                }

                // 2. GPU CARD
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Shell.Theme.scaled(106)
                    radius: Shell.Theme.scaled(14)
                    color: Shell.Theme.cardBackground
                    border.color: Shell.Theme.glassBorder
                    border.width: 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(12)
                        spacing: Shell.Theme.scaled(8)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Shell.Theme.scaled(6)
                            Rectangle {
                                width: Shell.Theme.scaled(20); height: Shell.Theme.scaled(20); radius: Shell.Theme.scaled(6)
                                color: Qt.rgba(Shell.Colors.secondary.r, Shell.Colors.secondary.g, Shell.Colors.secondary.b, 0.16)
                                Text { anchors.centerIn: parent; text: "󰢮"; font.family: Shell.Theme.iconFont; font.pixelSize: Shell.Theme.scaled(12); color: Shell.Colors.secondary }
                            }
                            Text { text: root.gpuInfo.name || "GPU"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10); font.weight: Font.Bold; font.letterSpacing: 0.8; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: (root.gpuInfo.util || 0) + "%"; color: Shell.Colors.secondary; font.family: "JetBrains Mono"; font.pixelSize: Shell.Theme.scaled(15); font.weight: Font.Bold }
                        }

                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: Shell.Theme.scaled(6); radius: 999; color: Qt.rgba(255, 255, 255, 0.08)
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, ((root.gpuInfo.util || 0) > 0 ? (root.gpuInfo.util || 0) : (root.gpuInfo.vramPercent || 0)) / 100))
                                height: parent.height; radius: 999; color: Shell.Colors.secondary
                                Behavior on width { NumberAnimation { duration: Shell.Theme.animNormal; easing.type: Easing.OutCubic } }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: root.gpuInfo.vramTotalMb > 0 ? ("VRAM " + root.gpuInfo.vramUsedMb + "/" + root.gpuInfo.vramTotalMb + " MB (" + (root.gpuInfo.vramPercent || 0) + "%)") : "Shared Memory"
                                color: Shell.Theme.subtext1; font.pixelSize: Shell.Theme.scaled(10)
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                visible: (root.gpuInfo.freq || "") !== "" || (root.gpuInfo.temp || 0) > 0
                                text: ((root.gpuInfo.freq || "") !== "" ? (root.gpuInfo.freq + ((root.gpuInfo.temp || 0) > 0 ? "  •  " : "")) : "") + ((root.gpuInfo.temp || 0) > 0 ? (root.gpuInfo.temp + "°C") : "")
                                color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10)
                            }
                        }
                    }
                }

                // 3. RAM & SWAP CARD
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Shell.Theme.scaled(98)
                    radius: Shell.Theme.scaled(14)
                    color: Shell.Theme.cardBackground
                    border.color: Shell.Theme.glassBorder
                    border.width: 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(12)
                        spacing: Shell.Theme.scaled(7)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Shell.Theme.scaled(6)
                            Rectangle {
                                width: Shell.Theme.scaled(20); height: Shell.Theme.scaled(20); radius: Shell.Theme.scaled(6)
                                color: Qt.rgba(Shell.Theme.memColor.r, Shell.Theme.memColor.g, Shell.Theme.memColor.b, 0.16)
                                Text { anchors.centerIn: parent; text: "󰘚"; font.family: Shell.Theme.iconFont; font.pixelSize: Shell.Theme.scaled(12); color: Shell.Theme.memColor }
                            }
                            Text { text: "MEMORY (RAM)"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10); font.weight: Font.Bold; font.letterSpacing: 0.8 }
                            Item { Layout.fillWidth: true }
                            Text { text: (root.memInfo.percent || 0) + "%"; color: Shell.Theme.memColor; font.family: "JetBrains Mono"; font.pixelSize: Shell.Theme.scaled(14); font.weight: Font.Bold }
                        }

                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: Shell.Theme.scaled(6); radius: 999; color: Qt.rgba(255, 255, 255, 0.08)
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
                    implicitHeight: Shell.Theme.scaled(98)
                    radius: Shell.Theme.scaled(14)
                    color: Shell.Theme.cardBackground
                    border.color: Shell.Theme.glassBorder
                    border.width: 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(12)
                        spacing: Shell.Theme.scaled(7)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Shell.Theme.scaled(6)
                            Rectangle {
                                width: Shell.Theme.scaled(20); height: Shell.Theme.scaled(20); radius: Shell.Theme.scaled(6)
                                color: Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.16)
                                Text { anchors.centerIn: parent; text: "󰋊"; font.family: Shell.Theme.iconFont; font.pixelSize: Shell.Theme.scaled(12); color: Shell.Colors.primary }
                            }
                            Text { text: "STORAGE & NET"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10); font.weight: Font.Bold; font.letterSpacing: 0.8 }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: root.diskList.length > 0 ? (root.diskList[0].usedGb + " / " + root.diskList[0].totalGb + " GB") : (Services.ResourceService.fs + "%")
                                color: Shell.Colors.primary; font.family: "JetBrains Mono"; font.pixelSize: Shell.Theme.scaled(12); font.weight: Font.Bold
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: Shell.Theme.scaled(6); radius: 999; color: Qt.rgba(255, 255, 255, 0.08)
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, (root.diskList.length > 0 ? root.diskList[0].percent : Services.ResourceService.fs) / 100))
                                height: parent.height; radius: 999; color: Shell.Colors.primary
                                Behavior on width { NumberAnimation { duration: Shell.Theme.animNormal; easing.type: Easing.OutCubic } }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: root.diskList.length > 1
                                    ? root.diskList.map(d => d.mount + " " + d.percent + "%").join("  •  ")
                                    : ("↓ " + root.fmtSpeed(Services.ResourceService.netDown) + "   ↑ " + root.fmtSpeed(Services.ResourceService.netUp))
                                color: Shell.Theme.subtext1; font.pixelSize: Shell.Theme.scaled(10)
                                elide: Text.ElideRight; Layout.fillWidth: true
                            }
                            Text {
                                text: root.diskList.length > 1
                                    ? ("↓ " + root.fmtSpeed(Services.ResourceService.netDown) + " ↑ " + root.fmtSpeed(Services.ResourceService.netUp))
                                    : (Services.ResourceService.netIface || "offline")
                                color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(10)
                            }
                        }
                    }
                }
            }

            // --- OPEN IN BRAVE (WEBSITES) ---
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.websitesList.length > 0
                spacing: Shell.Theme.scaled(6)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Shell.Theme.scaled(6)
                    Text { text: "󰖟"; font.family: Shell.Theme.iconFont; font.pixelSize: Shell.Theme.scaled(12); color: Shell.Colors.primary }
                    Text { text: "OPEN IN BRAVE"; color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(9.5); font.weight: Font.Bold; font.letterSpacing: 1 }
                    Item { Layout.fillWidth: true }
                    Text { text: root.websitesList.length + (root.websitesList.length === 1 ? " site" : " sites"); color: Shell.Theme.subtext0; font.pixelSize: Shell.Theme.scaled(9.5) }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Shell.Theme.scaled(6)
                    Repeater {
                        model: root.websitesList
                        Rectangle {
                            required property var modelData
                            implicitWidth: Math.min(Shell.Theme.scaled(360), webRow.implicitWidth + Shell.Theme.scaled(16))
                            implicitHeight: Shell.Theme.scaled(26)
                            radius: 999
                            color: webMouse.containsMouse
                                ? Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.24)
                                : Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.12)
                            border.color: webMouse.containsMouse
                                ? Shell.Colors.primary
                                : Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.30)
                            border.width: 1

                            RowLayout {
                                id: webRow
                                anchors.fill: parent
                                anchors.leftMargin: Shell.Theme.scaled(10)
                                anchors.rightMargin: Shell.Theme.scaled(10)
                                spacing: Shell.Theme.scaled(6)
                                Text { text: "󰖟"; font.family: Shell.Theme.iconFont; font.pixelSize: Shell.Theme.scaled(11); color: Shell.Colors.primary }
                                Text {
                                    text: modelData.title || ""
                                    color: Shell.Theme.text
                                    font.pixelSize: Shell.Theme.scaled(10.5)
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            MouseArea {
                                id: webMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    let addr = modelData.address ? String(modelData.address) : "";
                                    root.dismissed();
                                    if (addr !== "") {
                                        Hyprland.dispatch('hl.dsp.focus({ window = "address:' + addr + '" })');
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // --- GROUPED PACKAGES HEADER + SORT ---
            RowLayout {
                Layout.fillWidth: true
                spacing: Shell.Theme.scaled(8)

                Text {
                    text: "PACKAGES"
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

            // --- PACKAGES LIST ---
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: procView
                    anchors.fill: parent
                    clip: true
                    spacing: Shell.Theme.scaled(5)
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
                        height: Shell.Theme.scaled(40)
                        radius: Shell.Theme.scaled(11)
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
                            anchors.rightMargin: Shell.Theme.scaled(10)
                            spacing: Shell.Theme.scaled(10)

                            Rectangle {
                                Layout.preferredWidth: Shell.Theme.scaled(26)
                                Layout.preferredHeight: Shell.Theme.scaled(26)
                                radius: Shell.Theme.scaled(7)
                                color: Qt.rgba(255, 255, 255, 0.06)

                                IconImage {
                                    anchors.centerIn: parent
                                    width: Shell.Theme.scaled(18)
                                    height: Shell.Theme.scaled(18)
                                    appName: modelData.name || ""
                                    desktopEntry: modelData.appId || ""
                                    iconName: modelData.iconName || (modelData.appId || "").toLowerCase()
                                }
                            }

                            Text {
                                text: modelData.name || "unknown"
                                color: Shell.Theme.text
                                font.pixelSize: Shell.Theme.scaled(12)
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Rectangle {
                                visible: (modelData.count || 1) > 1
                                implicitWidth: cntLbl.implicitWidth + Shell.Theme.scaled(10)
                                implicitHeight: Shell.Theme.scaled(18)
                                radius: 999
                                color: Qt.rgba(255, 255, 255, 0.07)
                                Text {
                                    id: cntLbl
                                    anchors.centerIn: parent
                                    text: modelData.count + "x"
                                    color: Shell.Theme.subtext0
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: Shell.Theme.scaled(9)
                                }
                            }

                            Text {
                                text: "CPU " + (modelData.cpu || 0).toFixed(1) + "%"
                                color: (modelData.cpu >= 25) ? Shell.Theme.powerRed : Shell.Theme.cpuColor
                                font.family: "JetBrains Mono"
                                font.pixelSize: Shell.Theme.scaled(10.5)
                                font.weight: Font.DemiBold
                                Layout.preferredWidth: Shell.Theme.scaled(78)
                                horizontalAlignment: Text.AlignRight
                            }

                            Text {
                                text: (modelData.memMb || 0).toFixed(0) + " MB (" + (modelData.memPct || 0).toFixed(1) + "%)"
                                color: Shell.Theme.memColor
                                font.family: "JetBrains Mono"
                                font.pixelSize: Shell.Theme.scaled(10.5)
                                Layout.preferredWidth: Shell.Theme.scaled(106)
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
