import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../" as Shell
import "../services"

PanelWindow {
    id: jarvisRoot
    property bool shown: false
    signal dismissed()

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "zenith-jarvis-orb"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    property real orbPhase: 0
    property bool listening: false
    property string replyText: "Ready. Type a natural command or click Mic..."
    property bool replyError: false

    readonly property var quickChips: [
        "open kitty",
        "timer 5m",
        "night light",
        "vol 60",
        "wifi on",
        "lock"
    ]

    function setReply(msg, isErr) {
        replyText = msg;
        replyError = !!isErr;
    }

    function runCommandText(raw) {
        const cmd = (raw || "").trim();
        if (!cmd) return;
        const low = cmd.toLowerCase();

        // 1. Math / calc
        if (low.startsWith("calc ") || /^[0-9+\-*/().\s]+$/.test(low)) {
            const expr = low.startsWith("calc ") ? cmd.slice(5).trim() : cmd;
            if (/^[0-9+\-*/().\s]+$/.test(expr)) {
                try {
                    const res = Function("\"use strict\"; return (" + expr + ");")();
                    if (typeof res === "number" && isFinite(res)) {
                        const ans = res.toString();
                        Quickshell.execDetached(["wl-copy", ans]);
                        setReply("Result: " + ans + " (copied)", false);
                        return;
                    }
                } catch (e) {}
            }
        }

        // 2. Timer: "timer 5m" / "timer 30s"
        const tMatch = low.match(/^timer\s+(\d+)\s*(s|sec|secs|m|min|mins|h|hr|hrs)?$/);
        if (tMatch) {
            const n = parseInt(tMatch[1], 10);
            const unit = tMatch[2] || "m";
            let secs = n * 60;
            if (unit.startsWith("s")) secs = n;
            else if (unit.startsWith("h")) secs = n * 3600;
            Quickshell.execDetached([
                "sh", "-c",
                "sleep " + secs + " && notify-send 'Jarvis Timer' '" + n + unit + " timer finished!'"
            ]);
            setReply("Timer set for " + n + unit, false);
            return;
        }

        // 3. Volume: "vol 60", "volume 80", "mute", "unmute", "awaz kam/ziada"
        if (low === "mute" || low === "unmute" || low.includes("chup") || low.includes("band kro awaz")) {
            const m = (low === "unmute") ? "0" : "1";
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", m]);
            setReply(m === "1" ? "Audio muted" : "Audio unmuted", false);
            return;
        }
        if (low.includes("awaz ziada") || low.includes("volume up") || low.includes("vol up")) {
            Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "10%+"]);
            setReply("Volume increased +10%", false);
            return;
        }
        if (low.includes("awaz kam") || low.includes("volume down") || low.includes("vol down")) {
            Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "10%-"]);
            setReply("Volume decreased -10%", false);
            return;
        }
        const vMatch = low.match(/^(?:vol|volume)\s+(\d{1,3})%?$/);
        if (vMatch) {
            const pct = Math.max(0, Math.min(100, parseInt(vMatch[1], 10)));
            Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (pct / 100.0).toFixed(2)]);
            setReply("Volume set to " + pct + "%", false);
            return;
        }

        // 4. Brightness: "bright 70" / "brightness 70"
        const bMatch = low.match(/^(?:bright|brightness)\s+(\d{1,3})%?$/);
        if (bMatch) {
            const pct = Math.max(5, Math.min(100, parseInt(bMatch[1], 10)));
            Quickshell.execDetached(["brightnessctl", "set", pct + "%"]);
            setReply("Brightness set to " + pct + "%", false);
            return;
        }

        // 5. Wi-Fi / Bluetooth
        if (low === "wifi on" || low === "wifi off") {
            const st = low.endsWith("on") ? "on" : "off";
            Quickshell.execDetached(["nmcli", "radio", "wifi", st]);
            setReply("Wi-Fi turned " + st, false);
            return;
        }
        if (low === "bluetooth on" || low === "bt on" || low === "bluetooth off" || low === "bt off") {
            const st = low.endsWith("on") ? "on" : "off";
            Quickshell.execDetached(["bluetoothctl", "power", st]);
            setReply("Bluetooth turned " + st, false);
            return;
        }

        // 6. Shell / System shortcuts
        if (low === "night" || low === "night light" || low === "nightlight" || low === "warm") {
            PowerToolsService.toggleNightLight();
            setReply("Toggled Night Light", false);
            return;
        }
        if (low === "dnd" || low === "do not disturb") {
            PowerToolsService.toggleDnd();
            setReply("Toggled Do Not Disturb", false);
            return;
        }
        if (low === "lock" || low === "lock screen") {
            closeJarvis();
            LockService.lock();
            return;
        }
        if (low === "screenshot" || low === "snip") {
            closeJarvis();
            PowerToolsService.triggerScreenshot("region");
            return;
        }
        if (low === "sysmon" || low === "monitor" || low === "stats") {
            closeJarvis();
            ResourceService.monitorOpen = true;
            return;
        }
        if (low === "reload" || low === "reload hyprland") {
            Quickshell.execDetached(["hyprctl", "reload"]);
            setReply("Hyprland config reloaded", false);
            return;
        }
        if (low === "youtube" || low === "yt") {
            Quickshell.execDetached(["xdg-open", "https://youtube.com"]);
            setReply("Opening YouTube...", false);
            closeTimer.restart();
            return;
        }
        if (low === "settings" || low === "setting") {
            closeJarvis();
            Quickshell.execDetached(["quickshell", "ipc", "call", "zenith:menu", "settings"]);
            return;
        }
        if (low === "dropzone" || low === "shelf") {
            closeJarvis();
            Quickshell.execDetached(["quickshell", "ipc", "call", "zenith:menu", "dropzone"]);
            return;
        }
        if (low === "standby" || low === "clock") {
            closeJarvis();
            Quickshell.execDetached(["quickshell", "ipc", "call", "zenith:menu", "standby"]);
            return;
        }
        if (low === "loupe" || low === "magnifier" || low === "ruler") {
            closeJarvis();
            Quickshell.execDetached(["quickshell", "ipc", "call", "zenith:menu", "loupe"]);
            return;
        }

        // 7. Open / Launch app: "open <app>" or "<app> kholo"
        let app = "";
        if (low.startsWith("open ")) app = cmd.slice(5).trim();
        else if (low.startsWith("launch ")) app = cmd.slice(7).trim();
        else if (low.endsWith(" kholo")) app = cmd.slice(0, -6).trim();
        if (app.length > 0) {
            const bin = app.toLowerCase().split(/\s+/)[0];
            Quickshell.execDetached([bin]);
            setReply("Launching " + bin + "...", false);
            closeTimer.restart();
            return;
        }

        setReply("Unknown command. Try: open kitty, timer 5m, vol 60, night light", true);
    }

    Timer {
        id: closeTimer
        interval: 650
        onTriggered: jarvisRoot.closeJarvis()
    }

    function startVoiceListen() {
        if (listening) return;
        listening = true;
        setReply("Listening (4s)... Speak now", false);
        voiceProc.running = true;
    }

    Process {
        id: voiceProc
        command: [Quickshell.env("HOME") + "/.local/share/zenith-voice-venv/bin/python", Quickshell.env("HOME") + "/.config/quickshell/scripts/jarvis_listen.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                jarvisRoot.listening = false;
                const out = (text || "").trim();
                if (out.startsWith("OK:")) {
                    const spoken = out.slice(3).trim();
                    cmdInput.text = spoken;
                    jarvisRoot.runCommandText(spoken);
                } else if (out.startsWith("ERR:")) {
                    jarvisRoot.setReply(out.slice(4).trim(), true);
                } else {
                    jarvisRoot.setReply("Voice input failed.", true);
                }
            }
        }
    }

    Timer {
        interval: 33
        repeat: true
        running: jarvisRoot.visible
        onTriggered: {
            jarvisRoot.orbPhase = (jarvisRoot.orbPhase + 0.08) % (Math.PI * 2);
            orbCanvas.requestPaint();
        }
    }

    function openJarvis() {
        hideAnim.stop();
        replyText = "Ready. Type a natural command...";
        replyError = false;
        cmdInput.text = "";
        visible = true;
        jarvisBox.opacity = 0;
        jarvisBox.scale = 0.92;
        showAnim.restart();
        focusTimer.restart();
    }

    Timer {
        id: focusTimer
        interval: 50
        onTriggered: cmdInput.forceActiveFocus()
    }

    function closeJarvis() {
        if (!visible) return;
        shown = false;
        dismissed();
    }

    Component.onCompleted: {
        if (shown) openJarvis();
    }

    onShownChanged: {
        if (shown) {
            openJarvis();
        } else if (visible) {
            showAnim.stop();
            hideAnim.restart();
        }
    }

    ParallelAnimation {
        id: showAnim
        NumberAnimation {
            target: jarvisBox
            property: "opacity"
            to: 1.0
            duration: 160
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: jarvisBox
            property: "scale"
            to: 1.0
            duration: 210
            easing.type: Easing.OutBack
            easing.overshoot: 1.15
        }
    }

    SequentialAnimation {
        id: hideAnim
        ParallelAnimation {
            NumberAnimation {
                target: jarvisBox
                property: "opacity"
                to: 0.0
                duration: 110
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: jarvisBox
                property: "scale"
                to: 0.92
                duration: 110
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                if (!jarvisRoot.shown) jarvisRoot.visible = false;
            }
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: jarvisRoot.visible
        onActivated: jarvisRoot.closeJarvis()
    }

    // Backdrop
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.42)
        opacity: jarvisBox.opacity
        MouseArea {
            anchors.fill: parent
            onClicked: jarvisRoot.closeJarvis()
        }
    }

    ColumnLayout {
        id: jarvisBox
        anchors.centerIn: parent
        width: Shell.Theme.scaled(560)
        spacing: Shell.Theme.scaled(16)
        opacity: 0
        scale: 0.92

        // Animated Jarvis Core Orb
        Canvas {
            id: orbCanvas
            Layout.alignment: Qt.AlignHCenter
            width: Shell.Theme.scaled(96)
            height: Shell.Theme.scaled(96)
            antialiasing: true
            onPaint: {
                const ctx = getContext("2d");
                const cx = width / 2;
                const cy = height / 2;
                const ph = jarvisRoot.orbPhase;
                const accent = Qt.color(Shell.Theme.accentColor);
                ctx.clearRect(0, 0, width, height);

                // Outer rotating arc
                ctx.save();
                ctx.strokeStyle = Qt.rgba(accent.r, accent.g, accent.b, 0.75);
                ctx.lineWidth = 2.5;
                ctx.beginPath();
                ctx.arc(cx, cy, Shell.Theme.scaled(40), ph, ph + Math.PI * 1.25);
                ctx.stroke();

                // Inner counter-rotating arc
                ctx.strokeStyle = Qt.rgba(0.75, 0.52, 0.99, 0.85);
                ctx.lineWidth = 2;
                ctx.beginPath();
                ctx.arc(cx, cy, Shell.Theme.scaled(31), -ph * 1.4, -ph * 1.4 + Math.PI * 1.1);
                ctx.stroke();

                // Pulsing core
                const rCore = Shell.Theme.scaled(16) + Math.sin(ph * 2) * Shell.Theme.scaled(3);
                ctx.fillStyle = Qt.rgba(accent.r, accent.g, accent.b, 0.32);
                ctx.beginPath();
                ctx.arc(cx, cy, rCore * 1.45, 0, Math.PI * 2);
                ctx.fill();

                ctx.fillStyle = Qt.rgba(accent.r, accent.g, accent.b, 0.92);
                ctx.beginPath();
                ctx.arc(cx, cy, rCore * 0.7, 0, Math.PI * 2);
                ctx.fill();
                ctx.restore();
            }
        }

        // Command Input Card
        Rectangle {
            Layout.fillWidth: true
            height: Shell.Theme.scaled(56)
            radius: Shell.Theme.scaled(28)
            color: Shell.Theme.settingsBackground
            border.width: 1.5
            border.color: Shell.Theme.accentColor

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                z: -1
                onPressed: (mouse) => mouse.accepted = true
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Shell.Theme.scaled(20)
                anchors.rightMargin: Shell.Theme.scaled(14)
                spacing: Shell.Theme.scaled(10)

                Text {
                    text: "󰚩"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(18)
                    color: Shell.Theme.accentColor
                }

                TextInput {
                    id: cmdInput
                    Layout.fillWidth: true
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(15)
                    color: Shell.Theme.text
                    selectionColor: Shell.Theme.accentColor
                    clip: true
                    onAccepted: jarvisRoot.runCommandText(text)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: cmdInput.text.length === 0
                        text: "Ask Jarvis: 'open kitty', 'timer 5m', 'vol 60', 'night light'..."
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(13)
                        color: Shell.Theme.subtext0
                    }
                }

                Rectangle {
                    width: Shell.Theme.scaled(34)
                    height: Shell.Theme.scaled(34)
                    radius: Shell.Theme.scaled(17)
                    color: jarvisRoot.listening
                        ? Qt.rgba(0.97, 0.44, 0.44, 0.35)
                        : Qt.rgba(1, 1, 1, 0.08)
                    border.width: jarvisRoot.listening ? 1.5 : 0
                    border.color: "#f87171"
                    Text {
                        anchors.centerIn: parent
                        text: jarvisRoot.listening ? "󰍮" : "󰍬"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(16)
                        color: jarvisRoot.listening ? "#f87171" : Shell.Theme.text
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: jarvisRoot.startVoiceListen()
                    }
                }

                Rectangle {
                    width: Shell.Theme.scaled(34)
                    height: Shell.Theme.scaled(34)
                    radius: Shell.Theme.scaled(17)
                    color: Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.25)
                    Text {
                        anchors.centerIn: parent
                        text: "󰁔"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(16)
                        color: Shell.Theme.text
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: jarvisRoot.runCommandText(cmdInput.text)
                    }
                }
            }
        }

        // Reply status line
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: jarvisRoot.replyText
            font.family: Shell.Theme.fontFamily
            font.pixelSize: Shell.Theme.scaled(12)
            font.bold: true
            color: jarvisRoot.replyError ? "#f87171" : Shell.Theme.accentColor
        }

        // Quick Suggestion Chips
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: Shell.Theme.scaled(8)
            Repeater {
                model: jarvisRoot.quickChips
                delegate: Rectangle {
                    required property string modelData
                    implicitWidth: chipLbl.implicitWidth + Shell.Theme.scaled(16)
                    height: Shell.Theme.scaled(26)
                    radius: Shell.Theme.scaled(13)
                    color: chipMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.10)

                    Text {
                        id: chipLbl
                        anchors.centerIn: parent
                        text: modelData
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(10)
                        color: Shell.Theme.text
                    }

                    MouseArea {
                        id: chipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            cmdInput.text = modelData;
                            jarvisRoot.runCommandText(modelData);
                        }
                    }
                }
            }
        }
    }
}
