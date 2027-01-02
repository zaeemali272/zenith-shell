import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"

pragma Singleton

Item {
    id: service

    property var networks: []
    property var knownNetworks: ({})
    property var knownPasswords: ({})

    // Station & Connection Info
    property string currentState: "disconnected"
    property string currentSsid: ""
    property string currentPassword: ""
    property string ipv4Address: ""
    property string rssi: ""
    property string txBitrate: ""
    property string frequency: ""
    property bool isAirplane: false

    // Speeds & Speed Test
    property string currentSpeed: "0.0 Mbps"
    property bool isTesting: false
    property bool isUserTyping: false
    readonly property bool isRefreshing: stateProc.running
    readonly property bool isConnecting: actionProc.running && _pendingConnectSsid !== ""
    readonly property string connectingSsid: _pendingConnectSsid

    signal connectionFailed(string ssid)
    signal connectionSuccess(string ssid)
    signal networkConnectionChanged(string ssid, bool connected)

    property bool _wifiInitialized: false
    property bool _lastWifiConnected: false
    property string _lastWifiSsid: ""

    readonly property string helperRunner: PathSettings.scriptsDir + "/zenithd-run.sh"
    property bool _pendingRefresh: false

    function updateNetworksConnectedState(ssid, isConnected) {
        if (!service.networks || service.networks.length === 0) return;
        let modified = false;
        let list = [];
        for (let i = 0; i < service.networks.length; i++) {
            let item = Object.assign({}, service.networks[i]);
            let shouldBeConnected = (isConnected && item.ssid === ssid);
            if (item.connected !== shouldBeConnected) {
                item.connected = shouldBeConnected;
                modified = true;
            }
            list.push(item);
        }
        if (modified) {
            list.sort((a, b) => {
                if (a.connected !== b.connected) return a.connected ? -1 : 1;
                let aKnown = Boolean(a.isKnown);
                let bKnown = Boolean(b.isKnown);
                if (aKnown !== bKnown) return aKnown ? -1 : 1;
                return (b.signalPct || 0) - (a.signalPct || 0);
            });
            service.networks = list;
        }
    }

    // A full scan passes --rescan yes to nmcli, which takes ~5 seconds because
    // it drives an actual hardware rescan. A cheap status/cached read is ~14ms.
    function _applyWifiJson(text) {
        if (!text || text.trim() === "") return;
        try {
            let data = JSON.parse(text);
            if (data.isAirplane !== undefined) service.isAirplane = data.isAirplane;
            if (data.currentState !== undefined) service.currentState = data.currentState;
            if (data.currentSsid !== undefined) service.currentSsid = data.currentSsid;
            if (data.currentPassword !== undefined) service.currentPassword = data.currentPassword;
            if (data.ipv4Address !== undefined) service.ipv4Address = data.ipv4Address;

            let nowConn = service.currentState === "connected";
            if (!service._wifiInitialized) {
                service._wifiInitialized = true;
                service._lastWifiConnected = nowConn;
                service._lastWifiSsid = service.currentSsid;
            } else if (nowConn !== service._lastWifiConnected || (nowConn && service.currentSsid !== service._lastWifiSsid)) {
                let label = nowConn ? (service.currentSsid || "Wi-Fi") : (service._lastWifiSsid || "Wi-Fi");
                service._lastWifiConnected = nowConn;
                service._lastWifiSsid = service.currentSsid;
                service.networkConnectionChanged(label, nowConn);
            }
            if (data.knownDict) service.knownNetworks = data.knownDict;
            if (data.knownPasswords) service.knownPasswords = data.knownPasswords;

            if (Array.isArray(data.networks) && data.networks.length > 0) {
                if (!service.isUserTyping) {
                    service.networks = data.networks;
                } else {
                    service.updateNetworksConnectedState(service.currentSsid, service.currentState === "connected");
                }
            } else {
                service.updateNetworksConnectedState(service.currentSsid, service.currentState === "connected");
            }
        } catch (e) {
            console.log("WifiService JSON parse error:", e);
        }
    }

    function refresh(fullScan) {
        if (stateProc.running) {
            _pendingRefresh = true;
            return;
        }

        let doScan = (fullScan !== undefined) ? fullScan : false;
        _requestScanned = doScan;
        if (!doScan && ZenithDaemon.request("wifi cached", function(ok, payload) {
            if (ok && payload) {
                service._applyWifiJson(payload);
            } else if (!stateProc.running) {
                stateProc.command = [helperRunner, "wifi", "wifi_nm.py", "cached"];
                stateProc.running = true;
            }
        })) {
            return;
        }
        stateProc.command = [helperRunner, "wifi", "wifi_nm.py", doScan ? "json" : "cached"];
        stateProc.running = true;
    }

    function cancelScan() {
        if (stateProc.running) {
            stateProc.running = false;
        }
    }

    // What NetworkManager already knows, without touching the radio.
    // Instant ~14ms query that returns the cached network list with connected status.
    function listCached() {
        if (stateProc.running) {
            _pendingRefresh = true;
            return;
        }
        _requestScanned = true;
        if (ZenithDaemon.request("wifi cached", function(ok, payload) {
            if (ok && payload) {
                service._applyWifiJson(payload);
            } else if (!stateProc.running) {
                stateProc.command = [helperRunner, "wifi", "wifi_nm.py", "cached"];
                stateProc.running = true;
            }
        })) {
            return;
        }
        stateProc.command = [helperRunner, "wifi", "wifi_nm.py", "cached"];
        stateProc.running = true;
    }

    // Force a full rescan even if a cheap read is in flight -- used
    // when the user explicitly hits the refresh button.
    function rescan() {
        stateProc.running = false;
        _requestScanned = true;
        stateProc.command = [helperRunner, "wifi", "wifi_nm.py", "json"];
        stateProc.running = true;
    }

    property bool _requestScanned: false

    function toggleAirplane(enableAirplane) {
        let block = Boolean(enableAirplane);
        service.isAirplane = block;
        if (block) {
            service.currentState = "disconnected";
            service.currentSsid = "";
        }
        actionProc.command = [helperRunner, "wifi", "wifi_nm.py", "airplane", block ? "on" : "off"];
        actionProc.running = false;
        actionProc.running = true;
    }

    function runMaxSpeedTest() {
        if (isTesting) return;
        isTesting = true;
        speedTestProcess.running = false;
        speedTestProcess.running = true;
    }

    function connect(ssid, password) {
        _pendingConnectSsid = ssid;
        currentState = "connecting";
        currentSsid = ssid;
        updateNetworksConnectedState(ssid, false);
        actionProc.running = false;
        if (password && password !== "") {
            actionProc.command = [helperRunner, "wifi", "wifi_nm.py", "connect", ssid, password];
        } else {
            actionProc.command = [helperRunner, "wifi", "wifi_nm.py", "connect", ssid];
        }
        actionProc.running = true;
    }

    function disconnect() {
        let prev = currentSsid;
        currentState = "disconnected";
        currentSsid = "";
        updateNetworksConnectedState(prev, false);
        actionProc.command = [helperRunner, "wifi", "wifi_nm.py", "disconnect"];
        actionProc.running = true;
    }

    function forgetNetwork(ssid) {
        if (!ssid) return;
        actionProc.command = [helperRunner, "wifi", "wifi_nm.py", "forget", ssid];
        actionProc.running = true;
    }

    // --- Processes ---

    Process {
        id: stateProc
        command: [helperRunner, "wifi", "wifi_nm.py", "cached"]
        stdout: StdioCollector {
            onStreamFinished: service._applyWifiJson(text)
        }
        onExited: {
            if (service._pendingRefresh) {
                service._pendingRefresh = false;
                nmDebounceTimer.restart();
            }
        }
    }

    property string _pendingConnectSsid: ""

    Process {
        id: actionProc
        onExited: (exitCode) => {
            if (exitCode === 0) {
                if (_pendingConnectSsid !== "") {
                    service.currentState = "connected";
                    service.currentSsid = _pendingConnectSsid;
                    service.updateNetworksConnectedState(_pendingConnectSsid, true);
                    service.connectionSuccess(_pendingConnectSsid);
                }
            } else {
                if (_pendingConnectSsid !== "") {
                    service.currentState = "disconnected";
                    service.currentSsid = "";
                    service.updateNetworksConnectedState(_pendingConnectSsid, false);
                    service.connectionFailed(_pendingConnectSsid);
                }
            }
            _pendingConnectSsid = "";
            service.listCached();
        }
    }

    Process {
        id: speedTestProcess
        command: ["sh", "-c", "curl -L -m 15 -w '%{speed_download}' -o /dev/null -s https://speed.cloudflare.com/__down?bytes=10485760"]
        stdout: StdioCollector {
            onStreamFinished: {
                let bytesPerSec = parseFloat(text.trim());
                if (!isNaN(bytesPerSec) && bytesPerSec > 0) {
                    let mbps = (bytesPerSec * 8 / 1000000).toFixed(1);
                    service.currentSpeed = mbps + " Mbps";
                } else {
                    service.currentSpeed = "Check Connection";
                }
                service.isTesting = false;
            }
        }
    }

    Timer {
        id: nmDebounceTimer
        interval: 450 // was 1500: network changes felt laggy in bar/panel
        repeat: false
        onTriggered: service.listCached()
    }

    // Instant NetworkManager Event Monitor (debounced to avoid feedback loops)
    Process {
        id: nmMonitor
        command: ["nmcli", "monitor"]
        running: HardwareService.hasNetworking
        stdout: SplitParser {
            onRead: (data) => {
                if (!data || data.trim() === "") return;
                // Ignore internal profile change events that occur on queries
                if (data.indexOf("connection profile changed") !== -1) return;
                let low = data.toLowerCase();
                if (low.indexOf(": disconnected") !== -1 || low.indexOf(": unavailable") !== -1 || low.indexOf("connectivity is now 'none'") !== -1) {
                    if (service.currentState === "connected") {
                        let oldSsid = service._lastWifiSsid || service.currentSsid || "Wi-Fi";
                        service.currentState = "disconnected";
                        service.currentSsid = "";
                        service.ipv4Address = "";
                        service.updateNetworksConnectedState(oldSsid, false);
                        if (service._wifiInitialized) {
                            service._lastWifiConnected = false;
                            service._lastWifiSsid = "";
                            service.networkConnectionChanged(oldSsid, false);
                        }
                    }
                }
                nmDebounceTimer.restart();
            }
        }
        onExited: (code) => {
            if (HardwareService.hasNetworking && code !== 127) restartNmMon.start();
        }
    }

    Timer {
        id: restartNmMon
        interval: 3000
        onTriggered: if (HardwareService.hasNetworking) nmMonitor.running = true
    }

    Timer {
        id: wifiStartupTimer
        interval: 600
        running: true
        repeat: false
        onTriggered: if (HardwareService.hasNetworking) service.refresh()
    }
}
