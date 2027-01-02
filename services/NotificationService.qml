import ".."
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import "../windows" as Win
import "../Settings"

pragma Singleton

Item {
    id: root

    property alias notifications: historyModel
    property string lastNotifKey: ""
    property var liveNotifs: ({})
    property bool _initialized: false

    Timer {
        id: initTimer
        interval: 1500
        running: true
        onTriggered: root._initialized = true
    }

    signal notificationReceived(var notifData)
    signal callNotificationReceived(var notifData)
    signal notificationDismissed(real id)
    signal osdReceived(string type, real value)

    function playSound(eventOrPath) {
        let target = (eventOrPath && String(eventOrPath).trim() !== "") ? String(eventOrPath).trim() : (NotificationSettings.soundPreset || "message-new-instant");
        soundProc.command = [PathSettings.scriptsDir + "/play_sound.sh", target];
        soundProc.running = false;
        soundProc.running = true;
    }

    function testNotificationSound(preset) {
        playSound(preset || NotificationSettings.soundPreset || "message-new-instant");
    }

    function testBatteryAlertSound() {
        playSound("battery-low");
    }

    Process { id: soundProc }

    function updateOSDValue(type, value) {
        let percent = Math.max(0, Math.min(150, Math.round(value * 100)));
        if (type === "volume")
            shellExec.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", percent + "%"];
        else if (type === "brightness")
            shellExec.command = ["bash", PathSettings.scriptsDir + "/set_brightness.sh", String(Math.max(1, Math.min(100, percent)))];
        else if (type === "mic")
            shellExec.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", percent + "%"];
        shellExec.running = false;
        shellExec.running = true;
    }

    function clearAll() {
        for (let i = 0; i < historyModel.count; i++) {
            let n = historyModel.get(i);
            if (n && n.originalNotif) {
                try { n.originalNotif.dismiss(); } catch(e) {}
            }
        }
        historyModel.clear();
        root.liveNotifs = ({});
    }

    function removeNotification(notifId) {
        for (let i = 0; i < historyModel.count; i++) {
            if (historyModel.get(i).id === notifId) {
                historyModel.remove(i);
                break;
            }
        }
        delete root.liveNotifs[notifId];
        root.notificationDismissed(notifId);
    }

    function dismissNotification(notifId) {
        let n = root.liveNotifs[notifId];
        if (n) {
            try { n.dismiss(); } catch(e) {}
        }
        delete root.liveNotifs[notifId];
        root.notificationDismissed(notifId);
    }

    function performAction(data) {
        if (!data) return;
        let script = PathSettings.scriptsDir + "/notification_action.py";
        let safeHints = ({});
        try {
            if (data.hints && typeof data.hints === "object") {
                for (let k in data.hints) {
                    let v = data.hints[k];
                    if (typeof v === "string" || typeof v === "number" || typeof v === "boolean") {
                        safeHints[k] = v;
                    }
                }
            }
        } catch(e) {}
        let payload = JSON.stringify({
            "appName": String(data.appName || ""),
            "desktopEntry": String(data.desktopEntry || ""),
            "summary": String(data.summary || ""),
            "body": String(data.body || ""),
            "image": String(data.image || ""),
            "icon": String(data.rawIcon || data.appIcon || ""),
            "pid": Number(data.pid || safeHints["sender-pid"] || safeHints["pid"] || 0) || 0,
            "hints": safeHints
        });
        actionExec.command = ["python3", script, payload];
        actionExec.running = false;
        actionExec.running = true;
        if (Variables.controlCenterOpen) {
            CenterState.close();
        }
    }

    function resolveDisplayAppName(notif) {
        if (!notif) return "System";
        const app = notif.appName || "System";
        const appLow = app.toLowerCase();
        const isBrowser = /(zen|firefox|brave|chromium|chrome|vesper|vivaldi|edge|opera|librewolf|floorp|waterfox)/.test(appLow);
        if (!isBrowser) return app;

        const hints = notif.hints || ({});
        let hintDump = "";
        try { hintDump = JSON.stringify(hints); } catch (e) {}
        const hintOrigin = String(hints["x-kde-origin-name"] || hints["origin"] || hints["url"] || hints["desktop-entry"] || "").trim();
        const combined = (hintOrigin + " " + hintDump + " " + (notif.appIcon || "") + " " + (notif.summary || "") + " " + (notif.body || "")).toLowerCase();

        const knownSites = [
            { re: /whatsapp/, name: "WhatsApp" },
            { re: /discord/, name: "Discord" },
            { re: /telegram/, name: "Telegram" },
            { re: /messenger/, name: "Messenger" },
            { re: /meet\.google|google\s*meet/, name: "Google Meet" },
            { re: /mail\.google|gmail/, name: "Gmail" },
            { re: /zoom/, name: "Zoom" },
            { re: /teams/, name: "Teams" },
            { re: /slack/, name: "Slack" },
            { re: /youtube/, name: "YouTube" },
            { re: /github/, name: "GitHub" },
            { re: /reddit/, name: "Reddit" },
            { re: /instagram/, name: "Instagram" },
            { re: /twitter|x\.com/, name: "X" }
        ];
        for (let i = 0; i < knownSites.length; i++) {
            if (knownSites[i].re.test(combined)) return knownSites[i].name;
        }

        if (hintOrigin !== "") {
            let cleanHost = hintOrigin.replace(/^https?:\/\//i, "").replace(/^www\./i, "").split("/")[0].split(":")[0];
            if (cleanHost !== "" && !/(zen|firefox|brave|chromium|chrome|vesper)/.test(cleanHost.toLowerCase())) {
                return cleanHost;
            }
        }

        // Extract domain if present in notification text (e.g. "web.whatsapp.com", "github.com")
        const urlMatch = ((notif.summary || "") + " " + (notif.body || "")).match(/\b([a-z0-9-]+\.)+(com|org|net|io|dev|app|me|tv|co)\b/i);
        if (urlMatch && urlMatch[0]) {
            return urlMatch[0].replace(/^(www|web|app|m)\./i, "");
        }

        return app;
    }

    function isCallNotif(notif, actionsList) {
        if (!notif) return false;
        const app = (notif.appName || "").toLowerCase();
        const text = ((notif.summary || "") + " " + (notif.body || "")).toLowerCase();
        if (/\b(missed|ended|declined|cancelled|canceled|busy|no\s+answer|finished)\b/.test(text)) return false;
        if (/(incoming\s*(voice|video)?\s*call|is\s+calling|voice\s*call|video\s*call|started\s+a\s+call|ringing)/.test(text)) return true;
        const isChatApp = /(discord|vesktop|equibop|telegram|whatsapp|signal|slack|element|teams|zoom|skype|viber|messenger)/.test(app);
        if (isChatApp && /\bcall\b/.test(text)) return true;
        if (actionsList) {
            for (let i = 0; i < actionsList.length; i++) {
                const s = ((actionsList[i].identifier || "") + " " + (actionsList[i].text || "")).toLowerCase();
                if (/\b(accept|answer|join|pick\s*up|decline|reject|hang\s*up|end\s*call)\b/.test(s)) return true;
            }
        }
        return false;
    }

    function _snapshotNotifData(notifData, n) {
        let src = notifData || n;
        if (!src) return null;
        let safeHints = ({});
        try {
            if (src.hints && typeof src.hints === "object") {
                for (let k in src.hints) {
                    let v = src.hints[k];
                    if (typeof v === "string" || typeof v === "number" || typeof v === "boolean") {
                        safeHints[k] = v;
                    }
                }
            }
        } catch(e) {}
        return {
            "appName": String(src.appName || ""),
            "desktopEntry": String(src.desktopEntry || ""),
            "summary": String(src.summary || ""),
            "body": String(src.body || ""),
            "image": String(src.image || ""),
            "rawIcon": String(src.rawIcon || src.appIcon || ""),
            "appIcon": String(src.appIcon || ""),
            "pid": Number(src.pid || safeHints["sender-pid"] || safeHints["pid"] || 0) || 0,
            "hints": safeHints
        };
    }

    function invokeAction(notifId, actionId, fallbackData) {
        let n = root.liveNotifs[notifId];
        let notifData = fallbackData || null;
        if (!notifData) {
            for (let i = 0; i < historyModel.count; i++) {
                let item = historyModel.get(i);
                if (item && item.id === notifId) {
                    notifData = item;
                    break;
                }
            }
        }
        if (!n && notifData && notifData.originalNotif) {
            n = notifData.originalNotif;
        }

        // Snapshot before n.dismiss() / removeNotification() invalidates ListModel rows
        let safeData = _snapshotNotifData(notifData, n);

        let actLower = (actionId || "").toLowerCase();
        let notifText = safeData ? ((safeData.appName || "") + " " + (safeData.summary || "") + " " + (safeData.body || "")).toLowerCase() : "";
        let isMediaNotif = /(screenshot|recorder|recording|saved)/.test(notifText);
        if (actLower === "default" || actLower === "open" || actLower === "view" || actLower === "play" || actLower === "watch" || actLower.includes("show") || actLower.includes("folder") || actLower.includes("file") || /\b(accept|answer|join|pick\s*up)\b/.test(actLower) || isMediaNotif) {
            if (safeData) performAction(safeData);
        }

        let invokedAction = false;
        if (n && n.actions) {
            for (let i = 0; i < n.actions.length; i++) {
                let act = n.actions[i];
                if (act && act.identifier === actionId) {
                    try { act.invoke(); invokedAction = true; } catch(e) {}
                    break;
                }
            }
        }
        if (!invokedAction && n && typeof n.invokeAction === "function") {
            try { n.invokeAction(actionId); invokedAction = true; } catch(e) {}
        }

        if (!invokedAction && n) {
            try { n.dismiss(); } catch(e) {}
        }
        removeNotification(notifId);
    }

    function invokeDefault(notifId, fallbackData) {
        let n = root.liveNotifs[notifId];
        let notifData = fallbackData || null;
        if (!notifData) {
            for (let i = 0; i < historyModel.count; i++) {
                let item = historyModel.get(i);
                if (item && item.id === notifId) {
                    notifData = item;
                    break;
                }
            }
        }
        if (!n && notifData && notifData.originalNotif) {
            n = notifData.originalNotif;
        }

        // Snapshot before n.dismiss() / removeNotification() invalidates ListModel rows
        let safeData = _snapshotNotifData(notifData, n);

        if (safeData) {
            performAction(safeData);
        }

        if (n) {
            let invoked = false;
            if (n.actions) {
                for (let i = 0; i < n.actions.length; i++) {
                    let act = n.actions[i];
                    if (act && act.identifier === "default") {
                        try { act.invoke(); } catch(e) {}
                        invoked = true;
                        break;
                    }
                }
            }
            if (!invoked && typeof n.invokeAction === "function") {
                try { n.invokeAction("default"); } catch(e) {}
            }
            try { n.dismiss(); } catch(e) {}
        }

        removeNotification(notifId);
    }

    function sendReply(notifId, replyText) {
        let n = root.liveNotifs[notifId];
        if (n && typeof n.sendInlineReply === "function") {
            try { n.sendInlineReply(replyText); } catch(e) {}
        }
        if (n) {
            try { n.dismiss(); } catch(e) {}
        }
        removeNotification(notifId);
    }

    Timer {
        id: duplicateResetTimer
        interval: 5000
        onTriggered: root.lastNotifKey = ""
    }

    ListModel {
        id: historyModel
    }

    Process {
        id: shellExec
    }

    Process {
        id: actionExec
    }

    // Dynamic OSD triggers from volume and brightness hotkeys
    Connections {
        target: VolumeService
        function onOutputVolumeChanged() {
            if (root._initialized && !Variables.quickSettingsOpen && !Variables.controlCenterOpen) {
                root.osdReceived("volume", VolumeService.muted ? 0 : (VolumeService.outputVolume / 100));
            }
        }
        function onMutedChanged() {
            if (root._initialized && !Variables.quickSettingsOpen && !Variables.controlCenterOpen) {
                root.osdReceived("volume", VolumeService.muted ? 0 : (VolumeService.outputVolume / 100));
            }
        }
        function onMicMutedChanged() {
            if (root._initialized && !Variables.quickSettingsOpen && !Variables.controlCenterOpen) {
                root.osdReceived("mic", VolumeService.micMuted ? 0 : (VolumeService.micVolume / 100));
            }
        }
        function onMicVolumeChanged() {
            if (root._initialized && !Variables.quickSettingsOpen && !Variables.controlCenterOpen) {
                root.osdReceived("mic", VolumeService.micMuted ? 0 : (VolumeService.micVolume / 100));
            }
        }
        function onVolumeOsdRequested(value) {
            if (root._initialized && !Variables.quickSettingsOpen && !Variables.controlCenterOpen) {
                root.osdReceived("volume", value);
            }
        }
    }

    Connections {
        target: BrightnessService
        function onPercentageChanged() {
            if (root._initialized && !Variables.quickSettingsOpen && !Variables.controlCenterOpen) {
                root.osdReceived("brightness", BrightnessService.percentage / 100);
            }
        }
        function onBrightnessOsdRequested(value) {
            if (root._initialized && !Variables.quickSettingsOpen && !Variables.controlCenterOpen) {
                root.osdReceived("brightness", value);
            }
        }
    }

    NotificationServer {
        id: server
        actionsSupported: true
        actionIconsSupported: true
        inlineReplySupported: true
        imageSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        persistenceSupported: true

        onNotification: (notif) => {
            // OSD Filtering
            let syncHint = notif.hints["x-canonical-private-synchronous"] || notif.hints["synchronous"] || "";
            let category = notif.hints["category"] || notif.category || "";
            
            if (syncHint === "volume" || syncHint === "brightness" || syncHint === "mic" ||
                category === "volume" || category === "brightness" || category === "mic") {
                let type = (syncHint === "volume" || category === "volume") ? "volume" :
                           (syncHint === "mic" || category === "mic") ? "mic" : "brightness";
                let text = (notif.summary || "") + " " + (notif.body || "");
                let match = text.match(/(\d+)%/);
                let isMuted = text.toLowerCase().includes("muted") || text.toLowerCase().includes("mute");
                let val = 0;
                if (notif.hints["value"] !== undefined) {
                    val = Number(notif.hints["value"]) / 100;
                } else if (match) {
                    val = parseInt(match[1]) / 100;
                } else if (isMuted) {
                    val = 0;
                }
                root.osdReceived(type, val);
                try { notif.dismiss(); } catch(e) {}
                return;
            }

            // Duplicate Filtering
            let isBattery = (notif.appName === "Battery");
            let isCaffeine = (notif.appName === "Caffeine");
            if (!isBattery && !isCaffeine) {
                let currentKey = notif.summary + "|" + notif.body + "|" + notif.appName;
                for (let i = 0; i < historyModel.count; i++) {
                    let item = historyModel.get(i);
                    if (item.summary === notif.summary && item.body === notif.body && item.appName === notif.appName) {
                        try { notif.dismiss(); } catch(e) {}
                        return;
                    }
                }
                root.lastNotifKey = currentKey;
                duplicateResetTimer.restart();
            }

            // Dynamic Icon Candidate Resolution via IconsFetcher
            let rawIcon = notif.appIcon || "";
            let rawImg = notif.image || "";
            if (!rawImg && notif.hints) {
                rawImg = notif.hints["image-path"] || notif.hints["image_path"] || notif.hints["image-data"] || "";
            }

            let candidates = [];
            if (rawImg !== "") {
                candidates.push(rawImg.startsWith("file://") || rawImg.startsWith("/") ? (rawImg.startsWith("file://") ? rawImg : "file://" + rawImg) : rawImg);
            }

            let fetcherCandidates = Win.IconsFetcher.getIconCandidates(notif.appName || "", notif.desktopEntry || "", rawIcon);
            for (let cand of fetcherCandidates) {
                candidates.push(cand);
            }

            let validCandidates = candidates.filter((v, i, a) => v && v !== "" && a.indexOf(v) === i);

            // Extract Actions (excluding default action)
            let actionsList = [];
            if (notif.actions) {
                for (let i = 0; i < notif.actions.length; i++) {
                    let act = notif.actions[i];
                    if (act && act.identifier && act.identifier !== "default") {
                        actionsList.push({
                            "identifier": act.identifier,
                            "text": act.text || act.identifier
                        });
                    }
                }
            }

            let notifId = notif.id ? notif.id : (Date.now() + Math.random());
            let now = new Date();
            let timeStr = now.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });

            let isCall = root.isCallNotif(notif, actionsList);
            try { notif.tracked = true; } catch(e) {}
            try {
                if (notif.closed && typeof notif.closed.connect === "function") {
                    notif.closed.connect(function() {
                        delete root.liveNotifs[notifId];
                        root.notificationDismissed(notifId);
                    });
                }
            } catch(e) {}

            let notifData = {
                "id": notifId,
                "summary": notif.summary || "",
                "body": notif.body || "",
                "appIcon": validCandidates.length > 0 ? validCandidates[0] : "",
                "iconCandidates": validCandidates,
                "rawIcon": rawIcon,
                "image": rawImg,
                "appName": notif.appName || "System",
                "displayAppName": root.resolveDisplayAppName(notif),
                "desktopEntry": notif.desktopEntry || "",
                "urgency": notif.urgency !== undefined ? notif.urgency : 1,
                "timeStr": timeStr,
                "hasInlineReply": Boolean(notif.hasInlineReply),
                "inlineReplyPlaceholder": notif.inlineReplyPlaceholder || "Reply...",
                "actions": actionsList,
                "hints": notif.hints || ({}),
                "pid": (notif.hints && (notif.hints["sender-pid"] || notif.hints["pid"])) || 0,
                "originalNotif": notif
            };

            root.liveNotifs[notifId] = notif;

            if (!isBattery && !isCaffeine && !isCall) {
                historyModel.insert(0, notifData);
            }
            if (!PowerToolsService.dnd) {
                if (isCall) {
                    root.callNotificationReceived(notifData);
                } else {
                    root.notificationReceived(notifData);
                }
                let suppressSound = Boolean(notif.hints && (notif.hints["suppress-sound"] === true || notif.hints["suppress-sound"] === 1));
                if (root._initialized && NotificationSettings.enableNotifications && NotificationSettings.soundEnabled && !isBattery && !isCaffeine && !suppressSound) {
                    let hintSound = (notif.hints && notif.hints["sound-file"]) ? String(notif.hints["sound-file"]) : "";
                    root.playSound(isCall ? "call" : (hintSound || NotificationSettings.soundPreset));
                }
            }
        }
    }
}
