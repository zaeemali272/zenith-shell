pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"

Item {
    id: root

    // --- State Variables ---
    property var devices: []
    property int deviceCount: devices.length
    property bool powered: false
    property bool connected: false
    property bool scanning: false
    property bool serviceActive: true
    property bool isServiceEnabled: false
    property string state: "Idle"
    property bool isInteracting: false
    
    readonly property bool isPerformingAction: actionExec.running || powerExec.running || scanExec.running || oneShotScan.running || _actionInProgress || startupToggleExec.running
    readonly property bool isRefreshing: statusExec.running
    property bool busy: isPerformingAction || isRefreshing

    // ---- SPIN STATE FOR THE MANUAL REFRESH CONTROL ----
    //
    // `busy` is true for *any* status probe, including the background ones
    // fired by every bluetoothctl monitor event and the three follow-up polls
    // that run one second apart after each action. Driving the refresh
    // button's spinner and colour from it meant the button strobed several
    // times whenever you connected or paired a device -- the flicker.
    //
    // This tracks only work the user actually asked for, and holds for a
    // minimum period so a probe that finishes in 150ms still reads as
    // deliberate feedback rather than a flash.
    readonly property bool userBusy: isPerformingAction || _manualRefreshActive

    property bool _manualRefreshActive: false

    property Timer _manualRefreshFloor: Timer {
        interval: 700
        onTriggered: if (!statusExec.running) root._manualRefreshActive = false
    }

    property Connections _manualRefreshWatch: Connections {
        target: statusExec
        function onRunningChanged() {
            if (!statusExec.running && !root._manualRefreshFloor.running)
                root._manualRefreshActive = false;
        }
    }
    
    property bool _actionInProgress: false
    property bool _pendingRefresh: false

    // Primary connected device info
    property string connectedName: ""
    property string connectedAddress: ""
    property int connectedBattery: -1
    property string connectedIcon: "bluetooth"

    signal deviceConnectionChanged(string name, string icon, bool connected)
    property bool _btInitialized: false
    property bool _lastConnected: false
    property string _lastConnAddr: ""
    property string _lastConnName: ""

    function refresh(full, userInitiated) {
        if (statusExec.running) {
            _pendingRefresh = true;
            return;
        }
        if (isInteracting && !userInitiated) return;

        if (userInitiated) {
            _manualRefreshActive = true;
            _manualRefreshFloor.restart();
        }

        let doFull = (full !== undefined) ? full : Variables.quickSettingsOpen;
        let daemonCmd = doFull ? "bluetooth --full" : "bluetooth";
        if (ZenithDaemon.request(daemonCmd, function(ok, payload) {
            if (ok && payload) {
                root._applyStatusJson(payload);
            } else if (!statusExec.running) {
                let cmd = [PathSettings.scriptsDir + "/zenithd-run.sh", "bluetooth", "bluetooth_status.py"];
                if (doFull) cmd.push("--full");
                statusExec.command = cmd;
                statusExec.running = true;
            }
        })) {
            return;
        }
        let cmd = [PathSettings.scriptsDir + "/zenithd-run.sh", "bluetooth", "bluetooth_status.py"];
        if (doFull) cmd.push("--full");
        statusExec.command = cmd;
        statusExec.running = true;
    }

    function _applyStatusJson(text) {
        if (!text || text.trim() === "") return;
        try {
            let data = JSON.parse(text);
            root.powered = data.powered || false;
            root.scanning = data.scanning || false;
            root.connected = data.connected || false;
            root.connectedName = data.connectedName || "";
            root.connectedAddress = data.connectedAddress || "";
            root.connectedBattery = data.connectedBattery !== undefined ? data.connectedBattery : -1;
            root.connectedIcon = data.connectedIcon || "bluetooth";
            root.serviceActive = data.serviceActive || false;
            root.isServiceEnabled = data.isServiceEnabled || false;

            if (!root._btInitialized) {
                root._btInitialized = true;
                root._lastConnected = root.connected;
                root._lastConnAddr = root.connectedAddress;
                root._lastConnName = root.connectedName;
                if (root.connected && root.connectedAddress) root._saveLastBtAddr(root.connectedAddress);
            } else if (root.connected !== root._lastConnected || (root.connected && root.connectedAddress !== root._lastConnAddr)) {
                let label = root.connected ? (root.connectedName || "Bluetooth Device") : (root._lastConnName || "Bluetooth Device");
                root._lastConnected = root.connected;
                root._lastConnAddr = root.connectedAddress;
                root._lastConnName = root.connectedName;
                if (root.connected && root.connectedAddress) root._saveLastBtAddr(root.connectedAddress);
                root.deviceConnectionChanged(label, root.connectedIcon || "bluetooth", root.connected);
            }

            if (!root.serviceActive) {
                root.state = "Service Error";
            } else if (root.state === "Service Error" || root.state === "Idle" || root.state === "Scanning") {
                root.state = root.scanning ? "Scanning" : "Idle";
            }

            if (data.devices && Array.isArray(data.devices)) {
                if (!root.isInteracting) {
                    updateModel(data.devices);
                }
            }
        } catch (e) {}
    }

    Process {
        id: statusExec
        stdout: StdioCollector {
            onStreamFinished: root._applyStatusJson(text)
        }
        onExited: {
            if (root._pendingRefresh) {
                root._pendingRefresh = false;
                root.refresh();
            }
        }
    }

    function toggleStartup() {
        let target = !isServiceEnabled;
        startupToggleExec.command = ["pkexec", "systemctl", target ? "enable" : "disable", "bluetooth.service"];
        startupToggleExec.running = true;
    }

    Process {
        id: startupToggleExec
        onExited: (exitCode) => {
            if (exitCode === 0) {
                root.refresh(false);
            }
        }
    }

    function restartService() {
        root.state = "Restarting Service";
        actionExec.command = ["pkexec", "systemctl", "restart", "bluetooth"];
        actionExec.running = true;
    }

    function updateModel(newDevices) {
        newDevices.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            let aKnown = Boolean(a.isKnown || a.paired || a.trusted);
            let bKnown = Boolean(b.isKnown || b.paired || b.trusted);
            if (aKnown !== bKnown) return aKnown ? -1 : 1;
            return a.name.localeCompare(b.name);
        });
        root.devices = newDevices;
    }

    property string _savedLastBtAddr: ""
    property bool _autoConnectOnPower: false
    readonly property string _lastBtAddrPath: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/zenith/last_bt_device.txt"

    function _saveLastBtAddr(addr) {
        let a = String(addr || "").trim();
        if (!a || a === root._savedLastBtAddr) return;
        root._savedLastBtAddr = a;
        saveLastBtProc.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s\\n' \"$2\" > \"$1\"", "_", root._lastBtAddrPath, a];
        saveLastBtProc.running = false;
        saveLastBtProc.running = true;
    }

    Process { id: saveLastBtProc }

    Process {
        id: loadLastBtProc
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null || true", "_", root._lastBtAddrPath]
        stdout: StdioCollector {
            onStreamFinished: {
                let a = (text || "").trim();
                if (a) root._savedLastBtAddr = a;
            }
        }
    }

    Timer {
        id: autoConnectTimer
        interval: 900
        repeat: false
        onTriggered: {
            if (root.powered && !root.connected && root._savedLastBtAddr && !actionExec.running) {
                root.action("connect", root._savedLastBtAddr);
            }
        }
    }

    function togglePower() {
        if (isPerformingAction) return;
        let newState = !powered;
        root.state = newState ? "Powering On" : "Powering Off";
        _actionInProgress = true;
        _autoConnectOnPower = newState;
        root.powered = newState;

        if (newState) {
            powerExec.command = ["sh", "-c", "command -v rfkill >/dev/null 2>&1 && rfkill unblock bluetooth >/dev/null 2>&1 || true; sleep 0.12; exec bluetoothctl power on"];
        } else {
            autoConnectTimer.stop();
            powerExec.command = ["bluetoothctl", "power", "off"];
        }
        powerExec.running = true;
    }

    function toggleScan() {
        if (isPerformingAction) return;
        let target = !scanning;
        root.state = target ? "Starting Scan" : "Stopping Scan";
        root.scanning = target;
        
        scanExec.command = ["bluetoothctl", "scan", target ? "on" : "off"];
        scanExec.running = true;
    }

    function startScan() {
        if (!powered || scanning || isPerformingAction || isInteracting) return;
        root.state = "Starting Scan";
        root.scanning = true;
        scanExec.command = ["bluetoothctl", "scan", "on"];
        scanExec.running = true;
    }

    function stopScan() {
        root.scanning = false;
        root.state = "Idle";
        scanExec.running = false;
        scanExec.command = ["bluetoothctl", "scan", "off"];
        scanExec.running = true;
    }

    function action(mode, addr) {
        if (actionExec.running || powerExec.running || startupToggleExec.running) return;
        if (scanExec.running) {
            scanExec.running = false;
        }
        root.state = mode.charAt(0).toUpperCase() + mode.slice(1) + "ing...";

        // Optimistic UI updates - respond in 0ms to user actions!
        if (mode === "connect") {
            let updated = [];
            let devName = "";
            let devIcon = "bluetooth";
            let devBatt = -1;
            for (let i = 0; i < root.devices.length; i++) {
                let d = Object.assign({}, root.devices[i]);
                if (d.address === addr) {
                    d.connected = true;
                    devName = d.name;
                    devIcon = d.icon || "bluetooth";
                    devBatt = d.battery !== undefined ? d.battery : -1;
                }
                updated.push(d);
            }
            root.connected = true;
            root.connectedAddress = addr;
            if (devName) root.connectedName = devName;
            root.connectedIcon = devIcon;
            root.connectedBattery = devBatt;
            updateModel(updated);
        } else if (mode === "disconnect") {
            let updated = [];
            for (let i = 0; i < root.devices.length; i++) {
                let d = Object.assign({}, root.devices[i]);
                if (d.address === addr) {
                    d.connected = false;
                }
                updated.push(d);
            }
            let anyConnected = false;
            let nextConnName = "";
            let nextConnAddr = "";
            let nextConnIcon = "bluetooth";
            let nextConnBatt = -1;
            for (let i = 0; i < updated.length; i++) {
                if (updated[i].connected) {
                    anyConnected = true;
                    nextConnAddr = updated[i].address;
                    nextConnName = updated[i].name;
                    nextConnIcon = updated[i].icon || "bluetooth";
                    nextConnBatt = updated[i].battery !== undefined ? updated[i].battery : -1;
                    break;
                }
            }
            root.connected = anyConnected;
            root.connectedAddress = nextConnAddr;
            root.connectedName = nextConnName;
            root.connectedIcon = nextConnIcon;
            root.connectedBattery = nextConnBatt;
            updateModel(updated);
        } else if (mode === "remove") {
            let updated = [];
            for (let i = 0; i < root.devices.length; i++) {
                if (root.devices[i].address !== addr) {
                    updated.push(root.devices[i]);
                }
            }
            updateModel(updated);
        }

        let cmd = "";
        if (mode === "connect") {
             cmd = `bluetoothctl scan off 2>/dev/null; bluetoothctl trust ${addr} && bluetoothctl connect ${addr}`;
        } else if (mode === "pair") {
             cmd = `bluetoothctl scan off 2>/dev/null; bluetoothctl trust ${addr} && bluetoothctl pair ${addr} && bluetoothctl connect ${addr}`;
        } else if (mode === "disconnect") {
             cmd = `bluetoothctl disconnect ${addr}`;
        } else if (mode === "remove") {
             cmd = `bluetoothctl untrust ${addr}; bluetoothctl disconnect ${addr}; bluetoothctl remove ${addr}`;
        }

        actionExec.command = ["sh", "-c", cmd];
        actionExec.running = true;
    }

    Process { id: oneShotScan; command: ["sh", "-c", "bluetoothctl --timeout 10 scan on & bluetoothctl --timeout 10 discoverable on; wait"] }
    
    Timer {
        id: postActionPoll
        interval: 400
        repeat: true
        property int count: 0
        onTriggered: {
            if (!root.isInteracting) {
                refresh(true);
            }
            VolumeService.update();
            count++;
            if (count >= 4) stop();
        }
        function trigger() {
            count = 0;
            restart();
        }
    }

    Process {
        id: powerExec
        onExited: {
            let shouldAuto = root._autoConnectOnPower;
            root._autoConnectOnPower = false;
            _actionInProgress = false;
            root.state = "Idle";
            root.refresh(true);
            postActionPoll.trigger();
            VolumeService.update();
            if (shouldAuto && root._savedLastBtAddr) {
                autoConnectTimer.restart();
            }
        }
    }
    Process { id: scanExec; onExited: { root.state = "Idle"; root.refresh(true); postActionPoll.trigger(); } }
    Process { id: actionExec; onExited: { root.state = "Idle"; root.refresh(true); postActionPoll.trigger(); VolumeService.update(); } }

    Timer {
        id: debouncedBtRefresh
        interval: 150 // coalesce gdbus bursts; still imperceptible
        repeat: false
        onTriggered: {
            if (!root.isInteracting) {
                root.refresh(Variables.quickSettingsOpen);
            }
        }
    }

    // Real-time Event-driven D-Bus Bluetooth Monitor
    Process {
        id: btMonitor
        command: ["gdbus", "monitor", "--system", "--dest", "org.bluez"]
        running: HardwareService.hasBluetooth
        stdout: SplitParser {
            onRead: (data) => {
                if (data && data.trim() !== "") {
                    debouncedBtRefresh.restart();
                    if (data.indexOf("Connected") !== -1 || data.indexOf("Device1") !== -1) {
                        VolumeService.update();
                    }
                }
            }
        }
        onExited: (code) => {
            if (HardwareService.hasBluetooth && code !== 127) restartBtMon.start();
        }
    }

    Timer {
        id: restartBtMon
        interval: 2000
        onTriggered: if (HardwareService.hasBluetooth) btMonitor.running = true
    }

    Timer {
        id: btStartupTimer
        interval: 800
        running: true
        repeat: false
        onTriggered: {
            loadLastBtProc.running = true;
            if (HardwareService.hasBluetooth) root.refresh(false);
        }
    }
}