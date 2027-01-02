// bar/VerticalBar.qml
// Caelestia-inspired continuous zero-gap vertical rail with Zenith polish.
import ".."
import "./Menu"
import "./Menu/components"
import "./Right"
import "../services"
import "../Settings"
import "../components"
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Wayland

PanelWindow {
    id: vbar

    readonly property bool isLeft: Theme.barIsLeft
    readonly property bool edgeDocked: Theme.barIsEdgeDocked
    readonly property int popupEdge: vbar.isLeft ? Edges.Right : Edges.Left
    readonly property int railWidth: Theme.verticalBarWidth
    readonly property int innerWidth: Math.max(Theme.scaled(28), railWidth - Theme.scaled(12))

    property int wsUpdateCounter: 0

    // Hover popup states (side-anchored beside the vertical rail)
    property bool mediaPopupOpen: false
    property bool mediaPopupHovered: false
    property var lockedMediaRect: Qt.rect(0, 0, 0, 0)

    property bool calendarPopupOpen: false
    property bool calendarPopupHovered: false
    property var lockedCalendarRect: Qt.rect(0, 0, 0, 0)

    property bool resourcesPopupOpen: false
    property bool resourcesPopupHovered: false
    property var lockedResourcesRect: Qt.rect(0, 0, 0, 0)

    property bool batteryPopupOpen: false
    property bool batteryPopupHovered: false
    property var lockedBatteryRect: Qt.rect(0, 0, 0, 0)

    property bool activeWinPopupOpen: false
    property bool activeWinPopupHovered: false
    property var lockedActiveWinRect: Qt.rect(0, 0, 0, 0)

    Timer {
        id: vActiveWinShow
        interval: 180
        repeat: false
        onTriggered: {
            if (vActiveWinMouse.containsMouse && BarSettings.showActiveWindow && Hyprland.activeToplevel
                && !QuickSettingsService.qsVisible && !DynamicIslandService.active) {
                vActiveWinHide.stop();
                let r = vActiveWinBtn.mapToItem(null, 0, 0, vActiveWinBtn.width, vActiveWinBtn.height);
                vbar.lockedActiveWinRect = Qt.rect(r.x, r.y, r.width, r.height);
                vbar.activeWinPopupOpen = true;
            }
        }
    }

    Timer {
        id: vActiveWinHide
        interval: 300
        repeat: false
        onTriggered: {
            if (!vActiveWinMouse.containsMouse && !vbar.activeWinPopupHovered) {
                vbar.activeWinPopupOpen = false;
                vbar.lockedActiveWinRect = Qt.rect(0, 0, 0, 0);
            }
        }
    }

    property int netMode: 0 // 0 = down, 1 = up

    Timer {
        id: wsDebounce
        interval: 35
        repeat: false
        onTriggered: vbar.wsUpdateCounter++
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() { vbar.wsUpdateCounter++; }
        function onActiveToplevelChanged() { vbar.wsUpdateCounter++; }
        function onRawEvent(event) {
            if (!event) return;
            let n = event.name || "";
            if (n.includes("window") || n.includes("workspace") || n.includes("mon")) {
                wsDebounce.restart();
            }
        }
    }

    Connections {
        target: CenterState
        function onQsVisibleChanged() {
            if (CenterState.qsVisible) {
                vbar.mediaPopupOpen = false;
                vbar.calendarPopupOpen = false;
            }
        }
    }

    Connections {
        target: QuickSettingsService
        function onQsVisibleChanged() {
            if (QuickSettingsService.qsVisible) {
                vbar.resourcesPopupOpen = false;
                vbar.batteryPopupOpen = false;
                vbar.activeWinPopupOpen = false;
                vActiveWinShow.stop();
            }
        }
    }

    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Auto
    WlrLayershell.margins {
        top: vbar.edgeDocked ? 0 : Theme.barMarginTop
        bottom: vbar.edgeDocked ? 0 : Math.max(Theme.scaled(5), Theme.barMarginBottom)
        left: vbar.isLeft ? (vbar.edgeDocked ? 0 : Theme.barMarginLeft) : 0
        right: !vbar.isLeft ? (vbar.edgeDocked ? 0 : Theme.barMarginRight) : 0
    }

    anchors {
        top: true
        bottom: true
        left: vbar.isLeft
        right: !vbar.isLeft
    }

    implicitWidth: vbar.railWidth
    implicitHeight: screen ? screen.height : Theme.screenHeight
    color: "transparent"
    visible: Theme.barIsVertical && !HyprlandService.isFullscreen && !LockService.locked

    function formatSpeedShort(kb) {
        if (kb <= 0) return "0K";
        if (kb < 1000) return kb + "K";
        if (kb < 1000000) return (kb / 1024).toFixed(kb < 10240 ? 1 : 0) + "M";
        return (kb / 1048576).toFixed(1) + "G";
    }

    function batteryIcon(p, state, ac) {
        if (state === "charging" || ac) return "󰚥";
        if (p >= 90) return "";
        if (p >= 65) return "";
        if (p >= 40) return "";
        if (p >= 15) return "";
        return "";
    }

    function getAppGlyph(appId, title) {
        let app = (appId || "").toLowerCase().trim();
        let t = (title || "").toLowerCase().trim();
        if (app.includes("kitty")) return "󰄛";
        if (app.includes("alacritty")) return "󰞷";
        if (app.includes("ghostty")) return "󰊠";
        if (app.includes("wezterm") || app.includes("foot") || app.includes("terminal") || app.includes("konsole")) return "󰆍";
        if (app.includes("code") || app.includes("vscodium")) return "󰨞";
        if (app.includes("neovim") || app.includes("nvim") || t.startsWith("nvim")) return "";
        if (app.includes("zed")) return "󰘦";
        if (app.includes("antigravity")) return "󰀘";
        if (app === "zen" || app.includes("zen-browser") || app.includes("zen_browser") || (t.includes("zen browser") && !app.includes("terminal"))) return "󰖟";
        if (app.includes("firefox") || app.includes("librewolf")) return "󰈹";
        if (app.includes("chrome") || app.includes("chromium")) return "󰊯";
        if (app.includes("brave")) return "󰹢";
        if (app.includes("discord") || app.includes("vesktop")) return "󰙯";
        if (app.includes("telegram") || app.includes("signal") || app.includes("element")) return "󰭹";
        if (app.includes("spotify") || app.includes("music")) return "󰓇";
        if (app.includes("vlc") || app.includes("mpv")) return "󰕼";
        if (app.includes("thunar") || app.includes("nautilus") || app.includes("dolphin") || app.includes("yazi")) return "󰉋";
        if (app.includes("obsidian")) return "󱞁";
        if (app.includes("steam") || app.includes("lutris") || app.includes("heroic")) return "󰓓";
        if (app.includes("btop") || app.includes("htop")) return "󰍛";
        return "󰖲";
    }

    function resolveAppIcon(rawClass) {
        return Theme.resolveWorkspaceAppIcon(rawClass, WorkspaceSettings.appIconStyle);
    }

    function getWorkspaceGlyphs(ws) {
        if (!ws) return [];
        let seen = {};
        let out = [];
        function push(appId, title) {
            if (!appId && !title) return;
            let iconSource = resolveAppIcon(appId);
            let glyph = getAppGlyph(appId, title);
            let key = iconSource !== "" ? ("img:" + iconSource) : ("glyph:" + glyph);
            if (!seen[key]) {
                seen[key] = true;
                out.push({ appClass: appId, iconSource: iconSource, glyph: glyph });
            }
        }
        if (ws.toplevels && ws.toplevels.values) {
            for (let i = 0; i < ws.toplevels.values.length && out.length < 2; i++) {
                let tl = ws.toplevels.values[i];
                if (!tl) continue;
                let id = (tl.lastIpcObject && (tl.lastIpcObject.initialClass || tl.lastIpcObject.class)) || (tl.wayland && tl.wayland.appId) || tl.appId || "";
                let title = tl.title || "";
                push(id, title);
            }
        }
        if (out.length < 2 && Hyprland.toplevels && Hyprland.toplevels.values) {
            for (let i = 0; i < Hyprland.toplevels.values.length && out.length < 2; i++) {
                let tl = Hyprland.toplevels.values[i];
                if (tl && tl.workspace && tl.workspace.id === ws.id) {
                    let id = (tl.lastIpcObject && (tl.lastIpcObject.initialClass || tl.lastIpcObject.class)) || (tl.wayland && tl.wayland.appId) || tl.appId || "";
                    let title = tl.title || "";
                    push(id, title);
                }
            }
        }
        return out;
    }

    SystemClock {
        id: systemClock
        precision: ClockSettings.precision
    }

    // Continuous unified vertical rail surface
    Rectangle {
        id: railVisual
        anchors.fill: parent
        color: Theme.barColor
        radius: vbar.edgeDocked ? 0 : Math.min(Math.round(vbar.railWidth / 2), Theme.scaled(BarSettings.radius))
        border.width: (!vbar.edgeDocked && Theme.barShowBorder) ? 1 : 0
        border.color: Theme.barRimBorderColor
        antialiasing: true
        opacity: BarSettings.entryAnimation ? 0 : 1
        x: BarSettings.entryAnimation ? (vbar.isLeft ? -vbar.railWidth : vbar.railWidth) : 0

        // Subtle horizontal glass depth gradient across the vertical rail
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(255, 255, 255, Theme.isLight ? 0.22 : 0.045) }
                GradientStop { position: 0.55; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, Theme.isLight ? 0.03 : 0.14) }
            }
            z: 0
        }

        ParallelAnimation {
            id: railEntryAnim
            NumberAnimation { target: railVisual; property: "x"; to: 0; duration: BarSettings.animationDuration; easing.type: Easing.OutQuint }
            NumberAnimation { target: railVisual; property: "opacity"; to: 1; duration: BarSettings.animationDuration; easing.type: Easing.OutCubic }
        }

        Component.onCompleted: {
            if (BarSettings.entryAnimation) railEntryAnim.start();
        }

        // Screen-facing hairline rim border for edge-docked Caelestia rail
        Rectangle {
            visible: vbar.edgeDocked && Theme.barShowBorder
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: vbar.isLeft ? parent.right : undefined
            anchors.left: !vbar.isLeft ? parent.left : undefined
            width: 1
            color: Theme.barRimBorderColor
            z: 10
        }

        // Unique vertical accent glow indicator along the inner edge beside the center clock
        Rectangle {
            visible: Theme.barShowBorder
            anchors.right: vbar.isLeft ? parent.right : undefined
            anchors.left: !vbar.isLeft ? parent.left : undefined
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: Theme.scaled(96)
            radius: 1
            opacity: DynamicIslandService.active ? 0.95 : 0.45
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.accentColor }
                GradientStop { position: 1.0; color: "transparent" }
            }
            z: 11
            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        }

        // Click empty rail space to close open menus
        MouseArea {
            anchors.fill: parent
            z: -1
            onPressed: (mouse) => mouse.accepted = true
            onClicked: MenuService.closeAll()
        }

        ColumnLayout {
            id: railColumn
            anchors.fill: parent
            anchors.topMargin: vbar.edgeDocked ? Theme.scaled(10) : Theme.scaled(8)
            anchors.bottomMargin: vbar.edgeDocked ? Theme.scaled(10) : Theme.scaled(8)
            anchors.leftMargin: Theme.scaled(5)
            anchors.rightMargin: Theme.scaled(5)
            spacing: 0

            // ================= 1. TOP: WORKSPACES =================
            Rectangle {
                id: wsWell
                Layout.fillWidth: true
                Layout.preferredHeight: wsColumn.implicitHeight + Theme.scaled(12)
                radius: Math.min(Theme.scaled(16), width / 2)
                color: Theme.barInnerModules ? Theme.barModuleBg : "transparent"
                border.color: Theme.barInnerModules ? Theme.barModuleBorder : "transparent"
                border.width: Theme.barInnerModules ? 1 : 0
                antialiasing: true

                WheelHandler {
                    onWheel: (event) => {
                        if (event.angleDelta.y < 0) HyprlandService.focusWorkspace("e+1");
                        else if (event.angleDelta.y > 0) HyprlandService.focusWorkspace("e-1");
                    }
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                }

                ColumnLayout {
                    id: wsColumn
                    anchors.centerIn: parent
                    spacing: Theme.scaled(WorkspaceSettings.spacing || 6)

                    // End-4 style Launcher / Overview button
                    Rectangle {
                        visible: BarSettings.showLauncherButton
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Theme.scaled(34)
                        Layout.preferredHeight: Theme.scaled(34)
                        radius: Theme.scaled(17)
                        color: vLaunchMouse.containsMouse
                            ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.26)
                            : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.13)
                        border.color: vLaunchMouse.containsMouse
                            ? Theme.accentColor
                            : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.32)
                        border.width: 1
                        scale: vLaunchMouse.pressed ? 0.90 : 1.0
                        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: "󱄅"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(16)
                            color: Theme.accentColor
                        }

                        MouseArea {
                            id: vLaunchMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: (mouse) => {
                                if (mouse.button === Qt.RightButton) CenterState.toggle("Default");
                                else DynamicIslandService.toggle("launcher");
                            }
                        }
                    }

                    Repeater {
                        model: Hyprland.workspaces

                        delegate: Rectangle {
                            id: vWsBubble
                            visible: modelData && modelData.id > 0

                            readonly property bool isOccupied: {
                                vbar.wsUpdateCounter;
                                if (!modelData) return false;
                                if (modelData.toplevels && modelData.toplevels.values && modelData.toplevels.values.length > 0) return true;
                                if (modelData.lastIpcObject && modelData.lastIpcObject.windows !== undefined) return modelData.lastIpcObject.windows > 0;
                                if (Hyprland.toplevels && Hyprland.toplevels.values) {
                                    let tls = Hyprland.toplevels.values;
                                    for (let i = 0; i < tls.length; i++) {
                                        if (tls[i] && tls[i].workspace && tls[i].workspace.id === modelData.id) return true;
                                    }
                                }
                                return false;
                            }

                            readonly property bool isCurrentActive: {
                                vbar.wsUpdateCounter;
                                if (Hyprland.focusedWorkspace && modelData) return Hyprland.focusedWorkspace.id === modelData.id;
                                return modelData ? modelData.focused : false;
                            }

                            readonly property var glyphs: {
                                vbar.wsUpdateCounter;
                                WorkspaceSettings.appIconStyle;
                                return vbar.getWorkspaceGlyphs(modelData);
                            }

                            readonly property bool isIconsMode: WorkspaceSettings.displayStyle === "icons"
                            readonly property bool isHybridMode: WorkspaceSettings.displayStyle === "hybrid" || WorkspaceSettings.displayStyle === "numbers + icons"
                            readonly property bool hasIcons: (isIconsMode || isHybridMode) && glyphs.length > 0

                            Layout.alignment: Qt.AlignHCenter
                            readonly property int bubbleW: isCurrentActive
                                ? Theme.scaled(30)
                                : (hasIcons ? Theme.scaled(28) : (isOccupied ? Theme.scaled(12) : Theme.scaled(8)))
                            readonly property int bubbleH: {
                                if (isCurrentActive) {
                                    if (isHybridMode && glyphs.length > 0) return Theme.scaled(28 + Math.min(2, glyphs.length) * 14);
                                    if (hasIcons) return Theme.scaled(16 + glyphs.length * 16);
                                    return Theme.scaled(32);
                                }
                                if (isHybridMode && glyphs.length > 0) return Theme.scaled(24 + Math.min(2, glyphs.length) * 13);
                                if (hasIcons) return Theme.scaled(10 + glyphs.length * 14);
                                return bubbleW;
                            }
                            Layout.preferredWidth: bubbleW
                            Layout.preferredHeight: bubbleH
                            radius: width / 2
                            border.color: (isCurrentActive && !(isIconsMode && hasIcons)) ? Qt.rgba(255, 255, 255, Theme.isLight ? 0.45 : 0.22) : "transparent"
                            border.width: (isCurrentActive && !(isIconsMode && hasIcons)) ? 1 : 0
                            antialiasing: true

                            color: {
                                if (isIconsMode && hasIcons) return "transparent";
                                if (isCurrentActive) return Theme.accentColor;
                                if (hasIcons) {
                                    return vWsMouse.containsMouse
                                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.24)
                                        : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.10);
                                }
                                if (isOccupied) {
                                    return vWsMouse.containsMouse
                                        ? Theme.accentColor
                                        : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.52);
                                }
                                return vWsMouse.containsMouse
                                    ? Theme.accentColor
                                    : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.24);
                            }

                            Behavior on Layout.preferredHeight { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutBack; easing.overshoot: 1.0 } }
                            Behavior on Layout.preferredWidth { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutBack; easing.overshoot: 1.0 } }
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                            scale: vWsMouse.pressed ? 0.86 : 1.0
                            Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.elasticEasing } }

                            Column {
                                anchors.centerIn: parent
                                spacing: Theme.scaled(2)

                                Text {
                                    visible: vWsBubble.isCurrentActive && (!vWsBubble.hasIcons || vWsBubble.isHybridMode) || (vWsBubble.isHybridMode && vWsBubble.glyphs.length > 0)
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData ? modelData.id.toString() : ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: vWsBubble.isCurrentActive ? Theme.scaled(12) : Theme.scaled(10)
                                    font.weight: Font.Bold
                                    color: vWsBubble.isCurrentActive ? Colors.on_primary : Theme.text
                                }

                                Repeater {
                                    model: vWsBubble.hasIcons ? vWsBubble.glyphs.slice(0, vWsBubble.isHybridMode ? 1 : 2) : []
                                    delegate: Item {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: Math.round(vWsBubble.isCurrentActive ? Theme.scaled(14) : Theme.scaled(13))
                                        height: width

                                        Image {
                                            id: wsAppImg
                                            readonly property string directSvg: (WorkspaceSettings.appIconStyle !== "actual" && WorkspaceSettings.appIconStyle !== "colored") ? Theme.resolveTintedSvg(modelData.appClass, vWsBubble.isCurrentActive ? Colors.on_primary : Theme.barIconColor) : ""
                                            anchors.fill: parent
                                            source: directSvg !== "" ? directSvg : (modelData.iconSource || "")
                                            sourceSize: Qt.size(Math.max(1, Math.round(width * (Screen.devicePixelRatio || 1))),
                                                                Math.max(1, Math.round(height * (Screen.devicePixelRatio || 1))))
                                            fillMode: Image.PreserveAspectFit
                                            visible: source !== "" && status === Image.Ready
                                            smooth: true
                                            mipmap: false
                                            layer.enabled: WorkspaceSettings.appIconStyle !== "actual" && WorkspaceSettings.appIconStyle !== "colored" && directSvg === ""
                                            layer.smooth: true
                                            layer.effect: MultiEffect {
                                                colorization: 1.0
                                                colorizationColor: vWsBubble.isCurrentActive ? Colors.on_primary : Theme.barIconColor
                                            }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            visible: !wsAppImg.visible
                                            text: modelData.glyph || ""
                                            font.family: Theme.iconFont
                                            font.pixelSize: modelData.glyph === "󰄛" ? (vWsBubble.isCurrentActive ? Theme.scaled(16) : Theme.scaled(15)) : (vWsBubble.isCurrentActive ? Theme.scaled(12) : Theme.scaled(11))
                                            color: vWsBubble.isCurrentActive ? Colors.on_primary : Theme.barIconColor
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: vWsMouse
                                anchors.fill: parent
                                anchors.margins: -Theme.scaled(3)
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData) {
                                        if (typeof modelData.activate === "function") modelData.activate();
                                        else HyprlandService.focusWorkspace(modelData.id);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Active Window pill (Caelestia-style hover popup beside the vertical rail)
            Rectangle {
                id: vActiveWinBtn
                readonly property var activeTl: Hyprland.activeToplevel
                readonly property var activeIpc: (activeTl && activeTl.lastIpcObject) ? activeTl.lastIpcObject : null
                readonly property string rawTitle: activeTl ? (activeTl.title || "") : ""
                readonly property string rawClass: activeTl ? ((activeIpc && (activeIpc.initialClass || activeIpc.class)) || (activeTl.wayland && activeTl.wayland.appId) || activeTl.appId || "") : ""
                readonly property string appIconSource: {
                    WorkspaceSettings.appIconStyle;
                    return vbar.resolveAppIcon(rawClass);
                }

                visible: BarSettings.showActiveWindow && activeTl !== null && (rawTitle !== "" || rawClass !== "")
                Layout.fillWidth: true
                Layout.topMargin: Theme.scaled(6)
                Layout.preferredHeight: Theme.scaled(34)
                radius: Math.min(Theme.scaled(12), width / 2)
                color: (vActiveIcon.visible && !vActiveWinMouse.containsMouse && !vbar.activeWinPopupOpen)
                    ? "transparent"
                    : ((vActiveWinMouse.containsMouse || vbar.activeWinPopupOpen)
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.18)
                        : Theme.barModuleBg)
                border.color: (vActiveWinMouse.containsMouse || vbar.activeWinPopupOpen)
                    ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.50)
                    : Theme.barModuleBorder
                border.width: 1
                Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                Behavior on border.color { ColorAnimation { duration: Theme.animInstant } }

                onVisibleChanged: {
                    if (!visible) {
                        vActiveWinShow.stop();
                        vActiveWinHide.stop();
                        vbar.activeWinPopupOpen = false;
                    }
                }

                // Active indicator dot
                Rectangle {
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.topMargin: Theme.scaled(4)
                    width: Theme.scaled(4)
                    height: Theme.scaled(4)
                    radius: 2
                    color: Theme.accentColor
                    opacity: (vActiveWinMouse.containsMouse || vbar.activeWinPopupOpen) ? 1.0 : 0.7
                }

                Image {
                    id: vActiveIcon
                    readonly property string directSvg: (WorkspaceSettings.appIconStyle !== "actual" && WorkspaceSettings.appIconStyle !== "colored") ? Theme.resolveTintedSvg(vActiveWinBtn.rawClass, Theme.accentColor) : ""
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: Math.round(Theme.scaled(2))
                    width: Math.round(Theme.scaled(17))
                    height: Math.round(Theme.scaled(17))
                    source: directSvg !== "" ? directSvg : vActiveWinBtn.appIconSource
                    sourceSize: Qt.size(Math.max(1, Math.round(width * (Screen.devicePixelRatio || 1))),
                                        Math.max(1, Math.round(height * (Screen.devicePixelRatio || 1))))
                    fillMode: Image.PreserveAspectFit
                    visible: source !== "" && status === Image.Ready
                    smooth: true
                    mipmap: false
                    layer.enabled: WorkspaceSettings.appIconStyle !== "actual" && WorkspaceSettings.appIconStyle !== "colored" && directSvg === ""
                    layer.smooth: true
                    layer.effect: MultiEffect {
                        colorization: 1.0
                        colorizationColor: Theme.accentColor
                    }
                }

                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: Theme.scaled(2)
                    visible: !vActiveIcon.visible
                    text: vbar.getAppGlyph(vActiveWinBtn.rawClass, vActiveWinBtn.rawTitle)
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(14)
                    color: Theme.accentColor
                }

                MouseArea {
                    id: vActiveWinMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onEntered: {
                        vActiveWinHide.stop();
                        vActiveWinShow.restart();
                    }
                    onExited: {
                        vActiveWinShow.stop();
                        vActiveWinHide.restart();
                    }
                    onClicked: (mouse) => {
                        vActiveWinShow.stop();
                        vbar.activeWinPopupOpen = false;
                        if (mouse.button === Qt.RightButton) HyprlandService.toggleFloating();
                        else if (mouse.button === Qt.MiddleButton) HyprlandService.closeWindow();
                        else DynamicIslandService.toggle("launcher");
                    }
                }
            }

            // Pomodoro Badge (when active/beeping)
            Rectangle {
                visible: ProductivityService.running || ProductivityService.isBeeping
                Layout.fillWidth: true
                Layout.topMargin: Theme.scaled(6)
                Layout.preferredHeight: pomoCol.implicitHeight + Theme.scaled(10)
                radius: Math.min(Theme.scaled(14), width / 2)
                color: ProductivityService.isBeeping ? Theme.powerRed : Theme.accentColor

                SequentialAnimation on opacity {
                    running: ProductivityService.isBeeping
                    loops: Animation.Infinite
                    NumberAnimation { from: 1.0; to: 0.4; duration: 400 }
                    NumberAnimation { from: 0.4; to: 1.0; duration: 400 }
                }

                Column {
                    id: pomoCol
                    anchors.centerIn: parent
                    spacing: Theme.scaled(1)
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: ProductivityService.isBeeping ? "󰂚" : "󰔛"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(13)
                        color: Colors.on_primary
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: {
                            if (ProductivityService.isBeeping) return "!";
                            let m = Math.floor(ProductivityService.remaining / 60);
                            return m + "m";
                        }
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9.5)
                        font.weight: Font.Bold
                        color: Colors.on_primary
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (ProductivityService.isBeeping) ProductivityService.dismissAlarm();
                        else CenterState.toggle("Pomodoro");
                    }
                }
            }

            // Top flexible spacer
            Item { Layout.fillHeight: true }

            // ================= 2. CENTER: MEDIA / WEATHER + VERTICAL CLOCK =================
            Rectangle {
                id: centerWell
                Layout.fillWidth: true
                Layout.preferredHeight: centerCol.implicitHeight + Theme.scaled(16)
                radius: Math.min(Theme.scaled(18), width / 2)
                color: Theme.barInnerModules ? Theme.barModuleBg : "transparent"
                border.color: DynamicIslandService.active
                    ? Theme.accentColor
                    : (Theme.barInnerModules ? Theme.barModuleBorder : "transparent")
                border.width: (DynamicIslandService.active || Theme.barInnerModules) ? 1 : 0
                antialiasing: true

                Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

                ColumnLayout {
                    id: centerCol
                    anchors.centerIn: parent
                    width: parent.width - Theme.scaled(4)
                    spacing: Theme.scaled(6)

                    // Media Equalizer (when playing)
                    Item {
                        id: mediaZone
                        visible: WidgetSettings.enableMedia && MediaPlayerService.trackedPlayer && MediaPlayerService.isActuallyPlaying
                        Layout.fillWidth: true
                        Layout.preferredHeight: Theme.scaled(28)

                        Row {
                            id: vEqBars
                            anchors.centerIn: parent
                            spacing: Theme.scaled(2.5)
                            height: Theme.scaled(14)

                            Repeater {
                                model: [
                                    { minH: 4, maxH: 12, dur: 260, pause: 40 },
                                    { minH: 3, maxH: 14, dur: 320, pause: 0 },
                                    { minH: 5, maxH: 11, dur: 220, pause: 70 },
                                    { minH: 3, maxH: 13, dur: 290, pause: 20 }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    width: Theme.scaled(2.8)
                                    height: Theme.scaled(modelData.minH)
                                    radius: width / 2
                                    color: Theme.accentColor
                                    anchors.bottom: parent.bottom

                                    SequentialAnimation on height {
                                        loops: Animation.Infinite
                                        running: vEqBars.visible && MediaPlayerService.isActuallyPlaying
                                        PauseAnimation { duration: modelData.pause }
                                        NumberAnimation {
                                            from: Theme.scaled(modelData.minH)
                                            to: Theme.scaled(modelData.maxH)
                                            duration: modelData.dur
                                            easing.type: Easing.InOutSine
                                        }
                                        NumberAnimation {
                                            from: Theme.scaled(modelData.maxH)
                                            to: Theme.scaled(modelData.minH)
                                            duration: modelData.dur
                                            easing.type: Easing.InOutSine
                                        }
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: vMediaMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onContainsMouseChanged: {
                                if (containsMouse) {
                                    vCalHide.stop();
                                    vbar.calendarPopupOpen = false;
                                    vMediaHide.stop();
                                    vMediaShow.restart();
                                } else {
                                    vMediaShow.stop();
                                    vMediaHide.restart();
                                }
                            }
                            onClicked: (mouse) => {
                                vbar.mediaPopupOpen = false;
                                if (mouse.button === Qt.RightButton && MediaPlayerService.trackedPlayer) {
                                    let p = MediaPlayerService.trackedPlayer;
                                    if (p.playPause) p.playPause();
                                    else if (MediaPlayerService.isActuallyPlaying) p.pause();
                                    else p.play();
                                } else {
                                    CenterState.toggle("Default");
                                }
                            }
                            onWheel: (wheel) => {
                                let p = MediaPlayerService.trackedPlayer;
                                if (p && MediaPlayerService.isActuallyPlaying) {
                                    if (wheel.angleDelta.y < 0 && p.next) p.next();
                                    else if (wheel.angleDelta.y > 0 && p.previous) p.previous();
                                }
                            }
                        }
                    }

                    // Weather Mini Widget (when media idle)
                    Item {
                        id: weatherZone
                        visible: WidgetSettings.enableMedia && WidgetSettings.enableWeather && !(MediaPlayerService.trackedPlayer && MediaPlayerService.isActuallyPlaying)
                        Layout.fillWidth: true
                        Layout.preferredHeight: weatherInnerCol.implicitHeight

                        Column {
                            id: weatherInnerCol
                            anchors.centerIn: parent
                            spacing: Theme.scaled(1)

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(15)
                                text: WeatherService.getIcon(WeatherService.weatherCode)
                                color: vWeatherMouse.containsMouse ? Theme.accentColor : Theme.barIconColor
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: WeatherService.tempC + "°"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.scaled(10.5)
                                font.weight: Font.DemiBold
                                color: Theme.text
                            }
                        }

                        MouseArea {
                            id: vWeatherMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onContainsMouseChanged: {
                                if (containsMouse) {
                                    vCalHide.stop();
                                    vbar.calendarPopupOpen = false;
                                    vMediaHide.stop();
                                    vMediaShow.restart();
                                } else {
                                    vMediaShow.stop();
                                    vMediaHide.restart();
                                }
                            }
                            onClicked: {
                                vbar.mediaPopupOpen = false;
                                CenterState.toggle("Default");
                            }
                        }
                    }

                    // Subtle horizontal divider between Weather/Media and Clock
                    Rectangle {
                        visible: Theme.barShowDividers && (mediaZone.visible || weatherZone.visible) && (ClockSettings.showClock || ClockSettings.showDate)
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Theme.scaled(20)
                        height: 1
                        color: Theme.barDividerColor
                    }

                    // Vertical Stacked Clock (Caelestia signature!)
                    Item {
                        id: clockZone
                        visible: ClockSettings.showClock || ClockSettings.showDate
                        Layout.fillWidth: true
                        Layout.preferredHeight: clockInnerCol.implicitHeight

                        Column {
                            id: clockInnerCol
                            anchors.centerIn: parent
                            spacing: Theme.scaled(1)

                            Text {
                                visible: ClockSettings.showClock
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Qt.formatDateTime(systemClock.date, ClockSettings.use24Hour ? "HH" : "hh")
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.scaled(16)
                                font.weight: Font.Bold
                                color: vClockMouse.containsMouse ? Theme.accentColor : Theme.text
                                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                            }

                            // Sleek accent hairline separator
                            Rectangle {
                                visible: ClockSettings.showClock
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Theme.scaled(14)
                                height: 2
                                radius: 1
                                color: Theme.accentColor
                                opacity: 0.55
                            }

                            Text {
                                visible: ClockSettings.showClock
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Qt.formatDateTime(systemClock.date, "mm")
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.scaled(15)
                                font.weight: Font.DemiBold
                                color: vClockMouse.containsMouse ? Theme.accentColor : Theme.subtext1
                                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                            }

                            Rectangle {
                                visible: ClockSettings.showClock && !ClockSettings.use24Hour
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: vAmPmText.implicitWidth + Theme.scaled(10)
                                height: Theme.scaled(14)
                                radius: 999
                                color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.16)

                                Text {
                                    id: vAmPmText
                                    anchors.centerIn: parent
                                    text: Qt.formatDateTime(systemClock.date, "AP")
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: Theme.scaled(8)
                                    font.weight: Font.Bold
                                    color: Theme.accentColor
                                }
                            }

                            Item {
                                visible: ClockSettings.showClock && ClockSettings.showDate
                                width: 1
                                height: Theme.scaled(4)
                            }

                            Text {
                                visible: ClockSettings.showDate
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Qt.formatDateTime(systemClock.date, "dd")
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.scaled(11.5)
                                font.weight: Font.Bold
                                color: Theme.accentColor
                            }

                            Text {
                                visible: ClockSettings.showDate
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Qt.formatDateTime(systemClock.date, "ddd").toUpperCase()
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.scaled(8.5)
                                font.weight: Font.DemiBold
                                color: Theme.subtext0
                            }
                        }

                        MouseArea {
                            id: vClockMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onContainsMouseChanged: {
                                if (containsMouse) {
                                    vMediaHide.stop();
                                    vbar.mediaPopupOpen = false;
                                    vCalHide.stop();
                                    vCalShow.restart();
                                } else {
                                    vCalShow.stop();
                                    vCalHide.restart();
                                }
                            }
                            onClicked: {
                                vbar.calendarPopupOpen = false;
                                CenterState.toggle("Default");
                            }
                        }
                    }
                }
            }

            // Bottom flexible spacer
            Item { Layout.fillHeight: true }

            // ================= 3. LOWER: SYSTEM TRAY =================
            Rectangle {
                id: vTrayWell
                readonly property int itemCount: SystemTray.items.values.length
                visible: BarSettings.showTray && itemCount > 0
                Layout.fillWidth: true
                Layout.bottomMargin: Theme.scaled(6)
                Layout.preferredHeight: vTrayCol.implicitHeight + Theme.scaled(10)
                radius: Math.min(Theme.scaled(14), width / 2)
                color: Theme.barInnerModules ? Theme.barModuleBg : "transparent"
                border.color: Theme.barInnerModules ? Theme.barModuleBorder : "transparent"
                border.width: Theme.barInnerModules ? 1 : 0
                antialiasing: true

                ColumnLayout {
                    id: vTrayCol
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)

                    Repeater {
                        model: SystemTray.items
                        delegate: Item {
                            id: vTraySlot
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: Theme.scaled(26)
                            implicitHeight: Theme.scaled(24)

                            TrayItem {
                                anchors.fill: parent
                                item: modelData
                                menuRef: vTrayPopup
                                implicitWidth: Theme.scaled(26)
                                implicitHeight: Theme.scaled(24)
                            }
                        }
                    }
                }
            }

            // ================= 4. BOTTOM: TELEMETRY + BATTERY + CAT =================
            Rectangle {
                id: bottomWell
                Layout.fillWidth: true
                Layout.preferredHeight: bottomCol.implicitHeight + Theme.scaled(14)
                radius: Math.min(Theme.scaled(18), width / 2)
                color: Theme.barInnerModules ? Theme.barModuleBg : "transparent"
                border.color: Theme.barInnerModules ? Theme.barModuleBorder : "transparent"
                border.width: Theme.barInnerModules ? 1 : 0
                antialiasing: true

                MouseArea {
                    anchors.fill: parent
                    z: -1
                    cursorShape: Qt.PointingHandCursor
                    onClicked: QuickSettingsService.toggle("main")
                }

                ColumnLayout {
                    id: bottomCol
                    anchors.centerIn: parent
                    width: parent.width - Theme.scaled(4)
                    spacing: Theme.scaled(6)

                    // Volume quick readout (scroll to adjust, click for Volume, middle/right to mute)
                    Item {
                        id: vVolZone
                        visible: BarSettings.showAudioBrightness
                        Layout.fillWidth: true
                        Layout.preferredHeight: vVolInnerCol.implicitHeight

                        Column {
                            id: vVolInnerCol
                            anchors.centerIn: parent
                            spacing: Theme.scaled(1)

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: VolumeService.muted ? "󰝟" : (VolumeService.outputVolume > 50 ? "󰕾" : (VolumeService.outputVolume > 0 ? "󰖀" : "󰕿"))
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(13)
                                color: VolumeService.muted ? Theme.red : Theme.barIconColor
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: VolumeService.muted ? "MUTE" : (VolumeService.outputVolume + "%")
                                font.family: "JetBrains Mono"
                                font.pixelSize: Theme.scaled(8.5)
                                font.weight: Font.DemiBold
                                color: VolumeService.muted ? Theme.red : Theme.subtext0
                            }
                        }

                        MouseArea {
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

                    // Network Icon + Compact Speed
                    Item {
                        id: vNetZone
                        visible: WidgetSettings.enableNetwork && HardwareService.hasNetworking
                        Layout.fillWidth: true
                        Layout.preferredHeight: vNetInnerCol.implicitHeight

                        readonly property bool online: WifiService.currentState === "connected" || (!HardwareService.hasWifi && HardwareService.hasEthernet && WifiService.ipv4Address !== "")
                        readonly property bool airplane: HardwareService.hasWifi && WifiService.isAirplane

                        Column {
                            id: vNetInnerCol
                            anchors.centerIn: parent
                            spacing: Theme.scaled(1)

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: vNetZone.airplane ? "󰀞" : (!vNetZone.online ? "󰤮" : ((!HardwareService.hasWifi && HardwareService.hasEthernet) ? "󰈀" : Theme.netIcon))
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(13)
                                color: (vNetZone.airplane || !vNetZone.online) ? Theme.powerRed : Theme.barIconColor
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: vNetZone.airplane ? "OFF" : (!vNetZone.online ? "--" : vbar.formatSpeedShort(vbar.netMode === 0 ? ResourceService.netDown : ResourceService.netUp))
                                font.family: "JetBrains Mono"
                                font.pixelSize: Theme.scaled(9)
                                font.weight: Font.DemiBold
                                color: (vNetZone.airplane || !vNetZone.online) ? Theme.powerRed : Theme.subtext0
                            }
                        }

                        MouseArea {
                            id: vNetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onContainsMouseChanged: {
                                if (containsMouse) {
                                    vResHide.stop();
                                    vResShow.restart();
                                } else {
                                    vResShow.stop();
                                    vResHide.restart();
                                }
                            }
                            onClicked: (mouse) => {
                                vbar.resourcesPopupOpen = false;
                                if (mouse.button === Qt.RightButton) vbar.netMode = (vbar.netMode + 1) % 2;
                                else QuickSettingsService.toggle("network");
                            }
                        }
                    }

                    // High-Load Alert Badges (CPU / RAM / Temp)
                    Text {
                        visible: WidgetSettings.enableResources && ResourceService.cpu >= 80
                        Layout.alignment: Qt.AlignHCenter
                        text: ResourceService.cpu + "%"
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9)
                        font.weight: Font.Bold
                        color: Theme.powerRed
                    }

                    Text {
                        visible: WidgetSettings.enableResources && ResourceService.mem >= 70
                        Layout.alignment: Qt.AlignHCenter
                        text: ResourceService.mem + "%"
                        font.family: "JetBrains Mono"
                        font.pixelSize: Theme.scaled(9)
                        font.weight: Font.Bold
                        color: ResourceService.mem >= 85 ? Theme.powerRed : Theme.powerYellow
                    }

                    // Mic Active Indicator
                    Item {
                        visible: VolumeService.micActive
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: Theme.scaled(24)
                        implicitHeight: Theme.scaled(20)

                        Text {
                            anchors.centerIn: parent
                            text: VolumeService.micMuted ? "󰍭" : "󰍬"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(14)
                            color: VolumeService.micMuted ? Theme.red : Theme.accentColor

                            SequentialAnimation on opacity {
                                running: VolumeService.micActive && !VolumeService.micMuted
                                loops: Animation.Infinite
                                NumberAnimation { from: 1.0; to: 0.35; duration: 600 }
                                NumberAnimation { from: 0.35; to: 1.0; duration: 600 }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: VolumeService.toggleMicMute()
                        }
                    }

                    // Divider before battery
                    Rectangle {
                        visible: Theme.barShowDividers && vNetZone.visible && HardwareService.hasBattery && WidgetSettings.enableBattery
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Theme.scaled(20)
                        height: 1
                        color: Theme.barDividerColor
                    }

                    // Battery
                    Item {
                        id: vBatZone
                        visible: HardwareService.hasBattery && WidgetSettings.enableBattery
                        Layout.fillWidth: true
                        Layout.preferredHeight: vBatInnerCol.implicitHeight

                        readonly property int pct: Math.max(0, Math.min(100, BatteryService.percentage))

                        Column {
                            id: vBatInnerCol
                            anchors.centerIn: parent
                            spacing: Theme.scaled(1)

                            BatteryGlyph {
                                visible: !BatteryService.acOnline && BatteryService.status !== "charging"
                                anchors.horizontalCenter: parent.horizontalCenter
                                implicitWidth: Theme.scaled(18)
                                implicitHeight: Theme.scaled(10)
                                percentage: vBatZone.pct
                                charging: false
                                iconColor: vBatZone.pct <= 15 ? Theme.red : Theme.barIconColor
                            }

                            Text {
                                id: vAcPlugIcon
                                visible: BatteryService.acOnline || BatteryService.status === "charging"
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Theme.pluggedIcon
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(15)
                                color: Theme.accentColor

                                SequentialAnimation on opacity {
                                    running: vAcPlugIcon.visible && BatteryService.status === "charging" && !HyprlandService.isFullscreen && !LockService.locked
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 1.0; to: 0.35; duration: 750; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: 0.35; to: 1.0; duration: 750; easing.type: Easing.InOutSine }
                                }
                                onVisibleChanged: if (!visible || BatteryService.status !== "charging") opacity = 1.0
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: vBatZone.pct + "%"
                                font.family: "JetBrains Mono"
                                font.pixelSize: Theme.scaled(9)
                                font.weight: Font.DemiBold
                                color: vBatZone.pct <= 15 ? Theme.red : Theme.text
                            }
                        }

                        MouseArea {
                            id: vBatMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            onContainsMouseChanged: {
                                if (containsMouse) {
                                    vBatHide.stop();
                                    vBatShow.restart();
                                } else {
                                    vBatShow.stop();
                                    vBatHide.restart();
                                }
                            }
                            onClicked: (mouse) => {
                                vbar.batteryPopupOpen = false;
                                if (mouse.button === Qt.MiddleButton) QuickSettingsService.toggle("main");
                                else QuickSettingsService.toggle("battery");
                            }
                        }
                    }

                    // Animated Cat Mascot (scaled cleanly for vertical rail)
                    Item {
                        visible: BarSettings.showCat
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: Theme.scaled(30)
                        implicitHeight: Theme.scaled(22)

                        Image {
                            anchors.centerIn: parent
                            source: "../assets/cat_f" + Math.floor(vCatTimer.frameCount % 4) + ".png"
                            width: Theme.scaled(30)
                            height: Theme.scaled(22)
                            fillMode: Image.PreserveAspectFit
                            opacity: vCatMouse.containsMouse ? 0.72 : 1.0

                            layer.enabled: true
                            layer.effect: MultiEffect {
                                colorization: 1.0
                                colorizationColor: Theme.catColor
                            }
                        }

                        Timer {
                            id: vCatTimer
                            property int frameCount: 0
                            property int idleDecelStep: 0
                            property bool idleSettled: false
                            readonly property int baseInterval: {
                                switch (PowerProfileService.currentProfile) {
                                    case "performance": return 80;
                                    case "turbo": return 50;
                                    case "powersave": return 220;
                                    case "balanced": return 150;
                                    default: return 200;
                                }
                            }
                            interval: Math.round(baseInterval * Math.pow(1.38, idleDecelStep))
                            running: BarSettings.showCat && !HyprlandService.isFullscreen && !LockService.locked && !PowerProfileService.isPowerSaver && (!IdleService.catPausedByIdle || !idleSettled)
                            repeat: true
                            onTriggered: {
                                frameCount++;
                                if (IdleService.catPausedByIdle) {
                                    idleDecelStep = Math.min(5, idleDecelStep + 1);
                                    if (idleDecelStep >= 4 && (frameCount % 4) === 0) {
                                        idleSettled = true;
                                    }
                                } else {
                                    idleDecelStep = 0;
                                    idleSettled = false;
                                }
                            }
                        }

                        Connections {
                            target: IdleService
                            function onCatPausedByIdleChanged() {
                                if (!IdleService.catPausedByIdle) {
                                    vCatTimer.idleDecelStep = 0;
                                    vCatTimer.idleSettled = false;
                                }
                            }
                        }

                        Timer {
                            id: vQsHoverOpenTimer
                            interval: 240
                            repeat: false
                            onTriggered: {
                                if (BarSettings.hoverOpenMenus && vQsBtnHover.hovered
                                    && !QuickSettingsService.qsVisible && !DynamicIslandService.active) {
                                    QuickSettingsService.hoverOpen("main");
                                }
                            }
                        }

                        HoverHandler {
                            id: vCatQsHover
                            enabled: false
                        }

                        MouseArea {
                            id: vCatMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: (mouse) => {
                                if (mouse.button === Qt.RightButton) QuickSettingsService.toggle("powerprofile");
                                else QuickSettingsService.toggle("main");
                            }
                        }
                    }

                    // Subtle Power / QuickSettings Trigger Pill (when cat is hidden or quick tap)
                    Rectangle {
                        visible: !BarSettings.showCat
                        Layout.alignment: Qt.AlignHCenter
                        width: Theme.scaled(24)
                        height: Theme.scaled(24)
                        radius: 999
                        color: vQsBtnM.containsMouse ? Theme.accentColor : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.16)
                        Text {
                            anchors.centerIn: parent
                            text: "󰐥"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(12)
                            color: vQsBtnM.containsMouse ? Colors.on_primary : Theme.accentColor
                        }
                        HoverHandler {
                            id: vQsBtnHover
                            onHoveredChanged: {
                                QuickSettingsService.barTriggerHovered = hovered;
                                if (hovered && BarSettings.hoverOpenMenus && !QuickSettingsService.qsVisible && !DynamicIslandService.active) {
                                    vQsHoverOpenTimer.restart();
                                } else {
                                    vQsHoverOpenTimer.stop();
                                    QuickSettingsService.scheduleHoverCheck();
                                }
                            }
                        }

                        MouseArea {
                            id: vQsBtnM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: QuickSettingsService.toggle("main")
                        }
                    }
                }
            }
        }
    }

    // ---- Side-anchored Tray Context Menu ----
    TrayMenu {
        id: vTrayPopup
        anchor.window: vbar
    }

    // ---- Tooltip Timers ----
    Timer {
        id: vMediaShow
        interval: 180
        onTriggered: {
            if ((vMediaMouse.containsMouse || vWeatherMouse.containsMouse) && !CenterState.qsVisible) {
                let target = mediaZone.visible ? mediaZone : weatherZone;
                let r = target.mapToItem(null, 0, 0, target.width, target.height);
                vbar.lockedMediaRect = Qt.rect(r.x, r.y, r.width, r.height);
                vbar.mediaPopupOpen = true;
            }
        }
    }
    Timer {
        id: vMediaHide
        interval: 320
        onTriggered: if (!vMediaMouse.containsMouse && !vWeatherMouse.containsMouse && !vbar.mediaPopupHovered) vbar.mediaPopupOpen = false
    }

    Timer {
        id: vCalShow
        interval: 180
        onTriggered: {
            if (vClockMouse.containsMouse && !CenterState.qsVisible) {
                let r = clockZone.mapToItem(null, 0, 0, clockZone.width, clockZone.height);
                vbar.lockedCalendarRect = Qt.rect(r.x, r.y, r.width, r.height);
                vbar.calendarPopupOpen = true;
            }
        }
    }
    Timer {
        id: vCalHide
        interval: 320
        onTriggered: if (!vClockMouse.containsMouse && !vbar.calendarPopupHovered) vbar.calendarPopupOpen = false
    }

    Timer {
        id: vResShow
        interval: 180
        onTriggered: {
            if (vNetMouse.containsMouse && !QuickSettingsService.qsVisible) {
                let r = vNetZone.mapToItem(null, 0, 0, vNetZone.width, vNetZone.height);
                vbar.lockedResourcesRect = Qt.rect(r.x, r.y, r.width, r.height);
                vbar.resourcesPopupOpen = true;
            }
        }
    }
    Timer {
        id: vResHide
        interval: 320
        onTriggered: if (!vNetMouse.containsMouse && !vbar.resourcesPopupHovered) vbar.resourcesPopupOpen = false
    }

    Timer {
        id: vBatShow
        interval: 180
        onTriggered: {
            if (vBatMouse.containsMouse && !QuickSettingsService.qsVisible) {
                let r = vBatZone.mapToItem(null, 0, 0, vBatZone.width, vBatZone.height);
                vbar.lockedBatteryRect = Qt.rect(r.x, r.y, r.width, r.height);
                vbar.batteryPopupOpen = true;
            }
        }
    }
    Timer {
        id: vBatHide
        interval: 320
        onTriggered: if (!vBatMouse.containsMouse && !vbar.batteryPopupHovered) vbar.batteryPopupOpen = false
    }

    // ---- Side-anchored Media / Weather Tooltip ----
    Loader {
        active: vbar.mediaPopupOpen && !CenterState.qsVisible && !DynamicIslandService.active
        sourceComponent: PopupWindow {
            id: vMediaPopup
            readonly property bool showMpris: !!(MediaPlayerService.trackedPlayer && MediaPlayerService.isActuallyPlaying)
            visible: true
            color: "transparent"
            anchor.window: vbar
            anchor.rect: vbar.lockedMediaRect
            anchor.edges: vbar.popupEdge
            anchor.gravity: vbar.popupEdge
            implicitWidth: (showMpris ? Theme.scaled(440) : Theme.scaled(360)) + Theme.scaled(14)
            implicitHeight: showMpris ? Theme.scaled(124) : Theme.scaled(304)

            Item {
                anchors.fill: parent
                Rectangle {
                    x: vbar.isLeft ? Theme.scaled(8) : Theme.scaled(6)
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Theme.scaled(14)
                    height: parent.height - Theme.scaled(4)
                    color: Theme.tooltipBackground
                    border.color: Theme.glassBorder
                    border.width: 1
                    radius: Theme.cardRadius

                    MprisPlayer {
                        visible: vMediaPopup.showMpris
                        showVolumeControl: false
                        anchors.fill: parent
                        anchors.margins: Theme.scaled(6)
                        active: visible
                        color: "transparent"
                        border.width: 0
                    }
                    WeatherWidget {
                        visible: !vMediaPopup.showMpris
                        anchors.fill: parent
                        color: "transparent"
                        border.width: 0
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    z: 99
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onContainsMouseChanged: {
                        vbar.mediaPopupHovered = containsMouse;
                        if (containsMouse) vMediaHide.stop();
                        else vMediaHide.restart();
                    }
                }
            }
        }
    }

    // ---- Side-anchored Calendar Tooltip ----
    Loader {
        active: vbar.calendarPopupOpen && !CenterState.qsVisible && !DynamicIslandService.active
        sourceComponent: PopupWindow {
            visible: true
            color: "transparent"
            anchor.window: vbar
            anchor.rect: vbar.lockedCalendarRect
            anchor.edges: vbar.popupEdge
            anchor.gravity: vbar.popupEdge
            implicitWidth: Theme.scaled(364)
            implicitHeight: Theme.scaled(384)

            Item {
                anchors.fill: parent
                Rectangle {
                    x: vbar.isLeft ? Theme.scaled(8) : Theme.scaled(6)
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Theme.scaled(14)
                    height: parent.height - Theme.scaled(4)
                    color: Theme.tooltipBackground
                    border.color: Theme.glassBorder
                    border.width: 1
                    radius: Theme.cardRadius

                    CalendarWidget {
                        anchors.fill: parent
                        color: "transparent"
                        border.width: 0
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    z: 99
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onContainsMouseChanged: {
                        vbar.calendarPopupHovered = containsMouse;
                        if (containsMouse) vCalHide.stop();
                        else vCalHide.restart();
                    }
                }
            }
        }
    }

    // ---- Side-anchored Resources Tooltip ----
    Loader {
        active: vbar.resourcesPopupOpen && !QuickSettingsService.qsVisible && !DynamicIslandService.active
        sourceComponent: PopupWindow {
            visible: true
            color: "transparent"
            anchor.window: vbar
            anchor.rect: vbar.lockedResourcesRect
            anchor.edges: vbar.popupEdge
            anchor.gravity: vbar.popupEdge
            implicitWidth: resContent.implicitWidth + Theme.scaled(14)
            implicitHeight: resContent.implicitHeight + Theme.scaled(4)

            Item {
                anchors.fill: parent
                Rectangle {
                    x: vbar.isLeft ? Theme.scaled(8) : Theme.scaled(6)
                    anchors.verticalCenter: parent.verticalCenter
                    width: resContent.implicitWidth
                    height: resContent.implicitHeight
                    color: Theme.tooltipBackground
                    border.color: Theme.glassBorder
                    border.width: 1
                    radius: Theme.cardRadius
                    ResourcesTooltip { id: resContent; anchors.fill: parent }
                }
                MouseArea {
                    anchors.fill: parent
                    z: 99
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onContainsMouseChanged: {
                        vbar.resourcesPopupHovered = containsMouse;
                        if (containsMouse) vResHide.stop();
                        else vResHide.restart();
                    }
                }
            }
        }
    }

    // ---- Side-anchored Battery Tooltip ----
    Loader {
        active: vbar.batteryPopupOpen && !QuickSettingsService.qsVisible && !DynamicIslandService.active
        sourceComponent: PopupWindow {
            visible: true
            color: "transparent"
            anchor.window: vbar
            anchor.rect: vbar.lockedBatteryRect
            anchor.edges: vbar.popupEdge
            anchor.gravity: vbar.popupEdge
            implicitWidth: batContent.implicitWidth + Theme.scaled(14)
            implicitHeight: batContent.implicitHeight + Theme.scaled(4)

            Item {
                anchors.fill: parent
                Rectangle {
                    x: vbar.isLeft ? Theme.scaled(8) : Theme.scaled(6)
                    anchors.verticalCenter: parent.verticalCenter
                    width: batContent.implicitWidth
                    height: batContent.implicitHeight
                    color: Theme.tooltipBackground
                    border.color: Theme.glassBorder
                    border.width: 1
                    radius: Theme.cardRadius
                    BatteryTooltip { id: batContent; anchors.fill: parent }
                }
                MouseArea {
                    anchors.fill: parent
                    z: 99
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onContainsMouseChanged: {
                        vbar.batteryPopupHovered = containsMouse;
                        if (containsMouse) vBatHide.stop();
                        else vBatHide.restart();
                    }
                }
            }
        }
    }

    // ---- Side-anchored Active Window Popup ----
    Loader {
        active: vbar.activeWinPopupOpen && BarSettings.showActiveWindow && Hyprland.activeToplevel !== null
                && !QuickSettingsService.qsVisible && !DynamicIslandService.active
        sourceComponent: PopupWindow {
            id: vActiveWinPopup
            visible: true
            color: "transparent"
            anchor.window: vbar
            anchor.rect: vbar.lockedActiveWinRect
            anchor.edges: vbar.popupEdge
            anchor.gravity: vbar.popupEdge
            implicitWidth: vActiveWinContent.implicitWidth + Theme.scaled(16)
            implicitHeight: vActiveWinContent.implicitHeight + Theme.scaled(6)

            Component.onCompleted: {
                vActiveWinOpenAnim.restart();
            }
            Component.onDestruction: {
                vbar.activeWinPopupHovered = false;
            }

            Shortcut {
                sequences: ["Escape"]
                onActivated: vbar.activeWinPopupOpen = false
            }

            ParallelAnimation {
                id: vActiveWinOpenAnim
                NumberAnimation {
                    target: vActiveWinAnimWrap
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 210
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: vActiveWinAnimWrap
                    property: "scale"
                    from: 0.94
                    to: 1.0
                    duration: 230
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: vActiveWinTranslate
                    property: "x"
                    from: vbar.isLeft ? -8 : 8
                    to: 0
                    duration: 230
                    easing.type: Easing.OutCubic
                }
            }

            Item {
                anchors.fill: parent

                Item {
                    id: vActiveWinAnimWrap
                    x: vbar.isLeft ? Theme.scaled(10) : Theme.scaled(6)
                    anchors.verticalCenter: parent.verticalCenter
                    width: vActiveWinContent.implicitWidth
                    height: vActiveWinContent.implicitHeight
                    transformOrigin: vbar.isLeft ? Item.Left : Item.Right
                    transform: Translate { id: vActiveWinTranslate; x: 0 }

                    ActiveWindowPopup {
                        id: vActiveWinContent
                        hovered: vbar.activeWinPopupHovered
                        onRequestClose: vbar.activeWinPopupOpen = false
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    z: 99
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onContainsMouseChanged: {
                        vbar.activeWinPopupHovered = containsMouse;
                        if (containsMouse) vActiveWinHide.stop();
                        else vActiveWinHide.restart();
                    }
                }
            }
        }
    }
}
