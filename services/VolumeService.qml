// services/VolumeService.qml
import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"
pragma Singleton

Item {
    id: service

    property int outputVolume: 0
    property int micVolume: 0
    property bool muted: false
    property bool micMuted: false 
    property bool micActive: false
    property bool btActive: false
    property var sinks: []
    property var sources: []
    property int activeSinkId: -1
    property int activeSourceId: -1

    signal volumeOsdRequested(real value)

    readonly property alias appsModel: appModel

    property int _pendingOutVol: -1
    property int _pendingMicVol: -1
    property double _outVolHoldUntil: 0
    property double _micVolHoldUntil: 0

    function update() {
        updateTimer.restart();
    }

    function _flushOutVol() {
        if (_pendingOutVol < 0 || setOutVolProc.running) return;
        let pct = _pendingOutVol;
        _pendingOutVol = -1;
        setOutVolProc.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (pct / 100).toFixed(2)];
        setOutVolProc.running = true;
    }

    function _flushMicVol() {
        if (_pendingMicVol < 0 || setMicVolProc.running) return;
        let pct = _pendingMicVol;
        _pendingMicVol = -1;
        setMicVolProc.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", (pct / 100).toFixed(2)];
        setMicVolProc.running = true;
    }

    function setDefaultDevice(devId) {
        if (!devId) return;
        setDevProc.command = ["wpctl", "set-default", String(devId)];
        setDevProc.running = false;
        setDevProc.running = true;
    }

    function cycleOutputSink() {
        if (!sinks || sinks.length <= 1) return;
        let currentIdx = -1;
        for (let i = 0; i < sinks.length; i++) {
            if (sinks[i].isDefault) {
                currentIdx = i;
                break;
            }
        }
        let nextIdx = (currentIdx + 1) % sinks.length;
        setDefaultDevice(sinks[nextIdx].id);
    }

    function toggleMute() {
        muted = !muted; // optimistic: OSD/bar react this frame, wpctl confirms
        setMuteProc.command = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"];
        setMuteProc.running = false;
        setMuteProc.running = true;
    }

    function setOutputVolume(val) {
        let pct = Math.round(Math.max(0, Math.min(150, val)));
        outputVolume = pct; // optimistic, confirmed by next PipeWire event
        if (pct > 0) muted = false;
        _outVolHoldUntil = Date.now() + 700;
        _pendingOutVol = pct;
        _flushOutVol();
    }

    function toggleMicMute() {
        micMuted = !micMuted;
        setMicMuteProc.command = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"];
        setMicMuteProc.running = false;
        setMicMuteProc.running = true;
    }

    function setMicVolume(val) {
        let pct = Math.round(Math.max(0, Math.min(150, val)));
        micVolume = pct; // optimistic
        _micVolHoldUntil = Date.now() + 700;
        _pendingMicVol = pct;
        _flushMicVol();
    }

    Process { id: setDevProc; onExited: service.update() }
    Process { id: setMuteProc; onExited: service._refreshLevelsOnly() }
    Process {
        id: setOutVolProc
        onExited: {
            if (service._pendingOutVol >= 0) service._flushOutVol();
            else levelSyncTimer.restart();
        }
    }
    Process { id: setMicMuteProc; onExited: service._refreshLevelsOnly() }
    Process {
        id: setMicVolProc
        onExited: {
            if (service._pendingMicVol >= 0) service._flushMicVol();
            else levelSyncTimer.restart();
        }
    }

    function _refreshLevelsOnly() {
        if (!volExec.running) volExec.running = true;
    }

    Timer {
        id: levelSyncTimer
        interval: 80
        onTriggered: service._refreshLevelsOnly()
    }

    property bool _pendingVolUpdate: false
    property bool _pendingDevUpdate: false
    property string _sinksJson: ""
    property string _sourcesJson: ""
    function _applyDevicesJson(text) {
        if (!text || text.trim() === "") return;
        try {
            let data = JSON.parse(text);
            // Only assign on real change: a fresh array every PipeWire
            // event rebuilds every device delegate in the panel.
            if (data.sinks) {
                let s = JSON.stringify(data.sinks);
                if (s !== service._sinksJson) { service._sinksJson = s; service.sinks = data.sinks; }
            }
            if (data.sources) {
                let s = JSON.stringify(data.sources);
                if (s !== service._sourcesJson) { service._sourcesJson = s; service.sources = data.sources; }
            }
            if (data.activeSinkId !== undefined) service.activeSinkId = data.activeSinkId;
            if (data.activeSourceId !== undefined) service.activeSourceId = data.activeSourceId;
        } catch (e) {}
    }

    function _applyStreamsJson(text) {
        if (!text || text.trim() === "") return;
        try {
            const data = JSON.parse(text);
            if (!Array.isArray(data)) {
                if (data && typeof data === "object") {
                    processData([data]);
                }
                return;
            }
            processData(data);
        } catch (e) {}
    }

    function _performUpdate() {
        if (volExec.running) {
            _pendingVolUpdate = true;
        } else {
            volExec.running = true;
        }
        if (!ZenithDaemon.request("audio-devices", function(ok, payload) {
            if (ok && payload) {
                service._applyDevicesJson(payload);
            } else if (!devExec.running) {
                devExec.running = true;
            }
        })) {
            if (devExec.running) {
                _pendingDevUpdate = true;
            } else {
                devExec.running = true;
            }
        }
        if (Variables.activeMenuOpen) {
            if (!ZenithDaemon.request("audio-streams", function(ok, payload) {
                if (ok && payload) {
                    service._applyStreamsJson(payload);
                } else if (!appVolExec.running) {
                    appVolExec.running = true;
                }
            })) {
                if (!appVolExec.running) appVolExec.running = true;
            }
        }
    }

    Timer {
        id: updateTimer
        interval: 35
        onTriggered: _performUpdate()
    }

    // Opening a menu reads everything fresh rather than showing whatever the
    // last background event left behind.
    Connections {
        target: Variables
        function onActiveMenuOpenChanged() {
            if (Variables.activeMenuOpen) service.update();
        }
    }

    Component.onCompleted: _performUpdate()

    ListModel {
        id: appModel
    }

    Process {
        id: appVolExec
        command: [PathSettings.scriptsDir + "/zenithd-run.sh", "audio-streams", "audio_streams.py"]
        stdout: StdioCollector {
            onStreamFinished: service._applyStreamsJson(text)
        }
    }

    function processData(data) {
        let currentIds = new Set();
        if (!data || !Array.isArray(data)) return;
        
        for (let i = 0; i < data.length; i++) {
            let app = data[i];
            if (!app || typeof app !== "object") continue;
            
            let vol = 0;
            if (app.volume) {
                try {
                    for (let channel in app.volume) {
                        let chObj = app.volume[channel];
                        if (chObj && chObj.value_percent) {
                            let v = parseInt(chObj.value_percent);
                            if (!isNaN(v)) {
                                vol = v;
                                break;
                            }
                        }
                    }
                } catch (err) {}
            }
            
            let name = "Unknown App";
            if (app.properties) {
                name = app.properties["application.name"] || app.properties["media.name"] || name;
            }
            name = String(name);
            
            let appId = app.index;
            if (appId === undefined) continue;
            
            currentIds.add(appId);
            let found = false;
            for (let j = 0; j < appModel.count; j++) {
                let item = appModel.get(j);
                if (item && item.appId === appId) {
                    if (item.volume !== vol) appModel.setProperty(j, "volume", vol);
                    let muted = app.mute || false;
                    if (item.muted !== muted) appModel.setProperty(j, "muted", muted);
                    found = true;
                    break;
                }
            }
            
            if (!found) {
                appModel.append({
                    "appId": appId,
                    "name": name,
                    "volume": vol,
                    "muted": app.mute || false,
                    "icon": "\uf2d2"
                });
            }
        }
        
        for (let j = appModel.count - 1; j >= 0; j--) {
            let item = appModel.get(j);
            if (item && !currentIds.has(item.appId)) {
                appModel.remove(j);
            }
        }
    }

    Process {
        id: volListener
        // pw-mon dumps the entire PipeWire graph on connect and emits
        // added/changed/removed events for EVERY object, including the
        // transient PipeWire:Interface:Client created each time our own
        // wpctl / pw-cli scripts run. Without filtering Client events,
        // those queries trigger volListener in an infinite 1-second loop.
        //
        // Track only Node / Device / Metadata object IDs, skip the initial
        // connect burst (Component.onCompleted already runs _performUpdate),
        // and collapse bursts to at most one update per second.
        command: ["sh", "-c",
            "if command -v pw-mon >/dev/null 2>&1; then " +
                "pw-mon 2>/dev/null | awk '" +
                    "BEGIN { t0 = systime() } " +
                    "/^(added|changed|removed):$/ { op = substr($1, 1, length($1)-1); id = \"\"; next } " +
                    "/^\\tid: [0-9]+$/ { id = $2; if (op == \"removed\" && (id in audio)) { delete audio[id]; if (systime() > t0) { print \"change\"; fflush() } } next } " +
                    "/^\\ttype: PipeWire:Interface:/ { if (id != \"\") { if ($2 ~ /^PipeWire:Interface:(Node|Device|Metadata)$/) { audio[id] = 1; if (systime() > t0) { print \"change\"; fflush() } } else { delete audio[id] } } }" +
                "'; " +
            "else " +
                "pactl subscribe | awk '{ print \"change\"; fflush() }'; " +
            "fi"]
        running: true
        stdout: SplitParser {
            onRead: (data) => {
                service.update();
            }
        }
        onExited: restartDelay.start()
    }

    Timer {
        id: restartDelay
        interval: 3000
        onTriggered: {
            service.update();
            volListener.running = true;
        }
    }

    Process {
        id: volExec
        command: ["bash", PathSettings.scriptsDir + "/audio_state.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim() === "") return;
                try {
                    const data = JSON.parse(text);
                    const now = Date.now();
                    if (data.outputVolume !== undefined && now >= service._outVolHoldUntil && service._pendingOutVol < 0 && !setOutVolProc.running) {
                        service.outputVolume = data.outputVolume;
                    }
                    if (data.muted !== undefined) service.muted = data.muted;
                    if (data.micVolume !== undefined && now >= service._micVolHoldUntil && service._pendingMicVol < 0 && !setMicVolProc.running) {
                        service.micVolume = data.micVolume;
                    }
                    if (data.micMuted !== undefined) service.micMuted = data.micMuted;
                    if (data.micActive !== undefined) service.micActive = data.micActive;
                    if (data.btActive !== undefined) service.btActive = data.btActive;
                } catch (e) {}
            }
        }
        onExited: {
            if (service._pendingVolUpdate) {
                service._pendingVolUpdate = false;
                volExec.running = true;
            }
        }
    }

    Process {
        id: devExec
        command: [PathSettings.scriptsDir + "/zenithd-run.sh", "audio-devices", "audio_devices.py"]
        stdout: StdioCollector {
            onStreamFinished: service._applyDevicesJson(text)
        }
        onExited: {
            if (service._pendingDevUpdate) {
                service._pendingDevUpdate = false;
                devExec.running = true;
            }
        }
    }

    IpcHandler {
        target: "zenith:volume"

        function sync(percent: int, isMuted: bool): void {
            let p = Math.max(0, Math.min(150, Math.round(percent)));
            let m = Boolean(isMuted);
            service._outVolHoldUntil = Date.now() + 500;
            service.muted = m;
            service.outputVolume = p;
            service.volumeOsdRequested(m ? 0 : (p / 100));
        }
    }
}
