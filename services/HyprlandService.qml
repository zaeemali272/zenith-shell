import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

pragma Singleton

Item {
    id: root

    property int _trigger: 0
    property bool hasLuaRuntime: false

    Process {
        id: luaProbe
        running: true
        command: ["sh", "-c", "hyprctl eval 'if type(hl) ~= \"table\" then error() end' >/dev/null 2>&1 && echo 1 || echo 0"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.hasLuaRuntime = String(text || "").trim() === "1";
            }
        }
    }

    function dispatchSmart(luaExpr, stdCmd) {
        if (hasLuaRuntime) Hyprland.dispatch(luaExpr);
        else Hyprland.dispatch(stdCmd);
    }

    function setDpms(on) {
        let state = on ? "on" : "off";
        let cond = on ? "not m.dpms_status" : "m.dpms_status";
        let luaExpr = 'function() for _, m in ipairs(hl.get_monitors()) do if ' + cond + ' then hl.dispatch(hl.dsp.dpms("' + state + '")) return end end end';
        dispatchSmart(luaExpr, 'dpms ' + state);
    }

    function focusWorkspace(ws) {
        let s = String(ws);
        dispatchSmart('hl.dsp.focus({ workspace = "' + s + '" })', 'workspace ' + s);
    }

    function focusWindow(addr) {
        let norm = String(addr).startsWith("0x") ? String(addr) : ("0x" + String(addr));
        dispatchSmart('hl.dsp.focus({ window = "address:' + norm + '" })', 'focuswindow address:' + norm);
    }

    function toggleFloating(addr) {
        if (addr) {
            let norm = String(addr).startsWith("0x") ? String(addr) : ("0x" + String(addr));
            dispatchSmart('hl.dsp.window.float({ window = "address:' + norm + '" })', 'togglefloating address:' + norm);
        } else {
            dispatchSmart('hl.dsp.window.float()', 'togglefloating');
        }
    }

    function togglePin(addr) {
        if (addr) {
            let norm = String(addr).startsWith("0x") ? String(addr) : ("0x" + String(addr));
            dispatchSmart('hl.dsp.window.pin({ window = "address:' + norm + '" })', 'pin address:' + norm);
        } else {
            dispatchSmart('hl.dsp.window.pin()', 'pin');
        }
    }

    function closeWindow(addr) {
        if (addr) {
            let norm = String(addr).startsWith("0x") ? String(addr) : ("0x" + String(addr));
            dispatchSmart('hl.dsp.window.close({ window = "address:' + norm + '" })', 'closewindow address:' + norm);
        } else {
            dispatchSmart('hl.dsp.window.close()', 'killactive');
        }
    }

    function moveToWorkspace(ws, addr, silent) {
        let norm = String(addr).startsWith("0x") ? String(addr) : ("0x" + String(addr));
        let isSilent = (silent === undefined) ? true : !!silent;
        let luaArg = '{ workspace = "' + ws + '", window = "address:' + norm + '", silent = ' + (isSilent ? "true" : "false") + ' }';
        let stdCmd = (isSilent ? 'movetoworkspacesilent ' : 'movetoworkspace ') + ws + ',address:' + norm;
        dispatchSmart('hl.dsp.window.move(' + luaArg + ')', stdCmd);
    }

    function execCmd(cmd) {
        let escaped = String(cmd).replace(/\\/g, "\\\\").replace(/"/g, '\\"');
        dispatchSmart('hl.dsp.exec_cmd("' + escaped + '")', 'exec ' + cmd);
    }

    Timer {
        id: debounceTimer
        interval: 25
        repeat: false
        onTriggered: root._trigger++
    }

    function trigger() {
        if (!debounceTimer.running) {
            debounceTimer.restart();
        }
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() { root.trigger(); }
        function onRawEvent(event) {
            if (event.name === "activewindow" || event.name === "fullscreen") {
                root.trigger();
            }
        }
    }

    // Robust fullscreen detection
    readonly property bool isFullscreen: {
        _trigger; // Force re-evaluation on compositor events
        
        // 1. Track active window's direct fullscreen state
        const win = Hyprland.activeWindow;
        if (win && win.fullscreen) return true;

        // 2. Check workspaces for fullscreen flag
        // We look at all workspaces and see if the one that is currently active 
        // on its monitor has a fullscreen window.
        const workspaces = Hyprland.workspaces.values;
        for (let i = 0; i < workspaces.length; i++) {
            const ws = workspaces[i];
            if (ws && ws.hasFullscreen) {
                // Check if this workspace is the active one on its monitor
                const mon = ws.monitor;
                if (mon && mon.activeWorkspace === ws) {
                    return true;
                }
            }
        }
        
        // 3. Size-based fallback for apps that don't report fullscreen flags
        if (win) {
            const mon = Hyprland.monitorFor(win.monitor);
            if (mon && mon.width > 0 && mon.height > 0) {
                // Check if window fills the monitor (with a small 15px margin)
                const isFullSize = Math.abs(win.width - mon.width) < 15 && 
                                   Math.abs(win.height - mon.height) < 15;
                if (isFullSize) return true;
            }
        }

        return false;
    }

    // Optional debug log
    /*
    onIsFullscreenChanged: {
    }
    */
}
