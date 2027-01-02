import ".."
import "../.."
import "../../Settings"
import "../../services"
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

Item {
    id: workspaceBar

    height: Theme.pillHeight
    implicitHeight: Theme.pillHeight
    Layout.preferredHeight: Theme.pillHeight
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: mainPill.width
    width: mainPill.width

    readonly property HyprlandMonitor monitor: (QsWindow.window && QsWindow.window.monitor) ? QsWindow.window.monitor : null
    property int updateCounter: 0
    property bool activeWinHovered: false
    property Item activeWinAnchorItem: null
    property int hoveredWorkspaceId: -1
    property string hoveredWorkspaceName: ""

    readonly property bool showActiveInWorkspace: BarSettings.showActiveWindow && BarSettings.activeWindowMode === "workspace"
    readonly property var activeTl: {
        workspaceBar.updateCounter;
        let ws = Hyprland.focusedWorkspace;
        if (Hyprland.activeToplevel) {
            let atl = Hyprland.activeToplevel;
            let aWs = (atl.workspace && atl.workspace.id !== undefined) ? atl.workspace.id : ((atl.lastIpcObject && atl.lastIpcObject.workspace && atl.lastIpcObject.workspace.id !== undefined) ? atl.lastIpcObject.workspace.id : -1);
            if (!ws || aWs === -1 || aWs === ws.id) return atl;
        }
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
        workspaceBar.updateCounter;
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
    readonly property string activeRawTitle: {
        workspaceBar.updateCounter;
        if (activeTl && activeTl.title) return activeTl.title;
        let ws = Hyprland.focusedWorkspace;
        if (focusedWsHasWindows && ws && ws.lastIpcObject && ws.lastIpcObject.lastwindowtitle) return String(ws.lastIpcObject.lastwindowtitle);
        return "";
    }
    readonly property string activeRawClass: {
        workspaceBar.updateCounter;
        if (activeTl) return (activeIpc && (activeIpc.initialClass || activeIpc.class)) || (activeTl.wayland && activeTl.wayland.appId) || activeTl.appId || "";
        let ws = Hyprland.focusedWorkspace;
        if (focusedWsHasWindows && ws && ws.lastIpcObject && ws.lastIpcObject.lastwindow) return String(ws.lastIpcObject.lastwindow);
        return "";
    }
    readonly property int activeToplevelWsId: {
        workspaceBar.updateCounter;
        if (activeTl) {
            if (activeTl.workspace && activeTl.workspace.id !== undefined) return activeTl.workspace.id;
            if (activeIpc && activeIpc.workspace && activeIpc.workspace.id !== undefined) return activeIpc.workspace.id;
        }
        if (Hyprland.focusedWorkspace && activeRawTitle !== "") return Hyprland.focusedWorkspace.id;
        return -1;
    }
    readonly property string activeDisplayTitle: Theme.formatWindowTitle(activeRawTitle, activeRawClass, BarSettings.activeWindowTitleStyle)
    readonly property string activeAppIconSource: {
        workspaceBar.updateCounter;
        WorkspaceSettings.appIconStyle;
        return resolveAppIcon(activeRawClass);
    }
    readonly property string activeGlyph: {
        workspaceBar.updateCounter;
        let info = getAppInfo(activeRawClass, activeRawTitle);
        return (info && info.glyph) ? info.glyph : "󰣆";
    }
    readonly property bool isCombinedWithActive: !Theme.barIsUnified && BarSettings.showActiveWindow && (BarSettings.activeWindowMode === "combined" || (BarSettings.activeWindowMode === "" && BarSettings.combineActiveWindow)) && activeDisplayTitle !== ""

    Timer {
        id: wsDebounceTimer
        interval: 35
        repeat: false
        onTriggered: {
            Hyprland.refreshToplevels();
            Hyprland.refreshWorkspaces();
            workspaceBar.updateCounter++;
        }
    }

    Connections {
        target: workspaceBar.activeTl
        ignoreUnknownSignals: true
        function onWorkspaceChanged() { workspaceBar.updateCounter++; }
        function onTitleChanged() { workspaceBar.updateCounter++; }
        function onLastIpcObjectChanged() { workspaceBar.updateCounter++; }
    }

    Timer {
        id: startupSyncTimer
        interval: 250
        running: true
        repeat: false
        onTriggered: workspaceBar.updateCounter++
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() { workspaceBar.updateCounter++; }
        function onActiveToplevelChanged() { workspaceBar.updateCounter++; }
        function onRawEvent(event) {
            if (!event) return;
            let n = event.name || "";
            if (n.includes("window") || n.includes("workspace") || n.includes("mon")) {
                wsDebounceTimer.restart();
            }
        }
    }

    // Floating Bubble Pill Container
    Rectangle {
        id: mainPill
        anchors.centerIn: parent
        anchors.leftMargin: (Theme.barIsSticky || Theme.barIsCombined) ? 0 : Theme.scaled(WorkspaceSettings.barMargins || 0)
        height: Theme.pillHeight
        implicitHeight: Theme.pillHeight
        width: row.implicitWidth + (Theme.barIsSticky ? Theme.scaled(16) : Theme.scaled(20))
        color: (Theme.barIsUnified || workspaceBar.isCombinedWithActive) ? "transparent" : (pillHoverArea.containsMouse ? Theme.pillHoverColor : Theme.pillColor)
        topLeftRadius: Theme.barIsSticky ? 0 : height / 2
        topRightRadius: Theme.barIsSticky ? 0 : height / 2
        bottomLeftRadius: Theme.barIsSticky ? 0 : height / 2
        bottomRightRadius: Theme.barIsSticky ? Theme.scaled(14) : height / 2
        border.width: workspaceBar.isCombinedWithActive ? 0 : Theme.barPillBorderWidth
        border.color: Theme.barPillBorderColor
        antialiasing: true

        Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.InOutCubic } }
        Behavior on color { ColorAnimation { duration: Theme.animEffectsFast } }

        MouseArea {
            id: pillHoverArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: Theme.scaled(WorkspaceSettings.spacing || 8)

            Repeater {
                model: Hyprland.workspaces

                delegate: Rectangle {
                    id: wsBubble

                    visible: modelData && modelData.id > 0

                    readonly property bool isOccupied: {
                        workspaceBar.updateCounter;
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
                        workspaceBar.updateCounter;
                        if (Hyprland.focusedWorkspace && modelData) return Hyprland.focusedWorkspace.id === modelData.id;
                        return modelData ? modelData.focused : false;
                    }

                    readonly property var wsGlyphs: {
                        workspaceBar.updateCounter;
                        WorkspaceSettings.appIconStyle;
                        return workspaceBar.getWorkspaceGlyphs(modelData);
                    }

                    readonly property bool isIconsMode: WorkspaceSettings.displayStyle === "icons"
                    readonly property bool isHybridMode: WorkspaceSettings.displayStyle === "hybrid" || WorkspaceSettings.displayStyle === "numbers + icons"
                    readonly property bool hasIcons: (isIconsMode || isHybridMode) && wsGlyphs.length > 0
                    readonly property bool hasActiveTitleInside: isCurrentActive && workspaceBar.showActiveInWorkspace && workspaceBar.activeDisplayTitle !== "" && modelData && (workspaceBar.activeToplevelWsId === modelData.id || (workspaceBar.activeToplevelWsId === -1 && isOccupied))

                    onHasActiveTitleInsideChanged: {
                        if (!hasActiveTitleInside && workspaceBar.activeWinAnchorItem === wsBubble && !wsMouse.containsMouse) {
                            workspaceBar.activeWinHovered = false;
                            workspaceBar.activeWinAnchorItem = null;
                        }
                    }

                    // Bubble Dimensions
                    height: isCurrentActive 
                        ? Theme.scaled(22) 
                        : (hasIcons ? Theme.scaled(20) : (isOccupied ? Theme.scaled(10) : Theme.scaled(8)))

                    width: {
                        if (hasActiveTitleInside) {
                            return Math.min(Theme.scaled(196), Math.max(Theme.scaled(WorkspaceSettings.activeWidth || 42), wsActiveTitleRow.implicitWidth + Theme.scaled(16)));
                        }
                        if (isCurrentActive) {
                            if (isHybridMode && wsGlyphs.length > 0) {
                                return Math.max(Theme.scaled(WorkspaceSettings.activeWidth || 42), Theme.scaled(30 + Math.min(2, wsGlyphs.length) * 14));
                            }
                            if (hasIcons) {
                                return Math.max(Theme.scaled(WorkspaceSettings.activeWidth || 42), Theme.scaled(22 + wsGlyphs.length * 16));
                            }
                            return Theme.scaled(WorkspaceSettings.activeWidth || 42);
                        }
                        if (isHybridMode && wsGlyphs.length > 0) {
                            return Theme.scaled(26 + Math.min(2, wsGlyphs.length) * 14);
                        }
                        if (hasIcons) {
                            return Theme.scaled(14 + wsGlyphs.length * 14);
                        }
                        return height; // Circular dot when inactive in numbers mode or empty
                    }

                    radius: height / 2
                    anchors.verticalCenter: parent.verticalCenter
                    antialiasing: true

                    color: {
                        if (isIconsMode && hasIcons && !hasActiveTitleInside) {
                            return "transparent";
                        }
                        if (isCurrentActive) {
                            return Theme.accentColor;
                        }
                        if (hasIcons) {
                            return wsMouse.containsMouse 
                                ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.22)
                                : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.10);
                        }
                        // Non-active dot for number option (or empty): dull accent theme color
                        if (isOccupied) {
                            return wsMouse.containsMouse 
                                ? Theme.accentColor 
                                : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.50);
                        }
                        return wsMouse.containsMouse 
                            ? Theme.accentColor 
                            : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.25);
                    }

                    // Remove border from non-active workspaces
                    border.width: 0

                    // Smooth Morphing Animations
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.InOutCubic } }
                    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.InOutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.animEffectsFast } }
                    Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.InOutCubic } }

                    // Press Feedback (avoid hover scale jitter on corners)
                    scale: wsMouse.pressed ? 0.94 : 1.0
                    Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.animEasing } }

                    Timer {
                        id: wsHoverShowTimer
                        interval: 150
                        repeat: false
                        onTriggered: {
                            if (wsMouse.containsMouse && modelData) {
                                workspaceBar.hoveredWorkspaceId = modelData.id;
                                workspaceBar.hoveredWorkspaceName = modelData.name ? String(modelData.name) : String(modelData.id);
                                workspaceBar.activeWinAnchorItem = wsBubble;
                                workspaceBar.activeWinHovered = true;
                            }
                        }
                    }

                    MouseArea {
                        id: wsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: {
                            if (modelData) {
                                if (containsMouse) {
                                    wsHoverShowTimer.restart();
                                } else {
                                    wsHoverShowTimer.stop();
                                    if (workspaceBar.activeWinAnchorItem === wsBubble) {
                                        workspaceBar.activeWinHovered = false;
                                    }
                                }
                            }
                        }
                        onClicked: {
                            if (modelData) {
                                if (typeof modelData.activate === "function") {
                                    modelData.activate();
                                } else {
                                    HyprlandService.focusWorkspace(modelData.id);
                                }
                            }
                        }
                    }

                    // Content 0: Active Workspace + Active Window Title (when activeWindowMode === "workspace")
                    Row {
                        id: wsActiveTitleRow
                        anchors.centerIn: parent
                        spacing: Theme.scaled(5)
                        visible: opacity > 0.01
                        opacity: wsBubble.hasActiveTitleInside ? 1.0 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.InOutCubic } }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData ? modelData.id.toString() : ""
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.scaled(11)
                            font.weight: Font.Bold
                            color: Colors.on_primary
                            antialiasing: true
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 1
                            height: Theme.scaled(11)
                            color: Qt.rgba(Colors.on_primary.r, Colors.on_primary.g, Colors.on_primary.b, 0.35)
                        }

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(Theme.scaled(14))
                            height: width

                            Image {
                                id: activeWsIconImg
                                readonly property string directSvg: (WorkspaceSettings.appIconStyle !== "actual" && WorkspaceSettings.appIconStyle !== "colored") ? Theme.resolveTintedSvg(workspaceBar.activeRawClass, Colors.on_primary) : ""
                                anchors.fill: parent
                                source: directSvg !== "" ? directSvg : workspaceBar.activeAppIconSource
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
                                    colorizationColor: Colors.on_primary
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: !activeWsIconImg.visible
                                text: workspaceBar.activeGlyph
                                font.family: Theme.iconFont
                                font.pixelSize: workspaceBar.activeGlyph === "󰄛" ? Theme.scaled(16) : Theme.barStatusIconSize
                                color: Colors.on_primary
                                antialiasing: true
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, Theme.scaled(124))
                            text: workspaceBar.activeDisplayTitle
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.scaled(11)
                            font.weight: Font.Medium
                            color: Colors.on_primary
                            antialiasing: true
                        }
                    }

                    // Content 1: Active Workspace Number (visible only when active and not showing icons)
                    Text {
                        anchors.centerIn: parent
                        text: modelData ? modelData.id.toString() : ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.DemiBold
                        color: Colors.on_primary
                        visible: isCurrentActive && !hasIcons && !wsBubble.hasActiveTitleInside
                        opacity: visible ? 1.0 : 0.0

                        Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                    }

                    // Content 2: Active Hybrid Row (ID + App Icons)
                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.scaled(4)
                        visible: !wsBubble.hasActiveTitleInside && isHybridMode && wsBubble.wsGlyphs.length > 0
                        opacity: visible ? 1.0 : 0.0

                        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData ? modelData.id.toString() : ""
                            font.family: Theme.fontFamily
                            font.pixelSize: isCurrentActive ? Theme.fontSize : Theme.scaled(11)
                            font.weight: Font.DemiBold
                            color: isCurrentActive ? Colors.on_primary : Theme.text
                            antialiasing: true
                        }

                        Repeater {
                            model: wsBubble.wsGlyphs.slice(0, 2)

                            delegate: Item {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.round(Theme.scaled(14))
                                height: width

                                Image {
                                    id: hybridAppImg
                                    readonly property string directSvg: (WorkspaceSettings.appIconStyle !== "actual" && WorkspaceSettings.appIconStyle !== "colored") ? Theme.resolveTintedSvg(modelData.appClass, isCurrentActive ? Colors.on_primary : Theme.barIconColor) : ""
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
                                        colorizationColor: isCurrentActive ? Colors.on_primary : Theme.barIconColor
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: !hybridAppImg.visible
                                    text: modelData.glyph || ""
                                    font.family: Theme.iconFont
                                    font.pixelSize: modelData.glyph === "󰄛" ? Theme.scaled(16) : Theme.scaled(13)
                                    color: isCurrentActive ? Colors.on_primary : Theme.barIconColor
                                    antialiasing: true
                                }
                            }
                        }
                    }

                    // Content 3: Icons Row for Workspace (inactive icons or pure icons mode active)
                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.scaled(3)
                        visible: !wsBubble.hasActiveTitleInside && hasIcons && !isHybridMode
                        opacity: visible ? 1.0 : 0.0

                        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                        Repeater {
                            model: wsBubble.wsGlyphs

                            delegate: Item {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.round(isCurrentActive ? Theme.scaled(16) : Theme.scaled(15))
                                height: width

                                Image {
                                    id: wsIconImg
                                    readonly property string directSvg: (WorkspaceSettings.appIconStyle !== "actual" && WorkspaceSettings.appIconStyle !== "colored") ? Theme.resolveTintedSvg(modelData.appClass, isCurrentActive ? Colors.on_primary : Theme.barIconColor) : ""
                                    anchors.fill: parent
                                    source: directSvg !== "" ? directSvg : (modelData.iconSource || "")
                                    sourceSize: Qt.size(Math.max(1, Math.round(width * (Screen.devicePixelRatio || 1))),
                                                        Math.max(1, Math.round(height * (Screen.devicePixelRatio || 1))))
                                    fillMode: Image.PreserveAspectFit
                                    visible: source !== "" && status === Image.Ready
                                    opacity: isCurrentActive || wsMouse.containsMouse ? 1.0 : 0.78
                                    smooth: true
                                    mipmap: false
                                    layer.enabled: WorkspaceSettings.appIconStyle !== "actual" && WorkspaceSettings.appIconStyle !== "colored" && directSvg === ""
                                    layer.smooth: true
                                    layer.effect: MultiEffect {
                                        colorization: 1.0
                                        colorizationColor: isCurrentActive ? Colors.on_primary : Theme.barIconColor
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: !wsIconImg.visible
                                    text: modelData.glyph || ""
                                    font.family: Theme.iconFont
                                    font.pixelSize: modelData.glyph === "󰄛" ? (isCurrentActive ? Theme.scaled(18) : Theme.scaled(16)) : (isCurrentActive ? Theme.scaled(14) : Theme.scaled(13))
                                    color: isCurrentActive 
                                        ? Colors.on_primary 
                                        : (wsMouse.containsMouse ? Theme.barIconColor : Qt.rgba(Theme.barIconColor.r, Theme.barIconColor.g, Theme.barIconColor.b, 0.65))
                                    antialiasing: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    function getAppInfo(appId, title) {
        let app = (appId || "").toLowerCase().trim();
        let t = (title || "").toLowerCase().trim();

        // 1. Terminals (Match app class first!)
        if (app.includes("kitty")) return { key: "kitty", glyph: "󰄛" };
        if (app.includes("alacritty")) return { key: "alacritty", glyph: "󰞷" };
        if (app.includes("ghostty")) return { key: "ghostty", glyph: "󰊠" };
        if (app.includes("wezterm")) return { key: "wezterm", glyph: "" };
        if (app.includes("foot") || app.includes("konsole") || app.includes("terminal") || app.includes("ptyxis")) return { key: "terminal", glyph: "󰆍" };

        // 2. Editors & IDEs
        if (app.includes("antigravity")) return { key: "antigravity", glyph: "󰀘" };
        if (app.includes("code") || app.includes("vscode") || app.includes("vscodium")) return { key: "vscode", glyph: "󰨞" };
        if (app.includes("neovim") || app.includes("nvim") || t.startsWith("nvim") || t.startsWith("neovim")) return { key: "neovim", glyph: "" };
        if (app.includes("vim") || t.startsWith("vim ")) return { key: "vim", glyph: "" };
        if (app.includes("emacs")) return { key: "emacs", glyph: "" };
        if (app.includes("sublime")) return { key: "sublime", glyph: "" };
        if (app.includes("cursor")) return { key: "cursor", glyph: "󰅩" };
        if (app.includes("zed")) return { key: "zed", glyph: "󰘦" };
        if (app.includes("intellij") || app.includes("idea")) return { key: "intellij", glyph: "" };
        if (app.includes("pycharm")) return { key: "pycharm", glyph: "" };
        if (app.includes("clion")) return { key: "clion", glyph: "" };
        if (app.includes("webstorm")) return { key: "webstorm", glyph: "" };
        if (app.includes("android-studio")) return { key: "androidstudio", glyph: "󰀴" };

        // 3. Browsers (Carefully check Zen Browser WITHOUT matching 'zenith'!)
        if (app === "zen" || app.includes("zen-browser") || app.includes("zen_browser") || app.startsWith("zen-") || (t.includes("zen browser") && !app.includes("terminal") && !app.includes("kitty"))) return { key: "zen", glyph: "󰖟" };
        if (app.includes("firefox") || app.includes("waterfox") || app.includes("librewolf") || app.includes("floorp")) return { key: "firefox", glyph: "󰈹" };
        if (app.includes("chrome") || app.includes("chromium")) return { key: "chrome", glyph: "󰊯" };
        if (app.includes("brave")) return { key: "brave", glyph: "󰹢" };
        if (app.includes("edge")) return { key: "edge", glyph: "󰇩" };
        if (app.includes("opera")) return { key: "opera", glyph: "󰏎" };
        if (app.includes("safari")) return { key: "safari", glyph: "󰀹" };
        if (app.includes("tor")) return { key: "tor", glyph: "󰈹" };
        if (app.includes("browser") || app.includes("vivaldi") || app.includes("qutebrowser")) return { key: "browser", glyph: "󰖟" };

        // 4. Communication
        if (app.includes("discord") || app.includes("webcord") || app.includes("vesktop") || app.includes("armcord")) return { key: "discord", glyph: "󰙯" };
        if (app.includes("telegram") || app.includes("ayugram")) return { key: "telegram", glyph: "󰭹" };
        if (app.includes("slack")) return { key: "slack", glyph: "󰒱" };
        if (app.includes("whatsapp")) return { key: "whatsapp", glyph: "󰖣" };
        if (app.includes("signal") || app.includes("element") || app.includes("matrix")) return { key: "signal", glyph: "󰭹" };
        if (app.includes("mail") || app.includes("thunderbird") || app.includes("geary") || app.includes("betterbird")) return { key: "mail", glyph: "󰇮" };

        // 5. Media & Audio
        if (app.includes("spotify") || app.includes("feishin") || app.includes("cider") || app.includes("music") || app.includes("amberol") || app.includes("rhythmbox")) return { key: "spotify", glyph: "󰓇" };
        if (app.includes("vlc") || app.includes("mpv") || app.includes("celluloid") || app.includes("clapper") || app.includes("kodi")) return { key: "video", glyph: "󰕼" };
        if (app.includes("pavucontrol") || app.includes("qpwgraph") || app.includes("easyeffects") || app.includes("helvum")) return { key: "audio", glyph: "󰕾" };
        if (app.includes("obs") || app.includes("studio")) return { key: "obs", glyph: "󰑋" };

        // 6. Files & Notes
        if (app.includes("thunar") || app.includes("nautilus") || app.includes("dolphin") || app.includes("pcmanfm") || app.includes("nemo") || app.includes("yazi") || app.includes("ranger") || (app.includes("files") && !app.includes("zenith"))) return { key: "files", glyph: "󰉋" };
        if (app.includes("obsidian")) return { key: "obsidian", glyph: "󱞁" };
        if (app.includes("notion")) return { key: "notion", glyph: "" };
        if (app.includes("libreoffice") || app.includes("writer") || app.includes("calc") || app.includes("impress")) return { key: "office", glyph: "󰈦" };
        if (app.includes("pdf") || app.includes("evince") || app.includes("zathura") || app.includes("okular")) return { key: "pdf", glyph: "󰈦" };

        // 7. Design & Gaming
        if (app.includes("gimp")) return { key: "gimp", glyph: "" };
        if (app.includes("inkscape")) return { key: "inkscape", glyph: "" };
        if (app.includes("blender")) return { key: "blender", glyph: "󰂫" };
        if (app.includes("figma")) return { key: "figma", glyph: "󰽉" };
        if (app.includes("krita") || app.includes("darktable")) return { key: "krita", glyph: "󰽉" };
        if (app.includes("steam") || app.includes("lutris") || app.includes("heroic") || app.includes("gamescope") || app.includes("prism") || app.includes("minecraft")) return { key: "steam", glyph: "󰓓" };

        // 8. System & Utilities
        if (app.includes("btop") || app.includes("htop") || app.includes("missioncenter") || app.includes("glances")) return { key: "monitor", glyph: "󰍛" };
        if (app.includes("settings") || app.includes("control-center")) return { key: "settings", glyph: "󰒓" };
        if (app.includes("docker") || app.includes("lazydocker")) return { key: "docker", glyph: "󰡨" };

        let genericKey = app ? app.split(/[\s\-_\.]+/)[0] : "app";
        return { key: genericKey, glyph: "󰖲" };
    }

    function getAppGlyph(appId, title) {
        return getAppInfo(appId, title).glyph;
    }

    function resolveAppIcon(rawClass) {
        return Theme.resolveWorkspaceAppIcon(rawClass, WorkspaceSettings.appIconStyle);
    }

    function getWorkspaceGlyphs(ws) {
        if (!ws) return [];
        let seenApps = {};
        let icons = [];

        function addWindow(appId, title) {
            if (!appId && !title) return;
            let info = getAppInfo(appId, title);

            // Deduplicate multiple windows of the same parent application
            if (seenApps[info.key]) return;
            seenApps[info.key] = true;

            icons.push({
                appClass: appId,
                iconSource: resolveAppIcon(appId),
                glyph: info.glyph || "󰖲"
            });
        }

        // 1. Direct toplevels on ws object
        if (ws.toplevels && ws.toplevels.values) {
            for (let i = 0; i < ws.toplevels.values.length; i++) {
                if (icons.length >= 3) break;
                let tl = ws.toplevels.values[i];
                if (!tl) continue;
                let appId = (tl.lastIpcObject && (tl.lastIpcObject.initialClass || tl.lastIpcObject.class))
                         || (tl.wayland && tl.wayland.appId)
                         || tl.appId
                         || "";
                let title = tl.title || (tl.lastIpcObject ? (tl.lastIpcObject.title || tl.lastIpcObject.initialTitle) : "") || "";
                addWindow(appId, title);
            }
        }

        // 2. Hyprland.toplevels matching workspace id
        if (icons.length < 3 && Hyprland.toplevels && Hyprland.toplevels.values) {
            for (let i = 0; i < Hyprland.toplevels.values.length; i++) {
                if (icons.length >= 3) break;
                let tl = Hyprland.toplevels.values[i];
                if (tl && tl.workspace && tl.workspace.id === ws.id) {
                    let appId = (tl.lastIpcObject && (tl.lastIpcObject.initialClass || tl.lastIpcObject.class))
                             || (tl.wayland && tl.wayland.appId)
                             || tl.appId
                             || "";
                    let title = tl.title || (tl.lastIpcObject ? (tl.lastIpcObject.title || tl.lastIpcObject.initialTitle) : "") || "";
                    addWindow(appId, title);
                }
            }
        }

        // 3. Fallback to lastwindowtitle in lastIpcObject
        if (icons.length === 0 && ws.lastIpcObject && ws.lastIpcObject.lastwindowtitle) {
            addWindow("", ws.lastIpcObject.lastwindowtitle);
        }

        // Fallback for occupied workspace without matched icon
        if (icons.length === 0 && ws.lastIpcObject && ws.lastIpcObject.windows > 0) {
            icons.push({ iconSource: "", glyph: "󰖲" });
        }

        return icons.slice(0, 3);
    }

    function getWorkspaceGlyph(ws) {
        let icons = getWorkspaceGlyphs(ws);
        return icons.length > 0 ? icons[0].glyph : "";
    }

    WheelHandler {
        onWheel: (event) => {
            if (event.angleDelta.y < 0) {
                HyprlandService.focusWorkspace("e+1");
            } else if (event.angleDelta.y > 0) {
                HyprlandService.focusWorkspace("e-1");
            }
        }
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    }
}