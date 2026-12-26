//@ pragma UseQApplication
import QtQuick
import QtQml 2.15
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "bar"
import "bar/Menu"
import "bar/Menu/components"
import "services"
import "Settings"
import "windows"
import "windows/lock"

Scope {
    FontLoader { source: "./assets/fonts/Quicksand-Regular.ttf" }
    FontLoader { source: "./assets/fonts/Quicksand-Medium.ttf" }
    FontLoader { source: "./assets/fonts/Quicksand-SemiBold.ttf" }
    FontLoader { source: "./assets/fonts/Quicksand-Bold.ttf" }
    FontLoader { source: "./assets/fonts/Nunito-Regular.ttf" }
    FontLoader { source: "./assets/fonts/Nunito-SemiBold.ttf" }
    FontLoader { source: "./assets/fonts/Nunito-Bold.ttf" }

    readonly property var _notifications: NotificationService
    readonly property var _battery: BatteryService
    readonly property var _powerProfile: PowerProfileService
    readonly property var _media: MediaPlayerService
    readonly property var _productivity: ProductivityService
    readonly property var _settingsStore: SettingsStore
    readonly property var _screenTime: ScreenTimeService
    readonly property var _recording: RecordingService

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
        function studio(): void { handleCommand("studio"); }
        function focus(): void { handleCommand("focus"); }
        function loupe(): void { handleCommand("loupe"); }
        function standby(): void { handleCommand("standby"); }
        function orbit(): void { handleCommand("orbit"); }
        function jarvis(): void { handleCommand("jarvis"); }
        function radar(): void { handleCommand("radar"); }
        function boss(): void { handleCommand("boss"); }
        function dnd(): void { handleCommand("dnd"); }
        function micmute(): void { handleCommand("micmute"); }
        function close(): void { handleCommand("close"); }
        function reload_theme(): void { Colors.reloadColors(); }
    }

    // --- NATIVE HYPRLAND GLOBAL SHORTCUTS ---
    //
    // Hyprland-dots binds keys to these with hl.dsp.global("zenith:<name>"):
    // no shell scripts, no IPC client start-up, nothing forked per keypress.
    // Every single surface, menu, drawer, and tool in Zenith Shell is connected
    // natively to Hyprland's compositor protocol.
    Instantiator {
        model: [
            "dashboard", "overview", "wallpaper", "theme", "pomodoro",
            "roadmap", "mail", "wifi", "network", "bluetooth", "bt",
            "volume", "audio", "powerprofile", "prof", "battery", "pwr",
            "power", "sys", "quicksettings", "close", "close_all",
            "clipboard", "clip", "emoji", "settings", "config", "lock",
            "screenshot", "snip", "ocr", "colorpicker", "nightlight", "dnd", "micmute",
            "services", "daemons", "cheatsheet", "help", "keybinds",
            "display", "displays", "resolution", "project", "radial", "pie", "dropzone", "shelf", "studio", "modes", "focus", "tunnel", "loupe", "ruler", "standby", "orbit", "switcher", "jarvis", "orb", "radar", "netradar", "boss", "shield"
        ]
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
    property bool studioVisible: false
    property bool focusVisible: false
    property bool loupeVisible: false
    property bool standbyVisible: false
    property bool orbitVisible: false
    property bool jarvisVisible: false
    property bool radarVisible: false
    property bool bossVisible: false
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
            if (!dropzoneVisible) MenuService.closeAll();
            dropzoneVisible = !dropzoneVisible;
        } else if (lowerAction === "studio" || lowerAction === "modes" || lowerAction === "presets") {
            if (!GeneralSettings.enableWorkspaceStudio) return;
            if (!studioVisible) MenuService.closeAll();
            studioVisible = !studioVisible;
        } else if (lowerAction === "focus" || lowerAction === "tunnel") {
            if (!GeneralSettings.enableFocusTunnel) return;
            if (!focusVisible) MenuService.closeAll();
            focusVisible = !focusVisible;
        } else if (lowerAction === "loupe" || lowerAction === "magnifier" || lowerAction === "ruler") {
            if (!GeneralSettings.enableScreenLoupe) return;
            if (!loupeVisible) MenuService.closeAll();
            loupeVisible = !loupeVisible;
        } else if (lowerAction === "standby" || lowerAction === "deskclock") {
            if (!GeneralSettings.enableStandbyMode) return;
            if (!standbyVisible) MenuService.closeAll();
            standbyVisible = !standbyVisible;
        } else if (lowerAction === "orbit" || lowerAction === "switcher") {
            if (!GeneralSettings.enableWindowOrbit) return;
            if (!orbitVisible) MenuService.closeAll();
            orbitVisible = !orbitVisible;
        } else if (lowerAction === "jarvis" || lowerAction === "orb") {
            if (!GeneralSettings.enableJarvisOrb) return;
            if (!jarvisVisible) MenuService.closeAll();
            jarvisVisible = !jarvisVisible;
        } else if (lowerAction === "radar" || lowerAction === "netradar") {
            if (!GeneralSettings.enableNetworkRadar) return;
            if (!radarVisible) MenuService.closeAll();
            radarVisible = !radarVisible;
        } else if (lowerAction === "boss" || lowerAction === "shield" || lowerAction === "panic") {
            if (!GeneralSettings.enableBossShield) return;
            if (!bossVisible) MenuService.closeAll();
            bossVisible = !bossVisible;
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
            MenuService.closeAll();
            openSettingsTab(targetTab);
        } else if (lowerAction === "close" || lowerAction === "close_all") {
            MenuService.closeAll();
        }
    }

    DismissOverlay {
        id: dismissOverlay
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
            cheatsheetVisible = false;
            radialVisible = false;
            dropzoneVisible = false;
            studioVisible = false;
            focusVisible = false;
            loupeVisible = false;
            standbyVisible = false;
            orbitVisible = false;
            jarvisVisible = false;
            radarVisible = false;
            bossVisible = false;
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
        sourceComponent: Theme.barIsVertical ? verticalBarComp : horizontalBarComp
        onLoaded: {
            if (item) item.screen = bar.screenRef;
        }
    }

    Component {
        id: horizontalBarComp
        Bar {}
    }

    Component {
        id: verticalBarComp
        VerticalBar {}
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
        sourceComponent: Component {
            ControlCenter {}
        }
    }

    Loader {
        id: quickSettingsLoader
        active: _qsLoaded || QuickSettingsService.qsVisible || Variables.quickSettingsOpen
        sourceComponent: Component {
            QuickSettingsMenu {}
        }
    }

    NotificationPopup {
        id: notificationPopup
    }

    OsdPopup {
        id: osdPopup
    }

    LockScreen {
        id: lockScreen
    }

    ScreenCorners {
        id: screenCorners
    }

    Loader {
        id: dynamicIslandLoader
        active: _diLoaded || DynamicIslandService.active
        sourceComponent: Component {
            DynamicIslandOverlay {}
        }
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

    LazyLoader {
        id: settingsLoader
        active: settingsVisible
        component: Component {
            SettingsWindow {
                visible: true
                targetTab: settingsTargetTab
                onDismissed: settingsVisible = false
            }
        }
    }

    Loader {
        id: cheatsheetLoader
        active: cheatsheetVisible
        sourceComponent: Component {
            CheatsheetWindow {
                shown: true
                onDismissed: cheatsheetVisible = false
            }
        }
    }

    Loader {
        id: screenTimeLoader
        active: ScreenTimeService.windowOpen
        sourceComponent: Component {
            ScreenTimeWindow {
                shown: true
                onDismissed: ScreenTimeService.windowOpen = false
            }
        }
    }

    Loader {
        id: screenshotLoader
        active: ScreenshotService.active
        sourceComponent: Component {
            ScreenshotOverlay {}
        }
    }

    Loader {
        id: sysMonLoader
        active: ResourceService.monitorOpen
        sourceComponent: Component {
            SystemMonitorWindow {
                shown: true
                onDismissed: ResourceService.monitorOpen = false
            }
        }
    }

    Loader {
        id: radialLoader
        active: radialVisible
        sourceComponent: Component {
            RadialMenuWindow {
                shown: true
                onDismissed: radialVisible = false
            }
        }
    }

    Loader {
        id: dropzoneLoader
        active: dropzoneVisible
        sourceComponent: Component {
            DropzoneShelfWindow {
                shown: true
                onDismissed: dropzoneVisible = false
            }
        }
    }

    Loader {
        id: studioLoader
        active: studioVisible
        sourceComponent: Component {
            WorkspaceStudioWindow {
                shown: true
                onDismissed: studioVisible = false
            }
        }
    }

    Loader {
        id: focusLoader
        active: focusVisible
        sourceComponent: Component {
            FocusTunnelWindow {
                shown: true
                onDismissed: focusVisible = false
            }
        }
    }

    Loader {
        id: loupeLoader
        active: loupeVisible
        sourceComponent: Component {
            ScreenLoupeWindow {
                shown: true
                onDismissed: loupeVisible = false
            }
        }
    }

    Loader {
        id: standbyLoader
        active: standbyVisible
        sourceComponent: Component {
            StandbyWindow {
                shown: true
                onDismissed: standbyVisible = false
            }
        }
    }

    Loader {
        id: orbitLoader
        active: orbitVisible
        sourceComponent: Component {
            WindowOrbitWindow {
                shown: true
                onDismissed: orbitVisible = false
            }
        }
    }

    Loader {
        id: jarvisLoader
        active: jarvisVisible
        sourceComponent: Component {
            JarvisOrbWindow {
                shown: true
                onDismissed: jarvisVisible = false
            }
        }
    }

    Loader {
        id: radarLoader
        active: radarVisible
        sourceComponent: Component {
            NetworkRadarWindow {
                shown: true
                onDismissed: radarVisible = false
            }
        }
    }

    Loader {
        id: bossLoader
        active: bossVisible
        sourceComponent: Component {
            BossShieldWindow {
                shown: true
                onDismissed: bossVisible = false
            }
        }
    }
}