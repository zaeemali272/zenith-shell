import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"

pragma Singleton

Item {
    id: service

    property int cpu: 0
    property int mem: 0
    property double memUsedGb: 0.0
    property double memTotalGb: 0.0
    property int temp: 0
    property double load: 0.0
    property int loadPerc: 0
    property int fs: 0
    property string cpuModel: ""
    property string freq: ""
    property string arch: ""
    property string kernel: ""
    property string ip: ""
    // Throughput on the default-route interface, KB/s, sampled every 1.5s.
    property string netIface: ""
    property int netDown: 0
    property int netUp: 0
    property var cpuHistory: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property var gpuHistory: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property var memHistory: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
    property var netHistory: [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]

    property bool monitorOpen: false
    property string monitorSortBy: "cpu"
    property var monitorData: ({})

    readonly property string scriptPath: PathSettings.scriptsDir + "/resources.sh"
    readonly property string monitorScriptPath: PathSettings.scriptsDir + "/system_monitor.py"

    onMonitorOpenChanged: {
        if (monitorOpen) refreshMonitor();
    }

    onMonitorSortByChanged: {
        if (monitorOpen) refreshMonitor();
    }

    function refreshMonitor() {
        if (monProc.running) return;
        monProc.command = ["python3", monitorScriptPath, monitorSortBy];
        monProc.running = true;
    }

    function killProcess(pid) {
        if (!pid) return;
        killProc.running = false;
        killProc.command = ["kill", "-TERM", String(pid)];
        killProc.running = true;
    }

    function openBtop() {
        if (btopExec.running) return;
        btopExec.running = true;
    }

    // Continuous streaming daemon process (pauses automatically while locked)
    Process {
        id: proc
        command: ["bash", scriptPath]
        running: !LockService.locked
        stdout: SplitParser {
            onRead: (line) => {
                if (!line || line.trim() === "") return;
                try {
                    const data = JSON.parse(line);
                    service.cpu = data.cpu ?? 0;
                    service.mem = data.mem ?? 0;
                    service.memUsedGb = data.mem_used_gb ?? 0.0;
                    service.memTotalGb = data.mem_total_gb ?? 0.0;
                    service.temp = data.temp ?? 0;
                    service.load = data.load ?? 0.0;
                    service.loadPerc = data.load_perc ?? 0;
                    service.fs = data.fs ?? 0;
                    // Static-ish fields: guard so unchanged values don't
                    // churn bindings every 1.5s sample.
                    if (service.cpuModel !== (data.cpu_model ?? "")) service.cpuModel = data.cpu_model ?? "";
                    if (service.freq !== (data.freq ?? "")) service.freq = data.freq ?? "";
                    if (service.arch !== (data.arch ?? "")) service.arch = data.arch ?? "";
                    if (service.kernel !== (data.kernel ?? "")) service.kernel = data.kernel ?? "";
                    if (service.ip !== (data.ip ?? "")) service.ip = data.ip ?? "";
                    if (service.netIface !== (data.net_iface ?? "")) service.netIface = data.net_iface ?? "";
                    service.netDown = data.net_down ?? 0;
                    service.netUp = data.net_up ?? 0;

                    let hist = service.cpuHistory.slice(1);
                    hist.push(service.cpu);
                    service.cpuHistory = hist;

                    let mHist = service.memHistory.slice(1);
                    mHist.push(service.mem);
                    service.memHistory = mHist;

                    // Normalize network speed (log-scaled up to ~10 MB/s) into 0..100 for sparkline
                    let totalKb = Math.max(0, (service.netDown || 0) + (service.netUp || 0));
                    let netPct = totalKb > 0 ? Math.min(100, Math.round(Math.log10(totalKb + 1) * 25)) : 0;
                    let nHist = service.netHistory.slice(1);
                    nHist.push(netPct);
                    service.netHistory = nHist;
                } catch (e) {}
            }
        }
        onExited: restartTimer.start()
    }

    Timer {
        id: restartTimer
        interval: 3000
        onTriggered: proc.running = true
    }

    Process {
        id: monProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (text && text.trim() !== "") {
                        let parsed = JSON.parse(text);
                        service.monitorData = parsed;
                        let g = parsed.gpu || {};
                        let gVal = (g.util && g.util > 0) ? g.util : (g.vramPercent || 0);
                        let gHist = service.gpuHistory.slice(1);
                        gHist.push(gVal);
                        service.gpuHistory = gHist;
                    }
                } catch (e) {}
            }
        }
    }

    Timer {
        id: monTimer
        interval: 1500
        repeat: true
        running: service.monitorOpen && !LockService.locked
        onTriggered: service.refreshMonitor()
    }

    Process {
        id: killProc
        onExited: service.refreshMonitor()
    }

    Process {
        id: btopExec
        command: ["kitty", "-e", "btop"]
    }
}
