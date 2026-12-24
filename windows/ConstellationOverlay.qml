import QtQuick
import Quickshell
import Quickshell.Wayland
import "../" as Shell
import "../services"

PanelWindow {
    id: constellationRoot
    property bool enabled: true

    visible: enabled && !HyprlandService.isFullscreen
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "zenith-constellation"

    mask: Region {}

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    readonly property int particleCount: 40
    readonly property real linkDistance: Shell.Theme.scaled(140)
    property var particles: []
    property real pulsePhase: 0

    function initParticles() {
        const w = width > 0 ? width : 1366;
        const h = height > 0 ? height : 768;
        let arr = [];
        for (let i = 0; i < particleCount; i++) {
            arr.push({
                x: Math.random() * w,
                y: Math.random() * h,
                vx: (Math.random() - 0.5) * 0.75,
                vy: (Math.random() - 0.5) * 0.75,
                r: 1.6 + Math.random() * 2.0
            });
        }
        particles = arr;
    }

    Component.onCompleted: initParticles()
    onWidthChanged: if (particles.length === 0) initParticles()

    Timer {
        interval: 33
        repeat: true
        running: constellationRoot.visible
        onTriggered: {
            const w = constellationRoot.width > 0 ? constellationRoot.width : 1366;
            const h = constellationRoot.height > 0 ? constellationRoot.height : 768;
            const cpuBoost = 1.0 + Math.min(2.2, (ResourceService.cpu || 0) / 45.0);
            const musicPlaying = MediaPlayerService.isActuallyPlaying;
            const speedMult = cpuBoost * (musicPlaying ? 1.25 : 1.0);

            if (musicPlaying) {
                constellationRoot.pulsePhase = (constellationRoot.pulsePhase + 0.14) % (Math.PI * 2);
            } else {
                constellationRoot.pulsePhase = 0;
            }

            const pts = constellationRoot.particles;
            for (let i = 0; i < pts.length; i++) {
                let p = pts[i];
                p.x += p.vx * speedMult;
                p.y += p.vy * speedMult;
                if (p.x < 0) p.x = w;
                else if (p.x > w) p.x = 0;
                if (p.y < 0) p.y = h;
                else if (p.y > h) p.y = 0;
            }
            skyCanvas.requestPaint();
        }
    }

    Canvas {
        id: skyCanvas
        anchors.fill: parent
        antialiasing: true
        renderStrategy: Canvas.Cooperative

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            ctx.clearRect(0, 0, w, h);

            const pts = constellationRoot.particles;
            if (!pts || pts.length === 0) return;

            const musicPlaying = MediaPlayerService.isActuallyPlaying;
            const accent = Qt.color(musicPlaying ? "#c084fc" : Shell.Theme.accentColor);
            const maxDist = constellationRoot.linkDistance;
            const maxDistSq = maxDist * maxDist;
            const pulse = musicPlaying ? (0.18 * Math.sin(constellationRoot.pulsePhase)) : 0;

            // Draw constellation links
            ctx.lineWidth = 1.0;
            for (let i = 0; i < pts.length; i++) {
                const a = pts[i];
                for (let j = i + 1; j < pts.length; j++) {
                    const b = pts[j];
                    const dx = a.x - b.x;
                    const dy = a.y - b.y;
                    const dSq = dx * dx + dy * dy;
                    if (dSq < maxDistSq) {
                        const alpha = (1.0 - Math.sqrt(dSq) / maxDist) * (0.28 + pulse * 0.4);
                        ctx.strokeStyle = Qt.rgba(accent.r, accent.g, accent.b, Math.max(0.02, alpha));
                        ctx.beginPath();
                        ctx.moveTo(a.x, a.y);
                        ctx.lineTo(b.x, b.y);
                        ctx.stroke();
                    }
                }
            }

            // Draw glowing nodes
            for (let i = 0; i < pts.length; i++) {
                const p = pts[i];
                const rad = p.r + (musicPlaying ? (0.6 + pulse * 2.0) : 0);
                ctx.fillStyle = Qt.rgba(accent.r, accent.g, accent.b, 0.22);
                ctx.beginPath();
                ctx.arc(p.x, p.y, rad * 2.2, 0, Math.PI * 2);
                ctx.fill();

                ctx.fillStyle = Qt.rgba(1, 1, 1, 0.72);
                ctx.beginPath();
                ctx.arc(p.x, p.y, rad, 0, Math.PI * 2);
                ctx.fill();
            }
        }
    }
}
