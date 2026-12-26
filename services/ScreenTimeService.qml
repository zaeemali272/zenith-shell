// services/ScreenTimeService.qml
// Tracks active screen time for the current day, per-app active focus time,
// current unlocked session, and system uptime (/proc/uptime).
// Pauses automatically while locked or asleep.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../Settings"

pragma Singleton

Item {
    id: root

    readonly property string storagePath: PathSettings.stateDir + "/screen_time.json"
    readonly property int dailyGoalSeconds: 24 * 3600 // 24h day reference

    property bool windowOpen: false
    property string currentDate: _todayKey()
    property string currentBootId: ""
    property string savedBootId: ""
    property bool _stateLoaded: false
    property int todaySeconds: 0
    property int sessionSeconds: 0
    property int uptimeSeconds: 0
    property var appUsageMap: ({}) // { appKey: { name, appId, seconds } }
    property var appBreakdown: []  // sorted array of { key, name, appId, seconds, formatted, ratio }
    property int totalAppSeconds: 0
    property double _lastTickMs: Date.now()
    property int _unsavedTicks: 0

    readonly property double dailyProgress: Math.max(0, Math.min(1, todaySeconds / dailyGoalSeconds))
    readonly property string todayFormatted: formatDuration(todaySeconds)
    readonly property string remaining24hFormatted: formatDuration(Math.max(0, dailyGoalSeconds - todaySeconds))
    readonly property string sessionFormatted: formatDuration(sessionSeconds)
    readonly property string uptimeFormatted: formatDuration(uptimeSeconds)

    function _todayKey() {
        let d = new Date();
        let y = d.getFullYear();
        let m = String(d.getMonth() + 1).padStart(2, "0");
        let day = String(d.getDate()).padStart(2, "0");
        return y + "-" + m + "-" + day;
    }

    function _secondsSinceMidnight() {
        let d = new Date();
        return d.getHours() * 3600 + d.getMinutes() * 60 + d.getSeconds();
    }

    function formatDuration(totalSec) {
        let s = Math.max(0, Math.floor(totalSec || 0));
        if (s < 60) return s + "s";
        let h = Math.floor(s / 3600);
        let m = Math.floor((s % 3600) / 60);
        if (h > 0) return h + "h " + m + "m";
        return m + "m";
    }

    function _prettyAppName(rawId) {
        if (!rawId) return "Desktop";
        let s = String(rawId).trim();
        let low = s.toLowerCase();
        if (low.indexOf("brave") !== -1) return "Brave";
        if (low === "zen") return "Zen Browser";
        if (low === "kitty") return "Kitty";
        // Handle reverse-DNS appIds like org.mozilla.firefox or com.obsproject.Studio
        if (s.indexOf(".") !== -1) {
            let parts = s.split(".");
            s = parts[parts.length - 1] || s;
        }
        s = s.replace(/[-_]+/g, " ");
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    function _activeAppInfo() {
        let tl = Hyprland.activeToplevel;
        if (!tl) return null;
        let ipc = tl.lastIpcObject || null;
        let rawClass = (ipc && (ipc.initialClass || ipc.class))
            || (tl.wayland && tl.wayland.appId)
            || tl.appId
            || "";
        rawClass = String(rawClass).trim();
        if (rawClass === "") return null;
        return {
            key: rawClass.toLowerCase(),
            appId: rawClass,
            name: _prettyAppName(rawClass)
        };
    }

    function rebuildBreakdown() {
        let list = [];
        let total = 0;
        let keys = Object.keys(appUsageMap || {});
        for (let i = 0; i < keys.length; i++) {
            let k = keys[i];
            let entry = appUsageMap[k];
            if (!entry || !entry.seconds || entry.seconds <= 0) continue;
            total += entry.seconds;
            list.push({
                key: k,
                name: entry.name || _prettyAppName(k),
                appId: entry.appId || k,
                seconds: entry.seconds,
                formatted: formatDuration(entry.seconds)
            });
        }
        list.sort((a, b) => b.seconds - a.seconds);
        let maxSec = list.length > 0 ? list[0].seconds : 1;
        for (let i = 0; i < list.length; i++) {
            list[i].ratio = Math.max(0.04, Math.min(1, list[i].seconds / maxSec));
            list[i].share = total > 0 ? Math.round((list[i].seconds / total) * 100) : 0;
        }
        totalAppSeconds = total;
        appBreakdown = list;
    }

    function _maybeSeedFromBoot() {
        if (!_stateLoaded || currentBootId === "" || uptimeSeconds <= 0) return;
        if (savedBootId !== currentBootId) {
            let todayUptime = Math.min(uptimeSeconds, _secondsSinceMidnight());
            if (todayUptime > todaySeconds) {
                todaySeconds = todayUptime;
            }
            if (sessionSeconds === 0) {
                sessionSeconds = todayUptime;
            }
            savedBootId = currentBootId;
            saveNow();
        }
    }

    function saveNow() {
        let payload = JSON.stringify({
            date: root.currentDate,
            seconds: root.todaySeconds,
            bootId: root.savedBootId || root.currentBootId,
            apps: root.appUsageMap
        });
        saveProc.running = false;
        saveProc.command = [
            "sh", "-c",
            "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"",
            "_", root.storagePath, payload
        ];
        saveProc.running = true;
        _unsavedTicks = 0;
    }

    function refreshUptime() {
        uptimeFile.reload();
    }

    FileView {
        id: stateFile
        path: root.storagePath
        printErrors: false
        onLoaded: {
            try {
                let parsed = JSON.parse(text());
                if (parsed && parsed.date === root.currentDate && typeof parsed.seconds === "number") {
                    root.todaySeconds = Math.max(0, Math.floor(parsed.seconds));
                    root.savedBootId = parsed.bootId ? String(parsed.bootId) : "";
                    if (parsed.apps && typeof parsed.apps === "object") {
                        root.appUsageMap = parsed.apps;
                        root.rebuildBreakdown();
                    }
                }
            } catch (e) {}
            root._stateLoaded = true;
            root._maybeSeedFromBoot();
        }
        onLoadFailed: {
            root._stateLoaded = true;
            root._maybeSeedFromBoot();
        }
    }

    FileView {
        id: bootIdFile
        path: "/proc/sys/kernel/random/boot_id"
        printErrors: false
        onLoaded: {
            root.currentBootId = (text() || "").trim();
            root._maybeSeedFromBoot();
        }
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        printErrors: false
        onLoaded: {
            let raw = (text() || "").trim();
            let first = raw.split(/\s+/)[0];
            let secs = parseFloat(first);
            if (!isNaN(secs) && secs >= 0) {
                root.uptimeSeconds = Math.floor(secs);
                root._maybeSeedFromBoot();
            }
        }
    }

    Process { id: saveProc }

    Connections {
        target: LockService
        function onLockedChanged() {
            if (LockService.locked) {
                root.windowOpen = false;
                root.saveNow();
                root.refreshUptime();
            } else {
                root.sessionSeconds = 0;
                root._lastTickMs = Date.now();
            }
        }
    }

    Timer {
        id: tickTimer
        interval: root.windowOpen ? 1000 : 15000
        repeat: true
        running: !LockService.locked
        onTriggered: {
            let now = Date.now();
            let today = root._todayKey();
            if (today !== root.currentDate) {
                root.currentDate = today;
                root.todaySeconds = 0;
                root.sessionSeconds = 0;
                root.appUsageMap = ({});
                root.rebuildBreakdown();
                root._unsavedTicks = 0;
            }

            // Ignore long gaps caused by system suspend/sleep
            let deltaSec = Math.round((now - root._lastTickMs) / 1000);
            let step = (deltaSec >= 1 && deltaSec <= 60) ? deltaSec : Math.round(tickTimer.interval / 1000);
            root._lastTickMs = now;

            root.todaySeconds += step;
            root.sessionSeconds += step;
            root._unsavedTicks += step;

            // Track active focused app
            let app = root._activeAppInfo();
            if (app) {
                let map = root.appUsageMap;
                let cur = map[app.key] || { name: app.name, appId: app.appId, seconds: 0 };
                cur.seconds = (cur.seconds || 0) + step;
                cur.name = app.name;
                cur.appId = app.appId;
                map[app.key] = cur;
                root.appUsageMap = map;
                root.rebuildBreakdown();
            }

            if (root._unsavedTicks >= 30) {
                root.saveNow();
            }
        }
    }

    Timer {
        id: uptimeTimer
        interval: root.windowOpen ? 15000 : 60000
        repeat: true
        running: true
        onTriggered: root.refreshUptime()
    }

    Component.onCompleted: refreshUptime()
}
