// bar/ActiveWindowPopup.qml
import ".."
import "../services"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

Item {
    id: root

    property bool hovered: false
    signal requestClose()

    readonly property var activeTl: Hyprland.activeToplevel
    readonly property var activeIpc: (activeTl && activeTl.lastIpcObject) ? activeTl.lastIpcObject : null
    readonly property string rawTitle: activeTl ? (activeTl.title || "") : ""
    readonly property string rawClass: activeTl ? ((activeIpc && (activeIpc.initialClass || activeIpc.class)) || (activeTl.wayland && activeTl.wayland.appId) || activeTl.appId || "") : ""
    readonly property string initialTitle: (activeIpc && activeIpc.initialTitle) ? String(activeIpc.initialTitle) : ""
    readonly property string displayTitle: rawTitle !== "" ? rawTitle : rawClass
    readonly property string workspaceLabel: {
        if (activeTl && activeTl.workspace && activeTl.workspace.name) return String(activeTl.workspace.name);
        if (activeIpc && activeIpc.workspace && activeIpc.workspace.name) return String(activeIpc.workspace.name);
        if (activeTl && activeTl.workspace && activeTl.workspace.id !== undefined) return String(activeTl.workspace.id);
        return "";
    }
    readonly property bool isFloating: !!(activeTl && (activeTl.floating || (activeIpc && activeIpc.floating)))
    readonly property bool isFullscreen: !!(activeIpc && activeIpc.fullscreen)
    readonly property bool isPinned: !!(activeIpc && activeIpc.pinned)
    readonly property int workspaceWindowCount: {
        let ws = activeTl ? activeTl.workspace : null;
        let wsId = ws ? ws.id : (activeIpc && activeIpc.workspace ? activeIpc.workspace.id : -1);
        if (ws && ws.toplevels && ws.toplevels.values) {
            return ws.toplevels.values.length;
        }
        if (wsId !== -1 && Hyprland.toplevels && Hyprland.toplevels.values) {
            let count = 0;
            let tls = Hyprland.toplevels.values;
            for (let i = 0; i < tls.length; i++) {
                if (tls[i] && tls[i].workspace && tls[i].workspace.id === wsId) count++;
            }
            return count;
        }
        return 0;
    }
    readonly property string windowSizeText: {
        if (activeIpc && activeIpc.size && activeIpc.size.length === 2) {
            return activeIpc.size[0] + " × " + activeIpc.size[1];
        }
        return "";
    }
    readonly property string windowPidText: (activeIpc && activeIpc.pid) ? String(activeIpc.pid) : ""

    readonly property string appIconSource: {
        let c = (rawClass || "").trim();
        if (!c) return "";
        let lower = c.toLowerCase();
        let direct = Quickshell.iconPath(lower, true);
        if (direct) return direct;
        let exact = Quickshell.iconPath(c, true);
        if (exact) return exact;
        let parts = lower.split(".");
        if (parts.length > 1) {
            let last = Quickshell.iconPath(parts[parts.length - 1], true);
            if (last) return last;
        }
        return "";
    }

    readonly property string appGlyph: {
        let c = (rawClass || "").toLowerCase();
        if (c.includes("kitty") || c.includes("alacritty") || c.includes("foot") || c.includes("wezterm") || c.includes("ghostty") || c.includes("konsole") || c.includes("term")) return "󰆍";
        if (c.includes("firefox") || c.includes("zen") || c.includes("chrom") || c.includes("brave") || c.includes("vivaldi") || c.includes("edge")) return "󰈹";
        if (c.includes("code") || c.includes("vscod") || c.includes("zed") || c.includes("nvim") || c.includes("cursor")) return "󰨞";
        if (c.includes("discord") || c.includes("vesktop") || c.includes("telegram") || c.includes("slack")) return "󰙯";
        if (c.includes("spotify") || c.includes("music") || c.includes("mpv") || c.includes("vlc")) return "󰎆";
        if (c.includes("thunar") || c.includes("nautilus") || c.includes("dolphin") || c.includes("files")) return "󰉋";
        if (c.includes("obsidian") || c.includes("notion") || c.includes("note")) return "󰎚";
        return "󰣆";
    }

    readonly property string prettyAppName: {
        let c = (rawClass || "").trim();
        if (!c) return "Active Window";
        let name = c.includes(".") ? c.split(".").pop() : c;
        name = name.replace(/[-_]+/g, " ");
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    implicitWidth: Theme.scaled(328)
    implicitHeight: mainCol.implicitHeight + Theme.scaled(28)

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.scaled(18)
        color: Qt.rgba(Theme.tooltipBackground.r, Theme.tooltipBackground.g, Theme.tooltipBackground.b, 0.96)
        border.color: root.hovered
            ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.45)
            : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.10)
        border.width: 1
        clip: true

        Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

        // Soft Caelestia-style ambient accent glow at the top
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Theme.scaled(72)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.15) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        // Crisp top accent hairline
        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.48
            height: 2
            radius: 1
            color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.65)
        }

        ColumnLayout {
            id: mainCol
            anchors.fill: parent
            anchors.margins: Theme.scaled(14)
            spacing: Theme.scaled(11)

            // --- HERO HEADER: Squircle Icon + App Name + Workspace Pill ---
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(11)

                Rectangle {
                    width: Theme.scaled(42)
                    height: Theme.scaled(42)
                    radius: Theme.scaled(12)
                    color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.16)
                    border.color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.34)
                    border.width: 1
                    Layout.alignment: Qt.AlignVCenter

                    Image {
                        id: heroAppIcon
                        anchors.centerIn: parent
                        width: Theme.scaled(26)
                        height: Theme.scaled(26)
                        source: root.appIconSource
                        visible: root.appIconSource !== "" && status === Image.Ready
                        smooth: true
                        mipmap: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !heroAppIcon.visible
                        text: root.appGlyph
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(21)
                        color: Theme.accentColor
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Theme.scaled(2)

                    Text {
                        Layout.fillWidth: true
                        text: root.prettyAppName
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.scaled(14)
                        font.weight: Font.DemiBold
                        color: Theme.text
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: root.rawClass !== ""
                        text: root.rawClass
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9.5)
                        color: Theme.subtext0
                        elide: Text.ElideRight
                    }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignTop
                    spacing: Theme.scaled(4)

                    Rectangle {
                        visible: root.workspaceLabel !== ""
                        Layout.alignment: Qt.AlignRight
                        implicitWidth: wsBadgeRow.implicitWidth + Theme.scaled(12)
                        implicitHeight: Theme.scaled(20)
                        radius: height / 2
                        color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.16)
                        border.color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.35)
                        border.width: 1

                        Row {
                            id: wsBadgeRow
                            anchors.centerIn: parent
                            spacing: Theme.scaled(4)

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰖯"
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(9.5)
                                color: Theme.accentColor
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "WS " + root.workspaceLabel
                                font.family: "JetBrains Mono"
                                font.pixelSize: Theme.scaled(9)
                                font.weight: Font.DemiBold
                                color: Theme.accentColor
                            }
                        }
                    }

                    Rectangle {
                        visible: root.isFloating || root.isFullscreen || root.isPinned
                        Layout.alignment: Qt.AlignRight
                        implicitWidth: stateBadgeText.implicitWidth + Theme.scaled(10)
                        implicitHeight: Theme.scaled(17)
                        radius: height / 2
                        color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.08)
                        border.color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.14)
                        border.width: 1

                        Text {
                            id: stateBadgeText
                            anchors.centerIn: parent
                            text: root.isFullscreen ? "FULLSCREEN" : (root.isPinned ? "PINNED" : "FLOATING")
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(8)
                            font.weight: Font.DemiBold
                            color: Theme.subtext0
                        }
                    }
                }
            }

            // --- TITLE CARD ---
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: titleCardCol.implicitHeight + Theme.scaled(18)
                radius: Theme.scaled(12)
                color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.62)
                border.color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.08)
                border.width: 1

                ColumnLayout {
                    id: titleCardCol
                    anchors.fill: parent
                    anchors.margins: Theme.scaled(10)
                    spacing: Theme.scaled(4)

                    Text {
                        Layout.fillWidth: true
                        text: root.displayTitle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.scaled(12.5)
                        font.weight: Font.Medium
                        lineHeight: 1.25
                        color: Theme.text
                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: root.initialTitle !== "" && root.initialTitle !== root.rawTitle
                        text: "Initial: " + root.initialTitle
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9.2)
                        color: Theme.subtext0
                        elide: Text.ElideRight
                    }
                }
            }

            // --- METADATA CHIPS ---
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(6)
                visible: root.windowSizeText !== "" || root.windowPidText !== ""

                Rectangle {
                    visible: root.windowSizeText !== ""
                    implicitWidth: sizeChipRow.implicitWidth + Theme.scaled(14)
                    implicitHeight: Theme.scaled(22)
                    radius: height / 2
                    color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                    border.color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.10)
                    border.width: 1

                    Row {
                        id: sizeChipRow
                        anchors.centerIn: parent
                        spacing: Theme.scaled(5)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰍹"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(10)
                            color: Theme.subtext0
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.windowSizeText
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(9.2)
                            font.weight: Font.Medium
                            color: Theme.text
                        }
                    }
                }

                Rectangle {
                    visible: root.windowPidText !== ""
                    implicitWidth: pidChipRow.implicitWidth + Theme.scaled(14)
                    implicitHeight: Theme.scaled(22)
                    radius: height / 2
                    color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                    border.color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.10)
                    border.width: 1

                    Row {
                        id: pidChipRow
                        anchors.centerIn: parent
                        spacing: Theme.scaled(5)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰒋"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(10)
                            color: Theme.subtext0
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "PID " + root.windowPidText
                            font.family: "JetBrains Mono"
                            font.pixelSize: Theme.scaled(9.2)
                            font.weight: Font.Medium
                            color: Theme.text
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            // --- QUICK ACTIONS ROW ---
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(6)

                Rectangle {
                    Layout.fillWidth: true
                    height: Theme.scaled(28)
                    radius: Theme.scaled(9)
                    color: launchActMouse.containsMouse
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.22)
                        : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                    border.color: launchActMouse.containsMouse
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.45)
                        : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.08)
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: Theme.animInstant } }

                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.scaled(5)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰕮"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(11)
                            color: launchActMouse.containsMouse ? Theme.accentColor : Theme.text
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Apps"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.scaled(10.5)
                            font.weight: Font.Medium
                            color: launchActMouse.containsMouse ? Theme.accentColor : Theme.text
                        }
                    }

                    MouseArea {
                        id: launchActMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.requestClose();
                            DynamicIslandService.toggle("launcher");
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: Theme.scaled(28)
                    radius: Theme.scaled(9)
                    color: floatActMouse.containsMouse
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.22)
                        : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                    border.color: floatActMouse.containsMouse
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.45)
                        : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.08)
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: Theme.animInstant } }

                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.scaled(5)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰖯"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(11)
                            color: floatActMouse.containsMouse ? Theme.accentColor : Theme.text
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.isFloating ? "Tile" : "Float"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.scaled(10.5)
                            font.weight: Font.Medium
                            color: floatActMouse.containsMouse ? Theme.accentColor : Theme.text
                        }
                    }

                    MouseArea {
                        id: floatActMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Hyprland.dispatch("hl.dsp.window.float()")
                    }
                }

                Rectangle {
                    visible: root.workspaceWindowCount >= 2
                    Layout.fillWidth: true
                    height: Theme.scaled(28)
                    radius: Theme.scaled(9)
                    color: moveWsActMouse.containsMouse
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.22)
                        : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                    border.color: moveWsActMouse.containsMouse
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.45)
                        : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.08)
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: Theme.animInstant } }

                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.scaled(5)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰒃"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(11)
                            color: moveWsActMouse.containsMouse ? Theme.accentColor : Theme.text
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "New WS"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.scaled(10.5)
                            font.weight: Font.Medium
                            color: moveWsActMouse.containsMouse ? Theme.accentColor : Theme.text
                        }
                    }

                    MouseArea {
                        id: moveWsActMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            let addr = (root.activeIpc && root.activeIpc.address) ? String(root.activeIpc.address) : "";
                            root.requestClose();
                            if (addr !== "") {
                                Hyprland.dispatch('hl.dsp.window.move({ workspace = "empty", window = "address:' + addr + '" })');
                            } else {
                                Hyprland.dispatch('hl.dsp.window.move({ workspace = "empty" })');
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: Theme.scaled(28)
                    radius: Theme.scaled(9)
                    color: closeActMouse.containsMouse
                        ? Qt.rgba(Theme.powerRed.r, Theme.powerRed.g, Theme.powerRed.b, 0.24)
                        : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                    border.color: closeActMouse.containsMouse
                        ? Qt.rgba(Theme.powerRed.r, Theme.powerRed.g, Theme.powerRed.b, 0.50)
                        : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.08)
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: Theme.animInstant } }

                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.scaled(5)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰅖"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(11)
                            color: closeActMouse.containsMouse ? Theme.powerRed : Theme.text
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Close"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.scaled(10.5)
                            font.weight: Font.Medium
                            color: closeActMouse.containsMouse ? Theme.powerRed : Theme.text
                        }
                    }

                    MouseArea {
                        id: closeActMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.requestClose();
                            Hyprland.dispatch("hl.dsp.window.close()");
                        }
                    }
                }
            }
        }
    }
}
