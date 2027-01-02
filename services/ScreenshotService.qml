// services/ScreenshotService.qml
// End-4 style frozen-screen screenshot & OCR service.
// Freezes the active monitor with grim, tracks visible windows for snap-to-window,
// and crops/copies/saves/OCRs via ImageMagick + wl-copy + tesseract.
import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"

pragma Singleton

Item {
    id: root

    property bool active: false
    property string mode: "region"       // "region" | "window" | "fullscreen"
    property string action: "copy_save"  // "copy" | "copy_save" | "ocr"
    property string freezePath: "/tmp/zenith-screenshot-freeze.png"
    property int frameRev: 0

    property string monitorName: ""
    property real monitorX: 0
    property real monitorY: 0
    property real monitorW: 1920
    property real monitorH: 1080
    property real monitorScale: 1.0
    property var windowRects: [] // [{ x, y, w, h, title, appClass }]

    function open(initialMode, initialAction) {
        if (active) {
            cancel();
            return;
        }
        if (prepProc.running) return;
        mode = (initialMode === "window" || initialMode === "fullscreen") ? initialMode : "region";
        if (initialAction === "copy" || initialAction === "copy_save" || initialAction === "ocr" || initialAction === "record") {
            action = initialAction;
        }
        MenuService.closeAll();
        delayTimer.restart();
    }

    function cancel() {
        active = false;
    }

    function capture(logicalRect, chosenAction) {
        let act = chosenAction || action;
        active = false;

        if (act === "record") {
            if (mode === "fullscreen") {
                RecordingService.startFullscreen(monitorName, true);
            } else {
                RecordingService.startRegion(
                    monitorX + logicalRect.x,
                    monitorY + logicalRect.y,
                    logicalRect.width,
                    logicalRect.height,
                    true
                );
            }
            return;
        }

        let rx = Math.max(0, Math.round(logicalRect.x * monitorScale));
        let ry = Math.max(0, Math.round(logicalRect.y * monitorScale));
        let rw = Math.max(1, Math.round(logicalRect.width * monitorScale));
        let rh = Math.max(1, Math.round(logicalRect.height * monitorScale));

        let crop = rw + "x" + rh + "+" + rx + "+" + ry;
        let outDir = (Quickshell.env("XDG_PICTURES_DIR") || (PathSettings.home + "/Pictures")) + "/Screenshots";

        execProc.running = false;
        if (act === "ocr") {
            execProc.command = [
                "sh", "-c",
                "TXT=$(magick \"$1\" -crop \"$2\" +repage -define png:compression-level=1 png:- | tesseract stdin stdout 2>/dev/null | sed 's/[[:space:]]*$//'); " +
                "if [ -n \"$TXT\" ]; then " +
                "  printf '%s' \"$TXT\" | wl-copy & " +
                "  notify-send -a 'Screenshot OCR' -i edit-copy 'Text Copied' \"$(printf '%s' \"$TXT\" | head -c 140)\"; " +
                "else " +
                "  notify-send -a 'Screenshot OCR' -i edit-find 'OCR' 'No text detected in selection'; " +
                "fi",
                "_", freezePath, crop
            ];
        } else if (act === "copy") {
            execProc.command = [
                "sh", "-c",
                "TMP='/tmp/zenith-screenshot-copy.png'; " +
                "magick \"$1\" -crop \"$2\" +repage -define png:compression-level=1 \"$TMP\" && " +
                "(wl-copy -t image/png < \"$TMP\" &) && " +
                "notify-send -a 'Screenshot' -i camera-photo 'Screenshot Copied' 'Region copied to clipboard'",
                "_", freezePath, crop
            ];
        } else {
            execProc.command = [
                "sh", "-c",
                "mkdir -p \"$3\" && " +
                "OUT=\"$3/screenshot_$(date '+%Y-%m-%d_%H-%M-%S').png\" && " +
                "magick \"$1\" -crop \"$2\" +repage -define png:compression-level=1 \"$OUT\" && " +
                "(wl-copy -t image/png < \"$OUT\" &) && " +
                "notify-send -a 'Screenshot' -i \"$OUT\" 'Screenshot Saved & Copied' \"$OUT\"",
                "_", freezePath, crop, outDir
            ];
        }
        execProc.running = true;
    }

    Timer {
        id: delayTimer
        interval: 20
        repeat: false
        onTriggered: {
            prepProc.running = false;
            prepProc.running = true;
        }
    }

    Process {
        id: prepProc
        // Query focused monitor, capture frozen PNG with grim, and dump visible client rects
        command: [
            "sh", "-c",
            "MON_JSON=$(hyprctl monitors -j); " +
            "CLI_JSON=$(hyprctl clients -j); " +
            "MON=$(printf '%s' \"$MON_JSON\" | jq -c '([.[] | select(.focused)][0] // .[0])'); " +
            "NAME=$(printf '%s' \"$MON\" | jq -r '.name'); " +
            "grim -l 0 -o \"$NAME\" \"$1\" && " +
            "jq -cn --argjson m \"$MON\" --argjson cs \"$CLI_JSON\" '" +
            "($m.scale // 1) as $s | ($m.x // 0) as $mx | ($m.y // 0) as $my | ($m.activeWorkspace.id // -1) as $ws | " +
            "{name: $m.name, x: $mx, y: $my, w: ($m.width / $s), h: ($m.height / $s), scale: $s, " +
            "windows: [$cs[] | select(.mapped and (.hidden | not) and (.workspace.id == $ws)) | " +
            "{x: (.at[0] - $mx), y: (.at[1] - $my), w: .size[0], h: .size[1], title: (.title // \"\"), appClass: (.class // \"\")}]}'",
            "_", root.freezePath
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let info = JSON.parse((text || "").trim());
                    root.monitorName = info.name || "";
                    root.monitorX = info.x || 0;
                    root.monitorY = info.y || 0;
                    root.monitorW = info.w || 1920;
                    root.monitorH = info.h || 1080;
                    root.monitorScale = info.scale || 1.0;
                    root.windowRects = Array.isArray(info.windows) ? info.windows : [];
                    root.frameRev++;
                    root.active = true;
                } catch (e) {
                    console.warn("[ScreenshotService] prep failed:", e);
                }
            }
        }
    }

    Process { id: execProc }
}
