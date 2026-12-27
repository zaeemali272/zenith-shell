// services/RecordingService.qml
// Tracks active Wayland screen recordings (wl-screenrec / wf-recorder / gpu-screen-recorder)
// started from ScreenshotOverlay or Hyprland's record.sh keybinds, and provides start/stop controls.
import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"

pragma Singleton

Item {
    id: root

    property bool recording: false
    property int elapsedSeconds: 0

    readonly property string formattedTime: {
        let m = Math.floor(elapsedSeconds / 60);
        let s = elapsedSeconds % 60;
        return String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0");
    }

    function _stateFileExpr() {
        return "${XDG_RUNTIME_DIR:-/tmp}/recording-state-$(id -u)";
    }

    function _videoDirExpr() {
        return "${XDG_VIDEOS_DIR:-$HOME/Videos}/Recordings";
    }

    function startRegion(x, y, w, h, withAudio) {
        let gx = Math.round(x);
        let gy = Math.round(y);
        let gw = Math.max(2, Math.round(w));
        let gh = Math.max(2, Math.round(h));
        // Ensure even dimensions for hardware h264 encoders
        if (gw % 2 !== 0) gw += 1;
        if (gh % 2 !== 0) gh += 1;
        let geom = gx + "," + gy + " " + gw + "x" + gh;
        let audioArg = withAudio ? "--audio " : "";

        let cmd =
            "VID_DIR=\"" + _videoDirExpr() + "\"; mkdir -p \"$VID_DIR\"; " +
            "STATE=\"" + _stateFileExpr() + "\"; " +
            "OUT=\"$VID_DIR/recording_$(date '+%Y-%m-%d_%H-%M-%S').mp4\"; " +
            "echo \"$OUT\" > \"$STATE\"; " +
            "if command -v wl-screenrec >/dev/null 2>&1; then " +
            "  nohup wl-screenrec -g \"$1\" " + audioArg + "-f \"$OUT\" >/dev/null 2>&1 & " +
            "elif command -v wf-recorder >/dev/null 2>&1; then " +
            "  nohup wf-recorder -g \"$1\" " + audioArg + "-f \"$OUT\" >/dev/null 2>&1 & " +
            "fi; " +
            "notify-send -i media-record -a Recorder -h string:x-canonical-private-synchronous:record 'Recording started' \"$(basename \"$OUT\")\" 2>/dev/null || true";

        actionProc.running = false;
        actionProc.command = ["sh", "-c", cmd, "_", geom];
        actionProc.running = true;
        elapsedSeconds = 0;
        recording = true;
    }

    function startFullscreen(monitorName, withAudio) {
        let monArg = (monitorName && monitorName !== "") ? ("-o \"$1\" ") : "";
        let audioArg = withAudio ? "--audio " : "";

        let cmd =
            "VID_DIR=\"" + _videoDirExpr() + "\"; mkdir -p \"$VID_DIR\"; " +
            "STATE=\"" + _stateFileExpr() + "\"; " +
            "OUT=\"$VID_DIR/recording_$(date '+%Y-%m-%d_%H-%M-%S').mp4\"; " +
            "echo \"$OUT\" > \"$STATE\"; " +
            "if command -v wl-screenrec >/dev/null 2>&1; then " +
            "  nohup wl-screenrec " + monArg + audioArg + "-f \"$OUT\" >/dev/null 2>&1 & " +
            "elif command -v wf-recorder >/dev/null 2>&1; then " +
            "  nohup wf-recorder " + monArg + audioArg + "-f \"$OUT\" >/dev/null 2>&1 & " +
            "fi; " +
            "notify-send -i media-record -a Recorder -h string:x-canonical-private-synchronous:record 'Recording started' \"$(basename \"$OUT\")\" 2>/dev/null || true";

        actionProc.running = false;
        actionProc.command = ["sh", "-c", cmd, "_", monitorName || ""];
        actionProc.running = true;
        elapsedSeconds = 0;
        recording = true;
    }

    function stop() {
        let cmd =
            "pkill -SIGINT -x wl-screenrec 2>/dev/null || true; " +
            "pkill -SIGINT -x gpu-screen-recorder 2>/dev/null || true; " +
            "pkill -SIGINT -x wf-recorder 2>/dev/null || true; " +
            "sleep 0.5; " +
            "STATE=\"" + _stateFileExpr() + "\"; " +
            "FILE_PATH=$(cat \"$STATE\" 2>/dev/null || true); " +
            "rm -f \"$STATE\"; " +
            "if [ -n \"$FILE_PATH\" ] && [ -f \"$FILE_PATH\" ]; then " +
            "  command -v wl-copy >/dev/null 2>&1 && printf '%s' \"$FILE_PATH\" | wl-copy || true; " +
            "  notify-send -i screenshooter -a Recorder 'Recording saved & path copied' \"$(basename \"$FILE_PATH\")\" 2>/dev/null || true; " +
            "else " +
            "  notify-send -i screenshooter -a Recorder 'Recording stopped' '' 2>/dev/null || true; " +
            "fi";

        actionProc.running = false;
        actionProc.command = ["sh", "-c", cmd];
        actionProc.running = true;
        recording = false;
        elapsedSeconds = 0;
    }

    Process { id: actionProc }

    Process {
        id: pollProc
        command: ["sh", "-c", "pidof wl-screenrec gpu-screen-recorder wf-recorder >/dev/null 2>&1 && echo 1 || echo 0"]
        stdout: StdioCollector {
            onStreamFinished: {
                let isRec = (text || "").trim() === "1";
                if (isRec && !root.recording) {
                    root.elapsedSeconds = 0;
                    root.recording = true;
                } else if (!isRec && root.recording) {
                    root.recording = false;
                    root.elapsedSeconds = 0;
                }
            }
        }
    }

    function refresh() {
        if (!pollProc.running) pollProc.running = true;
    }

    IpcHandler {
        target: "zenith:recording"
        function refresh(): void { root.refresh(); }
    }

    Timer {
        interval: root.recording ? 1000 : 15000
        repeat: true
        running: !LockService.locked
        onTriggered: {
            if (root.recording) root.elapsedSeconds++;
            if (!pollProc.running) pollProc.running = true;
        }
    }
}
