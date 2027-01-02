pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"

Item {
    id: root

    property string backend: "none"   // "warp" | "resolved" | "none"
    property bool active: false
    property string label: "DNS"
    property string detail: ""
    property bool busy: false

    readonly property string helperPath: PathSettings.scriptsDir + "/net_privacy.sh"

    function refresh() {
        if (proc.running) return;
        proc.command = [helperPath, "status"];
        proc.running = true;
    }

    function toggle() {
        if (proc.running || backend === "none") return;
        busy = true;
        proc.command = [helperPath, "toggle"];
        proc.running = true;
    }

    Component.onCompleted: refresh()

    Connections {
        target: QuickSettingsService
        function onQsVisibleChanged() {
            if (QuickSettingsService.qsVisible) root.refresh();
        }
    }

    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: {
                root.busy = false;
                let raw = (text || "").trim();
                if (!raw) return;
                try {
                    let d = JSON.parse(raw);
                    if (d.backend !== undefined) root.backend = String(d.backend);
                    if (d.active !== undefined) root.active = Boolean(d.active);
                    if (d.label !== undefined) root.label = String(d.label);
                    if (d.detail !== undefined) root.detail = String(d.detail);
                } catch (e) {}
            }
        }
        onExited: root.busy = false
    }
}
