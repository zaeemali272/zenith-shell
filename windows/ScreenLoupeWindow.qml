import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../" as Shell
import "../services"

PanelWindow {
    id: loupeRoot
    property bool shown: false
    signal dismissed()

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "zenith-screen-loupe"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    readonly property string capturePath: "/tmp/zenith_loupe_bg.png"
    property string imageSource: ""
    property bool imageReady: false

    property real mouseX: width > 0 ? width / 2 : 683
    property real mouseY: height > 0 ? height / 2 : 384
    property string liveHex: "#000000"

    // Ruler state: 0 = idle, 1 = measuring, 2 = locked
    property int rulerState: 0
    property real startX: 0
    property real startY: 0
    property real endX: 0
    property real endY: 0

    property string toastMsg: ""

    function showToast(msg) {
        toastMsg = msg;
        toastTimer.restart();
    }

    Timer {
        id: toastTimer
        interval: 1600
        onTriggered: loupeRoot.toastMsg = ""
    }

    function toHexByte(n) {
        const h = Math.max(0, Math.min(255, n)).toString(16).toUpperCase();
        return h.length === 1 ? "0" + h : h;
    }

    function updatePixelColor(mx, my) {
        if (!imageReady) return;
        const ctx = pixelCanvas.getContext("2d");
        if (!ctx) return;
        const px = Math.max(0, Math.min(pixelCanvas.width - 1, Math.floor(mx)));
        const py = Math.max(0, Math.min(pixelCanvas.height - 1, Math.floor(my)));
        try {
            const d = ctx.getImageData(px, py, 1, 1).data;
            liveHex = "#" + toHexByte(d[0]) + toHexByte(d[1]) + toHexByte(d[2]);
        } catch (e) {}
    }

    function copyHex() {
        Quickshell.execDetached(["wl-copy", liveHex]);
        showToast("Copied " + liveHex);
    }

    function openLoupe() {
        rulerState = 0;
        imageReady = false;
        imageSource = "";
        captureProc.running = true;
    }

    function closeLoupe() {
        if (!visible) return;
        shown = false;
        visible = false;
        dismissed();
    }

    Component.onCompleted: {
        if (shown) openLoupe();
    }

    onShownChanged: {
        if (shown) {
            openLoupe();
        } else {
            visible = false;
        }
    }

    Process {
        id: captureProc
        command: ["grim", loupeRoot.capturePath]
        onExited: (code) => {
            if (code === 0) {
                const uri = "file://" + loupeRoot.capturePath + "?t=" + Date.now();
                loupeRoot.imageSource = uri;
                loupeRoot.visible = true;
                pixelCanvas.loadImage(uri);
                loupeCanvas.loadImage(uri);
            } else {
                loupeRoot.closeLoupe();
            }
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: loupeRoot.visible
        onActivated: loupeRoot.closeLoupe()
    }

    Shortcut {
        sequences: ["c", "C"]
        enabled: loupeRoot.visible
        onActivated: loupeRoot.copyHex()
    }

    // Frozen desktop background
    Image {
        anchors.fill: parent
        source: loupeRoot.imageSource
        fillMode: Image.Stretch
        cache: false
    }

    // Offscreen pixel sampler canvas
    Canvas {
        id: pixelCanvas
        width: loupeRoot.width > 0 ? loupeRoot.width : 1366
        height: loupeRoot.height > 0 ? loupeRoot.height : 768
        visible: false
        onImageLoaded: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.drawImage(loupeRoot.imageSource, 0, 0, width, height);
            loupeRoot.imageReady = true;
            loupeRoot.updatePixelColor(loupeRoot.mouseX, loupeRoot.mouseY);
        }
    }

    // Ruler overlay canvas
    Canvas {
        id: rulerCanvas
        anchors.fill: parent
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (loupeRoot.rulerState === 0) return;

            const x1 = loupeRoot.startX;
            const y1 = loupeRoot.startY;
            const x2 = loupeRoot.rulerState === 1 ? loupeRoot.mouseX : loupeRoot.endX;
            const y2 = loupeRoot.rulerState === 1 ? loupeRoot.mouseY : loupeRoot.endY;

            // Horizontal & Vertical guide legs
            ctx.save();
            ctx.setLineDash([4, 4]);
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.35);
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.moveTo(x1, y1);
            ctx.lineTo(x2, y1);
            ctx.lineTo(x2, y2);
            ctx.stroke();
            ctx.restore();

            // Main diagonal ruler line
            const accent = Qt.color(Shell.Theme.accentColor);
            ctx.strokeStyle = Qt.rgba(accent.r, accent.g, accent.b, 0.95);
            ctx.lineWidth = 2;
            ctx.beginPath();
            ctx.moveTo(x1, y1);
            ctx.lineTo(x2, y2);
            ctx.stroke();

            // Endpoints
            ctx.fillStyle = "#ffffff";
            ctx.beginPath(); ctx.arc(x1, y1, 4, 0, Math.PI * 2); ctx.fill();
            ctx.beginPath(); ctx.arc(x2, y2, 4, 0, Math.PI * 2); ctx.fill();
        }
    }

    // Ruler measurement badge
    Rectangle {
        visible: loupeRoot.rulerState !== 0
        readonly property real rx: loupeRoot.rulerState === 1 ? loupeRoot.mouseX : loupeRoot.endX
        readonly property real ry: loupeRoot.rulerState === 1 ? loupeRoot.mouseY : loupeRoot.endY
        readonly property int dx: Math.abs(Math.round(rx - loupeRoot.startX))
        readonly property int dy: Math.abs(Math.round(ry - loupeRoot.startY))
        readonly property int dist: Math.round(Math.hypot(dx, dy))

        x: Math.max(12, Math.min(loupeRoot.width - width - 12, (loupeRoot.startX + rx) / 2 - width / 2))
        y: Math.max(56, Math.min(loupeRoot.height - height - 12, (loupeRoot.startY + ry) / 2 - height - 10))
        width: rulerText.implicitWidth + Shell.Theme.scaled(18)
        height: Shell.Theme.scaled(28)
        radius: Shell.Theme.scaled(10)
        color: Qt.rgba(0.06, 0.07, 0.11, 0.92)
        border.width: 1
        border.color: Shell.Theme.accentColor

        Text {
            id: rulerText
            anchors.centerIn: parent
            text: parent.dx + " × " + parent.dy + " px  •  " + parent.dist + " px"
            font.family: Shell.Theme.fontFamily
            font.pixelSize: Shell.Theme.scaled(11)
            font.bold: true
            color: "#f8fafc"
        }
    }

    // Pointer interaction
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPositionChanged: (mouse) => {
            loupeRoot.mouseX = mouse.x;
            loupeRoot.mouseY = mouse.y;
            loupeRoot.updatePixelColor(mouse.x, mouse.y);
            loupeCanvas.requestPaint();
            if (loupeRoot.rulerState === 1) rulerCanvas.requestPaint();
        }
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                loupeRoot.copyHex();
                return;
            }
            if (loupeRoot.rulerState === 0 || loupeRoot.rulerState === 2) {
                loupeRoot.startX = mouse.x;
                loupeRoot.startY = mouse.y;
                loupeRoot.rulerState = 1;
            } else {
                loupeRoot.endX = mouse.x;
                loupeRoot.endY = mouse.y;
                loupeRoot.rulerState = 2;
                const dx = Math.abs(Math.round(loupeRoot.endX - loupeRoot.startX));
                const dy = Math.abs(Math.round(loupeRoot.endY - loupeRoot.startY));
                const dist = Math.round(Math.hypot(dx, dy));
                const summary = dx + "x" + dy + " (" + dist + "px)";
                Quickshell.execDetached(["wl-copy", summary]);
                loupeRoot.showToast("Measured & Copied: " + summary);
            }
            rulerCanvas.requestPaint();
        }
    }

    // Circular 4x Magnifier Loupe following cursor
    Item {
        id: loupeLens
        readonly property real lensSize: Shell.Theme.scaled(164)
        readonly property bool flipLeft: loupeRoot.mouseX + lensSize + 28 > loupeRoot.width
        readonly property bool flipUp: loupeRoot.mouseY + lensSize + 64 > loupeRoot.height

        width: lensSize
        height: lensSize
        x: flipLeft ? (loupeRoot.mouseX - lensSize - 20) : (loupeRoot.mouseX + 20)
        y: flipUp ? (loupeRoot.mouseY - lensSize - 20) : (loupeRoot.mouseY + 20)

        Canvas {
            id: loupeCanvas
            anchors.fill: parent
            antialiasing: true
            onImageLoaded: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                const w = width;
                const h = height;
                const cx = w / 2;
                const cy = h / 2;
                const r = w / 2 - 3;
                ctx.clearRect(0, 0, w, h);

                ctx.save();
                ctx.beginPath();
                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                ctx.clip();

                ctx.fillStyle = "#0b0e14";
                ctx.fillRect(0, 0, w, h);

                if (loupeRoot.imageSource !== "") {
                    const zoom = 4;
                    const srcW = w / zoom;
                    const srcH = h / zoom;
                    const srcX = loupeRoot.mouseX - srcW / 2;
                    const srcY = loupeRoot.mouseY - srcH / 2;
                    ctx.imageSmoothingEnabled = false;
                    ctx.drawImage(loupeRoot.imageSource, srcX, srcY, srcW, srcH, 0, 0, w, h);
                }

                // Center pixel crosshair
                ctx.strokeStyle = "rgba(255,255,255,0.85)";
                ctx.lineWidth = 1;
                ctx.strokeRect(cx - 2, cy - 2, 4, 4);
                ctx.restore();

                // Outer glass ring
                const accent = Qt.color(Shell.Theme.accentColor);
                ctx.beginPath();
                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                ctx.strokeStyle = Qt.rgba(accent.r, accent.g, accent.b, 0.95);
                ctx.lineWidth = 2.5;
                ctx.stroke();
            }
        }

        // Live HEX + XY pill below the lens
        Rectangle {
            anchors.top: parent.bottom
            anchors.topMargin: Shell.Theme.scaled(6)
            anchors.horizontalCenter: parent.horizontalCenter
            width: infoRow.implicitWidth + Shell.Theme.scaled(16)
            height: Shell.Theme.scaled(26)
            radius: Shell.Theme.scaled(10)
            color: Qt.rgba(0.06, 0.07, 0.11, 0.94)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)

            Row {
                id: infoRow
                anchors.centerIn: parent
                spacing: Shell.Theme.scaled(7)

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Shell.Theme.scaled(12)
                    height: Shell.Theme.scaled(12)
                    radius: Shell.Theme.scaled(3)
                    color: loupeRoot.liveHex
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.35)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: loupeRoot.liveHex + "  •  " + Math.round(loupeRoot.mouseX) + ", " + Math.round(loupeRoot.mouseY)
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(11)
                    font.bold: true
                    color: "#f8fafc"
                }
            }
        }
    }

    // Top Help / Toast Pill
    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: Shell.Theme.scaled(12)
        anchors.horizontalCenter: parent.horizontalCenter
        width: helpText.implicitWidth + Shell.Theme.scaled(22)
        height: Shell.Theme.scaled(32)
        radius: Shell.Theme.scaled(16)
        color: Qt.rgba(0.06, 0.07, 0.11, 0.90)
        border.width: 1
        border.color: loupeRoot.toastMsg.length > 0 ? Shell.Theme.accentColor : Qt.rgba(1, 1, 1, 0.15)

        Text {
            id: helpText
            anchors.centerIn: parent
            text: loupeRoot.toastMsg.length > 0
                ? loupeRoot.toastMsg
                : "4× Loupe  •  L-Click: Pixel Ruler  •  R-Click / C: Copy HEX  •  Esc: Close"
            font.family: Shell.Theme.fontFamily
            font.pixelSize: Shell.Theme.scaled(11)
            font.bold: loupeRoot.toastMsg.length > 0
            color: "#f8fafc"
        }
    }
}
