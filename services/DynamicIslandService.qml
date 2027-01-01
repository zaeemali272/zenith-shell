import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"
import "../windows"

pragma Singleton

QtObject {
    id: root

    property string activeMode: "" // "", "launcher", "clipboard", "emoji"
    readonly property bool active: activeMode !== ""
    property bool suppressBarAnim: false
    property Timer _suppressReset: Timer {
        interval: 50
        repeat: false
        onTriggered: root.suppressBarAnim = false
    }
    property string query: ""
    property int selectedIndex: 0
    property string selectedCategory: "All"
    property bool deleteFocused: false

    // --- LAUNCHER DATA ---
    readonly property string storagePath: PathSettings.stateDir + "/app_usage.json"
    readonly property string _legacyStoragePath: PathSettings.shellDir + "/app_usage.json"
    property var usageMap: ({})
    property var allAppsCache: []
    property var topAppsCache: []
    property var displayedApps: []

    // --- CLIPBOARD DATA ---
    property var rawClipHistory: []
    property var displayedClips: []

    // --- EMOJI DATA ---
    property var allEmojisCache: []
    property var displayedEmojis: []
    readonly property string jsonPath: (Quickshell.env("ZENITH_ROOT") || (Quickshell.env("HOME") + "/.config/quickshell")) + "/assets/emojis.json"
    readonly property string desktopAppsRunnerPath: (Quickshell.env("ZENITH_ROOT") || (Quickshell.env("HOME") + "/.config/quickshell")) + "/scripts/zenithd-run.sh"
    readonly property var emojiCategories: ["All", "Smileys", "People", "Animals", "Food", "Activities", "Travel", "Objects", "Symbols", "Flags"]
    readonly property var launcherCategories: ["All", "Apps", "Actions"]
    property string launcherCategory: "All"
    property bool launcherGridView: false

    readonly property var systemActions: [
        { id: "act_settings", name: "Zenith Settings", genericName: "Configure Zenith shell, bar, and theme", glyph: "󰒓", keywords: "settings config preferences zenith", actionId: "settings_general" },
        { id: "act_bar", name: "Bar & Layout Settings", genericName: "Switch Default, Combined, or Vertical rail", glyph: "󰇄", keywords: "bar layout vertical combined caelestia end4", actionId: "settings_bar" },
        { id: "act_appearance", name: "Appearance & Theme", genericName: "Colors, glassmorphism, icons, and fonts", glyph: "󰏘", keywords: "appearance colors font icons", actionId: "settings_appearance" },
        { id: "act_wallpaper", name: "Wallpaper Picker", genericName: "Browse and apply desktop wallpapers", glyph: "󰸉", keywords: "wallpaper background image", actionId: "wallpaper" },
        { id: "act_night", name: "Theme: Night Mode", genericName: "Switch to dark appearance", glyph: "󰖔", keywords: "dark night theme mode", actionId: "theme_night" },
        { id: "act_day", name: "Theme: Day (Liquid Glass)", genericName: "Switch to bright frosted glass appearance", glyph: "󰖙", keywords: "light day glass theme mode", actionId: "theme_day" },
        { id: "act_wall_theme", name: "Theme: Match Wallpaper", genericName: "Auto-adapt light/dark mode to wallpaper", glyph: "󰔎", keywords: "wallpaper dynamic auto theme", actionId: "theme_wall" },
        { id: "act_wifi", name: "Wi-Fi & Network", genericName: "Manage wireless connections", glyph: "󰤨", keywords: "wifi network internet", actionId: "qs_network" },
        { id: "act_bt", name: "Bluetooth Devices", genericName: "Pair and connect Bluetooth devices", glyph: "󰂯", keywords: "bluetooth bt audio", actionId: "qs_bluetooth" },
        { id: "act_vol", name: "Sound & Volume", genericName: "Adjust output devices and app volumes", glyph: "󰕾", keywords: "sound volume audio mixer", actionId: "qs_volume" },
        { id: "act_timer_pill", name: "Timer Pill", genericName: "Toggle floating Timer Pill with ambient sound & DND", glyph: "󰔟", keywords: "timer pill focus pomodoro ambient dnd", actionId: "timer_pill" },
        { id: "act_notes", name: "Quick Notes", genericName: "Open scratchpad notes in Control Center", glyph: "󱞁", keywords: "notes scratchpad memo text", actionId: "notes" },
        { id: "act_lock", name: "Lock Screen", genericName: "Lock the current Wayland session", glyph: "󰌾", keywords: "lock screen security", actionId: "lock" },
        { id: "act_suspend", name: "Suspend System", genericName: "Put the computer to sleep", glyph: "󰤄", keywords: "sleep suspend power", actionId: "suspend" },
        { id: "act_reboot", name: "Reboot System", genericName: "Restart the computer", glyph: "󰜉", keywords: "reboot restart power", actionId: "reboot" },
        { id: "act_poweroff", name: "Power Off", genericName: "Shut down the computer", glyph: "󰐥", keywords: "shutdown poweroff halt", actionId: "poweroff" }
    ]
    property var diskAppsCache: []
    property real _lastDiskScanMs: 0

    // --- HELPER PROCESSES ---
    property var shellProc: Process { id: execProc }
    property string _pendingActionId: ""
    property var _actionTimer: Timer {
        interval: 60
        repeat: false
        onTriggered: {
            let act = root._pendingActionId;
            root._pendingActionId = "";
            if (act !== "") root.executeAction(act);
        }
    }

    function refreshAppsFromDisk(force) {
        let now = Date.now();
        if (!force && (now - _lastDiskScanMs) < 1500) return;
        _lastDiskScanMs = now;
        desktopScanProc.running = false;
        desktopScanProc.running = true;
    }

    property var desktopScanProc: Process {
        command: [root.desktopAppsRunnerPath, "desktop-apps", "desktop_apps.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let parsed = JSON.parse(this.text || "[]");
                    if (Array.isArray(parsed)) {
                        root.diskAppsCache = parsed;
                        root.rebuildAppCache();
                    }
                } catch (e) {}
            }
        }
    }

    property var desktopWatchProc: Process {
        command: [root.desktopAppsRunnerPath, "desktop-apps", "desktop_apps.py", "--watch"]
        running: root.activeMode === "launcher"
        stdout: SplitParser {
            onRead: line => {
                if ((line || "").trim() === "changed") {
                    root.refreshAppsFromDisk(true);
                }
            }
        }
    }

    // Desktop entries connection
    property var appConn: Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { root.rebuildAppCache(); }
        function onRowsInserted() { root.rebuildAppCache(); }
        function onRowsRemoved() { root.rebuildAppCache(); }
        function onModelReset() { root.rebuildAppCache(); }
    }

    // App usage file reader (zero fork, instant sync)
    property FileView usageFile: FileView {
        path: root.storagePath
        printErrors: false
        onLoaded: {
            try {
                root.usageMap = JSON.parse(text()) || {};
            } catch(e) {
                root.usageMap = {};
            }
            root.updateTopAppsCache();
            if (root.activeMode === "launcher") root.rebuildFiltered();
        }
        onLoadFailed: {
            legacyUsageFile.path = root._legacyStoragePath;
        }
    }

    property FileView legacyUsageFile: FileView {
        printErrors: false
        onLoaded: {
            try {
                root.usageMap = JSON.parse(text()) || {};
            } catch(e) {
                root.usageMap = {};
            }
            root.updateTopAppsCache();
            if (root.activeMode === "launcher") root.rebuildFiltered();
        }
    }

    // App usage saver
    property var saveUsageProc: Process { id: saveUsage }

    // Cliphist loader
    property var loadClipProc: Process {
        id: loadClip
        command: ["sh", "-c", "cliphist list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.parseCliphistOutput(text);
            }
        }
    }

    // Cliphist deleter
    property var deleteClipProc: Process {
        id: deleteClip
        onExited: (exitCode) => {
            root.loadClipHistory();
        }
    }

    // Emoji loader
    property var loadEmojiProc: Process {
        id: loadEmoji
        command: ["cat", root.jsonPath]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let parsed = JSON.parse(text) || [];
                    root.buildEmojiCache(parsed);
                } catch(e) {
                    root.allEmojisCache = [];
                    root.rebuildFiltered();
                }
            }
        }
    }

    Component.onCompleted: {
        rebuildAppCache();
        refreshAppsFromDisk(true);
    }

    // --- CONTROLS ---

    function open(mode) {
        let validMode = mode || "launcher";
        if (validMode !== "launcher" && validMode !== "clipboard" && validMode !== "emoji") {
            validMode = "launcher";
        }
        
        CenterState.close();
        QuickSettingsService.close();

        query = "";
        selectedIndex = 0;
        selectedCategory = "All";
        deleteFocused = false;
        suppressBarAnim = true;
        _suppressReset.restart();
        activeMode = validMode;

        if (validMode === "launcher") {
            refreshAppsFromDisk(false);
            if (allAppsCache.length === 0) rebuildAppCache();
            else if (displayedApps.length === 0 || query !== "") rebuildFiltered();
        } else if (validMode === "clipboard") {
            loadClipHistory();
        } else if (validMode === "emoji") {
            if (allEmojisCache.length === 0) {
                loadEmoji.running = false;
                loadEmoji.running = true;
            } else {
                rebuildFiltered();
            }
        }
    }

    function close() {
        suppressBarAnim = true;
        _suppressReset.restart();
        activeMode = "";
        query = "";
        selectedIndex = 0;
        deleteFocused = false;
        launcherCategory = "All";
        launcherGridView = false;
    }

    function toggle(mode) {
        if (activeMode === mode || (mode === "" && active)) {
            close();
        } else {
            open(mode);
        }
    }

    function setMode(mode) {
        if (activeMode === mode) return;
        query = "";
        selectedIndex = 0;
        deleteFocused = false;
        activeMode = mode;
        if (mode === "clipboard" && rawClipHistory.length === 0) {
            loadClipHistory();
        } else if (mode === "emoji" && allEmojisCache.length === 0) {
            loadEmoji.running = false;
            loadEmoji.running = true;
        } else {
            rebuildFiltered();
        }
    }

    function cycleMode() {
        if (activeMode === "launcher") setMode("clipboard");
        else if (activeMode === "clipboard") setMode("emoji");
        else setMode("launcher");
    }

    function setCategory(cat) {
        selectedCategory = cat;
        selectedIndex = 0;
        rebuildFiltered();
    }

    // --- REBUILD FILTERED RESULTS ---

    function rebuildFiltered() {
        selectedIndex = 0;
        if (activeMode === "launcher") rebuildLauncherFiltered();
        else if (activeMode === "clipboard") rebuildClipboardFiltered();
        else if (activeMode === "emoji") rebuildEmojiFiltered();
    }

    // --- LAUNCHER LOGIC ---

    function updateTopAppsCache() {
        let topApps = [];
        for (let i = 0; i < allAppsCache.length; i++) {
            let app = allAppsCache[i];
            let usage = usageMap[app.id] || 0;
            topApps.push({
                isMath: false,
                entry: app.entry,
                id: app.id,
                name: app.name,
                nameLower: app.nameLower,
                icon: app.icon,
                genericName: usage > 0 ? "Frequently Used" : (app.genericName || app.comment || "Application"),
                comment: app.comment,
                usage: usage
            });
        }
        topApps.sort((a, b) => {
            if (b.usage !== a.usage) return b.usage - a.usage;
            let an = a.nameLower;
            let bn = b.nameLower;
            return an < bn ? -1 : (an > bn ? 1 : 0);
        });
        topAppsCache = topApps.slice(0, 5);
        if (query === "") displayedApps = topAppsCache;

        // Pre-warm icon lookup cache for top apps so launcher opens with 0ms delay
        for (let j = 0; j < topAppsCache.length; j++) {
            let appItem = topAppsCache[j];
            IconsFetcher.getValidIcon(appItem.name, appItem.id, appItem.icon);
        }
    }

    function rebuildAppCache() {
        let rawApps = DesktopEntries.applications.values || [];
        let entryById = ({});
        for (let i = 0; i < rawApps.length; i++) {
            let entry = rawApps[i];
            if (!entry || !entry.id) continue;
            let key = entry.id.toLowerCase();
            entryById[key] = entry;
            entryById[key.replace(/\.desktop$/i, "")] = entry;
        }

        let cache = [];
        if (diskAppsCache && diskAppsCache.length > 0) {
            for (let i = 0; i < diskAppsCache.length; i++) {
                let d = diskAppsCache[i];
                if (!d || !d.name) continue;
                let appId = d.id || "";
                let idLower = appId.toLowerCase();
                let name = d.name || "";
                let genericName = d.genericName || "";
                let comment = d.comment || "";
                let categories = d.categories || "";
                let entry = entryById[idLower] || entryById[(d.desktopId || "").toLowerCase()] || null;

                cache.push({
                    entry: entry,
                    id: appId,
                    desktopId: d.desktopId || (appId + ".desktop"),
                    execCmd: d.exec || "",
                    idLower: idLower,
                    name: name,
                    nameLower: name.toLowerCase(),
                    icon: d.icon || (entry ? (entry.icon || "") : ""),
                    genericName: genericName,
                    comment: comment,
                    searchKey: (name + " " + appId + " " + genericName + " " + comment + " " + categories).toLowerCase()
                });
            }
        } else {
            for (let i = 0; i < rawApps.length; i++) {
                let entry = rawApps[i];
                if (!entry || !entry.name || entry.noDisplay) continue;

                let name = entry.name || "";
                let appId = entry.id || "";
                let genericName = entry.genericName || "";
                let comment = entry.comment || "";
                let categories = entry.categories || "";

                cache.push({
                    entry: entry,
                    id: appId,
                    desktopId: appId.endsWith(".desktop") ? appId : (appId + ".desktop"),
                    execCmd: "",
                    idLower: appId.toLowerCase(),
                    name: name,
                    nameLower: name.toLowerCase(),
                    icon: entry.icon || "",
                    genericName: genericName,
                    comment: comment,
                    searchKey: (name + " " + appId + " " + genericName + " " + comment + " " + categories).toLowerCase()
                });
            }
        }

        allAppsCache = cache;
        updateTopAppsCache();
        if (activeMode === "launcher") rebuildLauncherFiltered();
    }

    function evalMath(expr) {
        if (!expr) return null;
        let clean = expr.trim();
        if (!/^[\d\s\+\-\*\/\%\(\)\.\^]+$/.test(clean)) return null;
        if (!/[\+\-\*\/\%\^]/.test(clean)) return null;
        if (/[\+\-\*\/\%\^\(]$/.test(clean)) return null;

        try {
            clean = clean.replace(/\^/g, '**');
            let openParen = (clean.match(/\(/g) || []).length;
            let closeParen = (clean.match(/\)/g) || []).length;
            if (openParen !== closeParen) return null;
            if (/[\+\-\*\/\%]{3,}/.test(clean)) return null;

            let val = Function('"use strict"; return (' + clean + ')')();
            if (typeof val === "number" && !isNaN(val) && isFinite(val)) {
                let formatted = Number.isInteger(val) ? val.toString() : val.toFixed(4).replace(/\.?0+$/, '');
                return formatted;
            }
        } catch(e) {}
        return null;
    }

    function setLauncherCategory(cat) {
        launcherCategory = cat;
        selectedIndex = 0;
        if (activeMode === "launcher") rebuildLauncherFiltered();
    }

    function fuzzySubseqScore(text, pat) {
        if (!text || !pat || pat.length < 2) return 0;
        let ti = 0, pi = 0, consecutive = 0, bonus = 0;
        while (ti < text.length && pi < pat.length) {
            if (text[ti] === pat[pi]) {
                consecutive++;
                bonus += consecutive * 12;
                if (ti === 0 || text[ti - 1] === " " || text[ti - 1] === "-" || text[ti - 1] === "_") {
                    bonus += 25;
                }
                pi++;
            } else {
                consecutive = 0;
            }
            ti++;
        }
        return pi === pat.length ? (120 + bonus - (text.length - pat.length)) : 0;
    }

    function rebuildLauncherFiltered() {
        let raw = query.trim();
        let q = raw.toLowerCase();
        let isActionPrefix = q.startsWith(">");
        let actionQuery = isActionPrefix ? q.slice(1).trim() : q;

        // Empty query: show Actions if Actions tab selected, all apps for Apps tab, otherwise top apps
        if (q === "") {
            if (launcherCategory === "Actions") {
                displayedApps = systemActions.map(a => ({
                    isAction: true,
                    actionId: a.actionId,
                    glyph: a.glyph,
                    name: a.name,
                    genericName: a.genericName,
                    badge: "ACTION",
                    id: a.id
                }));
            } else if (launcherCategory === "Apps") {
                displayedApps = allAppsCache.slice().sort((a, b) => {
                    let an = a.nameLower || "";
                    let bn = b.nameLower || "";
                    return an < bn ? -1 : (an > bn ? 1 : 0);
                });
            } else {
                displayedApps = topAppsCache;
            }
            return;
        }

        let results = [];

        // 1. Direct URL or Web Search prefixes (? query, g:query, yt:query, gh:query, nix:query)
        let webMatch = null;
        if (/^https?:\/\/\S+/i.test(raw)) {
            webMatch = { title: "Open URL: " + raw, sub: "Open link in default browser", url: raw, badge: "URL" };
        } else if (q.startsWith("?")) {
            let term = raw.slice(1).trim();
            if (term) webMatch = { title: "Search Google for \"" + term + "\"", sub: "Open search in default browser", url: "https://www.google.com/search?q=" + encodeURIComponent(term), badge: "GOOGLE" };
        } else if (q.startsWith("g:")) {
            let term = raw.slice(2).trim();
            if (term) webMatch = { title: "Search Google for \"" + term + "\"", sub: "Open search in default browser", url: "https://www.google.com/search?q=" + encodeURIComponent(term), badge: "GOOGLE" };
        } else if (q.startsWith("yt:")) {
            let term = raw.slice(3).trim();
            if (term) webMatch = { title: "Search YouTube for \"" + term + "\"", sub: "Open video search in browser", url: "https://www.youtube.com/results?search_query=" + encodeURIComponent(term), badge: "YOUTUBE" };
        } else if (q.startsWith("gh:")) {
            let term = raw.slice(3).trim();
            if (term) webMatch = { title: "Search GitHub for \"" + term + "\"", sub: "Find repositories on GitHub", url: "https://github.com/search?q=" + encodeURIComponent(term), badge: "GITHUB" };
        } else if (q.startsWith("nix:")) {
            let term = raw.slice(4).trim();
            if (term) webMatch = { title: "Search NixOS Packages for \"" + term + "\"", sub: "Browse nixpkgs on search.nixos.org", url: "https://search.nixos.org/packages?query=" + encodeURIComponent(term), badge: "NIXPKGS" };
        }

        if (webMatch) {
            results.push({
                isWeb: true,
                url: webMatch.url,
                name: webMatch.title,
                genericName: webMatch.sub,
                badge: webMatch.badge,
                glyph: "󰖟",
                id: "web_search",
                score: 95000
            });
        }

        // 2. Math calculation
        if (!isActionPrefix && /^[\d\(\.\-\+]/.test(q)) {
            let mathRes = evalMath(query);
            if (mathRes !== null) {
                results.push({
                    isMath: true,
                    result: mathRes,
                    name: raw + " = " + mathRes,
                    genericName: "Calculation Result (Press Enter to copy)",
                    badge: "= " + mathRes,
                    icon: "",
                    id: "math_calc",
                    score: 100000
                });
            }
        }

        // 3. System & Zenith Actions (on '>' prefix, Actions tab, or matching All search)
        if (isActionPrefix || launcherCategory === "Actions" || launcherCategory === "All") {
            for (let i = 0; i < systemActions.length; i++) {
                let act = systemActions[i];
                let nameL = act.name.toLowerCase();
                let keyL = (act.name + " " + act.keywords).toLowerCase();
                let score = 0;
                if (actionQuery === "") {
                    score = 1000 - i;
                } else if (nameL.startsWith(actionQuery)) {
                    score = isActionPrefix ? 9000 : 1800;
                } else if (keyL.includes(actionQuery)) {
                    score = isActionPrefix ? 7000 : 900;
                }
                if (score > 0) {
                    results.push({
                        isAction: true,
                        actionId: act.actionId,
                        glyph: act.glyph,
                        name: act.name,
                        nameLower: nameL,
                        genericName: act.genericName,
                        badge: "ACTION",
                        id: act.id,
                        score: score
                    });
                }
            }
        }

        // 4. Applications (substring + fuzzy subsequence)
        if (!isActionPrefix && launcherCategory !== "Actions") {
            for (let i = 0; i < allAppsCache.length; i++) {
                let app = allAppsCache[i];
                let nameLower = app.nameLower;
                let idLower = app.idLower;
                let usage = usageMap[app.id] || 0;
                let matchScore = 0;

                if (app.searchKey.includes(q)) {
                    if (nameLower === q) matchScore = 5000;
                    else if (nameLower.startsWith(q)) matchScore = 2400;
                    else if (nameLower.includes(q)) matchScore = 1200;
                    else if (idLower.includes(q)) matchScore = 600;
                    else matchScore = 300;
                } else {
                    let fScore = fuzzySubseqScore(nameLower, q);
                    if (fScore > 0) matchScore = fScore;
                }

                if (matchScore > 0) {
                    results.push({
                        isMath: false,
                        entry: app.entry,
                        id: app.id,
                        name: app.name,
                        nameLower: nameLower,
                        icon: app.icon,
                        genericName: app.genericName,
                        comment: app.comment,
                        badge: usage >= 3 ? "TOP" : "",
                        score: matchScore + (usage * 1000)
                    });
                }
            }
        }

        results.sort((a, b) => {
            if (b.score !== a.score) return b.score - a.score;
            let an = a.nameLower || a.name.toLowerCase();
            let bn = b.nameLower || b.name.toLowerCase();
            return an < bn ? -1 : (an > bn ? 1 : 0);
        });

        // 5. Terminal & Web fallbacks if nothing matched
        if (results.length === 0 && raw !== "" && !isActionPrefix) {
            results.push({
                isTerminal: true,
                queryText: raw,
                name: "Run \"" + raw + "\" in terminal",
                genericName: "Execute command in Kitty (Enter or Shift+Enter)",
                badge: "TERM",
                icon: "utilities-terminal",
                id: "terminal_run",
                score: 90
            });
            results.push({
                isWeb: true,
                url: "https://www.google.com/search?q=" + encodeURIComponent(raw),
                name: "Search Google for \"" + raw + "\"",
                genericName: "Open web search in default browser",
                badge: "WEB",
                glyph: "󰖟",
                id: "web_fallback",
                score: 80
            });
        }

        displayedApps = results.slice(0, launcherCategory === "Apps" ? 50 : 10);
    }

    function runInTerminal(cmdText) {
        let cleanCmd = (cmdText || "").trim();
        if (!cleanCmd) return;
        execProc.running = false;
        execProc.command = ["sh", "-c", "kitty sh -c 'eval \"$1\"; exec ${SHELL:-fish}' _ \"$1\" &", "_", cleanCmd];
        execProc.running = true;
    }

    function saveAppUsage() {
        saveUsage.command = [
            "python3", "-c",
            "import json, os, sys; p=sys.argv[1]; d=sys.argv[2]; os.makedirs(os.path.dirname(p), exist_ok=True); f=open(p, 'w'); f.write(d); f.close()",
            storagePath,
            JSON.stringify(usageMap)
        ];
        saveUsage.running = true;
    }

    function recordAppUsage(appId) {
        if (!appId) return;
        let count = usageMap[appId] || 0;
        usageMap[appId] = count + 1;
        updateTopAppsCache();
        saveAppUsage();
    }

    function executeAction(act) {
        if (act === "settings_general") DisplayService.requestOpenSettings(0);
        else if (act === "settings_bar") DisplayService.requestOpenSettings(1);
        else if (act === "settings_appearance") DisplayService.requestOpenSettings(2);
        else if (act === "wallpaper") CenterState.open("Wallpaper");
        else if (act === "timer_pill") ProductivityService.timerPillOpen = !ProductivityService.timerPillOpen;
        else if (act === "pomodoro") CenterState.open("Pomodoro");
        else if (act === "notes") { CenterState.focusTool = "Notes"; CenterState.open("Pomodoro"); }
        else if (act === "theme_night") ThemeService.setAppearanceMode("night");
        else if (act === "theme_day") ThemeService.setAppearanceMode("day");
        else if (act === "theme_wall") ThemeService.setAppearanceMode("wall");
        else if (act === "qs_network") QuickSettingsService.open("network");
        else if (act === "qs_bluetooth") QuickSettingsService.open("bluetooth");
        else if (act === "qs_volume") QuickSettingsService.open("volume");
        else if (act === "lock") LockService.lock();
        else if (act === "suspend") { execProc.running = false; execProc.command = ["systemctl", "suspend"]; execProc.running = true; }
        else if (act === "reboot") { execProc.running = false; execProc.command = ["systemctl", "reboot"]; execProc.running = true; }
        else if (act === "poweroff") { execProc.running = false; execProc.command = ["systemctl", "poweroff"]; execProc.running = true; }
    }

    function launchApp(appItem) {
        if (!appItem) return;
        
        if (appItem.isMath) {
            execProc.running = false;
            execProc.command = ["sh", "-c", "echo -n '" + appItem.result + "' | wl-copy 2>/dev/null || true"];
            execProc.running = true;
            close();
            return;
        }

        if (appItem.isWeb && appItem.url) {
            execProc.running = false;
            execProc.command = ["sh", "-c", "xdg-open \"$1\" >/dev/null 2>&1 &", "_", appItem.url];
            execProc.running = true;
            close();
            return;
        }

        if (appItem.isAction && appItem.actionId) {
            let act = appItem.actionId;
            close();
            // Defer execution until HyprlandFocusGrab finishes releasing so
            // newly opened menus/dialogs are not immediately dismissed.
            _pendingActionId = act;
            _actionTimer.restart();
            return;
        }

        if (appItem.isTerminal) {
            runInTerminal(appItem.queryText || query);
            close();
            return;
        }

        if (appItem.entry) {
            recordAppUsage(appItem.id);
            appItem.entry.execute();
            close();
        } else if (appItem.desktopId || appItem.execCmd) {
            recordAppUsage(appItem.id);
            let desktopId = appItem.desktopId || "";
            let fallbackExec = (appItem.execCmd || "").replace(/%[fFuUdDnNickvm]/g, "").trim();
            execProc.running = false;
            execProc.command = [
                "sh", "-c",
                "(gtk-launch \"$1\" >/dev/null 2>&1 || sh -c \"$2\" >/dev/null 2>&1) &",
                "_", desktopId, fallbackExec
            ];
            execProc.running = true;
            close();
        }
    }

    // --- CLIPBOARD LOGIC ---

    function loadClipHistory() {
        loadClip.running = false;
        loadClip.running = true;
    }

    function parseCliphistOutput(text) {
        if (!text) {
            rawClipHistory = [];
            rebuildClipboardFiltered();
            return;
        }

        let lines = text.split("\n");
        let items = [];

        for (let i = 0; i < lines.length; i++) {
            let line = lines[i];
            if (!line.trim()) continue;

            let tabIdx = line.indexOf("\t");
            if (tabIdx !== -1) {
                let clipId = line.substring(0, tabIdx).trim();
                let clipText = line.substring(tabIdx + 1);

                items.push({
                    id: clipId,
                    preview: clipText,
                    rawLine: line,
                    searchKey: clipText.toLowerCase()
                });
            }
        }

        rawClipHistory = items;
        rebuildClipboardFiltered();
    }

    function rebuildClipboardFiltered() {
        let q = query.toLowerCase().trim();

        if (q === "") {
            displayedClips = rawClipHistory.slice(0, 15);
            return;
        }

        let results = [];
        for (let i = 0; i < rawClipHistory.length; i++) {
            let item = rawClipHistory[i];
            if (item.searchKey.includes(q)) {
                results.push(item);
            }
        }

        displayedClips = results.slice(0, 15);
    }

    function copyClipItem(clipItem) {
        if (!clipItem || !clipItem.id) return;
        execProc.command = ["sh", "-c", "cliphist decode " + clipItem.id + " | wl-copy"];
        execProc.running = true;
        close();
    }

    function deleteClipIndex(idx) {
        if (typeof idx !== "number" || idx < 0 || idx >= displayedClips.length) return;
        deleteClipItem(displayedClips[idx]);
    }

    function deleteClipItem(clipItem) {
        if (typeof clipItem === "number") {
            if (clipItem >= 0 && clipItem < displayedClips.length) {
                clipItem = displayedClips[clipItem];
            } else {
                return;
            }
        }
        if (!clipItem || !clipItem.id) return;

        let targetId = clipItem.id;
        let targetLine = clipItem.rawLine || (clipItem.id + "\t" + clipItem.preview);

        // 1. Instantly remove from in-memory arrays so the UI updates immediately
        rawClipHistory = rawClipHistory.filter(item => item && item.id !== targetId);
        rebuildClipboardFiltered();

        if (selectedIndex >= displayedClips.length) {
            selectedIndex = Math.max(0, displayedClips.length - 1);
        }
        deleteFocused = false;

        // 2. Safely execute cliphist delete on disk
        deleteClip.running = false;
        deleteClip.command = ["sh", "-c", "printf '%s\n' \"$1\" | cliphist delete", "_", targetLine];
        deleteClip.running = true;
    }

    // --- EMOJI LOGIC ---

    function buildEmojiCache(rawList) {
        let cache = [];
        for (let i = 0; i < rawList.length; i++) {
            let item = rawList[i];
            if (!item) continue;
            let emojiChar = item.char || item.emoji || "";
            if (!emojiChar) continue;
            let name = item.name || "";
            let category = item.cat || item.category || "All";
            let keywords = Array.isArray(item.tags || item.keywords) ? (item.tags || item.keywords).join(" ") : (item.tags || item.keywords || "");

            cache.push({
                emoji: emojiChar,
                name: name,
                category: category,
                keywords: keywords,
                searchKey: (name + " " + category + " " + keywords).toLowerCase()
            });
        }
        allEmojisCache = cache;
        rebuildEmojiFiltered();
    }

    function rebuildEmojiFiltered() {
        let q = query.toLowerCase().trim();
        let cat = selectedCategory;

        let results = [];
        for (let i = 0; i < allEmojisCache.length; i++) {
            let item = allEmojisCache[i];
            
            if (cat !== "All" && item.category !== cat) continue;

            if (q === "" || item.searchKey.includes(q)) {
                results.push(item);
            }
        }

        displayedEmojis = results.slice(0, 120);
    }

    function copyEmoji(emojiChar) {
        if (!emojiChar) return;
        let safeEmoji = emojiChar.replace(/'/g, "'\\''");
        execProc.command = ["sh", "-c", "printf '%s' '" + safeEmoji + "' | wl-copy"];
        execProc.running = true;
        close();
    }
}

