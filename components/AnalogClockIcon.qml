import QtQuick
import ".."

Item {
    id: root

    property date time: new Date()
    property color color: Theme.barIconColor
    property string iconStyle: Theme.iconStyle

    implicitWidth: Math.round(Theme.scaled(17))
    implicitHeight: Math.round(Theme.scaled(16))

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

            const style = root.iconStyle || "filled";
            const isOutlined = style === "outlined";
            const isRounded = style === "rounded";
            const isCurved = style === "curved";

            const bgCol = Colors.surface_container_lowest.toString();
            const fgCol = root.color.toString();
            const grayBorder = "rgba(156, 163, 175, 0.90)";

            // Calendar base body
            const calX = 1.0;
            const calY = 2.6;
            const calW = w - 4.2;
            const calH = h - 3.6;
            const calR = isCurved ? 4.0 : (isRounded ? 3.2 : 2.2);

            ctx.beginPath();
            ctx.roundedRect(calX, calY, calW, calH, calR, calR);
            if (isOutlined) {
                ctx.strokeStyle = fgCol;
                ctx.lineWidth = 1.25;
                ctx.stroke();
            } else {
                ctx.fillStyle = fgCol;
                ctx.fill();
            }

            // Two subtle calendar binding rings
            ctx.strokeStyle = fgCol;
            ctx.lineCap = "round";
            ctx.lineWidth = 1.5;
            ctx.beginPath();
            ctx.moveTo(calX + calW * 0.28, 1.0);
            ctx.lineTo(calX + calW * 0.28, calY + 1.2);
            ctx.moveTo(calX + calW * 0.72, 1.0);
            ctx.lineTo(calX + calW * 0.72, calY + 1.2);
            ctx.stroke();

            // Header divider line inside calendar
            const headerY = calY + 3.4;
            ctx.strokeStyle = isOutlined ? fgCol : bgCol;
            ctx.lineWidth = isOutlined ? 1.0 : 1.15;
            ctx.beginPath();
            ctx.moveTo(calX + 1.2, headerY);
            ctx.lineTo(calX + calW - 1.2, headerY);
            ctx.stroke();

            // Subtle day dots on left side of calendar body
            ctx.fillStyle = isOutlined ? fgCol : bgCol;
            const dotR = 0.8;
            ctx.beginPath();
            ctx.arc(calX + 3.0, headerY + 3.0, dotR, 0, Math.PI * 2);
            ctx.arc(calX + 5.8, headerY + 3.0, dotR, 0, Math.PI * 2);
            ctx.arc(calX + 3.0, headerY + 5.7, dotR, 0, Math.PI * 2);
            ctx.fill();

            // Bottom-right overlapping live analog clock badge
            const cr = 4.6;
            const cx = w - cr - 0.6;
            const cy = h - cr - 0.6;

            // Cutout ring so the clock badge separates cleanly from the calendar
            ctx.fillStyle = bgCol;
            ctx.beginPath();
            ctx.arc(cx, cy, cr + 1.1, 0, Math.PI * 2);
            ctx.fill();

            // Clock badge fill / stroke
            ctx.beginPath();
            ctx.arc(cx, cy, cr, 0, Math.PI * 2);
            if (isOutlined) {
                ctx.fillStyle = bgCol;
                ctx.fill();
                ctx.strokeStyle = fgCol;
                ctx.lineWidth = 1.1;
                ctx.stroke();
            } else {
                ctx.fillStyle = fgCol;
                ctx.fill();
            }

            // Live hands with visible gray border so overlapping angles stay distinct
            const needleCol = (isOutlined ? Theme.text : Colors.surface_container_lowest).toString();
            const hx = cx + Math.cos(root.hourAngle) * (cr * 0.48);
            const hy = cy + Math.sin(root.hourAngle) * (cr * 0.48);
            const mx = cx + Math.cos(root.minuteAngle) * (cr * 0.72);
            const my = cy + Math.sin(root.minuteAngle) * (cr * 0.72);

            ctx.lineCap = "round";

            // Hour hand (gray border + dark core)
            ctx.strokeStyle = grayBorder;
            ctx.beginPath();
            ctx.lineWidth = 2.4;
            ctx.moveTo(cx, cy);
            ctx.lineTo(hx, hy);
            ctx.stroke();

            ctx.strokeStyle = needleCol;
            ctx.beginPath();
            ctx.lineWidth = 1.25;
            ctx.moveTo(cx, cy);
            ctx.lineTo(hx, hy);
            ctx.stroke();

            // Minute hand (gray border + dark core)
            ctx.strokeStyle = grayBorder;
            ctx.beginPath();
            ctx.lineWidth = 1.9;
            ctx.moveTo(cx, cy);
            ctx.lineTo(mx, my);
            ctx.stroke();

            ctx.strokeStyle = needleCol;
            ctx.beginPath();
            ctx.lineWidth = 1.0;
            ctx.moveTo(cx, cy);
            ctx.lineTo(mx, my);
            ctx.stroke();
        }
    }
}
