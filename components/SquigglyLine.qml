import QtQuick
import QtQuick.Shapes
import ".."

// Reusable rounded squiggly snake progress/slider line (GPU-rendered via QtQuick.Shapes).
// Animates smoothly while `active && visible && progress > 0`, and flattens when paused/inactive.
Item {
    id: root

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

    readonly property real _clamped: Math.max(0.0, Math.min(1.0, progress))
    readonly property real _progW: width * _clamped
    readonly property real _midY: height / 2
    readonly property real _endY: (width > 2 && _progW > 0.5 && _amp > 0.05)
        ? (_midY + Math.sin(_progW * waveFrequency - wavePhase) * _amp)
        : _midY

    implicitHeight: Math.max(Theme.scaled(12), Math.ceil(waveAmplitude * 2 + strokeWidth + Theme.scaled(4)))

    Timer {
        interval: 38
        repeat: true
        running: root.visible && root.active && root.progress > 0.005
        onTriggered: root.wavePhase = (root.wavePhase + (Math.PI * 2) * (38 / 950)) % (Math.PI * 2)
    }

    // Track background (rounded ends)
    Rectangle {
        visible: root.width > 2
        x: 0
        y: root._midY - height / 2
        width: root.width
        height: root.trackWidth
        radius: height / 2
        color: root.trackColor
    }

    // GPU-rendered rounded squiggly snake body
    Shape {
        id: waveShape
        anchors.fill: parent
        visible: root.width > 2 && root._progW > 0.5
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: root.activeColor
            strokeWidth: root.hovered ? (root.strokeWidth + 0.6) : root.strokeWidth
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathPolyline {
                path: {
                    if (!root.visible || root.width <= 2 || root._progW <= 0.5) return [];
                    let midY = root._midY;
                    let startX = root.strokeWidth / 2;
                    let progW = root._progW;
                    let amp = root._amp;
                    if (amp <= 0.05) {
                        return [Qt.point(startX, midY), Qt.point(Math.max(startX, progW), midY)];
                    }
                    let pts = [];
                    let step = 2.0;
                    for (let x = startX; x < progW; x += step) {
                        pts.push(Qt.point(x, midY + Math.sin(x * root.waveFrequency - root.wavePhase) * amp));
                    }
                    pts.push(Qt.point(progW, midY + Math.sin(progW * root.waveFrequency - root.wavePhase) * amp));
                    return pts;
                }
            }
        }
    }

    // Bigger handle dot shown ONLY when hovered/pressed
    Rectangle {
        visible: root.showHandleOnHover && root.hovered && root.width > 2 && root._progW > 0.5
        x: root._progW - root.handleRadius
        y: root._endY - root.handleRadius
        width: root.handleRadius * 2
        height: width
        radius: root.handleRadius
        color: root.activeColor
    }
}
