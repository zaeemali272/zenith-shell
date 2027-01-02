pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"

// Persistent stdin/stdout client for `zenithd serve`.
// Eliminates per-poll fork/exec overhead for fast queries across every distro
// where `zenithd` is built; falls back seamlessly when unavailable.
Item {
    id: root

    property bool available: false
    property bool ready: false
    property int _nextId: 1
    property var _pending: ({})
    property int _restartAttempts: 0
    readonly property int _maxRestartAttempts: 5

    readonly property string _launchCmd: {
        let rootDir = Quickshell.env("ZENITH_ROOT") || (Quickshell.env("HOME") + "/.config/quickshell");
        return "BIN='" + rootDir.replace(/'/g, "'\\''") + "/zenithd/target/release/zenithd'; " +
               "if [ -x \"$BIN\" ] && \"$BIN\" --help 2>/dev/null | grep -qE '(^|[[:space:]])serve([[:space:]]|$)'; then exec \"$BIN\" serve; fi; " +
               "if command -v zenithd >/dev/null 2>&1 && zenithd --help 2>/dev/null | grep -qE '(^|[[:space:]])serve([[:space:]]|$)'; then exec zenithd serve; fi; " +
               "exit 127";
    }

    // Send a command over the persistent pipe.
    // Returns true if queued onto the daemon; false means caller should use fallback Process.
    function request(cmd, callback) {
        if (!ready || !serveProc.running) {
            return false;
        }
        let id = String(_nextId++);
        _pending[id] = {
            cb: callback,
            ts: Date.now()
        };
        try {
            serveProc.write(id + "\t" + cmd + "\n");
            return true;
        } catch (e) {
            delete _pending[id];
            return false;
        }
    }

    function _flushPending(errMsg) {
        let keys = Object.keys(_pending);
        if (keys.length === 0) return;
        let snapshot = _pending;
        _pending = ({});
        for (let i = 0; i < keys.length; i++) {
            let entry = snapshot[keys[i]];
            if (entry && typeof entry.cb === "function") {
                try { entry.cb(false, errMsg || ""); } catch (e) {}
            }
        }
    }

    function _sendPing() {
        if (!serveProc.running) return;
        let id = String(_nextId++);
        _pending[id] = {
            ts: Date.now(),
            cb: function(ok, payload) {
                if (ok) {
                    root.available = true;
                    root.ready = true;
                    root._restartAttempts = 0;
                }
            }
        };
        try {
            serveProc.write(id + "\tping\n");
        } catch (e) {
            delete _pending[id];
        }
    }

    Process {
        id: serveProc
        stdinEnabled: true
        command: ["sh", "-c", root._launchCmd]
        running: true

        onRunningChanged: {
            if (running) {
                // Give stdout pipe a tick to attach before handshake ping.
                pingTimer.restart();
            }
        }

        stdout: SplitParser {
            onRead: (line) => {
                if (!line) return;
                let tab = line.indexOf("\t");
                if (tab <= 0) return;
                let id = line.slice(0, tab);
                let payload = line.slice(tab + 1);
                let entry = root._pending[id];
                if (!entry) return;
                delete root._pending[id];
                if (typeof entry.cb === "function") {
                    try { entry.cb(true, payload); } catch (e) {}
                }
            }
        }

        onExited: (code) => {
            root.ready = false;
            root._flushPending("");
            if (code === 127) {
                // Binary missing or lacks `serve` subcommand; stay in fallback mode cleanly.
                root.available = false;
                return;
            }
            if (root._restartAttempts < root._maxRestartAttempts) {
                root._restartAttempts++;
                restartTimer.interval = Math.min(10000, 1000 * root._restartAttempts);
                restartTimer.restart();
            } else {
                root.available = false;
            }
        }
    }

    Timer {
        id: pingTimer
        interval: 80
        repeat: false
        onTriggered: root._sendPing()
    }

    Timer {
        id: restartTimer
        repeat: false
        onTriggered: serveProc.running = true
    }

    // Reap stalled requests (>6s) so callers fall back instead of hanging.
    Timer {
        id: watchdogTimer
        interval: 2000
        repeat: true
        running: root.ready
        onTriggered: {
            let now = Date.now();
            let keys = Object.keys(root._pending);
            for (let i = 0; i < keys.length; i++) {
                let k = keys[i];
                let entry = root._pending[k];
                if (entry && (now - entry.ts) > 6000) {
                    delete root._pending[k];
                    if (typeof entry.cb === "function") {
                        try { entry.cb(false, ""); } catch (e) {}
                    }
                }
            }
        }
    }
}
