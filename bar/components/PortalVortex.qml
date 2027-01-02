import QtQuick
import "../.."

// Swirling Portal Vortex used in Bar roaming-cat Portal Hop mode.
Canvas {
    id: vortexCanvas
    property color portalColor: "#38bdf8"
    property bool horizontal: false
    property real spinAngle: 0
    width: horizontal ? Theme.scaled(32) : Theme.scaled(22)
    height: horizontal ? Theme.scaled(16) : Theme.scaled(32)
    antialiasing: true

    NumberAnimation on spinAngle {
        running: vortexCanvas.visible
        from: 0
        to: Math.PI * 2
        duration: 900
        loops: Animation.Infinite
    }
    onSpinAngleChanged: if (visible) requestPaint()

    onPaint: {
        let ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        let cx = width / 2;
        let cy = height / 2;
        let rx = horizontal ? (width * 0.44) : (width * 0.36);
        let ry = horizontal ? (height * 0.36) : (height * 0.44);

        ctx.save();
        ctx.translate(cx, cy);
        let rBase = horizontal ? rx : ry;
        if (horizontal) ctx.scale(1.0, ry / rx);
        else ctx.scale(rx / ry, 1.0);

        // Inner radial glow
        let grad = ctx.createRadialGradient(0, 0, 1, 0, 0, rBase);
        grad.addColorStop(0.0, Qt.rgba(1, 1, 1, 0.90));
        grad.addColorStop(0.35, Qt.rgba(portalColor.r, portalColor.g, portalColor.b, 0.75));
        grad.addColorStop(0.78, Qt.rgba(portalColor.r, portalColor.g, portalColor.b, 0.35));
        grad.addColorStop(1.0, "transparent");
        ctx.fillStyle = grad;
        ctx.beginPath();
        ctx.arc(0, 0, rBase, 0, Math.PI * 2);
        ctx.fill();

        // Spinning outer vortex arcs
        ctx.lineCap = "round";
        for (let k = 0; k < 3; k++) {
            let startA = spinAngle + k * (Math.PI * 2 / 3);
            ctx.strokeStyle = Qt.rgba(portalColor.r, portalColor.g, portalColor.b, 0.92);
            ctx.lineWidth = 2.6;
            ctx.beginPath();
            ctx.arc(0, 0, rBase * 0.84, startA, startA + 1.25);
            ctx.stroke();

            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.75);
            ctx.lineWidth = 1.4;
            ctx.beginPath();
            ctx.arc(0, 0, rBase * 0.62, -startA * 1.4, -startA * 1.4 + 0.95);
            ctx.stroke();
        }
        ctx.restore();
    }
}
