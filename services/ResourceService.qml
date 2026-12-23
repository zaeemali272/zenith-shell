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

    readonly property string scriptPath: PathSettings.scriptsDir + "/resources.sh"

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
}
