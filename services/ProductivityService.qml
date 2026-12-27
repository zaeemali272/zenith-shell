import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"

pragma Singleton

Item {
    id: service

    readonly property string storagePath: PathSettings.stateDir + "/productivity.json"
    readonly property string _legacyStoragePath: PathSettings.shellDir + "/productivity.json"
    
    // --- Reactive Properties (Source of Truth for Active Timer) ---
    property int duration: 0
    property int remaining: 0
    property bool running: false
    property bool isBeeping: false
    property string activeMode: "focus"
    property int sessionsCompleted: 0
    property var timers: [{ id: 1, name: "Timer 1", duration: 0, remaining: 0, running: false, isBeeping: false, mode: "focus" }]
    property int activeTimerIndex: 0
    property bool timerPillOpen: false
    readonly property bool anyRunning: {
        for (let i = 0; i < timers.length; i++) {
            if (timers[i].running) return true;
        }
        return false;
    }
    readonly property bool anyBeeping: {
        for (let i = 0; i < timers.length; i++) {
            if (timers[i].isBeeping) return true;
        }
        return false;
    }
    property var tasks: []

    signal refreshData()

    Component.onCompleted: load()

    function load() {
        loadProcess.running = true
    }

    function _syncActive() {
        if (!timers || timers.length === 0) {
            timers = [{ id: 1, name: "Timer 1", duration: 0, remaining: 0, running: false, isBeeping: false, mode: "focus" }];
        }
        if (activeTimerIndex < 0 || activeTimerIndex >= timers.length) {
            activeTimerIndex = 0;
        }
        let t = timers[activeTimerIndex];
        duration = Math.max(0, t.duration || 0);
        remaining = Math.max(0, t.remaining || 0);
        running = !!t.running && remaining > 0;
        isBeeping = !!t.isBeeping;
        activeMode = t.mode || "focus";
    }

    function _commitActive() {
        let copy = timers.slice();
        let cur = copy[activeTimerIndex] || { id: Date.now(), name: "Timer 1" };
        copy[activeTimerIndex] = {
            id: cur.id,
            name: cur.name,
            duration: duration,
            remaining: remaining,
            running: running,
            isBeeping: isBeeping,
            mode: activeMode
        };
        timers = copy;
    }

    function initData(parsed) {
        if (parsed) {
            tasks = parsed.tasks || [];
            sessionsCompleted = Math.max(0, parsed.sessionsCompleted || 0);
            if (Array.isArray(parsed.timers) && parsed.timers.length > 0) {
                timers = parsed.timers.map((t, idx) => ({
                    id: t.id || (idx + 1),
                    name: t.name || ("Timer " + (idx + 1)),
                    duration: Math.max(0, t.duration || 0),
                    remaining: Math.max(0, t.remaining || 0),
                    running: (t.running === true && (t.remaining || 0) > 0),
                    isBeeping: false,
                    mode: t.mode || "focus"
                }));
                activeTimerIndex = Math.max(0, Math.min(timers.length - 1, parsed.activeTimerIndex || 0));
            } else if (parsed.timer) {
                let d = Math.max(0, parsed.timer.duration || 0);
                let r = Math.max(0, parsed.timer.remaining || 0);
                let run = (parsed.timer.running === true && r > 0);
                timers = [{ id: 1, name: "Timer 1", duration: d, remaining: r, running: run, isBeeping: false, mode: "focus" }];
                activeTimerIndex = 0;
            }
        }
        _syncActive();
        isBeeping = false;
        refreshData();
    }

    property bool _pendingSave: false

    function save() {
        if (saveProcess.running) {
            _pendingSave = true;
            return;
        }
        _pendingSave = false;
        _commitActive();
        let data = {
            tasks: tasks,
            sessionsCompleted: sessionsCompleted,
            activeTimerIndex: activeTimerIndex,
            timers: timers,
            timer: {
                duration: duration,
                remaining: remaining,
                running: running
            }
        };
        
        saveProcess.command = ["python3", "-c", "import json, os, sys; p=sys.argv[1]; d=sys.argv[2]; os.makedirs(os.path.dirname(p), exist_ok=True); f=open(p, 'w'); f.write(d); f.close()", storagePath, JSON.stringify(data)];
        saveProcess.running = true;
    }

    // --- Multi-Timer Actions ---
    function addTimer() {
        _commitActive();
        let nextNum = timers.length + 1;
        let copy = timers.slice();
        copy.push({
            id: Date.now(),
            name: "Timer " + nextNum,
            duration: 0,
            remaining: 0,
            running: false,
            isBeeping: false,
            mode: "focus"
        });
        timers = copy;
        activeTimerIndex = timers.length - 1;
        _syncActive();
        save();
    }

    function selectTimer(idx) {
        if (idx < 0 || idx >= timers.length || idx === activeTimerIndex) return;
        _commitActive();
        activeTimerIndex = idx;
        _syncActive();
        save();
    }

    function removeTimer(idx) {
        if (timers.length <= 1 || idx < 0 || idx >= timers.length) return;
        _commitActive();
        let copy = timers.slice();
        copy.splice(idx, 1);
        timers = copy;
        if (activeTimerIndex >= timers.length) {
            activeTimerIndex = timers.length - 1;
        } else if (idx < activeTimerIndex) {
            activeTimerIndex--;
        }
        _syncActive();
        save();
    }

    function setMode(mode, secs) {
        stopBeeping();
        running = false;
        activeMode = mode;
        duration = Math.max(0, secs);
        remaining = duration;
        save();
    }

    // --- Timer Actions ---
    function setDuration(secs) {
        stopBeeping();
        running = false;
        duration = Math.max(0, secs);
        remaining = duration;
        save();
    }

    function adjustDuration(delta) {
        if (running || isBeeping) return;
        
        let next = Math.max(0, duration + delta);
        if (next === duration) return;
        
        duration = next;
        remaining = duration;
        save();
    }

    function toggleTimer() {
        if (isBeeping) {
            dismissAlarm();
            return;
        }
        if (duration <= 0) return;
        
        running = !running;
        if (remaining <= 0) remaining = duration;
        save();
    }

    function resetTimer() {
        running = false;
        remaining = 0;
        duration = 0;
        stopBeeping();
        save();
    }

    function dismissAlarm() {
        stopBeeping();
        running = false;
        remaining = 0;
        duration = 0;
        save();
    }

    function stopBeeping() {
        isBeeping = false;
        let copy = timers.slice();
        for (let i = 0; i < copy.length; i++) {
            if (copy[i].isBeeping) {
                copy[i] = Object.assign({}, copy[i], { isBeeping: false });
            }
        }
        timers = copy;
        beepProcess.running = false;
        shellExec.command = ["pkill", "-f", "ffplay|mpv|paplay|pw-play|canberra-gtk-play"];
        shellExec.running = true;
    }

    // --- Task Management ---
    function addTask(task) {
        tasks.push({ task: task, completed: false, id: Date.now() });
        save();
    }

    function removeTask(id) {
        tasks = tasks.filter(t => t.id !== id);
        save();
    }

    // --- Background Countdown ---
    Timer {
        interval: 1000
        running: service.anyRunning
        repeat: true
        onTriggered: {
            let copy = service.timers.slice();
            let changed = false;
            let shouldSave = false;

            for (let i = 0; i < copy.length; i++) {
                let t = copy[i];
                if (!t.running) continue;
                changed = true;
                if (t.remaining > 1) {
                    let nextRem = t.remaining - 1;
                    copy[i] = Object.assign({}, t, { remaining: nextRem });
                    if (nextRem % 10 === 0) shouldSave = true;
                } else {
                    copy[i] = Object.assign({}, t, { remaining: 0, running: false, isBeeping: true });
                    if ((t.mode || "focus") === "focus") {
                        service.sessionsCompleted++;
                    }
                    shouldSave = true;
                }
            }

            if (changed) {
                service.timers = copy;
                service._syncActive();
                if (shouldSave) service.save();
            }
        }
    }

    // --- Sound Loop ---
    Timer {
        id: alarmLoop
        interval: 2000
        running: service.anyBeeping
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            beepProcess.running = false;
            beepProcess.running = true;
        }
    }

    // Priority sound player: ffplay -> mpv -> paplay -> pw-play / canberra
    Process { 
        id: beepProcess
        command: ["sh", "-c", 
            "SOUND_FILE='/run/current-system/sw/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga'; " +
            "[ ! -f \"$SOUND_FILE\" ] && SOUND_FILE='/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga'; " +
            "ffplay -nodisp -autoexit \"$SOUND_FILE\" 2>/dev/null || " +
            "mpv --no-video --no-terminal \"$SOUND_FILE\" 2>/dev/null || " +
            "paplay \"$SOUND_FILE\" 2>/dev/null || " +
            "pw-play \"$SOUND_FILE\" 2>/dev/null || " +
            "canberra-gtk-play -i alarm-clock-elapsed 2>/dev/null"
        ] 
    }
    Process { id: shellExec }

    Process { 
        id: loadProcess; 
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null || cat \"$2\"", "_", service.storagePath, service._legacyStoragePath]
        stdout: StdioCollector {
            onStreamFinished: {
                try { 
                    let parsed = JSON.parse(text);
                    initData(parsed);
                } catch(e) {
                    initData(null);
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) initData(null);
        }
    }
    Process {
        id: saveProcess
        onExited: {
            if (service._pendingSave) {
                service.save();
            }
        }
    }
}
