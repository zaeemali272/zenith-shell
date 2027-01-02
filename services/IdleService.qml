// services/IdleService.qml
//
// Idle timeouts driven by the compositor's idle-notify protocol (what
// hypridle uses) with no extra daemon: lock, then screen off, then suspend,
// each gated on IdleSettings. Application idle inhibitors (a video playing
// fullscreen, a call) are respected by the compositor; Caffeine is checked
// here directly because Hyprland ignores inhibitors on layer-shell surfaces.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../Settings"

pragma Singleton

Item {
    id: service

    signal lockRequested()

    property bool catInputIdle: false
    readonly property bool catPausedByIdle: BarSettings.showCat && BarSettings.catIdlePauseEnabled && BarSettings.catIdlePauseSec > 0 && catInputIdle

    readonly property bool inhibited:
        CaffeineService.active
        || (IdleSettings.inhibitWhenAudio && MediaPlayerService.isActuallyPlaying)
        || (IdleSettings.inhibitWhenCharging && BatteryService.acOnline)

    property bool dpmsOffByUs: false

    function dpms(on) {
        if (!on) {
            dpmsOffByUs = true;
            HyprlandService.setDpms(false);
        } else if (dpmsOffByUs) {
            dpmsOffByUs = false;
            HyprlandService.setDpms(true);
        }
    }

    Process { id: suspendProc; command: ["systemctl", "suspend"] }

    IdleMonitor {
        id: lockMonitor
        property bool rearm: false
        enabled: !rearm && !service.inhibited && !LockService.locked && IdleSettings.lockTimeout > 0
        timeout: Math.max(1, IdleSettings.lockTimeout)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) service.lockRequested()
    }

    // Unlocked display timeout (respects inhibitors)
    IdleMonitor {
        id: screenOffMonitor
        property bool rearm: false
        enabled: !rearm && !LockService.locked && !service.inhibited && IdleSettings.screenOffTimeout > 0
        timeout: Math.max(1, IdleSettings.screenOffTimeout)
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle) service.dpms(false);
            else if (service.dpmsOffByUs) service.dpms(true);
        }
    }

    // Locked display timeout: fresh monitor activated when locked so it always
    // arms with lockedScreenOffTimeout and isn't blocked by background inhibitors.
    IdleMonitor {
        id: lockedScreenOffMonitor
        property bool rearm: false
        readonly property int effectiveTimeout: IdleSettings.lockedScreenOffTimeout > 0
            ? IdleSettings.lockedScreenOffTimeout
            : IdleSettings.screenOffTimeout
        enabled: !rearm && LockService.locked && effectiveTimeout > 0
        timeout: Math.max(1, effectiveTimeout)
        respectInhibitors: false
        onIsIdleChanged: {
            if (isIdle) service.dpms(false);
            else if (service.dpmsOffByUs) service.dpms(true);
        }
    }

    Connections {
        target: LockService
        function onLockedChanged() {
            if (!LockService.locked && service.dpmsOffByUs) {
                service.dpms(true);
            }
        }
    }

    IdleMonitor {
        id: suspendMonitor
        property bool rearm: false
        // Only auto-suspend on battery so desktops and plugged-in laptops stay awake
        enabled: !rearm && !service.inhibited && HardwareService.hasBattery && !BatteryService.acOnline && IdleSettings.suspendTimeout > 0
        timeout: Math.max(1, IdleSettings.suspendTimeout)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) suspendProc.running = true
    }

    Connections {
        target: IdleSettings
        function onLockTimeoutChanged() {
            lockMonitor.rearm = true;
            Qt.callLater(() => { lockMonitor.rearm = false; });
        }
        function onScreenOffTimeoutChanged() {
            screenOffMonitor.rearm = true;
            lockedScreenOffMonitor.rearm = true;
            Qt.callLater(() => {
                screenOffMonitor.rearm = false;
                lockedScreenOffMonitor.rearm = false;
            });
        }
        function onLockedScreenOffTimeoutChanged() {
            lockedScreenOffMonitor.rearm = true;
            Qt.callLater(() => { lockedScreenOffMonitor.rearm = false; });
        }
        function onSuspendTimeoutChanged() {
            suspendMonitor.rearm = true;
            Qt.callLater(() => { suspendMonitor.rearm = false; });
        }
    }

    Connections {
        target: BarSettings
        function onCatIdlePauseSecChanged() {
            service.catInputIdle = false;
            catIdleMonitor.rearm = true;
            Qt.callLater(() => { catIdleMonitor.rearm = false; });
        }
    }

    IdleMonitor {
        id: catIdleMonitor
        property bool rearm: false
        enabled: !rearm && BarSettings.showCat && BarSettings.catIdlePauseEnabled && BarSettings.catIdlePauseSec > 0
        timeout: Math.max(1, BarSettings.catIdlePauseSec)
        respectInhibitors: false
        onIsIdleChanged: service.catInputIdle = isIdle
        onEnabledChanged: if (!enabled) service.catInputIdle = false
    }
}
