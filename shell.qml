//@ pragma UseQApplication
import QtQuick
import QtQml 2.15
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "bar"
import "services"
import "Settings"

Scope {
    Loader {
        asynchronous: true
        active: _bootDeferred
        sourceComponent: Component {
            Item {
                FontLoader { source: "./assets/fonts/Quicksand-Regular.ttf" }
                FontLoader { source: "./assets/fonts/Quicksand-Medium.ttf" }
                FontLoader { source: "./assets/fonts/Quicksand-SemiBold.ttf" }
                FontLoader { source: "./assets/fonts/Quicksand-Bold.ttf" }
                FontLoader { source: "./assets/fonts/Nunito-Regular.ttf" }
                FontLoader { source: "./assets/fonts/Nunito-SemiBold.ttf" }
                FontLoader { source: "./assets/fonts/Nunito-Bold.ttf" }
            }
        }
    }

    readonly property var _notifications: NotificationService
    readonly property var _battery: BatteryService
    readonly property var _powerProfile: PowerProfileService
    readonly property var _media: MediaPlayerService
    readonly property var _settingsStore: SettingsStore
    readonly property var _productivity: _bootDeferred ? ProductivityService : null
    readonly property var _screenTime: _bootDeferred ? ScreenTimeService : null
    readonly property var _recording: _bootDeferred ? RecordingService : null

    // --- IPC HANDLER FOR ZENITH:MENU ---
    IpcHandler {
        target: "zenith:menu"

        function toggle(drawer: string): void {
            handleCommand(drawer);
        }

        function launcher(): void { handleCommand("launcher"); }
        function dashboard(): void { handleCommand("dashboard"); }
        function wallpaper(): void { handleCommand("wallpaper"); }
        function mail(): void { handleCommand("mail"); }
        function pomodoro(): void { handleCommand("pomodoro"); }
        function roadmap(): void { handleCommand("roadmap"); }
        function volume(): void { handleCommand("volume"); }
        function wifi(): void { handleCommand("wifi"); }
        function bluetooth(): void { handleCommand("bluetooth"); }
        function powerprofile(): void { handleCommand("powerprofile"); }
        function battery(): void { handleCommand("battery"); }
        function quicksettings(): void { handleCommand("quicksettings"); }
        function clipboard(): void { handleCommand("clipboard"); }
        function emoji(): void { handleCommand("emoji"); }
        function power(): void { handleCommand("power"); }
        function settings(): void { handleCommand("settings"); }
        function lock(): void { handleCommand("lock"); }
        function screenshot(): void { handleCommand("screenshot"); }
        function colorpicker(): void { handleCommand("colorpicker"); }
        function nightlight(): void { handleCommand("nightlight"); }
        function cheatsheet(): void { handleCommand("cheatsheet"); }
        function radial(): void { handleCommand("radial"); }
        function dropzone(): void { handleCommand("dropzone"); }
        function focus(): void { handleCommand("focus"); }
        function timerpill(): void { handleCommand("timerpill"); }
        function jarvis(): void { handleCommand("jarvis"); }
        function dnd(): void { handleCommand("dnd"); }
        function micmute(): void { handleCommand("micmute"); }
        function close(): void { handleCommand("close"); }
        function closeIfOpen(): bool {
            let anyOpen = settingsVisible
                || CenterState.qsVisible
                || QuickSettingsService.qsVisible
                || DynamicIslandService.active
                || ScreenTimeService.windowOpen
                || ResourceService.monitorOpen
                || cheatsheetVisible
                || radialVisible
                || dropzoneVisible
                || ProductivityService.timerPillOpen
                || jarvisVisible;
            if (!anyOpen) return false;
            MenuService.closeAll();
            return true;
        }
        function reload_theme(): void { Colors.reloadColors(); }
    }

    // --- NATIVE HYPRLAND GLOBAL SHORTCUTS ---
    //
    // Hyprland-dots binds keys to these with hl.dsp.global("zenith:<name>"):
    // no shell scripts, no IPC client start-up, nothing forked per keypress.
    // Every single surface, menu, drawer, and tool in Zenith Shell is connected
    // natively to Hyprland's compositor protocol.
    property bool _bootDeferred: false

    Timer {
        id: deferredBootTimer
        interval: 120
        repeat: false
        onTriggered: _bootDeferred = true
    }

    Instantiator {
        model: _bootDeferred ? [
            "dashboard", "overview", "wallpaper", "theme", "pomodoro",
            "roadmap", "mail", "wifi", "network", "bluetooth", "bt",
            "volume", "audio", "powerprofile", "prof", "battery", "pwr",
            "power", "sys", "quicksettings", "close", "close_all",
            "clipboard", "clip", "emoji", "settings", "config", "lock",
            "screenshot", "snip", "ocr", "colorpicker", "nightlight", "dnd", "micmute",
            "services", "daemons", "cheatsheet", "help", "keybinds",
            "display", "displays", "resolution", "project", "radial", "pie", "dropzone", "shelf", "focus", "tunnel", "timerpill", "jarvis", "orb"
        ] : []
        delegate: GlobalShortcut {
            required property string modelData
            appid: "zenith"
            name: modelData
            onPressed: handleCommand(modelData)
        }
    }

    // Launcher supports both press-based binds (e.g. SUPER+D, hyprctl dispatch)
    // and release-based binds (the Hyprland Super-key solo tap release bind).
    property bool _launcherPressed: false
    GlobalShortcut {
        appid: "zenith"
        name: "launcher"
        onPressed: {
            _launcherPressed = true;
            handleCommand("launcher");
        }
        onReleased: {
            if (_launcherPressed) {
                _launcherPressed = false;
            } else {
                handleCommand("launcher");
            }
        }
    }
    GlobalShortcut {
        appid: "zenith"
        name: "applauncher"
        onPressed: handleCommand("launcher")
    }

    property bool settingsVisible: false
    property bool cheatsheetVisible: false
    property bool radialVisible: false
    property bool dropzoneVisible: false
    property bool dropzoneOpenedViaHotCorner: false
    property bool jarvisVisible: false
    property int settingsTargetTab: 0

    function openSettingsTab(tabIndex) {
        let target = (tabIndex !== undefined && tabIndex >= 0) ? tabIndex : 0;
        if (settingsVisible && settingsLoader.item) {
            if (settingsLoader.item.currentIndex === target) {
                settingsVisible = false;
            } else {
                settingsLoader.item.currentIndex = target;
                if (typeof settingsLoader.item.requestActivate === "function") {
                    settingsLoader.item.requestActivate();
                }
            }
        } else {
            settingsTargetTab = target;
            settingsVisible = true;
        }
    }
    
    function handleCommand(cmd) {
        let parts = cmd.split(":");
        let action = parts[0].trim();
        let lowerAction = action.toLowerCase();
        let arg = parts.length > 1 ? parts[1].trim() : "";
        let lowerArg = arg.toLowerCase();

        if (lowerAction === "launcher" || lowerAction === "toggle_launcher" || lowerAction === "applauncher") {
            DynamicIslandService.toggle("launcher");
        } else if (lowerAction === "clipboard" || lowerAction === "toggle_clipboard" || lowerAction === "clip" || lowerAction === "cliphist") {
            DynamicIslandService.toggle("clipboard");
        } else if (lowerAction === "emoji" || lowerAction === "toggle_emoji" || lowerAction === "emojis" || lowerAction === "emojiselector") {
            DynamicIslandService.toggle("emoji");
        } else if (lowerAction === "dashboard" || lowerAction === "toggle_dashboard" || lowerAction === "actionlauncher" || lowerAction === "overview") {
            let tab = "Default";
            if (lowerArg === "pomodoro") tab = "Pomodoro";
            else if (lowerArg === "wallpaper" || lowerArg === "wallpapers") tab = "Wallpaper";
            else if (lowerArg === "roadmap" || lowerArg === "roadmaps") { tab = "Pomodoro"; CenterState.focusTool = "Roadmap"; }
            else if (lowerArg === "services" || lowerArg === "service" || lowerArg === "daemons") { tab = "Pomodoro"; CenterState.focusTool = "Services"; }
            CenterState.toggle(tab);
        } else if (lowerAction === "quicksettings" || lowerAction === "toggle_quicksettings" || lowerAction === "qs") {
            let tab = arg || "main";
            QuickSettingsService.toggle(tab);
        } else if (lowerAction === "mail" || lowerAction === "email" || lowerAction === "inbox") {
            CenterState.toggle("Mail");
        } else if (lowerAction === "wallpaper" || lowerAction === "wallpapers") {
            CenterState.toggle("Wallpaper");
        } else if (lowerAction === "reload_theme" || lowerAction === "theme_reload" || lowerAction === "theme_update") {
            Colors.reloadColors();
        } else if (lowerAction === "theme" || lowerAction === "themes") {
            if (arg !== "") {
                if (lowerArg === "dynamic") ThemeService.applyDynamic();
                else ThemeService.applyPreset(arg);
            } else {
                CenterState.toggle("Theme");
            }
        } else if (lowerAction === "screenshot" || lowerAction === "snip") {
            PowerToolsService.triggerScreenshot(arg || "region");
        } else if (lowerAction === "ocr") {
            PowerToolsService.triggerScreenshot("ocr");
        } else if (lowerAction === "colorpicker" || lowerAction === "color" || lowerAction === "pipette") {
            PowerToolsService.triggerColorPicker();
        } else if (lowerAction === "nightlight" || lowerAction === "night") {
            PowerToolsService.toggleNightLight();
        } else if (lowerAction === "dnd") {
            PowerToolsService.toggleDnd();
        } else if (lowerAction === "micmute" || lowerAction === "togglemic") {
            PowerToolsService.toggleMicMute();
        } else if (lowerAction === "roadmap" || lowerAction === "roadmaps") {
            // Roadmap lives inside the Focus tab now, alongside the todo list.
            CenterState.focusTool = "Roadmap";
            CenterState.toggle("Pomodoro");
        } else if (lowerAction === "services" || lowerAction === "daemons" || lowerAction === "servicemanager") {
            CenterState.focusTool = "Services";
            CenterState.toggle("Pomodoro");
        } else if (lowerAction === "pomodoro") {
            CenterState.toggle("Pomodoro");
        } else if (lowerAction === "wifi" || lowerAction === "network") {
            QuickSettingsService.toggle("network");
        } else if (lowerAction === "bluetooth" || lowerAction === "bt") {
            QuickSettingsService.toggle("bluetooth");
        } else if (lowerAction === "volume" || lowerAction === "audio") {
            QuickSettingsService.toggle("volume");
        } else if (lowerAction === "powerprofile" || lowerAction === "prof") {
            QuickSettingsService.toggle("powerprofile");
        } else if (lowerAction === "battery" || lowerAction === "pwr") {
            QuickSettingsService.toggle("battery");
        } else if (lowerAction === "power" || lowerAction === "sys") {
            QuickSettingsService.toggle("power");
        } else if (lowerAction === "lock") {
            LockService.lock();
        } else if (lowerAction === "cheatsheet" || lowerAction === "help" || lowerAction === "keybinds" || lowerAction === "keys") {
            cheatsheetVisible = !cheatsheetVisible;
        } else if (lowerAction === "radial" || lowerAction === "pie" || lowerAction === "hud") {
            if (!GeneralSettings.enableRadialMenu) return;
            if (!radialVisible) MenuService.closeAll();
            radialVisible = !radialVisible;
        } else if (lowerAction === "dropzone" || lowerAction === "shelf" || lowerAction === "pocket") {
            if (!GeneralSettings.enableDropzoneShelf) return;
            if (!dropzoneVisible && HyprlandService.isFullscreen) return;
            if (!dropzoneVisible) MenuService.closeAll();
            dropzoneOpenedViaHotCorner = false;
            dropzoneVisible = !dropzoneVisible;
        } else if (lowerAction === "focus" || lowerAction === "tunnel" || lowerAction === "timerpill") {
            if (!GeneralSettings.enableFocusTunnel) return;
            if (!ProductivityService.timerPillOpen) MenuService.closeAll();
            ProductivityService.timerPillOpen = !ProductivityService.timerPillOpen;
        } else if (lowerAction === "jarvis" || lowerAction === "orb") {
            if (!GeneralSettings.enableJarvisOrb) return;
            if (!jarvisVisible) MenuService.closeAll();
            jarvisVisible = !jarvisVisible;
        } else if (lowerAction === "media_play_pause") {
            MediaPlayerService.handleEarbudAction("play_pause");
        } else if (lowerAction === "media_next") {
            MediaPlayerService.handleEarbudAction("next");
        } else if (lowerAction === "media_prev") {
            MediaPlayerService.handleEarbudAction("prev");
        } else if (lowerAction === "media_stop") {
            MediaPlayerService.handleEarbudAction("stop");
        } else if (lowerAction === "display" || lowerAction === "displays" || lowerAction === "resolution" || lowerAction === "project") {
            CenterState.toggle("Display");
        } else if (lowerAction === "settings" || lowerAction === "config") {
            let targetTab = 0;
            if (lowerArg === "display" || lowerArg === "displays" || lowerArg === "resolution" || lowerArg === "project" || lowerArg === "7") {
                targetTab = 7;
            } else if (lowerArg === "bar" || lowerArg === "1") {
                targetTab = 1;
            } else if (lowerArg === "appearance" || lowerArg === "2") {
                targetTab = 2;
            } else if (lowerArg === "workspace" || lowerArg === "3") {
                targetTab = 3;
            } else if (lowerArg === "battery" || lowerArg === "4") {
                targetTab = 4;
            } else if (lowerArg === "media" || lowerArg === "5") {
                targetTab = 5;
            } else if (lowerArg === "hyprland" || lowerArg === "6") {
                targetTab = 6;
            }
            const wasOpen = settingsVisible;
            const curTab = settingsLoader.item ? settingsLoader.item.currentIndex : -1;
            MenuService.closeAll();
            if (wasOpen && (lowerArg === "" || curTab === targetTab)) {
                return;
            }
            openSettingsTab(targetTab);
        } else if (lowerAction === "close" || lowerAction === "close_all") {
            MenuService.closeAll();
        }
    }

    Loader {
        asynchronous: true
        active: _bootDeferred
        source: active ? Qt.resolvedUrl("bar/Menu/components/DismissOverlay.qml") : ""
    }

    // MenuService.closeAll() is the one "close everything" entry point (bar
    // click, click outside, fullscreen, the `close` command). It only emits
    // the request; the services that own the surfaces are closed here, so
    // MenuService itself never has to import them.
    // Defer GC to idle time instead of freezing the UI thread on dismissal
    Timer {
        id: idleGcTimer
        interval: 15000
        repeat: false
        onTriggered: gc()
    }

    Connections {
        target: MenuService
        function onCloseRequested() {
            CenterState.close();
            QuickSettingsService.close();
            DynamicIslandService.close();
            ScreenTimeService.windowOpen = false;
            ResourceService.monitorOpen = false;
            settingsVisible = false;
            cheatsheetVisible = false;
            radialVisible = false;
            dropzoneVisible = false;
            ProductivityService.timerPillOpen = false;
            jarvisVisible = false;
            idleGcTimer.restart();
        }
    }

    Connections {
        target: HyprlandService
        function onIsFullscreenChanged() {
            if (HyprlandService.isFullscreen) MenuService.closeAll();
        }
    }

    Loader {
        id: bar
        readonly property var screenRef: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        active: true
        source: Theme.barIsVertical ? Qt.resolvedUrl("bar/VerticalBar.qml") : Qt.resolvedUrl("bar/Bar.qml")
        onLoaded: {
            if (item) item.screen = bar.screenRef;
            deferredBootTimer.start();
        }
    }

    Variants {
        model: (BarSettings.multiMonitor && Quickshell.screens.length > 1) ? Quickshell.screens.slice(1) : []
        delegate: Component {
            Loader {
                id: extraBarLoader
                required property var modelData
                active: true
                sourceComponent: Theme.barIsVertical ? verticalBarComp : horizontalBarComp
                onLoaded: {
                    if (item) item.screen = extraBarLoader.modelData;
                }
            }
        }
    }

    // Lazy-load heavy menu surfaces on first open (staying unloaded at idle
    // boot saves memory and startup time, then stays cached for fast re-open).
    property bool _qsLoaded: false
    property bool _ccLoaded: false
    property bool _diLoaded: false

    Timer {
        id: ccUnloadTimer
        interval: 15000
        repeat: false
        onTriggered: if (!CenterState.qsVisible && !Variables.controlCenterOpen) _ccLoaded = false
    }

    Timer {
        id: qsUnloadTimer
        interval: 15000
        repeat: false
        onTriggered: if (!QuickSettingsService.qsVisible && !Variables.quickSettingsOpen) _qsLoaded = false
    }

    Timer {
        id: diUnloadTimer
        interval: 15000
        repeat: false
        onTriggered: if (!DynamicIslandService.active) _diLoaded = false
    }

    Connections {
        target: DynamicIslandService
        function onActiveChanged() {
            if (DynamicIslandService.active) {
                diUnloadTimer.stop();
                _diLoaded = true;
            } else {
                diUnloadTimer.restart();
            }
        }
    }

    Connections {
        target: CenterState
        function onQsVisibleChanged() {
            if (CenterState.qsVisible) {
                ccUnloadTimer.stop();
                _ccLoaded = true;
            } else {
                ccUnloadTimer.restart();
            }
        }
        function onToolRequested(toolName) {
            MenuService.closeAll();
            CenterState.close();
            handleCommand(toolName);
        }
    }

    Connections {
        target: QuickSettingsService
        function onQsVisibleChanged() {
            if (QuickSettingsService.qsVisible) {
                qsUnloadTimer.stop();
                _qsLoaded = true;
            } else {
                qsUnloadTimer.restart();
            }
        }
    }

    Loader {
        id: controlCenterLoader
        active: _ccLoaded || CenterState.qsVisible || Variables.controlCenterOpen
        source: active ? Qt.resolvedUrl("bar/Menu/ControlCenter.qml") : ""
    }

    Loader {
        id: quickSettingsLoader
        active: _qsLoaded || QuickSettingsService.qsVisible || Variables.quickSettingsOpen
        source: active ? Qt.resolvedUrl("bar/Menu/QuickSettingsMenu.qml") : ""
    }

    Loader {
        asynchronous: true
        active: _bootDeferred
        source: active ? Qt.resolvedUrl("bar/Menu/components/NotificationPopup.qml") : ""
    }

    Loader {
        asynchronous: true
        active: _bootDeferred
        source: active ? Qt.resolvedUrl("bar/Menu/components/OsdPopup.qml") : ""
    }

    Loader {
        asynchronous: true
        active: _bootDeferred
        source: active ? Qt.resolvedUrl("windows/lock/LockScreen.qml") : ""
    }

    Loader {
        asynchronous: true
        active: _bootDeferred
        source: active ? Qt.resolvedUrl("windows/ScreenCorners.qml") : ""
    }

    Loader {
        id: dynamicIslandLoader
        active: _diLoaded || DynamicIslandService.active
        source: active ? Qt.resolvedUrl("windows/DynamicIslandOverlay.qml") : ""
    }

    HyprlandFocusGrab {
        id: dynamicIslandGrab
        active: DynamicIslandService.active
        windows: bar.item
            ? (dynamicIslandLoader.item ? [bar.item, dynamicIslandLoader.item] : [bar.item])
            : (dynamicIslandLoader.item ? [dynamicIslandLoader.item] : [])
        onCleared: {
            if (DynamicIslandService.active) {
                DynamicIslandService.close();
            }
        }
    }

    Connections {
        target: DisplayService
        function onRequestOpenSettings(tabIndex) {
            openSettingsTab(tabIndex);
        }
    }

    Loader {
        id: settingsLoader
        active: settingsVisible
        source: active ? Qt.resolvedUrl("windows/SettingsWindow.qml") : ""
        onLoaded: if (item) {
            item.targetTab = settingsTargetTab;
            item.visible = true;
        }
        Connections {
            target: settingsLoader.item
            function onDismissed() { settingsVisible = false; }
        }
    }

    Loader {
        id: cheatsheetLoader
        active: cheatsheetVisible
        source: active ? Qt.resolvedUrl("windows/CheatsheetWindow.qml") : ""
        onLoaded: if (item) item.shown = true
        Connections {
            target: cheatsheetLoader.item
            function onDismissed() { cheatsheetVisible = false; }
        }
    }

    Loader {
        id: screenTimeLoader
        active: ScreenTimeService.windowOpen
        source: active ? Qt.resolvedUrl("windows/ScreenTimeWindow.qml") : ""
        onLoaded: if (item) item.shown = true
        Connections {
            target: screenTimeLoader.item
            function onDismissed() { ScreenTimeService.windowOpen = false; }
        }
    }

    Loader {
        id: screenshotLoader
        active: ScreenshotService.active
        source: active ? Qt.resolvedUrl("windows/ScreenshotOverlay.qml") : ""
    }

    Loader {
        id: sysMonLoader
        active: ResourceService.monitorOpen
        source: active ? Qt.resolvedUrl("windows/SystemMonitorWindow.qml") : ""
        onLoaded: if (item) item.shown = true
        Connections {
            target: sysMonLoader.item
            function onDismissed() { ResourceService.monitorOpen = false; }
        }
    }

    Loader {
        id: radialLoader
        active: radialVisible
        source: active ? Qt.resolvedUrl("windows/RadialMenuWindow.qml") : ""
        onLoaded: if (item) item.shown = true
        Connections {
            target: radialLoader.item
            function onDismissed() { radialVisible = false; }
        }
    }

    property var pendingDropUrls: []
    property string pendingDropText: ""

    Loader {
        id: dropzoneLoader
        active: dropzoneVisible
        source: active ? Qt.resolvedUrl("windows/DropzoneShelfWindow.qml") : ""
        onLoaded: {
            if (!item) return;
            item.autoHideOnLeave = dropzoneOpenedViaHotCorner;
            item.shown = true;
            if (pendingDropUrls.length > 0) {
                for (let i = 0; i < pendingDropUrls.length; i++) item.addUrlItem(pendingDropUrls[i]);
                pendingDropUrls = [];
            }
            if (pendingDropText.length > 0) {
                item.addTextItem(pendingDropText);
                pendingDropText = "";
            }
        }
        Connections {
            target: dropzoneLoader.item
            function onDismissed() {
                dropzoneVisible = false;
                dropzoneOpenedViaHotCorner = false;
            }
        }
    }

    Connections {
        target: HyprlandService
        function onIsFullscreenChanged() {
            if (HyprlandService.isFullscreen && dropzoneVisible) {
                dropzoneVisible = false;
                dropzoneOpenedViaHotCorner = false;
            }
        }
    }

    PanelWindow {
        id: dropzoneHotCorner
        visible: GeneralSettings.enableDropzoneShelf && !dropzoneVisible && !LockService.locked && !HyprlandService.isFullscreen
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "zenith-dropzone-hotcorner"
        anchors {
            bottom: true
            right: true
        }
        implicitWidth: 12
        implicitHeight: 12
        mask: Region { item: hotCornerSensor }

        Rectangle {
            id: hotCornerSensor
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.004)

            Timer {
                id: hotCornerDwell
                interval: 120
                onTriggered: {
                    if (!GeneralSettings.enableDropzoneShelf || HyprlandService.isFullscreen) return;
                    const ctrlHeld = (hotCornerHover.point.modifiers & Qt.ControlModifier) !== 0;
                    if (hotCornerDrop.containsDrag || (hotCornerHover.hovered && ctrlHeld)) {
                        dropzoneOpenedViaHotCorner = true;
                        dropzoneVisible = true;
                    }
                }
            }

            HoverHandler {
                id: hotCornerHover
                onHoveredChanged: {
                    if (hovered && ((point.modifiers & Qt.ControlModifier) !== 0 || hotCornerDrop.containsDrag)) {
                        hotCornerDwell.restart();
                    } else {
                        hotCornerDwell.stop();
                    }
                }
            }

            DropArea {
                id: hotCornerDrop
                anchors.fill: parent
                onEntered: (drag) => {
                    if (HyprlandService.isFullscreen) return;
                    drag.accept();
                    dropzoneOpenedViaHotCorner = true;
                    dropzoneVisible = true;
                }
                onDropped: (drop) => {
                    if (HyprlandService.isFullscreen) return;
                    if (drop.hasUrls && drop.urls.length > 0) {
                        let urls = [];
                        for (let i = 0; i < drop.urls.length; i++) urls.push(drop.urls[i].toString());
                        if (dropzoneLoader.item) {
                            for (let j = 0; j < urls.length; j++) dropzoneLoader.item.addUrlItem(urls[j]);
                        } else {
                            pendingDropUrls = pendingDropUrls.concat(urls);
                        }
                    } else if (drop.hasText && drop.text) {
                        if (dropzoneLoader.item) {
                            dropzoneLoader.item.addTextItem(drop.text);
                        } else {
                            pendingDropText = drop.text;
                        }
                    }
                    drop.accept();
                    dropzoneOpenedViaHotCorner = true;
                    dropzoneVisible = true;
                }
            }
        }
    }

    Loader {
        id: focusLoader
        active: ProductivityService.timerPillOpen
        source: active ? Qt.resolvedUrl("windows/FocusTunnelWindow.qml") : ""
        onLoaded: if (item) item.shown = true
        Connections {
            target: focusLoader.item
            function onDismissed() { ProductivityService.timerPillOpen = false; }
        }
    }

    Loader {
        id: jarvisLoader
        active: jarvisVisible
        source: active ? Qt.resolvedUrl("windows/JarvisOrbWindow.qml") : ""
        onLoaded: if (item) item.shown = true
        Connections {
            target: jarvisLoader.item
            function onDismissed() { jarvisVisible = false; }
        }
    }
}