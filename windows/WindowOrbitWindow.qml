import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Shell
import "../services"

PanelWindow {
    id: orbitRoot
    property bool shown: false
    signal dismissed()

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "zenith-window-orbit"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    property var windowList: []
    property int currentIndex: 0

    function iconForClass(cls) {
        const c = (cls || "").toLowerCase();
        if (c.includes("kitty") || c.includes("alacritty") || c.includes("wezterm") || c.includes("foot")) return "󰆍";
        if (c.includes("brave") || c.includes("firefox") || c.includes("zen") || c.includes("chrom")) return "󰖟";
        if (c.includes("code") || c.includes("cursor") || c.includes("zed") || c.includes("antigravity")) return "󰨞";
        if (c.includes("thunar") || c.includes("dolphin") || c.includes("nautilus")) return "󰉋";
        if (c.includes("discord") || c.includes("vesktop")) return "󰙯";
        if (c.includes("telegram")) return "󰔁";
        if (c.includes("spotify") || c.includes("vlc") || c.includes("mpv")) return "󰝚";
        if (c.includes("obsidian") || c.includes("notion")) return "󰠮";
        if (c.includes("virt-manager") || c.includes("qemu")) return "󰢹";
        return "󰖯";
    }

    function refreshWindows() {
        let out = [];
        const tls = (Hyprland.toplevels && Hyprland.toplevels.values) ? Hyprland.toplevels.values : [];
        const activeAddr = (Hyprland.activeToplevel && Hyprland.activeToplevel.lastIpcObject)
            ? Hyprland.activeToplevel.lastIpcObject.address
            : "";
        for (let i = 0; i < tls.length; i++) {
            const tl = tls[i];
            const ipc = tl.lastIpcObject || {};
            const addr = ipc.address || "";
            if (!addr) continue;
            const cls = ipc.class || ipc.initialClass || "Window";
            const title = ipc.title || cls;
            const wsId = (ipc.workspace && ipc.workspace.id !== undefined) ? ipc.workspace.id : 1;
            out.push({
                address: addr,
                appClass: cls,
                title: title,
                wsId: wsId,
                floating: !!ipc.floating,
                pinned: !!ipc.pinned,
                isActive: addr === activeAddr
            });
        }
        // Sort by workspace id, keeping active window easy to reach
        out.sort((a, b) => a.wsId - b.wsId);
        windowList = out;
        if (out.length === 0) {
            currentIndex = 0;
        } else {
            // Default to next window after currently active one (classic Alt+Tab feel)
            const actIdx = out.findIndex(w => w.isActive);
            if (actIdx >= 0 && out.length > 1) {
                currentIndex = (actIdx + 1) % out.length;
            } else {
                currentIndex = 0;
            }
        }
    }

    function focusSelected() {
        if (windowList.length === 0) {
            closeOrbit();
            return;
        }
        const win = windowList[currentIndex];
        closeOrbit();
        if (win && win.address) {
            Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:" + win.address]);
        }
    }

    function closeWindowAt(idx) {
        if (idx < 0 || idx >= windowList.length) return;
        const win = windowList[idx];
        if (win && win.address) {
            Quickshell.execDetached(["hyprctl", "dispatch", "closewindow", "address:" + win.address]);
            let next = windowList.slice();
            next.splice(idx, 1);
            windowList = next;
            if (currentIndex >= windowList.length) {
                currentIndex = Math.max(0, windowList.length - 1);
            }
            if (windowList.length === 0) closeOrbit();
        }
    }

    function toggleFloatAt(idx) {
        if (idx < 0 || idx >= windowList.length) return;
        const win = windowList[idx];
        if (win && win.address) {
            Quickshell.execDetached(["hyprctl", "dispatch", "togglefloating", "address:" + win.address]);
            let next = windowList.slice();
            next[idx] = Object.assign({}, win, { floating: !win.floating });
            windowList = next;
        }
    }

    function step(delta) {
        if (windowList.length === 0) return;
        currentIndex = (currentIndex + delta + windowList.length) % windowList.length;
    }

    function openOrbit() {
        hideAnim.stop();
        refreshWindows();
        visible = true;
        orbitStage.opacity = 0;
        orbitStage.scale = 0.93;
        showAnim.restart();
    }

    function closeOrbit() {
        if (!visible) return;
        shown = false;
        dismissed();
    }

    Component.onCompleted: {
        if (shown) openOrbit();
    }

    onShownChanged: {
        if (shown) {
            openOrbit();
        } else if (visible) {
            showAnim.stop();
            hideAnim.restart();
        }
    }

    ParallelAnimation {
        id: showAnim
        NumberAnimation {
            target: orbitStage
            property: "opacity"
            to: 1.0
            duration: 140
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: orbitStage
            property: "scale"
            to: 1.0
            duration: 190
            easing.type: Easing.OutQuint
        }
    }

    SequentialAnimation {
        id: hideAnim
        ParallelAnimation {
            NumberAnimation {
                target: orbitStage
                property: "opacity"
                to: 0.0
                duration: 100
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: orbitStage
                property: "scale"
                to: 0.93
                duration: 100
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                if (!orbitRoot.shown) orbitRoot.visible = false;
            }
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: orbitRoot.visible
        onActivated: orbitRoot.closeOrbit()
    }

    Item {
        anchors.fill: parent
        focus: orbitRoot.visible
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                orbitRoot.step(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                orbitRoot.step(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                orbitRoot.focusSelected();
                event.accepted = true;
            } else if (event.key === Qt.Key_Delete || event.key === Qt.Key_X) {
                orbitRoot.closeWindowAt(orbitRoot.currentIndex);
                event.accepted = true;
            }
        }
    }

    // Dimmed backdrop + scroll wheel support
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.44)
        opacity: orbitStage.opacity
        MouseArea {
            anchors.fill: parent
            onClicked: orbitRoot.closeOrbit()
            onWheel: (wheel) => {
                if (wheel.angleDelta.y < 0 || wheel.angleDelta.x < 0) orbitRoot.step(1);
                else orbitRoot.step(-1);
            }
        }
    }

    Item {
        id: orbitStage
        anchors.fill: parent
        opacity: 0
        scale: 0.93

        // Empty state
        Rectangle {
            visible: orbitRoot.windowList.length === 0
            anchors.centerIn: parent
            width: Shell.Theme.scaled(320)
            height: Shell.Theme.scaled(110)
            radius: Shell.Theme.scaled(18)
            color: Shell.Theme.glassBackground
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)
            Text {
                anchors.centerIn: parent
                text: "No open windows"
                font.family: Shell.Theme.fontFamily
                font.pixelSize: Shell.Theme.scaled(14)
                color: Shell.Theme.subtext0
            }
        }

        // Curved Cover-Flow Cards
        Repeater {
            model: orbitRoot.windowList
            delegate: Rectangle {
                id: winCard
                required property var modelData
                required property int index

                readonly property int offset: index - orbitRoot.currentIndex
                readonly property int absOffset: Math.abs(offset)
                readonly property bool isCenter: offset === 0

                visible: absOffset <= 3
                width: Shell.Theme.scaled(270)
                height: Shell.Theme.scaled(210)
                radius: Shell.Theme.scaled(20)
                z: 100 - absOffset

                x: orbitStage.width / 2 - width / 2 + offset * Shell.Theme.scaled(215)
                y: orbitStage.height / 2 - height / 2 + absOffset * Shell.Theme.scaled(14)
                scale: isCenter ? 1.0 : Math.max(0.68, 1.0 - absOffset * 0.14)
                opacity: isCenter ? 1.0 : Math.max(0.32, 1.0 - absOffset * 0.28)

                color: Shell.Theme.glassBackground
                border.width: isCenter ? 2 : 1
                border.color: isCenter ? Shell.Theme.accentColor : Qt.rgba(1, 1, 1, 0.12)
                antialiasing: true

                Behavior on x { NumberAnimation { duration: 190; easing.type: Easing.OutQuint } }
                Behavior on y { NumberAnimation { duration: 190; easing.type: Easing.OutQuint } }
                Behavior on scale { NumberAnimation { duration: 190; easing.type: Easing.OutQuint } }
                Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (winCard.isCenter) {
                            orbitRoot.focusSelected();
                        } else {
                            orbitRoot.currentIndex = winCard.index;
                        }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Shell.Theme.scaled(16)
                    spacing: Shell.Theme.scaled(10)

                    // Top badges row: Workspace + Quick Actions
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Shell.Theme.scaled(6)

                        Rectangle {
                            implicitWidth: wsLbl.implicitWidth + Shell.Theme.scaled(12)
                            height: Shell.Theme.scaled(22)
                            radius: Shell.Theme.scaled(11)
                            color: Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.22)
                            Text {
                                id: wsLbl
                                anchors.centerIn: parent
                                text: "WS " + winCard.modelData.wsId
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(10)
                                font.bold: true
                                color: Shell.Theme.accentColor
                            }
                        }

                        Rectangle {
                            visible: winCard.modelData.floating
                            implicitWidth: fltLbl.implicitWidth + Shell.Theme.scaled(10)
                            height: Shell.Theme.scaled(22)
                            radius: Shell.Theme.scaled(11)
                            color: Qt.rgba(1, 1, 1, 0.08)
                            Text {
                                id: fltLbl
                                anchors.centerIn: parent
                                text: "Float"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(9)
                                color: Shell.Theme.subtext0
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Float/Tile button
                        Rectangle {
                            width: Shell.Theme.scaled(24)
                            height: Shell.Theme.scaled(24)
                            radius: Shell.Theme.scaled(7)
                            color: fltBtn.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.06)
                            Text {
                                anchors.centerIn: parent
                                text: "󰐃"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(12)
                                color: winCard.modelData.floating ? Shell.Theme.accentColor : Shell.Theme.subtext0
                            }
                            MouseArea {
                                id: fltBtn
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: orbitRoot.toggleFloatAt(winCard.index)
                            }
                        }

                        // Close button
                        Rectangle {
                            width: Shell.Theme.scaled(24)
                            height: Shell.Theme.scaled(24)
                            radius: Shell.Theme.scaled(7)
                            color: clsBtn.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.28) : Qt.rgba(1, 1, 1, 0.06)
                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(10)
                                color: Shell.Theme.text
                            }
                            MouseArea {
                                id: clsBtn
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: orbitRoot.closeWindowAt(winCard.index)
                            }
                        }
                    }

                    // Big App Glyph
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Rectangle {
                            anchors.centerIn: parent
                            width: Shell.Theme.scaled(68)
                            height: Shell.Theme.scaled(68)
                            radius: Shell.Theme.scaled(20)
                            color: winCard.isCenter
                                ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.18)
                                : Qt.rgba(1, 1, 1, 0.06)
                            Text {
                                anchors.centerIn: parent
                                text: orbitRoot.iconForClass(winCard.modelData.appClass)
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(34)
                                color: winCard.isCenter ? Shell.Theme.accentColor : Shell.Theme.text
                            }
                        }
                    }

                    // App Class & Title
                    Column {
                        Layout.fillWidth: true
                        spacing: Shell.Theme.scaled(2)
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: winCard.modelData.appClass
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(13)
                            font.bold: true
                            color: Shell.Theme.text
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: winCard.modelData.title
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(10)
                            color: Shell.Theme.subtext0
                        }
                    }
                }
            }
        }

        // Bottom Hint Pill
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Shell.Theme.scaled(28)
            anchors.horizontalCenter: parent.horizontalCenter
            width: hintLbl.implicitWidth + Shell.Theme.scaled(24)
            height: Shell.Theme.scaled(30)
            radius: Shell.Theme.scaled(15)
            color: Shell.Theme.glassBackground
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.12)

            Text {
                id: hintLbl
                anchors.centerIn: parent
                text: "←/→ or Scroll: Orbit  •  Enter / Click: Focus  •  X / Del: Close  •  Esc: Exit"
                font.family: Shell.Theme.fontFamily
                font.pixelSize: Shell.Theme.scaled(11)
                color: Shell.Theme.subtext0
            }
        }
    }
}
