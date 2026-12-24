import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../" as Shell
import "../services"

PanelWindow {
    id: radarRoot
    property bool shown: false
    signal dismissed()

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "zenith-network-radar"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    property real sweepAngle: 0
    property int activeTab: 0 // 0 = Established, 1 = Listening
    property var establishedList: []
    property var listeningList: []
    property var blips: []

    function buildBlips(est, lst) {
        let out = [];
        const src = activeTab === 0 ? est : lst;
        const cap = Math.min(28, src.length);
        for (let i = 0; i < cap; i++) {
            const item = src[i];
            // Deterministic pseudo-random angle & distance based on index + port
            const seed = (i * 137.5 + (item.portNum || 80) * 17) % 360;
            const rad = (seed * Math.PI) / 180.0;
            const dist = 0.25 + ((i * 29 + (item.portNum || 11)) % 65) / 100.0;
            out.push({
                angle: rad,
                dist: dist,
                label: item.label,
                color: activeTab === 0 ? "#38bdf8" : "#4ade80"
            });
        }
        blips = out;
    }

    Process {
        id: scanProc
        command: [
            "python3", "-c",
            "import subprocess, json, re\n" +
            "def run(cmd):\n" +
            "    return subprocess.run(cmd, capture_output=True, text=True).stdout.splitlines()\n" +
            "est, lst = [], []\n" +
            "for line in run(['ss', '-tnH', 'state', 'established'])[:30]:\n" +
            "    cols = line.split()\n" +
            "    if len(cols) >= 4:\n" +
            "        rem = cols[3]\n" +
            "        m = re.search(r':(\\d+)$', rem)\n" +
            "        p = int(m.group(1)) if m else 0\n" +
            "        est.append({'label': rem, 'sub': cols[2], 'portNum': p})\n" +
            "for line in run(['ss', '-tulnH'])[:30]:\n" +
            "    cols = line.split()\n" +
            "    if len(cols) >= 5:\n" +
            "        loc = cols[4]\n" +
            "        m = re.search(r':(\\d+)$', loc)\n" +
            "        p = int(m.group(1)) if m else 0\n" +
            "        lst.append({'label': cols[0].upper() + ' :' + str(p), 'sub': loc, 'portNum': p})\n" +
            "print(json.dumps({'est': est, 'lst': lst}))\n"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const obj = JSON.parse(text.trim());
                    radarRoot.establishedList = obj.est || [];
                    radarRoot.listeningList = obj.lst || [];
                    radarRoot.buildBlips(radarRoot.establishedList, radarRoot.listeningList);
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: radarRoot.visible
        onTriggered: if (!scanProc.running) scanProc.running = true
    }

    Timer {
        interval: 33
        repeat: true
        running: radarRoot.visible
        onTriggered: {
            radarRoot.sweepAngle = (radarRoot.sweepAngle + 0.045) % (Math.PI * 2);
            radarCanvas.requestPaint();
        }
    }

    function openRadar() {
        hideAnim.stop();
        scanProc.running = true;
        visible = true;
        radarCard.opacity = 0;
        radarCard.scale = 0.94;
        showAnim.restart();
    }

    function closeRadar() {
        if (!visible) return;
        shown = false;
        dismissed();
    }

    Component.onCompleted: {
        if (shown) openRadar();
    }

    onShownChanged: {
        if (shown) openRadar();
        else if (visible) {
            showAnim.stop();
            hideAnim.restart();
        }
    }

    ParallelAnimation {
        id: showAnim
        NumberAnimation { target: radarCard; property: "opacity"; to: 1.0; duration: 160; easing.type: Easing.OutCubic }
        NumberAnimation { target: radarCard; property: "scale"; to: 1.0; duration: 210; easing.type: Easing.OutBack; easing.overshoot: 1.12 }
    }

    SequentialAnimation {
        id: hideAnim
        ParallelAnimation {
            NumberAnimation { target: radarCard; property: "opacity"; to: 0.0; duration: 110; easing.type: Easing.InCubic }
            NumberAnimation { target: radarCard; property: "scale"; to: 0.94; duration: 110; easing.type: Easing.InCubic }
        }
        ScriptAction {
            script: if (!radarRoot.shown) radarRoot.visible = false;
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: radarRoot.visible
        onActivated: radarRoot.closeRadar()
    }

    // Backdrop
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.44)
        opacity: radarCard.opacity
        MouseArea {
            anchors.fill: parent
            onClicked: radarRoot.closeRadar()
        }
    }

    Rectangle {
        id: radarCard
        anchors.centerIn: parent
        width: Shell.Theme.scaled(760)
        height: Shell.Theme.scaled(430)
        radius: Shell.Theme.scaled(22)
        color: Shell.Theme.glassBackground
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
        antialiasing: true
        opacity: 0
        scale: 0.94

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            z: -1
            onPressed: (mouse) => mouse.accepted = true
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: Shell.Theme.scaled(20)
            spacing: Shell.Theme.scaled(22)

            // LEFT: Circular Sweeping Radar
            Item {
                Layout.preferredWidth: Shell.Theme.scaled(320)
                Layout.fillHeight: true

                Canvas {
                    id: radarCanvas
                    anchors.centerIn: parent
                    width: Shell.Theme.scaled(300)
                    height: Shell.Theme.scaled(300)
                    antialiasing: true

                    onPaint: {
                        const ctx = getContext("2d");
                        const w = width;
                        const h = height;
                        const cx = w / 2;
                        const cy = h / 2;
                        const maxR = w / 2 - Shell.Theme.scaled(8);
                        const accent = Qt.color(Shell.Theme.accentColor);
                        ctx.clearRect(0, 0, w, h);

                        // Background disc
                        ctx.fillStyle = Qt.rgba(0.03, 0.05, 0.08, 0.85);
                        ctx.beginPath();
                        ctx.arc(cx, cy, maxR, 0, Math.PI * 2);
                        ctx.fill();

                        // Concentric rings
                        ctx.lineWidth = 1;
                        ctx.strokeStyle = Qt.rgba(accent.r, accent.g, accent.b, 0.25);
                        for (let r = 0.25; r <= 1.0; r += 0.25) {
                            ctx.beginPath();
                            ctx.arc(cx, cy, maxR * r, 0, Math.PI * 2);
                            ctx.stroke();
                        }

                        // Crosshairs
                        ctx.beginPath();
                        ctx.moveTo(cx - maxR, cy); ctx.lineTo(cx + maxR, cy);
                        ctx.moveTo(cx, cy - maxR); ctx.lineTo(cx, cy + maxR);
                        ctx.stroke();

                        // Sweeping wedge
                        const sw = radarRoot.sweepAngle;
                        const grad = ctx.createRadialGradient(cx, cy, 0, cx, cy, maxR);
                        grad.addColorStop(0, Qt.rgba(accent.r, accent.g, accent.b, 0.04));
                        grad.addColorStop(1, Qt.rgba(accent.r, accent.g, accent.b, 0.30));
                        ctx.fillStyle = grad;
                        ctx.beginPath();
                        ctx.moveTo(cx, cy);
                        ctx.arc(cx, cy, maxR, sw - 0.55, sw, false);
                        ctx.closePath();
                        ctx.fill();

                        // Sweep leading edge line
                        ctx.strokeStyle = Qt.rgba(accent.r, accent.g, accent.b, 0.95);
                        ctx.lineWidth = 2;
                        ctx.beginPath();
                        ctx.moveTo(cx, cy);
                        ctx.lineTo(cx + Math.cos(sw) * maxR, cy + Math.sin(sw) * maxR);
                        ctx.stroke();

                        // Blips
                        const pts = radarRoot.blips;
                        for (let i = 0; i < pts.length; i++) {
                            const b = pts[i];
                            const bx = cx + Math.cos(b.angle) * (b.dist * maxR);
                            const by = cy + Math.sin(b.angle) * (b.dist * maxR);
                            let diff = sw - b.angle;
                            while (diff < 0) diff += Math.PI * 2;
                            while (diff >= Math.PI * 2) diff -= Math.PI * 2;
                            const glow = diff < 0.7 ? (1.0 - diff / 0.7) : 0.0;
                            const col = Qt.color(b.color);

                            ctx.fillStyle = Qt.rgba(col.r, col.g, col.b, 0.35 + glow * 0.65);
                            ctx.beginPath();
                            ctx.arc(bx, by, 3.2 + glow * 2.5, 0, Math.PI * 2);
                            ctx.fill();
                        }

                        // Center node
                        ctx.fillStyle = "#ffffff";
                        ctx.beginPath();
                        ctx.arc(cx, cy, 4, 0, Math.PI * 2);
                        ctx.fill();
                    }
                }
            }

            // RIGHT: Telemetry & Connections List
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Shell.Theme.scaled(12)

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    Column {
                        Layout.fillWidth: true
                        Text {
                            text: "Network & Port Radar"
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(16)
                            font.bold: true
                            color: Shell.Theme.text
                        }
                        Text {
                            text: (ResourceService.netIface || "No link") + "  •  IP: " + (ResourceService.ip || "—")
                                + "  •  ↓" + ResourceService.netDown + "KB/s  ↑" + ResourceService.netUp + "KB/s"
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(10)
                            color: Shell.Theme.subtext0
                        }
                    }

                    Rectangle {
                        width: Shell.Theme.scaled(28)
                        height: Shell.Theme.scaled(28)
                        radius: Shell.Theme.scaled(8)
                        color: closeRadarMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.25) : Qt.rgba(1, 1, 1, 0.06)
                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(12)
                            color: Shell.Theme.text
                        }
                        MouseArea {
                            id: closeRadarMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: radarRoot.closeRadar()
                        }
                    }
                }

                // Tabs: Established vs Listening
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Shell.Theme.scaled(8)

                    Repeater {
                        model: [
                            "Established (" + radarRoot.establishedList.length + ")",
                            "Listening Ports (" + radarRoot.listeningList.length + ")"
                        ]
                        delegate: Rectangle {
                            required property string modelData
                            required property int index
                            Layout.fillWidth: true
                            height: Shell.Theme.scaled(32)
                            radius: Shell.Theme.scaled(10)
                            color: radarRoot.activeTab === index
                                ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.24)
                                : Qt.rgba(1, 1, 1, 0.05)
                            border.width: 1
                            border.color: radarRoot.activeTab === index ? Shell.Theme.accentColor : Qt.rgba(1, 1, 1, 0.08)

                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(11)
                                font.bold: true
                                color: Shell.Theme.text
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    radarRoot.activeTab = index;
                                    radarRoot.buildBlips(radarRoot.establishedList, radarRoot.listeningList);
                                }
                            }
                        }
                    }
                }

                // List
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: Shell.Theme.scaled(6)
                    model: radarRoot.activeTab === 0 ? radarRoot.establishedList : radarRoot.listeningList

                    delegate: Rectangle {
                        required property var modelData
                        width: ListView.view.width
                        height: Shell.Theme.scaled(38)
                        radius: Shell.Theme.scaled(10)
                        color: Qt.rgba(1, 1, 1, 0.045)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.07)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: Shell.Theme.scaled(10)
                            spacing: Shell.Theme.scaled(8)

                            Rectangle {
                                width: Shell.Theme.scaled(7)
                                height: Shell.Theme.scaled(7)
                                radius: Shell.Theme.scaled(4)
                                color: radarRoot.activeTab === 0 ? "#38bdf8" : "#4ade80"
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: modelData.label
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(11)
                                font.bold: true
                                color: Shell.Theme.text
                            }

                            Text {
                                elide: Text.ElideRight
                                text: modelData.sub
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(10)
                                color: Shell.Theme.subtext0
                            }
                        }
                    }
                }
            }
        }
    }
}
