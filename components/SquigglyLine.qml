import QtQuick
import ".."

// Reusable rounded squiggly snake progress/slider line.
// Animates smoothly while `active && visible && progress > 0`, and flattens when paused/inactive.
Canvas {
    id: canvas

    property real progress: 0.0        // 0.0 .. 1.0
    property bool active: true         // animates when true, flattens to a line when false
    property color activeColor: Theme.accentColor
    property color trackColor: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.12)
    property real strokeWidth: Theme.scaled(2.6)
    property real trackWidth: Theme.scaled(2.2)
    property real waveAmplitude: Theme.scaled(2.2)
    property real waveFrequency: 0.22
    property bool hovered: false
    property bool showHandleOnHover: false
    property real handleRadius: Theme.scaled(4.5)

    property real wavePhase: 0
    property real _amp: (active && progress > 0.005) ? waveAmplitude : 0.0
    Behavior on _amp { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    antialiasing: true
    implicitHeight: Math.max(Theme.scaled(12), Math.ceil(waveAmplitude * 2 + strokeWidth + Theme.scaled(4)))

    NumberAnimation on wavePhase {
        running: canvas.visible && canvas.active && canvas.progress > 0.005
        from: 0
        to: Math.PI * 2
        duration: 950
        loops: Animation.Infinite
    }

    onWavePhaseChanged: if (visible) requestPaint()
    on_AmpChanged: if (visible) requestPaint()
    onProgressChanged: if (visible) requestPaint()
    onWidthChanged: if (visible) requestPaint()
    onHoveredChanged: if (visible) requestPaint()
    onActiveColorChanged: if (visible) requestPaint()

    onPaint: {
        let ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        if (width <= 2) return;

        let midY = height / 2;
        let clamped = Math.max(0.0, Math.min(1.0, progress));
        let progW = width * clamped;
        let amp = _amp;

        // Track background (rounded ends)
        ctx.strokeStyle = trackColor;
        ctx.lineWidth = trackWidth;
        ctx.lineCap = "round";
        ctx.beginPath();
        ctx.moveTo(trackWidth / 2, midY);
        ctx.lineTo(Math.max(trackWidth / 2, width - trackWidth / 2), midY);
        ctx.stroke();

        if (progW <= 0.5) return;

        // Active rounded snake body
        ctx.strokeStyle = activeColor;
        ctx.lineWidth = hovered ? (strokeWidth + 0.6) : strokeWidth;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        let endY = midY;
        ctx.beginPath();
        if (amp <= 0.05) {
            ctx.moveTo(strokeWidth / 2, midY);
            ctx.lineTo(progW, midY);
        } else {
            let startX = strokeWidth / 2;
            for (let x = startX; x <= progW; x += 1) {
                let y = midY + Math.sin(x * waveFrequency - wavePhase) * amp;
                if (x === startX) ctx.moveTo(x, y);
                else ctx.lineTo(x, y);
            }
            endY = midY + Math.sin(progW * waveFrequency - wavePhase) * amp;
            ctx.lineTo(progW, endY);
        }
        ctx.stroke();

        // Bigger handle dot shown ONLY when hovered/pressed
        if (showHandleOnHover && hovered) {
            ctx.fillStyle = activeColor;
            ctx.beginPath();
            ctx.arc(progW, endY, handleRadius, 0, Math.PI * 2);
            ctx.fill();
        }
    }
}
