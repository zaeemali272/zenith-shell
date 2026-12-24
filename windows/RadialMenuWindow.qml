import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../" as Shell
import "../services"

PanelWindow {
    id: radialRoot
    property bool shown: false
    signal dismissed()

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "zenith-radial-menu"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    readonly property real outerRadius: Shell.Theme.scaled(168)
    readonly property real innerRadius: Shell.Theme.scaled(54)
    readonly property real iconRadius: Shell.Theme.scaled(112)
    readonly property real wheelSize: outerRadius * 2 + Shell.Theme.scaled(40)

    property real centerX: width > 0 ? width / 2 : 960
    property real centerY: height > 0 ? height / 2 : 540
    property int hoveredIndex: -1

    readonly property var actions: [
        { id: "launcher",   icon: "󰀻", label: "Launcher",   sub: "Apps & Search",   color: Shell.Theme.accentColor },
        { id: "screenshot", icon: "󰹑", label: "Screenshot", sub: "Region Capture",  color: "#38bdf8" },
        { id: "color",      icon: "󰈊", label: "Picker",     sub: "Copy HEX Color",  color: "#f472b6" },
        { id: "terminal",   icon: "󰆍", label: "Terminal",   sub: "Open Kitty",      color: "#4ade80" },
        { id: "clipboard",  icon: "󰅌", label: "Clipboard",  sub: "Copy History",    color: "#a78bfa" },
        { id: "sysmon",     icon: "󰍛", label: "Monitor",    sub: "CPU / RAM / GPU", color: "#fb923c" },
        { id: "nightlight", icon: "󰖔", label: "Night Light",sub: "Warm Filter",     color: "#facc15" },
        { id: "lock",       icon: "󰌾", label: "Lock",       sub: "Lock Session",    color: "#f87171" }
    ]

    function executeAction(idx) {
        if (idx < 0 || idx >= actions.length) {
            closeMenu();
            return;
        }
        const act = actions[idx];
        closeMenu();
        switch (act.id) {
            case "launcher":
                DynamicIslandService.toggle("launcher");
                break;
            case "screenshot":
                PowerToolsService.triggerScreenshot("region");
                break;
            case "color":
                PowerToolsService.triggerColorPicker();
                break;
            case "terminal":
                Quickshell.execDetached(["kitty"]);
                break;
            case "clipboard":
                DynamicIslandService.toggle("clipboard");
                break;
            case "sysmon":
                ResourceService.monitorOpen = true;
                break;
            case "nightlight":
                PowerToolsService.toggleNightLight();
                break;
            case "lock":
                LockService.lock();
                break;
        }
    }

    function closeMenu() {
        if (!visible) return;
        shown = false;
        dismissed();
    }

    function updateHover(mx, my) {
        const dx = mx - centerX;
        const dy = my - centerY;
        const dist = Math.sqrt(dx * dx + dy * dy);
        if (dist < innerRadius) {
            if (hoveredIndex !== -1) {
                hoveredIndex = -1;
                wheelCanvas.requestPaint();
            }
            return;
        }
        const count = actions.length;
        const sliceAngle = (2 * Math.PI) / count;
        // Offset so index 0 is centered at top (-90 deg)
        let angle = Math.atan2(dy, dx) + Math.PI / 2 + sliceAngle / 2;
        while (angle < 0) angle += 2 * Math.PI;
        while (angle >= 2 * Math.PI) angle -= 2 * Math.PI;
        const idx = Math.floor(angle / sliceAngle) % count;
        if (hoveredIndex !== idx) {
            hoveredIndex = idx;
            wheelCanvas.requestPaint();
        }
    }

    Process {
        id: cursorPosProc
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let cx = radialRoot.width > 0 ? radialRoot.width / 2 : 960;
                let cy = radialRoot.height > 0 ? radialRoot.height / 2 : 540;
                try {
                    const obj = JSON.parse(text.trim());
                    if (typeof obj.x === "number" && typeof obj.y === "number") {
                        const pad = radialRoot.outerRadius + Shell.Theme.scaled(28);
                        const maxW = Math.max(pad * 2, radialRoot.width - pad);
                        const maxH = Math.max(pad * 2, radialRoot.height - pad);
                        cx = Math.max(pad, Math.min(maxW, obj.x));
                        cy = Math.max(pad, Math.min(maxH, obj.y));
                    }
                } catch (e) {}
                radialRoot.centerX = cx;
                radialRoot.centerY = cy;
            }
        }
    }

    function openMenu() {
        hoveredIndex = -1;
        hideAnim.stop();
        centerX = width > 0 ? width / 2 : 960;
        centerY = height > 0 ? height / 2 : 540;
        cursorPosProc.running = true;
        visible = true;
        wheelContainer.opacity = 0;
        wheelContainer.scale = 0.80;
        wheelContainer.rotation = -14;
        wheelCanvas.requestPaint();
        showAnim.restart();
    }

    Component.onCompleted: {
        if (shown) openMenu();
    }

    onShownChanged: {
        if (shown) {
            openMenu();
        } else if (visible) {
            showAnim.stop();
            hideAnim.restart();
        }
    }

    ParallelAnimation {
        id: showAnim
        NumberAnimation {
            target: wheelContainer
            property: "opacity"
            to: 1.0
            duration: 150
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: wheelContainer
            property: "scale"
            to: 1.0
            duration: 220
            easing.type: Easing.OutBack
            easing.overshoot: 1.25
        }
        NumberAnimation {
            target: wheelContainer
            property: "rotation"
            to: 0
            duration: 220
            easing.type: Easing.OutQuint
        }
    }

    SequentialAnimation {
        id: hideAnim
        ParallelAnimation {
            NumberAnimation {
                target: wheelContainer
                property: "opacity"
                to: 0.0
                duration: 110
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: wheelContainer
                property: "scale"
                to: 0.84
                duration: 110
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                if (!radialRoot.shown) {
                    radialRoot.visible = false;
                }
            }
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: radialRoot.visible
        onActivated: radialRoot.closeMenu()
    }

    Item {
        id: keyHandler
        anchors.fill: parent
        focus: radialRoot.visible
        Keys.onPressed: (event) => {
            if (event.key >= Qt.Key_1 && event.key <= Qt.Key_8) {
                radialRoot.executeAction(event.key - Qt.Key_1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                if (radialRoot.hoveredIndex >= 0) {
                    radialRoot.executeAction(radialRoot.hoveredIndex);
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                radialRoot.hoveredIndex = (radialRoot.hoveredIndex + 1) % radialRoot.actions.length;
                wheelCanvas.requestPaint();
                event.accepted = true;
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                radialRoot.hoveredIndex = radialRoot.hoveredIndex <= 0 ? radialRoot.actions.length - 1 : radialRoot.hoveredIndex - 1;
                wheelCanvas.requestPaint();
                event.accepted = true;
            }
        }
    }

    // Subtle dark backdrop
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.34)
        opacity: wheelContainer.opacity
    }

    // Full-screen pointer tracker so directional selection works anywhere around the wheel
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPositionChanged: (mouse) => radialRoot.updateHover(mouse.x, mouse.y)
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                radialRoot.closeMenu();
                return;
            }
            const dx = mouse.x - radialRoot.centerX;
            const dy = mouse.y - radialRoot.centerY;
            const dist = Math.sqrt(dx * dx + dy * dy);
            if (dist < radialRoot.innerRadius || dist > radialRoot.outerRadius + Shell.Theme.scaled(90)) {
                radialRoot.closeMenu();
            } else {
                radialRoot.updateHover(mouse.x, mouse.y);
                radialRoot.executeAction(radialRoot.hoveredIndex);
            }
        }
    }

    Item {
        id: wheelContainer
        width: radialRoot.wheelSize
        height: radialRoot.wheelSize
        x: radialRoot.centerX - width / 2
        y: radialRoot.centerY - height / 2
        opacity: 0
        scale: 0.8

        Canvas {
            id: wheelCanvas
            anchors.fill: parent
            antialiasing: true
            renderStrategy: Canvas.Cooperative

            onPaint: {
                const ctx = getContext("2d");
                const w = width;
                const h = height;
                const cx = w / 2;
                const cy = h / 2;
                ctx.clearRect(0, 0, w, h);

                const count = radialRoot.actions.length;
                const sliceAngle = (2 * Math.PI) / count;
                const gap = 0.032;

                // Outer subtle HUD ring
                ctx.beginPath();
                ctx.arc(cx, cy, radialRoot.outerRadius + Shell.Theme.scaled(8), 0, 2 * Math.PI);
                ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.08);
                ctx.lineWidth = 1.5;
                ctx.stroke();

                for (let i = 0; i < count; i++) {
                    const isHovered = (i === radialRoot.hoveredIndex);
                    const startA = -Math.PI / 2 - sliceAngle / 2 + i * sliceAngle + gap;
                    const endA = -Math.PI / 2 - sliceAngle / 2 + (i + 1) * sliceAngle - gap;
                    const rIn = radialRoot.innerRadius + Shell.Theme.scaled(4);
                    const rOut = radialRoot.outerRadius + (isHovered ? Shell.Theme.scaled(10) : 0);

                    ctx.beginPath();
                    ctx.arc(cx, cy, rOut, startA, endA, false);
                    ctx.arc(cx, cy, rIn, endA, startA, true);
                    ctx.closePath();

                    if (isHovered) {
                        const accent = Qt.color(radialRoot.actions[i].color);
                        ctx.fillStyle = Qt.rgba(accent.r, accent.g, accent.b, 0.28);
                        ctx.fill();
                        ctx.strokeStyle = Qt.rgba(accent.r, accent.g, accent.b, 0.92);
                        ctx.lineWidth = 2;
                        ctx.stroke();
                    } else {
                        ctx.fillStyle = Qt.rgba(0.08, 0.09, 0.13, 0.86);
                        ctx.fill();
                        ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.11);
                        ctx.lineWidth = 1.2;
                        ctx.stroke();
                    }
                }
            }
        }

        // Slice icons + number badges
        Repeater {
            model: radialRoot.actions
            delegate: Item {
                id: sliceItem
                required property var modelData
                required property int index

                readonly property bool isHovered: radialRoot.hoveredIndex === index
                readonly property real angle: -Math.PI / 2 + index * ((2 * Math.PI) / radialRoot.actions.length)
                property real rad: radialRoot.iconRadius + (isHovered ? Shell.Theme.scaled(6) : 0)

                Behavior on rad {
                    NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
                }

                x: wheelContainer.width / 2 + Math.cos(angle) * rad - width / 2
                y: wheelContainer.height / 2 + Math.sin(angle) * rad - height / 2
                width: Shell.Theme.scaled(48)
                height: Shell.Theme.scaled(48)

                Column {
                    anchors.centerIn: parent
                    spacing: Shell.Theme.scaled(1)

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: sliceItem.modelData.icon
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: sliceItem.isHovered ? Shell.Theme.scaled(22) : Shell.Theme.scaled(19)
                        color: sliceItem.isHovered ? sliceItem.modelData.color : "#e2e8f0"
                        Behavior on font.pixelSize { NumberAnimation { duration: 110 } }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: (sliceItem.index + 1).toString()
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(9)
                        font.bold: true
                        color: sliceItem.isHovered ? "#ffffff" : Qt.rgba(1, 1, 1, 0.35)
                    }
                }
            }
        }

        // Center Hub
        Rectangle {
            id: centerHub
            anchors.centerIn: parent
            width: radialRoot.innerRadius * 2 - Shell.Theme.scaled(4)
            height: width
            radius: width / 2
            color: Qt.rgba(0.06, 0.07, 0.11, 0.94)
            border.width: 2
            border.color: radialRoot.hoveredIndex >= 0
                ? radialRoot.actions[radialRoot.hoveredIndex].color
                : Qt.rgba(1, 1, 1, 0.18)

            Behavior on border.color {
                ColorAnimation { duration: 120 }
            }

            Column {
                anchors.centerIn: parent
                width: parent.width - Shell.Theme.scaled(12)
                spacing: Shell.Theme.scaled(2)

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: radialRoot.hoveredIndex >= 0
                        ? radialRoot.actions[radialRoot.hoveredIndex].icon
                        : "󰌧"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(20)
                    color: radialRoot.hoveredIndex >= 0
                        ? radialRoot.actions[radialRoot.hoveredIndex].color
                        : Shell.Theme.accentColor
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: radialRoot.hoveredIndex >= 0
                        ? radialRoot.actions[radialRoot.hoveredIndex].label
                        : "ZENITH"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(11)
                    font.bold: true
                    color: "#f8fafc"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: radialRoot.hoveredIndex >= 0
                        ? radialRoot.actions[radialRoot.hoveredIndex].sub
                        : "HUD"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(8)
                    color: "#94a3b8"
                }
            }
        }
    }
}
