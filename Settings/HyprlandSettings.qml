pragma Singleton
import "."
import QtQuick
import Quickshell.Io

Item {
    id: hyprlandSettings

    // Layout & Borders
    property int gapsIn: 2
    property int gapsOut: 6
    property int gapsWorkspaces: 20
    property int borderSize: 2
    property int rounding: 13
    property int barMargins: 10

    // Opacity & Dimming
    property real activeOpacity: 1.0
    property real inactiveOpacity: 1.0
    property bool dimInactive: true
    property real dimStrength: 0.22

    // Blur & Shadows
    property bool blurEnabled: true
    property int blurSize: 4
    property int blurPasses: 1
    property real blurVibrancy: 0.5
    property bool blurXray: false
    property bool shadowEnabled: true
    property int shadowRange: 12

    // Touchpad Gestures
    property int gestureSwipeDistance: 700
    property real gestureSwipeCancelRatio: 0.15
    property bool gestureSwipeDirectionLock: true
    property bool gestureSwipeCreateNew: true

    // Pending batch queue so startup load / fast slider drags never drop updates
    property var _pendingUpdates: ({})

    // Logic to apply changes in real-time
    onGapsInChanged: applyLua("general.gaps_in", gapsIn)
    onGapsOutChanged: applyLua("general.gaps_out", gapsOut)
    onGapsWorkspacesChanged: applyLua("general.gaps_workspaces", gapsWorkspaces)
    onBorderSizeChanged: applyLua("general.border_size", borderSize)
    onRoundingChanged: applyLua("decoration.rounding", rounding)
    onActiveOpacityChanged: applyLua("decoration.active_opacity", Number(activeOpacity.toFixed(2)))
    onInactiveOpacityChanged: applyLua("decoration.inactive_opacity", Number(inactiveOpacity.toFixed(2)))
    onDimInactiveChanged: applyLua("decoration.dim_inactive", dimInactive)
    onDimStrengthChanged: applyLua("decoration.dim_strength", Number(dimStrength.toFixed(2)))
    onBlurEnabledChanged: applyLua("decoration.blur.enabled", blurEnabled)
    onBlurSizeChanged: applyLua("decoration.blur.size", blurSize)
    onBlurPassesChanged: applyLua("decoration.blur.passes", blurPasses)
    onBlurVibrancyChanged: applyLua("decoration.blur.vibrancy", Number(blurVibrancy.toFixed(2)))
    onBlurXrayChanged: applyLua("decoration.blur.xray", blurXray)
    onShadowEnabledChanged: applyLua("decoration.shadow.enabled", shadowEnabled)
    onShadowRangeChanged: applyLua("decoration.shadow.range", shadowRange)
    onGestureSwipeDistanceChanged: applyLua("gestures.workspace_swipe_distance", gestureSwipeDistance)
    onGestureSwipeCancelRatioChanged: applyLua("gestures.workspace_swipe_cancel_ratio", Number(gestureSwipeCancelRatio.toFixed(2)))
    onGestureSwipeDirectionLockChanged: applyLua("gestures.workspace_swipe_direction_lock", gestureSwipeDirectionLock)
    onGestureSwipeCreateNewChanged: applyLua("gestures.workspace_swipe_create_new", gestureSwipeCreateNew)
    onBarMarginsChanged: {
        BarSettings.marginTop = barMargins;
        BarSettings.marginLeft = barMargins;
        BarSettings.marginRight = barMargins;
    }

    function applyLua(path, value) {
        let next = Object.assign({}, _pendingUpdates);
        next[path] = value;
        _pendingUpdates = next;
        flushTimer.restart();
    }

    function _flushPending() {
        let keys = Object.keys(_pendingUpdates);
        if (keys.length === 0) return;

        let cmds = [];
        for (let i = 0; i < keys.length; i++) {
            let path = keys[i];
            let value = _pendingUpdates[path];
            let parts = path.split(".");
            let luaStr = "";
            if (parts.length === 2) {
                luaStr = "hl.config({ " + parts[0] + " = { " + parts[1] + " = " + value + " } })";
            } else if (parts.length === 3) {
                luaStr = "hl.config({ " + parts[0] + " = { " + parts[1] + " = { " + parts[2] + " = " + value + " } } })";
            }
            let keywordKey = path.replace(/\./g, ":");
            cmds.push("(hyprctl eval '" + luaStr + "' >/dev/null 2>&1 || hyprctl keyword " + keywordKey + " " + value + " >/dev/null 2>&1)");
        }
        _pendingUpdates = ({});

        execProc.command = ["sh", "-c", cmds.join("; ")];
        execProc.running = false;
        execProc.running = true;
    }

    Timer {
        id: flushTimer
        interval: 40
        repeat: false
        onTriggered: hyprlandSettings._flushPending()
    }

    Process { id: execProc }
}
