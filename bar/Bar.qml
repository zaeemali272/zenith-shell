// bar/Bar.qml
import ".."
import "./Menu"
import "./Right"
import "../services"
import "../Settings"
import "../components"
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: bar


    readonly property int activeTiledCount: {
        let ws = Hyprland.focusedWorkspace;
        if (!ws || !Hyprland.toplevels || !Hyprland.toplevels.values) return 0;
        let count = 0;
        let tls = Hyprland.toplevels.values;
        for (let i = 0; i < tls.length; i++) {
            let t = tls[i];
            if (t && t.workspace && t.workspace.id === ws.id && !t.floating) count++;
        }
        return count;
    }
    readonly property int adaptiveSideInset: (Theme.barIsSticky || (Theme.barIsCombined && Theme.barIsEdgeDocked)) ? 0 : (activeTiledCount > 1 ? Math.max(Theme.scaled(4), Math.round(Theme.barMarginLeft * 0.5)) : Theme.barMarginLeft)
    readonly property int adaptiveRightInset: (Theme.barIsSticky || (Theme.barIsCombined && Theme.barIsEdgeDocked)) ? 0 : (activeTiledCount > 1 ? Math.max(Theme.scaled(4), Math.round(Theme.barMarginRight * 0.5)) : Theme.barMarginRight)

    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Auto
    WlrLayershell.margins {
        top: Theme.barMarginTop
        bottom: Theme.barMarginBottom
        left: bar.adaptiveSideInset
        right: bar.adaptiveRightInset
    }

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Theme.barHeight
    implicitWidth: screen ? screen.width : Theme.screenWidth
    color: "transparent"
    visible: !Theme.barIsVertical && !HyprlandService.isFullscreen && !LockService.locked

    property bool roamingCatDocked: BarSettings.roamingCatOnEventsOnly
    property bool roamingCatLanding: false
    property real _lastRoamTimeMs: 0

    function triggerEventRoam() {
        if (BarSettings.showCat && BarSettings.roamingCat && BarSettings.roamingCatOnEventsOnly && bar.roamingCatDocked && !IdleService.catPausedByIdle) {
            let cooldownMs = BarSettings.roamingCatEventCooldownEnabled ? (Math.max(0, BarSettings.roamingCatEventCooldownSec) * 1000) : 0;
            if (cooldownMs > 0 && bar._lastRoamTimeMs > 0 && (Date.now() - bar._lastRoamTimeMs) < cooldownMs) {
                return;
            }
            bar._lastRoamTimeMs = Date.now();
            roamingCat.inRecallPortal = false;
            roamingCat.x = roamingCat.startX;
            bar.roamingCatLanding = false;
            bar.roamingCatDocked = false;
        }
    }

    function triggerCatPortalRecall() {
        if (!BarSettings.showCat || !BarSettings.roamingCat || !BarSettings.roamingCatHoverTeleport) return;
        if (bar.roamingCatDocked || roamingCat.inRecallPortal || !roamingCat.activeVisible) return;
        if (roamingCat.x >= roamingCat.approachX) return;
        roamingCat.recallX = roamingCat.x;
        roamingCat.recallP = 0.0;
        roamingCat.inRecallPortal = true;
    }

    Connections {
        target: BarSettings
        function onRoamingCatOnEventsOnlyChanged() {
            if (!BarSettings.roamingCatOnEventsOnly && bar.roamingCatDocked) {
                roamDockedTimer.restart();
            }
        }
        function onRoamingCatChanged() {
            if (!BarSettings.roamingCat) {
                bar.roamingCatDocked = false;
                bar.roamingCatLanding = false;
            } else if (BarSettings.roamingCatOnEventsOnly) {
                bar.roamingCatDocked = true;
                bar.roamingCatLanding = false;
            }
        }
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() { bar.triggerEventRoam(); }
        function onActiveToplevelChanged() { bar.triggerEventRoam(); }
    }

    Connections {
        target: VolumeService
        function onOutputVolumeChanged() { bar.triggerEventRoam(); }
    }

    Connections {
        target: BatteryService
        function onAcOnlineChanged() { bar.triggerEventRoam(); }
    }

    Connections {
        target: NotificationService
        function onNotificationsChanged() { bar.triggerEventRoam(); }
    }

    StyledRect {
        id: barVisual

        anchors.fill: parent

        color: Theme.barColor
        radius: Theme.barRadius || 0
        border.width: ((Theme.barIsCombined || Theme.barIsFilled) && Theme.barShowBorder && !Theme.barIsEdgeDocked) ? 1 : 0
        border.color: Theme.barRimBorderColor
        opacity: BarSettings.entryAnimation ? 0 : BarSettings.opacity
        y: BarSettings.entryAnimation ? -Theme.barHeight : 0

        // Subtle vertical glass sheen for depth in Combined mode
        Rectangle {
            visible: Theme.barIsCombined
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: Qt.rgba(255, 255, 255, Theme.isLight ? 0.22 : 0.045) }
                GradientStop { position: 0.45; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, Theme.isLight ? 0.03 : 0.14) }
            }
            z: 0
        }

        // Unique bottom hairline rim + subtle centered accent sheen for edge-docked combined bar
        Rectangle {
            visible: Theme.barIsCombined && Theme.barIsEdgeDocked && Theme.barShowBorder
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.barRimBorderColor
            z: 5
        }

        // Subtle unique accent shimmer bar along bottom edge under center module
        Rectangle {
            visible: Theme.barIsCombined && Theme.barShowBorder && centerSide.visible
            x: centerSide.x + Theme.scaled(18)
            width: Math.max(Theme.scaled(24), centerSide.width - Theme.scaled(36))
            height: 2
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 0
            radius: 1
            opacity: DynamicIslandService.active ? 0.95 : 0.45
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.accentColor }
                GradientStop { position: 1.0; color: "transparent" }
            }
            z: 6
            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        }

        // Subtle inner top highlight for floating combined bar
        Rectangle {
            visible: Theme.barIsCombined && !Theme.barIsEdgeDocked && Theme.barShowBorder
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Theme.barRadius
            anchors.rightMargin: Theme.barRadius
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Qt.rgba(255, 255, 255, Theme.isLight ? 0.45 : 0.14) }
                GradientStop { position: 1.0; color: "transparent" }
            }
            z: 5
        }

        ParallelAnimation {
            id: barEntryAnim

            NumberAnimation {
                target: barVisual
                property: "y"
                to: 0
                duration: BarSettings.animationDuration
                easing.type: Easing.OutQuint
            }

            NumberAnimation {
                target: barVisual
                property: "opacity"
                to: BarSettings.opacity
                duration: BarSettings.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        // --- DISMISS ON BAR CLICK ---
        MouseArea {
            anchors.fill: parent
            z: -1 // Bottom of stack, handles clicks on empty space
            // Ensure we capture clicks even on transparent background
            onPressed: (mouse) => mouse.accepted = true
            onClicked: {
                MenuService.closeAll();
            }
        }

        Component.onCompleted: {
            if (BarSettings.entryAnimation) {
                barEntryAnim.start();
                contentFadeAnim.start();
            }
        }
        
        NumberAnimation {
            id: contentFadeAnim
            targets: [leftSide, centerSide, rightLayout]
            property: "opacity"
            from: 0; to: 1
            duration: Theme.animNormal
            easing.type: Easing.OutCubic
        }

        // Logical state & timers for the roaming cat (visual renders in roamingCatOverlay below so it never clips)
        Item {
            id: roamingCat
            visible: false
            width: Theme.scaled(38)
            height: Theme.scaled(28)

            readonly property real startX: -width
            readonly property real dockX: Math.max(Theme.scaled(20), rightLayout.x + rightLayout.width - width - Theme.scaled(8))
            readonly property real approachX: Math.max(Theme.scaled(20), dockX - Theme.scaled(28))
            readonly property real centerX: x + width / 2

            readonly property bool catMakingRoom: false
            readonly property bool activeVisible: BarSettings.showCat && BarSettings.roamingCat && !bar.roamingCatDocked && !HyprlandService.isFullscreen && !LockService.locked && barVisual.width > 100

            readonly property var activeZone: {
                let cx = centerX;
                let pad = Theme.scaled(16);
                let lEnd = activeWindowPill.visible ? (activeWindowPill.x + activeWindowPill.width) : (leftSide.x + leftSide.width);
                let zones = [
                    { s: leftSide.x - pad, e: lEnd + pad, rawS: leftSide.x, rawE: lEnd },
                    { s: centerSide.x - pad, e: centerSide.x + centerSide.width + pad, rawS: centerSide.x, rawE: centerSide.x + centerSide.width },
                    { s: rightLayout.x - pad, e: rightLayout.x + rightLayout.width + pad, rawS: rightLayout.x, rawE: rightLayout.x + rightLayout.width }
                ];
                for (let i = 0; i < zones.length; i++) {
                    let z = zones[i];
                    if (z.e > z.s && cx >= z.s && cx <= z.e) {
                        let endEdge = (i === 2) ? (dockX + width / 2) : z.e;
                        let denom = Math.max(1, endEdge - z.s);
                        return { s: z.rawS, e: z.rawE, p: Math.min(1.0, Math.max(0.0, (cx - z.s) / denom)), w: denom, isLeft: i === 0, isRight: i === 2 };
                    }
                }
                return null;
            }
            readonly property bool isPortalMode: (BarSettings.roamingCatStyle || "swoop") === "portal"
            readonly property bool inPortalZone: isPortalMode && activeZone !== null
            readonly property bool inRightPortal: inPortalZone && activeZone.isRight
            property bool inRecallPortal: false
            property real recallX: 0
            property real recallP: 0
            readonly property bool isAnyPortal: inPortalZone || inRecallPortal
            readonly property bool isLeaping: !isPortalMode && !inRecallPortal && activeZone !== null
            readonly property bool isRocketLeap: isLeaping && activeZone.w > Theme.scaled(100)
            readonly property real jumpArc: isLeaping ? Math.sin(activeZone.p * Math.PI) : 0
            readonly property real jumpTilt: isLeaping ? (Math.cos(activeZone.p * Math.PI) * (isRocketLeap ? 10 : 6)) : 0
            x: startX

            Timer {
                id: roamDockedTimer
                interval: BarSettings.roamingCatPauseSec > 0 ? (BarSettings.roamingCatPauseSec * 1000) : 900
                repeat: false
                onTriggered: {
                    if (!BarSettings.roamingCatOnEventsOnly && !IdleService.catPausedByIdle) {
                        bar._lastRoamTimeMs = Date.now();
                        roamingCat.x = roamingCat.startX;
                        bar.roamingCatLanding = false;
                        bar.roamingCatDocked = false;
                    }
                }
            }

            Connections {
                target: IdleService
                function onCatPausedByIdleChanged() {
                    if (!IdleService.catPausedByIdle && bar.roamingCatDocked && !BarSettings.roamingCatOnEventsOnly && !roamDockedTimer.running) {
                        roamDockedTimer.restart();
                    }
                }
            }

            Timer {
                id: roamMoveTimer
                interval: 33
                repeat: true
                running: roamingCat.activeVisible
                onTriggered: {
                    if (roamingCat.inRecallPortal) {
                        let np = roamingCat.recallP + 0.052;
                        if (np >= 0.45 && !bar.roamingCatLanding) {
                            bar.roamingCatLanding = true;
                        }
                        if (np >= 1.0) {
                            roamingCat.inRecallPortal = false;
                            roamingCat.x = roamingCat.dockX;
                            bar.roamingCatDocked = true;
                            bar.roamingCatLanding = false;
                            bar._lastRoamTimeMs = Date.now();
                            if (!BarSettings.roamingCatOnEventsOnly) {
                                roamDockedTimer.restart();
                            }
                            return;
                        }
                        roamingCat.recallP = np;
                        return;
                    }
                    let baseSpeed = Math.max(0.8, Theme.scale * BarSettings.roamingCatSpeed * 1.0);
                    let speed = (roamingCat.inRightPortal && roamingCat.activeZone && roamingCat.activeZone.p >= 0.52)
                        ? (baseSpeed * 0.55)
                        : (roamingCat.inPortalZone
                            ? (baseSpeed * 1.15)
                            : (roamingCat.isRocketLeap ? (baseSpeed * 2.6) : (roamingCat.isLeaping ? (baseSpeed * 1.35) : baseSpeed)));
                    let nx = roamingCat.x + speed;

                    // Expand the battery/quick-settings pill as the cat leaps into it
                    if (nx >= roamingCat.approachX && !bar.roamingCatLanding) {
                        bar.roamingCatLanding = true;
                    }

                    // Land inside the battery pill and keep running there
                    if (nx >= roamingCat.dockX) {
                        bar.roamingCatDocked = true;
                        bar.roamingCatLanding = false;
                        bar._lastRoamTimeMs = Date.now();
                        if (!BarSettings.roamingCatOnEventsOnly) {
                            roamDockedTimer.restart();
                        }
                        return;
                    }

                    roamingCat.x = nx;
                }
            }

            Timer {
                id: roamCatFrameTimer
                property int frameCount: 0
                interval: {
                    let base = 140;
                    switch (PowerProfileService.currentProfile) {
                        case "performance": base = 110; break;
                        case "balanced": base = 140; break;
                        default: base = 175; break;
                    }
                    return Math.max(55, Math.round(base * (2.0 / Math.max(1, BarSettings.roamingCatSpeed))));
                }
                running: roamingCat.activeVisible
                repeat: true
                onTriggered: frameCount++
            }
        }

        // --- LEFT WELL (Combined capsule behind Workspaces + Active Window) ---
        StyledRect {
            id: leftWell
            readonly property bool combinedWithActive: activeWindowPill.isInsideLeftWell && activeWindowPill.visible
            visible: (Theme.barIsCombined && Theme.barInnerModules) || (!Theme.barIsUnified && combinedWithActive)
            anchors.verticalCenter: leftSide.verticalCenter
            x: leftSide.x - (Theme.barIsCombined ? Theme.scaled(5) : 0)
            width: leftSide.width + (combinedWithActive ? (activeWindowPill.width + Theme.scaled(6)) : 0) + (Theme.barIsCombined ? Theme.scaled(10) : 0)
            Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.InOutCubic } }
            height: Theme.pillHeight
            topLeftRadius: Theme.barIsSticky ? 0 : (Theme.barIsCombined ? Theme.pillRadius : height / 2)
            topRightRadius: Theme.barIsSticky ? 0 : (Theme.barIsCombined ? Theme.pillRadius : height / 2)
            bottomLeftRadius: Theme.barIsSticky ? 0 : (Theme.barIsCombined ? Theme.pillRadius : height / 2)
            bottomRightRadius: Theme.barIsSticky ? Theme.scaled(14) : (Theme.barIsCombined ? Theme.pillRadius : height / 2)
            color: Theme.barIsCombined ? Theme.barModuleBg : Theme.pillColor
            border.color: Theme.barIsCombined ? Theme.barModuleBorder : Theme.barPillBorderColor
            border.width: Theme.barIsCombined ? 1 : Theme.barPillBorderWidth
            opacity: leftSide.opacity
            z: 0
        }

        // --- LEFT SIDE ---
        Left {
            id: leftSide
            anchors.left: parent.left
            anchors.leftMargin: Theme.barIsCombined
                ? (Theme.barIsEdgeDocked ? Theme.scaled(10) : Theme.scaled(8))
                : (Theme.barIsFilled ? Theme.scaled(8) : 0)
            anchors.verticalCenter: parent.verticalCenter
            height: Theme.pillHeight
            opacity: BarSettings.entryAnimation ? 0 : 1
            z: 1
            Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.InOutCubic } }
        }

        // Active Window Title pill (separate pill, combined inside leftWell, or hidden when inside workspace)
        StyledRect {
            id: activeWindowPill
            readonly property string effectiveMode: BarSettings.activeWindowMode || (BarSettings.combineActiveWindow ? "combined" : "separate")
            readonly property bool isInsideWorkspace: effectiveMode === "workspace"
            readonly property bool isInsideLeftWell: !isInsideWorkspace && effectiveMode === "combined" && (Theme.barIsCombined ? Theme.barInnerModules : !Theme.barIsUnified)
            readonly property var activeTl: {
                if (Hyprland.activeToplevel) return Hyprland.activeToplevel;
                let ws = Hyprland.focusedWorkspace;
                if (ws && Hyprland.toplevels && Hyprland.toplevels.values) {
                    let tls = Hyprland.toplevels.values;
                    for (let i = 0; i < tls.length; i++) {
                        let t = tls[i];
                        if (t && t.workspace && t.workspace.id === ws.id) return t;
                    }
                }
                return null;
            }
            readonly property var activeIpc: (activeTl && activeTl.lastIpcObject) ? activeTl.lastIpcObject : null
            readonly property bool focusedWsHasWindows: {
                let ws = Hyprland.focusedWorkspace;
                if (!ws) return false;
                if (ws.toplevels && ws.toplevels.values && ws.toplevels.values.length > 0) return true;
                if (ws.lastIpcObject && ws.lastIpcObject.windows !== undefined) return ws.lastIpcObject.windows > 0;
                if (Hyprland.toplevels && Hyprland.toplevels.values) {
                    let tls = Hyprland.toplevels.values;
                    for (let i = 0; i < tls.length; i++) {
                        if (tls[i] && tls[i].workspace && tls[i].workspace.id === ws.id) return true;
                    }
                }
                return false;
            }
            readonly property string rawTitle: activeTl ? (activeTl.title || "") : ((focusedWsHasWindows && Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.lastIpcObject && Hyprland.focusedWorkspace.lastIpcObject.lastwindowtitle) ? String(Hyprland.focusedWorkspace.lastIpcObject.lastwindowtitle) : "")
            readonly property string rawClass: activeTl ? ((activeIpc && (activeIpc.initialClass || activeIpc.class)) || (activeTl.wayland && activeTl.wayland.appId) || activeTl.appId || "") : ((focusedWsHasWindows && Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.lastIpcObject && Hyprland.focusedWorkspace.lastIpcObject.lastwindow) ? String(Hyprland.focusedWorkspace.lastIpcObject.lastwindow) : "")
            readonly property int activeTlWsId: (activeTl && activeTl.workspace && activeTl.workspace.id !== undefined)
                ? activeTl.workspace.id
                : ((activeIpc && activeIpc.workspace && activeIpc.workspace.id !== undefined) ? activeIpc.workspace.id : -1)
            readonly property bool activeTlOnFocusedWs: !Hyprland.focusedWorkspace || activeTlWsId === -1 || activeTlWsId === Hyprland.focusedWorkspace.id
            readonly property string displayTitle: activeTlOnFocusedWs ? Theme.formatWindowTitle(rawTitle, rawClass, BarSettings.activeWindowTitleStyle) : ""
            readonly property string symbolicGlyph: {
                let c = (rawClass || "").toLowerCase();
                let t = (rawTitle || "").toLowerCase();
                if (c.includes("kitty") || c.includes("alacritty") || c.includes("foot") || c.includes("wezterm") || c.includes("ghostty") || c.includes("konsole") || c.includes("term")) return "󰆍";
                if (c.includes("firefox") || c === "zen" || c.includes("zen-browser") || c.includes("chrom") || c.includes("brave") || c.includes("vivaldi") || c.includes("edge")) return "󰈹";
                if (c.includes("code") || c.includes("vscod") || c.includes("zed") || c.includes("nvim") || c.includes("cursor") || t.startsWith("nvim")) return "󰨞";
                if (c.includes("discord") || c.includes("vesktop") || c.includes("telegram") || c.includes("slack")) return "󰙯";
                if (c.includes("spotify") || c.includes("music") || c.includes("mpv") || c.includes("vlc")) return "󰎆";
                if (c.includes("thunar") || c.includes("nautilus") || c.includes("dolphin") || c.includes("files")) return "󰉋";
                if (c.includes("obsidian") || c.includes("notion") || c.includes("note")) return "󰎚";
                return "󰣆";
            }
            readonly property bool fitsSpace: (leftSide.x + leftSide.width + Theme.scaled(16) + width) < (rightLayout.x - Theme.scaled(12))

            property bool popupOpen: false
            property bool popupHovered: false
            property rect lockedPopupRect: Qt.rect(0, 0, 0, 0)

            visible: BarSettings.showActiveWindow && !isInsideWorkspace && displayTitle !== "" && fitsSpace
            Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.InOutCubic } }
            anchors.left: leftSide.right
            anchors.leftMargin: isInsideLeftWell ? Theme.scaled(0) : (Theme.barIsCombined ? Theme.scaled(10) : Theme.pillSpacing)
            anchors.verticalCenter: parent.verticalCenter
            height: isInsideLeftWell ? (Theme.pillHeight - Theme.scaled(6)) : (Theme.barIsCombined ? (Theme.pillHeight - Theme.scaled(2)) : Theme.pillHeight)
            width: Math.min(Theme.scaled(220), activeWinRow.implicitWidth + (isInsideLeftWell ? Theme.scaled(22) : Theme.scaled(20)))
            radius: isInsideLeftWell ? height / 2 : Theme.pillRadius
            color: (activeWinMouse.containsMouse || popupOpen)
                ? (Theme.barIsCombined ? Theme.barModuleBgHover : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.14))
                : (isInsideLeftWell
                    ? "transparent"
                    : (Theme.barIsCombined
                        ? (Theme.barInnerModules ? Theme.barModuleBg : "transparent")
                        : Theme.pillColor))
            border.color: (activeWinMouse.containsMouse || popupOpen)
                ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.45)
                : (isInsideLeftWell
                    ? "transparent"
                    : (Theme.barIsCombined
                        ? (Theme.barInnerModules ? Theme.barModuleBorder : "transparent")
                        : Theme.barPillBorderColor))
            border.width: (activeWinMouse.containsMouse || popupOpen)
                ? 1
                : (isInsideLeftWell
                    ? 0
                    : (Theme.barIsCombined
                        ? (Theme.barInnerModules ? 1 : 0)
                        : Theme.barPillBorderWidth))
            opacity: leftSide.opacity
            z: 1

            // Subtle divider between Workspaces and Active Window when combined
            Rectangle {
                id: activeWinDivider
                visible: activeWindowPill.isInsideLeftWell
                anchors.left: parent.left
                anchors.leftMargin: Theme.scaled(2)
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: Theme.scaled(12)
                color: Theme.glassBorder
            }

            onVisibleChanged: {
                if (!visible) {
                    activeWinShowTimer.stop();
                    activeWinHideTimer.stop();
                    popupOpen = false;
                }
            }

            readonly property bool triggerHovered: leftSide.activeWinHovered || (activeWindowPill.visible && activeWinMouse.containsMouse)
            readonly property Item popupAnchorItem: (leftSide.activeWinHovered && leftSide.activeWinAnchorItem)
                ? leftSide.activeWinAnchorItem
                : ((isInsideWorkspace && leftSide.activeWinAnchorItem) ? leftSide.activeWinAnchorItem : activeWindowPill)
            readonly property int popupTargetWsId: (leftSide.activeWinHovered && leftSide.hoveredWorkspaceId > 0)
                ? leftSide.hoveredWorkspaceId
                : (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1)
            readonly property string popupTargetWsName: (leftSide.activeWinHovered && leftSide.hoveredWorkspaceId > 0)
                ? leftSide.hoveredWorkspaceName
                : (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.name ? String(Hyprland.focusedWorkspace.name) : "")

            property int lockedTargetWsId: -1
            property string lockedTargetWsName: ""

            onTriggerHoveredChanged: {
                if (triggerHovered) {
                    activeWinHideTimer.stop();
                    activeWinShowTimer.restart();
                } else {
                    activeWinShowTimer.stop();
                    activeWinHideTimer.restart();
                }
            }

            Timer {
                id: activeWinShowTimer
                interval: 180
                repeat: false
                onTriggered: {
                    if (activeWindowPill.triggerHovered && BarSettings.showActiveWindow
                        && !QuickSettingsService.qsVisible && !DynamicIslandService.active) {
                        activeWinHideTimer.stop();
                        MenuService.activeBarTooltip = "activeWindow";
                        activeWindowPill.lockedTargetWsId = activeWindowPill.popupTargetWsId;
                        activeWindowPill.lockedTargetWsName = activeWindowPill.popupTargetWsName;
                        let target = activeWindowPill.popupAnchorItem;
                        let rect = target.mapToItem(null, 0, 0, target.width, target.height);
                        activeWindowPill.lockedPopupRect = Qt.rect(rect.x, rect.y, rect.width, rect.height);
                        activeWindowPill.popupOpen = true;
                    }
                }
            }

            Timer {
                id: activeWinHideTimer
                interval: 300
                repeat: false
                onTriggered: {
                    if (!activeWindowPill.triggerHovered && !activeWindowPill.popupHovered) {
                        activeWindowPill.popupOpen = false;
                        activeWindowPill.lockedPopupRect = Qt.rect(0, 0, 0, 0);
                        if (MenuService.activeBarTooltip === "activeWindow") MenuService.activeBarTooltip = "";
                    }
                }
            }

            Connections {
                target: MenuService
                function onActiveBarTooltipChanged() {
                    if (MenuService.activeBarTooltip !== "activeWindow") {
                        activeWinShowTimer.stop();
                        activeWindowPill.popupOpen = false;
                    }
                }
            }

            Connections {
                target: QuickSettingsService
                function onQsVisibleChanged() {
                    if (QuickSettingsService.qsVisible) {
                        activeWinShowTimer.stop();
                        activeWindowPill.popupOpen = false;
                    }
                }
            }

            Connections {
                target: DynamicIslandService
                function onActiveChanged() {
                    if (DynamicIslandService.active) {
                        activeWinShowTimer.stop();
                        activeWindowPill.popupOpen = false;
                    }
                }
            }

            Row {
                id: activeWinRow
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: activeWindowPill.isInsideLeftWell ? undefined : parent.horizontalCenter
                anchors.left: activeWindowPill.isInsideLeftWell ? parent.left : undefined
                anchors.leftMargin: activeWindowPill.isInsideLeftWell ? Theme.scaled(11) : 0
                spacing: Theme.scaled(6)

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: activeWindowPill.symbolicGlyph
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(12.5)
                    color: (activeWinMouse.containsMouse || activeWindowPill.popupOpen) ? Theme.accentColor : Theme.barIconColor
                    Behavior on color { ColorAnimation { duration: Theme.animEffectsFast } }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, Theme.scaled(185))
                    text: activeWindowPill.displayTitle
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.scaled(11.5)
                    font.weight: Font.Medium
                    color: Theme.text
                }
            }

            MouseArea {
                id: activeWinMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onContainsMouseChanged: {
                    if (containsMouse) {
                        activeWinHideTimer.stop();
                        activeWinShowTimer.restart();
                    } else {
                        activeWinShowTimer.stop();
                        activeWinHideTimer.restart();
                    }
                }
                onClicked: (mouse) => {
                    activeWinShowTimer.stop();
                    if (mouse.button === Qt.RightButton) {
                        activeWindowPill.popupOpen = false;
                        HyprlandService.toggleFloating();
                    } else if (mouse.button === Qt.MiddleButton) {
                        activeWindowPill.popupOpen = false;
                        HyprlandService.closeWindow();
                    } else {
                        if (!activeWindowPill.popupOpen) {
                            MenuService.activeBarTooltip = "activeWindow";
                            activeWindowPill.lockedTargetWsId = activeWindowPill.popupTargetWsId;
                            activeWindowPill.lockedTargetWsName = activeWindowPill.popupTargetWsName;
                            let target = activeWindowPill.popupAnchorItem;
                            let rect = target.mapToItem(null, 0, 0, target.width, target.height);
                            activeWindowPill.lockedPopupRect = Qt.rect(rect.x, rect.y, rect.width, rect.height);
                        }
                        activeWindowPill.popupOpen = !activeWindowPill.popupOpen;
                    }
                }
            }

            // Workspace & Window Manager hover popup
            Loader {
                id: activeWinPopupLoader
                active: activeWindowPill.popupOpen && BarSettings.showActiveWindow
                        && !QuickSettingsService.qsVisible && !DynamicIslandService.active

                sourceComponent: PopupWindow {
                    id: activeWinPopup

                    visible: true
                    color: "transparent"

                    function updateHoverState() {
                        let isHov = activeWinPopupHover && activeWinPopupHover.hovered;
                        activeWindowPill.popupHovered = isHov;
                        if (isHov) {
                            activeWinHideTimer.stop();
                        } else {
                            activeWinHideTimer.restart();
                        }
                    }

                    Component.onCompleted: {
                        activeWinPopup.updateHoverState();
                        activeWinOpenAnim.restart();
                    }
                    Component.onDestruction: {
                        activeWindowPill.popupHovered = false;
                    }

                    anchor.window: activeWindowPill.QsWindow.window
                    anchor.rect: activeWindowPill.lockedPopupRect.width > 0
                        ? activeWindowPill.lockedPopupRect
                        : activeWindowPill.popupAnchorItem.mapToItem(null, 0, 0, activeWindowPill.popupAnchorItem.width, activeWindowPill.popupAnchorItem.height)
                    anchor.edges: Edges.Bottom
                    anchor.gravity: Edges.Bottom

                    implicitWidth: activeWinContent.implicitWidth
                    implicitHeight: activeWinContent.implicitHeight + Theme.scaled(14)

                    Shortcut {
                        sequences: ["Escape"]
                        onActivated: activeWindowPill.popupOpen = false
                    }

                    ParallelAnimation {
                        id: activeWinOpenAnim
                        NumberAnimation {
                            target: activeWinAnimWrap
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: 210
                            easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            target: activeWinAnimWrap
                            property: "scale"
                            from: 0.94
                            to: 1.0
                            duration: 230
                            easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            target: activeWinPopTranslate
                            property: "y"
                            from: -8
                            to: 0
                            duration: 230
                            easing.type: Easing.OutCubic
                        }
                    }

                    Item {
                        anchors.fill: parent

                        Item {
                            id: activeWinAnimWrap
                            y: Theme.scaled(7)
                            width: activeWinContent.implicitWidth
                            height: activeWinContent.implicitHeight
                            transformOrigin: Item.TopLeft
                            transform: Translate { id: activeWinPopTranslate; y: -8 }

                            ActiveWindowPopup {
                                id: activeWinContent
                                hovered: activeWindowPill.popupHovered
                                targetWorkspaceId: activeWindowPill.lockedTargetWsId
                                targetWorkspaceName: activeWindowPill.lockedTargetWsName
                                onRequestClose: activeWindowPill.popupOpen = false
                            }
                        }

                        // Full-window hover detection (HoverHandler never blocks child MouseAreas)
                        HoverHandler {
                            id: activeWinPopupHover
                            onHoveredChanged: activeWinPopup.updateHoverState()
                        }
                    }
                }
            }
        }

        // Subtle divider after left zone in combined mode (flat / no inner modules or subtle accent cue)
        Rectangle {
            visible: Theme.barIsCombined && Theme.barShowDividers && !Theme.barInnerModules
            anchors.left: leftSide.right
            anchors.leftMargin: Theme.scaled(10)
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: Math.round(Theme.barHeight * 0.48)
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.barDividerColor }
                GradientStop { position: 1.0; color: "transparent" }
            }
            z: 1
        }

        // --- CENTER WELL (Combined mode tonal capsule behind Clock / Media / Weather) ---
        Rectangle {
            id: centerWell
            visible: Theme.barIsCombined && Theme.barInnerModules && centerSide.visible && !DynamicIslandService.active
            anchors.verticalCenter: centerSide.verticalCenter
            x: centerSide.x - Theme.scaled(5)
            width: centerSide.width + Theme.scaled(10)
            height: Theme.pillHeight
            radius: Theme.pillRadius
            color: Theme.barModuleBg
            border.color: Theme.barModuleBorder
            border.width: 1
            antialiasing: true
            opacity: centerSide.opacity
            z: 0
        }

        // --- PERFECT CENTER ---
        Center {
            id: centerSide
            anchors.verticalCenter: parent.verticalCenter
            height: Theme.pillHeight
            opacity: BarSettings.entryAnimation ? 0 : 1
            z: 1
            Behavior on x { enabled: !DynamicIslandService.suppressBarAnim; NumberAnimation { duration: 280; easing.type: Easing.InOutCubic } }
            
            x: {
                let screenW = (screen ? screen.width : Theme.screenWidth);
                let absoluteCenter = screenW / 2;
                let marginLeft = bar.adaptiveSideInset;
                
                // Calculate position relative to the bar window
                let preferredX = (absoluteCenter - marginLeft) - (width / 2);
                
                let leftEnd = activeWindowPill.visible ? (activeWindowPill.x + activeWindowPill.width) : (leftSide.x + leftSide.width);
                let leftBound = leftEnd + Theme.pillGap + (Theme.barIsCombined ? Theme.scaled(8) : 0);
                let rightBound = rightLayout.x - width - Theme.pillGap - (Theme.barIsCombined ? Theme.scaled(8) : 0);
                
                // If it can fit in the absolute center, put it there.
                // If the right side is pushing it, move it left.
                // But don't let it overlap the left side.
                return Math.max(leftBound, Math.min(preferredX, rightBound));
            }

            // Hide only if the available space is smaller than the widget itself
            visible: {
                let extra = Theme.barIsCombined ? Theme.scaled(16) : 0;
                let leftEnd = activeWindowPill.visible ? (activeWindowPill.x + activeWindowPill.width) : (leftSide.x + leftSide.width);
                let availableSpace = rightLayout.x - leftEnd - (Theme.pillGap * 2) - extra;
                return width <= availableSpace;
            }
        }

        // Subtle divider before right zone in combined mode (flat mode)
        Rectangle {
            visible: Theme.barIsCombined && Theme.barShowDividers && !Theme.barInnerModules
            anchors.right: rightLayout.left
            anchors.rightMargin: Theme.scaled(10)
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: Math.round(Theme.barHeight * 0.48)
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.barDividerColor }
                GradientStop { position: 1.0; color: "transparent" }
            }
            z: 1
        }

        // --- RIGHT UNIFIED WELL (Combined mode tonal capsule wrapping Tray + Resources + Cluster) ---
        Rectangle {
            id: rightWell
            visible: Theme.barIsCombined && Theme.barInnerModules
            anchors.verticalCenter: rightLayout.verticalCenter
            x: rightLayout.x - Theme.scaled(5)
            width: rightLayout.width + Theme.scaled(10)
            height: Theme.pillHeight
            radius: Theme.pillRadius
            color: Theme.barModuleBg
            border.color: Theme.barModuleBorder
            border.width: 1
            antialiasing: true
            opacity: rightLayout.opacity
            z: 0
        }

        // --- RIGHT SIDE ---
        RowLayout {
            id: rightLayout
            anchors.right: parent.right
            anchors.rightMargin: (Theme.barIsCombined
                ? (Theme.barIsEdgeDocked ? Theme.scaled(10) : Theme.scaled(8))
                : (Theme.barIsFilled ? Theme.scaled(8) : 0))
                + (roamingCat.catMakingRoom ? Theme.scaled(36) : 0)
            Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            anchors.verticalCenter: parent.verticalCenter
            height: Theme.pillHeight
            spacing: Theme.barIsCombined ? Theme.scaled(5) : Theme.pillSpacing
            opacity: BarSettings.entryAnimation ? 0 : 1
            z: 1

            // Live Screen Recording Indicator Pill (click to stop & save)
            Rectangle {
                id: recordingPill
                visible: RecordingService.recording
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: recRow.implicitWidth + Theme.scaled(18)
                height: Theme.barIsCombined ? (Theme.pillHeight - Theme.scaled(6)) : Theme.pillHeight
                radius: height / 2
                color: recMouse.containsMouse
                    ? Qt.rgba(Theme.powerRed.r, Theme.powerRed.g, Theme.powerRed.b, 0.28)
                    : Theme.pillColor
                border.color: Theme.powerRed
                border.width: 1

                Row {
                    id: recRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(5)

                    Rectangle {
                        id: recDot
                        width: Theme.scaled(7)
                        height: Theme.scaled(7)
                        radius: width / 2
                        color: Theme.powerRed
                        anchors.verticalCenter: parent.verticalCenter

                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: recordingPill.visible
                            NumberAnimation { from: 1.0; to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.25; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: RecordingService.formattedTime
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(10.5)
                        font.weight: Font.Bold
                        color: Theme.powerRed
                    }
                }

                MouseArea {
                    id: recMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.MiddleButton) {
                            HyprlandService.execCmd('xdg-open "${XDG_VIDEOS_DIR:-$HOME/Videos}/Recordings"');
                        } else {
                            RecordingService.stop();
                        }
                    }
                }
            }

            Tray {
                id: trayWidget
                menuRef: trayPopup
            }

            // Combined divider: Tray | Resources
            Rectangle {
                visible: Theme.barIsCombined && Theme.barShowDividers && trayWidget.visible && resourcesWidget.visible
                width: 1
                Layout.preferredWidth: 1
                Layout.preferredHeight: Math.round(Theme.pillHeight * 0.52)
                Layout.alignment: Qt.AlignVCenter
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Theme.barDividerColor }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
            
            StyledRect {
                id: rightStatusWell
                readonly property bool joinCluster: !Theme.barIsUnified && BarSettings.combineResourcesWithBattery && resourcesWidget.visible && quickSettingsCluster.visible
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: Theme.pillHeight
                height: Theme.pillHeight
                implicitWidth: joinedStatusRow.implicitWidth + (joinCluster ? Theme.scaled(20) : 0)
                width: implicitWidth
                topLeftRadius: Theme.barIsSticky ? 0 : height / 2
                topRightRadius: Theme.barIsSticky ? 0 : height / 2
                bottomLeftRadius: Theme.barIsSticky ? Theme.scaled(14) : height / 2
                bottomRightRadius: Theme.barIsSticky ? 0 : height / 2
                color: joinCluster ? Theme.pillColor : "transparent"
                border.color: joinCluster ? Theme.barPillBorderColor : "transparent"
                border.width: joinCluster ? Theme.barPillBorderWidth : 0

                RowLayout {
                    id: joinedStatusRow
                    anchors.centerIn: parent
                    height: Theme.pillHeight
                    spacing: Theme.barIsCombined ? Theme.scaled(6) : (rightStatusWell.joinCluster ? Theme.scaled(8) : Theme.pillSpacing)

                Resources { 
                    id: resourcesWidget
                    visible: (WidgetSettings.enableResources || (WidgetSettings.enableNetwork && HardwareService.hasNetworking)) && !Theme.isSmallScreen
                    joinedInCluster: rightStatusWell.joinCluster
                }

                // Combined divider: (Resources) | Audio & Brightness
                Rectangle {
                    visible: Theme.barIsCombined && Theme.barShowDividers && BarSettings.showAudioBrightness && (trayWidget.visible || resourcesWidget.visible)
                    width: 1
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: Math.round(Theme.pillHeight * 0.52)
                    Layout.alignment: Qt.AlignVCenter
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Theme.barDividerColor }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                // End-4 style interactive Volume & Brightness chips
                Row {
                    id: audioBrightRow
                    visible: Theme.barIsCombined && BarSettings.showAudioBrightness
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Theme.scaled(6)

                    // Volume readout (click -> volume tab, middle/right -> mute, scroll -> adjust)
                    Rectangle {
                        id: barVolChip
                        height: Theme.pillHeight - Theme.scaled(6)
                        width: volChipRow.implicitWidth + Theme.scaled(12)
                        radius: height / 2
                        color: volChipMouse.containsMouse ? Theme.barModuleBgHover : "transparent"

                        Row {
                            id: volChipRow
                            anchors.centerIn: parent
                            spacing: Theme.scaled(4)
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Theme.volumeIconFor(VolumeService.muted, VolumeService.outputVolume)
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.barStatusIconSize
                                color: VolumeService.muted ? Theme.red : Theme.barIconColor
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: VolumeService.muted ? "MUTE" : (VolumeService.outputVolume + "%")
                                font.family: "JetBrains Mono"
                                font.pixelSize: Theme.barStatusTextSize
                                font.weight: Font.DemiBold
                                color: VolumeService.muted ? Theme.red : Theme.text
                            }
                        }

                        MouseArea {
                            id: volChipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: (mouse) => {
                                if (mouse.button === Qt.MiddleButton || mouse.button === Qt.RightButton) VolumeService.toggleMute();
                                else QuickSettingsService.toggle("volume");
                            }
                        }

                        WheelHandler {
                            onWheel: (event) => {
                                let step = event.angleDelta.y > 0 ? 5 : -5;
                                VolumeService.setOutputVolume(VolumeService.outputVolume + step);
                            }
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        }
                    }

                    // Brightness readout (click -> quick settings, scroll -> adjust)
                    Rectangle {
                        id: barBrightChip
                        visible: HardwareService.hasBacklight && BrightnessService.maxBrightness > 0
                        height: Theme.pillHeight - Theme.scaled(6)
                        width: brightChipRow.implicitWidth + Theme.scaled(12)
                        radius: height / 2
                        color: brightChipMouse.containsMouse ? Theme.barModuleBgHover : "transparent"

                        Row {
                            id: brightChipRow
                            anchors.centerIn: parent
                            spacing: Theme.scaled(4)
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Theme.brightnessIconFor(BrightnessService.percentage)
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.barStatusIconSize
                                color: Theme.barIconColor
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: BrightnessService.percentage + "%"
                                font.family: "JetBrains Mono"
                                font.pixelSize: Theme.barStatusTextSize
                                font.weight: Font.DemiBold
                                color: Theme.text
                            }
                        }

                        MouseArea {
                            id: brightChipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: QuickSettingsService.toggle("main")
                        }

                        WheelHandler {
                            onWheel: (event) => {
                                let step = event.angleDelta.y > 0 ? 5 : -5;
                                BrightnessService.setBrightness(BrightnessService.percentage + step);
                            }
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        }
                    }
                }

                // Combined divider: (Tray or Resources or Audio) | QuickSettingsCluster
                Rectangle {
                    visible: Theme.barIsCombined && Theme.barShowDividers && (trayWidget.visible || resourcesWidget.visible || audioBrightRow.visible)
                    width: 1
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: Math.round(Theme.pillHeight * 0.52)
                    Layout.alignment: Qt.AlignVCenter
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Theme.barDividerColor }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }
                
                QuickSettingsCluster {
                    id: quickSettingsCluster
                    catDockedOrLanding: bar.roamingCatDocked || bar.roamingCatLanding
                    catDocked: bar.roamingCatDocked
                    joinedInCluster: rightStatusWell.joinCluster
                    HoverHandler {
                        onHoveredChanged: if (hovered) bar.triggerCatPortalRecall()
                    }
                }
                }
            }
        }
    }

    TrayMenu {
        id: trayPopup
        anchor.window: bar
    }

    // Click-through overlay window so the roaming cat can swoop cleanly under pills without clipping
    PanelWindow {
        id: roamingCatOverlay
        screen: bar.screen
        visible: roamingCat.activeVisible
        color: "transparent"

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "zenith-roaming-cat"
        mask: Region {}

        anchors {
            top: true
            left: true
            right: true
        }

        implicitHeight: Theme.barMarginTop + Theme.barHeight + Theme.scaled(48)

        Item {
            id: roamingCatClip
            clip: roamingCat.isAnyPortal
            x: {
                if (roamingCat.inRecallPortal) return 0;
                if (!roamingCat.inPortalZone || !roamingCat.activeZone) return 0;
                if (roamingCat.inRightPortal) return 0;
                if (roamingCat.activeZone.p >= 0.48) return bar.adaptiveSideInset + roamingCat.activeZone.e;
                return 0;
            }
            y: 0
            width: {
                if (roamingCat.inRecallPortal) {
                    if (roamingCat.recallP < 0.45) return Math.max(0, bar.adaptiveSideInset + roamingCat.recallX + roamingCat.width / 2);
                    return parent.width;
                }
                if (!roamingCat.inPortalZone || !roamingCat.activeZone) return parent.width;
                if (roamingCat.inRightPortal) return parent.width;
                if (roamingCat.activeZone.p < 0.48) return Math.max(0, bar.adaptiveSideInset + roamingCat.activeZone.s);
                return Math.max(0, parent.width - x);
            }
            height: {
                if (roamingCat.inRecallPortal && roamingCat.recallP >= 0.45) {
                    return Theme.barMarginTop + Theme.barHeight + Theme.scaled(5);
                }
                if (roamingCat.inRightPortal && roamingCat.activeZone && roamingCat.activeZone.p >= 0.48) {
                    return Theme.barMarginTop + Theme.barHeight + Theme.scaled(5);
                }
                return parent.height;
            }

        Item {
            id: roamingCatItem
            width: Theme.scaled(44)
            height: Theme.scaled(32)
            x: {
                if (roamingCat.inRecallPortal) {
                    if (roamingCat.recallP >= 0.48) {
                        return bar.adaptiveSideInset + roamingCat.dockX + (roamingCat.width - width) / 2 - roamingCatClip.x;
                    }
                    let t = Math.min(1.0, roamingCat.recallP / 0.35);
                    let targetX = roamingCat.recallX + roamingCat.width / 2 - width / 2;
                    return bar.adaptiveSideInset + roamingCat.recallX + (targetX - roamingCat.recallX) * t - roamingCatClip.x;
                }
                let absX = (roamingCat.inRightPortal && roamingCat.activeZone && roamingCat.activeZone.p >= 0.52)
                    ? (bar.adaptiveSideInset + roamingCat.dockX + (roamingCat.width - width) / 2)
                    : (bar.adaptiveSideInset + roamingCat.x);
                return absX - roamingCatClip.x;
            }
            y: {
                let baseY = Theme.barMarginTop + (Theme.barHeight - height) / 2;
                if (roamingCat.inRecallPortal) {
                    if (roamingCat.recallP >= 0.48) {
                        let t = Math.min(1.0, (roamingCat.recallP - 0.48) / 0.52);
                        let eased = 1.0 - Math.pow(1.0 - t, 2.4);
                        let portalY = Theme.barMarginTop + Theme.barHeight + Theme.scaled(5) - height / 2;
                        let hopArc = Math.sin(t * Math.PI) * Theme.scaled(6);
                        return portalY + (baseY - portalY) * eased - hopArc;
                    }
                    return baseY;
                }
                if (roamingCat.inPortalZone && roamingCat.activeZone) {
                    let p = roamingCat.activeZone.p;
                    if (roamingCat.inRightPortal && p >= 0.52) {
                        let t = Math.min(1.0, (p - 0.52) / 0.48);
                        let eased = 1.0 - Math.pow(1.0 - t, 2.4);
                        let portalY = Theme.barMarginTop + Theme.barHeight + Theme.scaled(5) - height / 2;
                        let hopArc = Math.sin(t * Math.PI) * Theme.scaled(6);
                        return portalY + (baseY - portalY) * eased - hopArc;
                    }
                    if (!roamingCat.inRightPortal && p >= 0.68) {
                        let t = Math.min(1.0, (p - 0.68) / 0.32);
                        return baseY - Math.sin(t * Math.PI) * Theme.scaled(9);
                    }
                    return baseY;
                }
                let swoopDip = Theme.barHeight * 0.55 + Theme.scaled(roamingCat.isRocketLeap ? 16 : 11);
                return baseY + roamingCat.jumpArc * swoopDip;
            }
            rotation: {
                if (roamingCat.inRecallPortal) {
                    if (roamingCat.recallP < 0.35) return (roamingCat.recallP / 0.35) * 14;
                    if (roamingCat.recallP >= 0.48) return -(1.0 - (roamingCat.recallP - 0.48) / 0.52) * 12;
                    return 0;
                }
                if (roamingCat.inPortalZone && roamingCat.activeZone) {
                    let p = roamingCat.activeZone.p;
                    if (p < 0.25) return (p / 0.25) * 12;
                    if (roamingCat.inRightPortal && p >= 0.52) return -(1.0 - (p - 0.52) / 0.48) * 12;
                    if (p >= 0.68) return -(1.0 - (p - 0.68) / 0.32) * 14;
                    return 0;
                }
                return roamingCat.jumpTilt;
            }
            opacity: {
                if (roamingCat.inRecallPortal) {
                    if (roamingCat.recallP < 0.35) return Math.max(0.0, 1.0 - Math.max(0.0, (roamingCat.recallP - 0.14) / 0.21));
                    if (roamingCat.recallP >= 0.48) return Math.min(1.0, (roamingCat.recallP - 0.48) / 0.12);
                    return 0.0;
                }
                if (!roamingCat.inPortalZone) return 1.0;
                let p = roamingCat.activeZone.p;
                if (p < 0.28) return Math.max(0.0, 1.0 - Math.max(0.0, (p - 0.14) / 0.14));
                if (roamingCat.inRightPortal) {
                    if (p >= 0.52) return Math.min(1.0, (p - 0.52) / 0.10);
                    return 0.0;
                }
                if (p >= 0.68) return Math.min(1.0, (p - 0.68) / 0.10);
                return 0.0;
            }
            scale: {
                if (roamingCat.inRecallPortal) {
                    if (roamingCat.recallP < 0.35) return Math.max(0.45, 1.0 - (roamingCat.recallP / 0.35) * 0.55);
                    if (roamingCat.recallP >= 0.48) return Math.min(1.0, 0.55 + ((roamingCat.recallP - 0.48) / 0.36) * 0.45);
                    return 0.45;
                }
                if (!roamingCat.inPortalZone) return 1.0;
                let p = roamingCat.activeZone.p;
                if (p < 0.28) return Math.max(0.45, 1.0 - (p / 0.28) * 0.55);
                if (roamingCat.inRightPortal) {
                    if (p >= 0.52) return Math.min(1.0, 0.55 + ((p - 0.52) / 0.36) * 0.45);
                    return 0.45;
                }
                if (p >= 0.68) return Math.min(1.0, 0.60 + ((p - 0.68) / 0.24) * 0.40);
                return 0.45;
            }

            Image {
                id: roamCatGhostFar
                visible: roamingCat.isRocketLeap
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: -Theme.scaled(18)
                width: Theme.scaled(42)
                height: Theme.scaled(31)
                source: roamCatSprite.source
                fillMode: Image.PreserveAspectFit
                smooth: true
                opacity: 0.16
                transform: Scale {
                    origin.x: roamCatGhostFar.width / 2
                    origin.y: roamCatGhostFar.height / 2
                    xScale: -1.10
                    yScale: 0.94
                }
            }

            Image {
                id: roamCatGhost
                visible: roamingCat.isRocketLeap
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: -Theme.scaled(10)
                width: Theme.scaled(42)
                height: Theme.scaled(31)
                source: roamCatSprite.source
                fillMode: Image.PreserveAspectFit
                smooth: true
                opacity: 0.34
                transform: Scale {
                    origin.x: roamCatGhost.width / 2
                    origin.y: roamCatGhost.height / 2
                    xScale: -1.16
                    yScale: 0.94
                }
            }

            Image {
                id: roamCatSprite
                anchors.centerIn: parent
                width: Theme.scaled(44)
                height: Theme.scaled(32)
                source: (parent.catMood === "sleepy")
                    ? "../assets/cat_f0.png"
                    : ("../assets/cat_f" + Math.floor(roamCatFrameTimer.frameCount % 4) + ".png")
                fillMode: Image.PreserveAspectFit
                smooth: true
                visible: false
                transform: Scale {
                    origin.x: roamCatSprite.width / 2
                    origin.y: roamCatSprite.height / 2
                    xScale: roamingCat.isRocketLeap ? -1.20 : (roamingCat.isLeaping ? -1.08 : -1)
                    yScale: roamingCat.isRocketLeap ? 0.94 : 1.0
                }
            }

            readonly property bool isOnFire: ResourceService.cpu >= 80 || ResourceService.temp >= 75
            readonly property string catMood: {
                if (isOnFire) return "hot";
                if (!GeneralSettings.enableSmartCatMood) return "normal";
                if (BatteryService.percentage > 0 && BatteryService.percentage <= BatterySettings.low && BatteryService.status !== "charging") return "sleepy";
                if (MediaPlayerService.isActuallyPlaying) return "vibing";
                return "normal";
            }

            // Animated fire aura when CPU >= 80% or Temp >= 75C
            Canvas {
                id: roamFireCanvas
                visible: parent.isOnFire
                anchors.centerIn: roamCatSprite
                width: Theme.scaled(54)
                height: Theme.scaled(40)
                z: -1
                property real flicker: 0
                Timer {
                    interval: 40
                    repeat: true
                    running: roamFireCanvas.visible
                    onTriggered: roamFireCanvas.flicker = (roamFireCanvas.flicker + (Math.PI * 2) * (40 / 420)) % (Math.PI * 2)
                }
                onFlickerChanged: if (visible) requestPaint()
                onPaint: {
                    let ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    let cx = width / 2, cy = height * 0.62;
                    for (let k = 0; k < 5; k++) {
                        let ox = (k - 2) * Theme.scaled(6) + Math.sin(flicker + k * 1.4) * Theme.scaled(2);
                        let h = Theme.scaled(12 + (k % 2) * 5) + Math.cos(flicker * 1.3 + k) * Theme.scaled(3);
                        let g = ctx.createRadialGradient(cx + ox, cy - h * 0.3, 1, cx + ox, cy - h * 0.3, h);
                        g.addColorStop(0.0, "rgba(254, 240, 138, 0.92)");
                        g.addColorStop(0.45, "rgba(251, 146, 60, 0.78)");
                        g.addColorStop(1.0, "rgba(239, 68, 68, 0.0)");
                        ctx.fillStyle = g;
                        ctx.beginPath();
                        ctx.arc(cx + ox, cy - h * 0.3, h, 0, Math.PI * 2);
                        ctx.fill();
                    }
                }
            }

            CatMoodOverlay {
                anchors.fill: roamCatSprite
                mood: parent.catMood
                z: 2
            }

            MultiEffect {
                anchors.fill: roamCatSprite
                source: roamCatSprite
                colorization: 1.0
                colorizationColor: {
                    if (parent.isOnFire) return "#ff5722";
                    if (roamingCat.isRocketLeap) return Colors.primary;
                    if (parent.catMood === "vibing") return "#c084fc";
                    if (parent.catMood === "sleepy") return Theme.subtext0;
                    return Theme.catColor;
                }
            }
        }
        }

        // Swirling Portal Vortexes (Portal Hop mode)
        component PortalVortex: Canvas {
            id: vortexCanvas
            property color portalColor: "#38bdf8"
            property bool horizontal: false
            property real spinAngle: 0
            width: horizontal ? Theme.scaled(32) : Theme.scaled(22)
            height: horizontal ? Theme.scaled(16) : Theme.scaled(32)
            antialiasing: true

            NumberAnimation on spinAngle {
                running: vortexCanvas.visible
                from: 0
                to: Math.PI * 2
                duration: 900
                loops: Animation.Infinite
            }
            onSpinAngleChanged: if (visible) requestPaint()

            onPaint: {
                let ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                let cx = width / 2;
                let cy = height / 2;
                let rx = horizontal ? (width * 0.44) : (width * 0.36);
                let ry = horizontal ? (height * 0.36) : (height * 0.44);

                ctx.save();
                ctx.translate(cx, cy);
                let rBase = horizontal ? rx : ry;
                if (horizontal) ctx.scale(1.0, ry / rx);
                else ctx.scale(rx / ry, 1.0);

                // Inner radial glow
                let grad = ctx.createRadialGradient(0, 0, 1, 0, 0, rBase);
                grad.addColorStop(0.0, Qt.rgba(1, 1, 1, 0.90));
                grad.addColorStop(0.35, Qt.rgba(portalColor.r, portalColor.g, portalColor.b, 0.75));
                grad.addColorStop(0.78, Qt.rgba(portalColor.r, portalColor.g, portalColor.b, 0.35));
                grad.addColorStop(1.0, "transparent");
                ctx.fillStyle = grad;
                ctx.beginPath();
                ctx.arc(0, 0, rBase, 0, Math.PI * 2);
                ctx.fill();

                // Spinning outer vortex arcs
                ctx.lineCap = "round";
                for (let k = 0; k < 3; k++) {
                    let startA = spinAngle + k * (Math.PI * 2 / 3);
                    ctx.strokeStyle = Qt.rgba(portalColor.r, portalColor.g, portalColor.b, 0.92);
                    ctx.lineWidth = 2.6;
                    ctx.beginPath();
                    ctx.arc(0, 0, rBase * 0.84, startA, startA + 1.25);
                    ctx.stroke();

                    ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.75);
                    ctx.lineWidth = 1.4;
                    ctx.beginPath();
                    ctx.arc(0, 0, rBase * 0.62, -startA * 1.4, -startA * 1.4 + 0.95);
                    ctx.stroke();
                }
                ctx.restore();
            }
        }

        PortalVortex {
            id: entryPortal
            property real lastX: 0
            Connections {
                target: bar
                function onRoamingCatDockedChanged() {
                    if (!bar.roamingCatDocked && roamingCat.isPortalMode) {
                        entryPortal.lastX = bar.adaptiveSideInset + rightLayout.x + rightLayout.width - entryPortal.width / 2;
                        departPortalTimer.restart();
                    }
                }
            }
            Timer {
                id: departPortalTimer
                interval: 420
                repeat: false
            }
            onXChanged: if (roamingCat.isAnyPortal || departPortalTimer.running) lastX = x
            readonly property bool entryOpen: departPortalTimer.running
                || (roamingCat.inRecallPortal && roamingCat.recallP < 0.52)
                || (roamingCat.inPortalZone && roamingCat.activeZone && !roamingCat.activeZone.isLeft && roamingCat.activeZone.p < 0.45)
            visible: opacity > 0.01
            portalColor: "#38bdf8"
            x: departPortalTimer.running
                ? (bar.adaptiveSideInset + rightLayout.x + rightLayout.width - width / 2)
                : (roamingCat.inRecallPortal
                    ? (bar.adaptiveSideInset + roamingCat.recallX + roamingCat.width / 2 - width / 2)
                    : ((roamingCat.activeZone && !roamingCat.activeZone.isLeft) ? (bar.adaptiveSideInset + roamingCat.activeZone.s - width / 2) : lastX))
            y: Theme.barMarginTop + (Theme.barHeight - height) / 2
            opacity: entryOpen ? 1.0 : 0.0
            scale: entryOpen ? 1.0 : 0.15
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutCubic } }
            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        }

        PortalVortex {
            id: exitPortal
            property real lastX: 0
            property real lastY: Theme.barMarginTop + (Theme.barHeight - height) / 2
            property bool lastHorizontal: false
            readonly property bool portalOpen: (roamingCat.inRecallPortal && roamingCat.recallP > 0.35) || (roamingCat.inPortalZone && roamingCat.activeZone && roamingCat.activeZone.p > 0.48) || (roamingCat.isAnyPortal && rightPortalHoldTimer.running) || ((roamingCat.isPortalMode || BarSettings.roamingCatHoverTeleport) && rightPortalHoldTimer.running)
            Connections {
                target: bar
                function onRoamingCatDockedChanged() {
                    if (bar.roamingCatDocked && (roamingCat.isPortalMode || BarSettings.roamingCatHoverTeleport)) {
                        exitPortal.lastHorizontal = true;
                        exitPortal.lastX = bar.adaptiveSideInset + roamingCat.dockX + (roamingCat.width - exitPortal.width) / 2;
                        exitPortal.lastY = Theme.barMarginTop + Theme.barHeight - Theme.scaled(3);
                        rightPortalHoldTimer.restart();
                    }
                }
            }
            Timer {
                id: rightPortalHoldTimer
                interval: 360
                repeat: false
            }
            onXChanged: if (roamingCat.isAnyPortal) lastX = x
            onYChanged: if (roamingCat.isAnyPortal) lastY = y
            onHorizontalChanged: if (roamingCat.isAnyPortal) lastHorizontal = horizontal
            visible: opacity > 0.01
            horizontal: roamingCat.inRecallPortal ? true : (roamingCat.inPortalZone ? roamingCat.inRightPortal : lastHorizontal)
            portalColor: "#fb923c"
            x: {
                if (roamingCat.inRecallPortal || roamingCat.inRightPortal) {
                    return bar.adaptiveSideInset + roamingCat.dockX + (roamingCat.width - width) / 2;
                }
                if (!roamingCat.activeZone) return lastX;
                return bar.adaptiveSideInset + roamingCat.activeZone.e - width / 2;
            }
            y: (roamingCat.inRecallPortal || (roamingCat.activeZone && roamingCat.inRightPortal))
                ? (Theme.barMarginTop + Theme.barHeight - Theme.scaled(3))
                : (roamingCat.activeZone ? (Theme.barMarginTop + (Theme.barHeight - height) / 2) : lastY)
            opacity: portalOpen ? 1.0 : 0.0
            scale: portalOpen ? 1.0 : 0.15
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutCubic } }
            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        }
    }
}
