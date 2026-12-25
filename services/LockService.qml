// services/LockService.qml
//
// State for the session lock: whether it should be engaged, the password
// buffer and the PAM conversation. The lock surfaces (windows/lock) read this
// directly instead of receiving objects through per-screen surface
// properties, which arrived undefined and left the password field wired to
// nothing.
//
// Authenticates against /etc/pam.d/zenith-lock when the system provides it
// (zenith-nixos: security.pam.services.zenith-lock) and the universal "login"
// stack otherwise. Escape hatch from a TTY if PAM is misconfigured:
//     quickshell ipc call zenith:lock unlock
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

pragma Singleton

Singleton {
    id: root

    enum State { None, Failed, Error, MaxTries }

    // Desired state. WlSessionLock binds to it; the surfaces clear it once
    // their exit animation has finished.
    property bool locked: false
    property double lockedAt: 0
    property double lastUnlockedAt: 0

    function _log(level, msg) {
        let line = "[zenith-lock][" + level + "] " + msg;
        if (level === "ERROR") console.error(line);
        else if (level === "WARN") console.warn(line);
        else console.info(line);
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$HOME/.local/state/zenith\" && printf '%s %s\\n' \"$(date '+%Y-%m-%d %H:%M:%S')\" \"$1\" >> \"$HOME/.local/state/zenith/lock.log\"",
            "sh", line
        ]);
    }

    onLockedChanged: {
        if (locked) {
            lockedAt = Date.now();
            _log("INFO", "screen locked (pam=" + root.pamConfigDir + "/" + root.pamConfig + ", user=" + effectiveUser + ")");
        } else {
            lastUnlockedAt = Date.now();
            _log("INFO", "screen unlocked");
            reset();
        }
    }

    // Raised by PAM on success (or the TTY escape hatch); surfaces animate
    // out and then drop `locked`.
    signal unlockRequested()
    signal flash()
    signal escapePressed()

    property var _activePam: pamLoader.item
    readonly property bool authenticating: _activePam !== null && _activePam.active
    property int _pamGeneration: 0
    property string buffer: ""
    property int state: LockService.State.None
    property string message: ""

    function lock() {
        if (locked) return;
        MenuService.closeAll();
        reset();
        locked = true;
    }

    function unlock() {
        if (locked) unlockRequested();
    }

    function _destroyActivePam() {
        if (pamLoader.item) {
            try { pamLoader.item.abort(); } catch (e) {}
        }
        pamLoader.active = false;
        _pamGeneration++;
    }

    function reset() {
        pamTimeoutTimer.stop();
        _destroyActivePam();
        buffer = "";
        _pendingPassword = "";
        state = LockService.State.None;
        message = "";
    }

    function handleKey(event) {
        if (state === LockService.State.MaxTries) return;

        // Clear previous error message as soon as user types or fixes password
        if (state !== LockService.State.None && state !== LockService.State.MaxTries) {
            state = LockService.State.None;
            message = "";
        }

        if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
            submit();
        } else if (event.key === Qt.Key_Backspace) {
            buffer = (event.modifiers & Qt.ControlModifier) ? "" : buffer.slice(0, -1);
        } else if (event.key === Qt.Key_Escape) {
            buffer = "";
            escapePressed();
        } else if (
            !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            && event.text
            && /^[^\x00-\x1F\x7F-\x9F]+$/.test(event.text)
        ) {
            buffer += event.text;
        }
    }

    property string _pendingPassword: ""
    property string _detectedUser: ""
    readonly property string effectiveUser: Variables.user || Quickshell.env("USER") || root._detectedUser || ""

    Timer {
        id: pamTimeoutTimer
        interval: 8000
        repeat: false
        onTriggered: {
            if (root._activePam) {
                root._log("ERROR", "PAM authentication timed out after 8s (pam=" + root.pamConfigDir + "/" + root.pamConfig + ", user=" + root.effectiveUser + ")");
                root._destroyActivePam();
                root._pendingPassword = "";
                root.state = LockService.State.Error;
                root.message = "Authentication timed out (check ~/.local/state/zenith/lock.log)";
                root.flash();
                stateReset.restart();
            }
        }
    }

    function submit() {
        if (buffer.length === 0) {
            _log("WARN", "submit ignored (empty password buffer)");
            return;
        }
        const pwLen = buffer.length;
        _pendingPassword = buffer;
        buffer = "";
        if (!effectiveUser) {
            _log("ERROR", "cannot authenticate — user is empty!");
            _pendingPassword = "";
            root.state = LockService.State.Error;
            root.message = "No active user detected for PAM";
            root.flash();
            return;
        }
        // Always recreate a fresh PamContext via Loader so every unlock attempt uses a clean PAM conversation
        _destroyActivePam();
        pamLoader.active = true;
        let ctx = pamLoader.item;
        if (!ctx) {
            _log("ERROR", "failed to create fresh PamContext");
            _pendingPassword = "";
            root.state = LockService.State.Error;
            root.message = "Failed to initialize PAM context";
            root.flash();
            return;
        }
        _log("INFO", "submitting password (len=" + pwLen + ", pam=" + root.pamConfigDir + "/" + root.pamConfig + ", user=" + effectiveUser + ")");
        pamTimeoutTimer.restart();
        Qt.callLater(() => {
            if (!pamLoader.item || root._pendingPassword.length === 0) return;
            const started = pamLoader.item.start();
            if (started === false) {
                _log("ERROR", "PamContext.start() returned false (pam=" + root.pamConfigDir + "/" + root.pamConfig + ", user=" + effectiveUser + ")");
                pamTimeoutTimer.stop();
                _destroyActivePam();
                _pendingPassword = "";
                root.state = LockService.State.Error;
                root.message = "Failed to start PAM (" + root.pamConfig + ")";
                root.flash();
                stateReset.restart();
            }
        });
    }

    // PAM directory and service detection:
    // Uses the dedicated zenith-lock PAM service provided by zenith-nixos
    // (/etc/static/pam.d/zenith-lock), with fallback to the system login stack.
    property string pamConfigDir: "/etc/static/pam.d"
    property string pamConfig: "zenith-lock"

    Process {
        running: true
        command: [
            "sh", "-c",
            "U=$(id -un 2>/dev/null || echo ''); " +
            "if [ -f /etc/static/pam.d/zenith-lock ]; then printf '/etc/static/pam.d:zenith-lock:%s' \"$U\"; " +
            "elif [ -f /.host-etc/pam.d/zenith-lock ]; then printf '/.host-etc/pam.d:zenith-lock:%s' \"$U\"; " +
            "elif [ -f /etc/pam.d/zenith-lock ]; then printf '/etc/pam.d:zenith-lock:%s' \"$U\"; " +
            "elif [ -f /etc/static/pam.d/login ]; then printf '/etc/static/pam.d:login:%s' \"$U\"; " +
            "elif [ -f /.host-etc/pam.d/login ]; then printf '/.host-etc/pam.d:login:%s' \"$U\"; " +
            "else printf '/etc/pam.d:login:%s' \"$U\"; fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(":");
                if (parts.length >= 2 && parts[0] && parts[1]) {
                    if (root.pamConfigDir !== parts[0]) root.pamConfigDir = parts[0];
                    if (root.pamConfig !== parts[1]) root.pamConfig = parts[1];
                }
                if (parts.length >= 3 && parts[2]) root._detectedUser = parts[2];
                root._log("INFO", "PAM configured -> " + root.pamConfigDir + "/" + root.pamConfig + " user=" + root.effectiveUser);
            }
        }
    }

    Loader {
        id: pamLoader
        active: false
        sourceComponent: pamFactory
    }

    Component {
        id: pamFactory

        PamContext {
            id: pamCtx
            configDirectory: root.pamConfigDir
            config: root.pamConfig
            user: root.effectiveUser

            property bool _responded: false

            onMessageChanged: {
                if (message) root._log("INFO", "PAM message: " + message + " (isError=" + messageIsError + ")");
                if (message.startsWith("The account is locked")) root.message = message;
            }

            function handlePrompt() {
                if (responseRequired && !_responded && root._pendingPassword.length > 0) {
                    root._log("INFO", "PAM prompt received -> sending response (msg='" + pamCtx.message + "')");
                    _responded = true;
                    respond(root._pendingPassword);
                }
            }

            onResponseRequiredChanged: {
                if (!responseRequired) _responded = false;
                else Qt.callLater(handlePrompt);
            }
            onPamMessage: Qt.callLater(handlePrompt)

            onError: (err) => {
                pamTimeoutTimer.stop();
                root._log("ERROR", "PAM error: " + err + " (config=" + root.pamConfigDir + "/" + root.pamConfig + ", user=" + root.effectiveUser + ")");
                root.message = "PAM error (" + root.pamConfig + "): " + String(err);
            }
            onCompleted: (res) => {
                pamTimeoutTimer.stop();
                _responded = false;
                root._pendingPassword = "";
                const msg = pamCtx.message || "";
                pamLoader.active = false;

                if (res === PamResult.Success) {
                    root._log("INFO", "PAM authentication succeeded");
                    root.buffer = "";
                    root.state = LockService.State.None;
                    root.message = "";
                    root.unlockRequested();
                    return;
                }
                root._log("WARN", "PAM authentication failed (result=" + res + ", message='" + msg + "', config=" + root.pamConfigDir + "/" + root.pamConfig + ", user=" + root.effectiveUser + ")");
                if (res === PamResult.MaxTries) {
                    root.state = LockService.State.MaxTries;
                } else if (res === PamResult.Error) {
                    root.state = LockService.State.Error;
                    if (root.message === "") root.message = msg || ("PAM error (" + root.pamConfig + ") — check ~/.local/state/zenith/lock.log");
                } else {
                    root.state = LockService.State.Failed;
                }
                root.flash();
                stateReset.restart();
            }
        }
    }

    Timer {
        id: stateReset
        interval: 4000
        onTriggered: if (root.state !== LockService.State.MaxTries) root.state = LockService.State.None
    }
}
