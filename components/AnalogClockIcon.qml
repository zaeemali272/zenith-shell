import QtQuick
import ".."

Item {
    id: root

    property date time: new Date()
    property color color: Theme.barIconColor
    property string iconStyle: Theme.iconStyle

    implicitWidth: Theme.scaled(15)
    implicitHeight: Theme.scaled(15)

    readonly property int hours: time.getHours()
    readonly property int minutes: time.getMinutes()
    readonly property real hourAngle: (((hours % 12) + minutes / 60.0) * 30.0 - 90.0) * Math.PI / 180.0
    readonly property real minuteAngle: (minutes * 6.0 - 90.0) * Math.PI / 180.0

    onHourAngleChanged: clockCanvas.requestPaint()
    onMinuteAngleChanged: clockCanvas.requestPaint()
    onColorChanged: clockCanvas.requestPaint()
    onIconStyleChanged: clockCanvas.requestPaint()

    Canvas {
        id: clockCanvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width;
            const h = height;
            const cx = w / 2;
            const cy = h / 2;
            const r = Math.min(w, h) / 2 - 1;

            const style = root.iconStyle || "filled";
            const isOutlined = style === "outlined";
            const isRounded = style === "rounded";
            const isCurved = style === "curved";

            ctx.beginPath();
            if (isRounded) {
                const rad = w * 0.28;
                ctx.roundedRect(1, 1, w - 2, h - 2, rad, rad);
            } else if (isCurved) {
                const rad = w * 0.38;
                ctx.roundedRect(1, 1, w - 2, h - 2, rad, rad);
            } else {
                ctx.arc(cx, cy, r, 0, Math.PI * 2);
            }

            if (isOutlined) {
                ctx.strokeStyle = root.color.toString();
                ctx.lineWidth = 1.5;
                ctx.stroke();
            } else {
                ctx.fillStyle = root.color.toString();
                ctx.fill();
            }

            ctx.lineCap = "round";

            // Short, thick Hour hand
            const needleCol = (isOutlined ? Theme.text : Colors.surface_container_lowest).toString();
            ctx.strokeStyle = needleCol;
            ctx.beginPath();
            ctx.lineWidth = 2.6;
            ctx.moveTo(cx, cy);
            ctx.lineTo(cx + Math.cos(root.hourAngle) * (r * 0.44), cy + Math.sin(root.hourAngle) * (r * 0.44));
            ctx.stroke();

            // Long, slim Minute hand (same color as hour hand)
            ctx.strokeStyle = needleCol;
            ctx.beginPath();
            ctx.lineWidth = 1.9;
            ctx.moveTo(cx, cy);
            ctx.lineTo(cx + Math.cos(root.minuteAngle) * (r * 0.68), cy + Math.sin(root.minuteAngle) * (r * 0.68));
            ctx.stroke();

            // Center pivot dot
            ctx.fillStyle = needleCol;
            ctx.beginPath();
            ctx.arc(cx, cy, 1.25, 0, Math.PI * 2);
            ctx.fill();
        }
    }
}
