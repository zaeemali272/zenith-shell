import QtQuick
import ".."

Item {
    id: root

    property string weatherCode: "113"
    property color color: Theme.barIconColor
    property string iconStyle: Theme.iconStyle
    property bool active: true

    implicitWidth: Theme.scaled(17)
    implicitHeight: Theme.scaled(15)

    readonly property int codeNum: parseInt(weatherCode) || 113
    readonly property int hourNow: (new Date()).getHours()
    readonly property bool isNight: hourNow < 6 || hourNow >= 19

    readonly property bool isClear: codeNum === 113
    readonly property bool isPartly: codeNum === 116
    readonly property bool isFog: [143, 248, 260].indexOf(codeNum) !== -1
    readonly property bool isRain: [176, 263, 266, 293, 296, 302, 308].indexOf(codeNum) !== -1
    readonly property bool isStorm: [200, 386, 389].indexOf(codeNum) !== -1
    readonly property bool isSnow: [227, 230, 323, 326, 329, 332, 335, 338].indexOf(codeNum) !== -1
    readonly property bool hasCloud: !isClear && !isFog

    readonly property color sunColor: "#FFB300"
    readonly property color moonColor: "#FFE082"
    readonly property color rainColor: "#4FC3F7"

    property real phase: 0.0
    NumberAnimation on phase {
        running: root.active
        from: 0.0
        to: 1.0
        duration: 2400
        loops: Animation.Infinite
    }

    onPhaseChanged: weatherCanvas.requestPaint()
    onWeatherCodeChanged: weatherCanvas.requestPaint()
    onColorChanged: weatherCanvas.requestPaint()
    onIconStyleChanged: weatherCanvas.requestPaint()

    Canvas {
        id: weatherCanvas
        anchors.fill: parent
        antialiasing: true

        function drawCloud(ctx, x, y, w, h, fillCol, strokeOnly) {
            ctx.beginPath();
            const r1 = h * 0.34;
            const r2 = h * 0.44;
            const r3 = h * 0.30;
            const base = y + h;
            ctx.moveTo(x + r1, base);
            ctx.arc(x + r1, base - r1, r1, Math.PI * 0.5, Math.PI * 1.45, false);
            ctx.arc(x + w * 0.46, y + r2, r2, Math.PI * 1.05, Math.PI * 1.92, false);
            ctx.arc(x + w - r3, base - r3, r3, Math.PI * 1.55, Math.PI * 0.5, false);
            ctx.closePath();
            if (strokeOnly) {
                ctx.fillStyle = Colors.surface_container_lowest.toString();
                ctx.fill();
                ctx.strokeStyle = fillCol;
                ctx.lineWidth = 1.4;
                ctx.stroke();
            } else {
                ctx.fillStyle = fillCol;
                ctx.fill();
            }
        }

        function drawMoon(ctx, cx, cy, r, col, strokeOnly) {
            ctx.beginPath();
            ctx.arc(cx, cy, r, 0.35 * Math.PI, 1.85 * Math.PI, false);
            ctx.arc(cx + r * 0.45, cy - r * 0.25, r * 0.72, 1.72 * Math.PI, 0.45 * Math.PI, true);
            ctx.closePath();
            if (strokeOnly) {
                ctx.strokeStyle = col;
                ctx.lineWidth = 1.3;
                ctx.stroke();
            } else {
                ctx.fillStyle = col;
                ctx.fill();
            }
        }

        function drawSun(ctx, cx, cy, r, col, strokeOnly, angleOffset) {
            ctx.strokeStyle = col;
            ctx.lineWidth = 1.3;
            ctx.lineCap = "round";
            for (let i = 0; i < 8; i++) {
                const a = angleOffset + (i * Math.PI / 4);
                ctx.beginPath();
                ctx.moveTo(cx + Math.cos(a) * (r + 1.3), cy + Math.sin(a) * (r + 1.3));
                ctx.lineTo(cx + Math.cos(a) * (r + 2.8), cy + Math.sin(a) * (r + 2.8));
                ctx.stroke();
            }
            ctx.beginPath();
            ctx.arc(cx, cy, r, 0, Math.PI * 2);
            if (strokeOnly) {
                ctx.stroke();
            } else {
                ctx.fillStyle = col;
                ctx.fill();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width;
            const h = height;
            const style = root.iconStyle || "filled";
            const isOutlined = style === "outlined";
            const cloudCol = root.color.toString();

            if (root.isClear) {
                if (root.isNight) {
                    drawMoon(ctx, w * 0.50, h * 0.52, h * 0.34, root.moonColor.toString(), isOutlined);
                    const starAlpha = 0.45 + 0.55 * Math.abs(Math.sin(root.phase * Math.PI));
                    ctx.fillStyle = Qt.rgba(root.moonColor.r, root.moonColor.g, root.moonColor.b, starAlpha).toString();
                    ctx.beginPath();
                    ctx.arc(w * 0.78, h * 0.24, 1.2, 0, Math.PI * 2);
                    ctx.fill();
                } else {
                    drawSun(ctx, w * 0.50, h * 0.50, h * 0.22, root.sunColor.toString(), isOutlined, root.phase * Math.PI * 0.5);
                }
                return;
            }

            if (root.isFog) {
                ctx.lineCap = "round";
                ctx.lineWidth = 1.7;
                for (let i = 0; i < 3; i++) {
                    const a = 0.55 + 0.45 * Math.abs(Math.sin((root.phase + i * 0.25) * Math.PI));
                    ctx.strokeStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, a).toString();
                    const y = h * (0.28 + i * 0.22);
                    const inset = i === 1 ? 1.5 : 3.0;
                    ctx.beginPath();
                    ctx.moveTo(inset, y);
                    ctx.lineTo(w - inset, y);
                    ctx.stroke();
                }
                return;
            }

            // Partly cloudy: draw celestial body in top-right FIRST, then foreground cloud with clean gap
            if (root.isPartly) {
                if (root.isNight) {
                    drawMoon(ctx, w * 0.68, h * 0.32, h * 0.26, root.moonColor.toString(), isOutlined);
                } else {
                    drawSun(ctx, w * 0.69, h * 0.33, h * 0.17, root.sunColor.toString(), isOutlined, root.phase * Math.PI * 0.5);
                }
            } else if (!root.isRain && !root.isStorm && !root.isSnow) {
                // Plain cloudy: subtle back cloud for Material depth
                drawCloud(ctx, w * 0.26, h * 0.14, w * 0.66, h * 0.52,
                    Qt.rgba(root.color.r, root.color.g, root.color.b, 0.45).toString(), isOutlined);
            }

            const bob = Math.sin(root.phase * Math.PI * 2) * 0.5;
            const cy = (root.isRain || root.isStorm || root.isSnow) ? h * 0.08 : h * 0.22;
            const cw = root.isPartly ? w * 0.74 : w * 0.84;
            const ch = (root.isRain || root.isStorm || root.isSnow) ? h * 0.56 : h * 0.60;
            const cx = root.isPartly ? 1.0 + bob : (w - cw) / 2 + bob;

            // Cutout halo behind foreground cloud when partly cloudy
            if (root.isPartly && !isOutlined) {
                drawCloud(ctx, cx - 1, cy - 1, cw + 2, ch + 2, Colors.surface_container_lowest.toString(), false);
            }
            drawCloud(ctx, cx, cy, cw, ch, cloudCol, isOutlined);

            if (root.isRain) {
                ctx.strokeStyle = root.rainColor.toString();
                ctx.lineWidth = 1.5;
                ctx.lineCap = "round";
                for (let i = 0; i < 3; i++) {
                    const p = (root.phase + i * 0.33) % 1.0;
                    const rx = w * (0.28 + i * 0.22);
                    const ry = h * 0.68 + p * 3.0;
                    ctx.globalAlpha = 1.0 - p * 0.6;
                    ctx.beginPath();
                    ctx.moveTo(rx, ry);
                    ctx.lineTo(rx - 1.2, ry + 2.6);
                    ctx.stroke();
                }
                ctx.globalAlpha = 1.0;
            } else if (root.isStorm) {
                const alpha = 0.45 + 0.55 * Math.abs(Math.sin(root.phase * Math.PI * 2));
                ctx.globalAlpha = alpha;
                ctx.fillStyle = root.sunColor.toString();
                ctx.beginPath();
                ctx.moveTo(w * 0.54, h * 0.58);
                ctx.lineTo(w * 0.38, h * 0.80);
                ctx.lineTo(w * 0.50, h * 0.80);
                ctx.lineTo(w * 0.44, h * 0.98);
                ctx.lineTo(w * 0.64, h * 0.74);
                ctx.lineTo(w * 0.52, h * 0.74);
                ctx.closePath();
                ctx.fill();
                ctx.globalAlpha = 1.0;
            } else if (root.isSnow) {
                ctx.fillStyle = "#E0F7FA";
                for (let i = 0; i < 3; i++) {
                    const p = (root.phase + i * 0.33) % 1.0;
                    const sx = w * (0.28 + i * 0.22);
                    const sy = h * 0.70 + p * 3.2;
                    ctx.globalAlpha = 1.0 - p * 0.6;
                    ctx.beginPath();
                    ctx.arc(sx, sy, 1.2, 0, Math.PI * 2);
                    ctx.fill();
                }
                ctx.globalAlpha = 1.0;
            }
        }
    }
}
