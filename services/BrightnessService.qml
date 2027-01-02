// services/BrightnessService.qml
import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"

pragma Singleton

Item {
    id: service

    property int brightness: 100
    property int maxBrightness: 0
    property int percentage: 100
    property int _targetPercent: -1

    signal brightnessOsdRequested(real value)

    function update() {
        if (!readProc.running) {
            readProc.running = true;
        }
    }

    function setBrightness(percent) {
        let p = Math.max(1, Math.min(100, Math.round(percent)));
        service.percentage = p;
        service._targetPercent = p;
        if (!applyTimer.running) {
            applyTimer.start();
        }
    }

    Timer {
        id: applyTimer
        interval: 12
        repeat: false
        onTriggered: {
            if (service._targetPercent < 1) return;
            if (setProc.running) {
                applyTimer.restart();
                return;
            }
            let p = service._targetPercent;
            service._targetPercent = -1;
            setProc.command = ["sh", "-c", "brightnessctl -q set \"$1%\" 2>/dev/null || bash \"$2\" \"$1\"", "sh", String(p), PathSettings.scriptsDir + "/set_brightness.sh"];
            setProc.running = true;
        }
    }

    Process {
        id: readProc
        command: ["sh", "-c", "for d in /sys/class/backlight/*; do [ -r \"$d/actual_brightness\" ] && [ -r \"$d/max_brightness\" ] || continue; a=$(cat \"$d/actual_brightness\" 2>/dev/null); m=$(cat \"$d/max_brightness\" 2>/dev/null); case \"$a:$m\" in *[!0-9:]*|\"\"|*:0) continue;; esac; p=$(( (a * 100 + m / 2) / m )); printf '{\"actual\":%s,\"max\":%s,\"perc\":%s}\\n' \"$a\" \"$m\" \"$p\"; exit 0; done; printf '{\"actual\":0,\"max\":0,\"perc\":100}\\n'"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim() === "") return;
                try {
                    const data = JSON.parse(text);
                    if (data.perc !== undefined) {
                        service.percentage = data.perc;
                        service.brightness = data.actual;
                        service.maxBrightness = data.max;
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: setProc
        stderr: StdioCollector {
            onStreamFinished: {
                if (text && text.trim() !== "") {
                    console.warn("BrightnessService setProc error:", text.trim());
                }
            }
        }
        onExited: {
            if (service._targetPercent >= 1) {
                applyTimer.restart();
            }
        }
    }

    Component.onCompleted: service.update()

    IpcHandler {
        target: "zenith:brightness"

        function sync(percent: int): void {
            let p = Math.max(1, Math.min(100, Math.round(percent)));
            service.percentage = p;
            service.brightnessOsdRequested(p / 100);
        }

        function refresh(): void {
            service.update();
        }
    }
}
