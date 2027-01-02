pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../Settings"

Item {
    id: store

    readonly property string settingsDir: PathSettings.configDir + "/zenith-shell"
    readonly property string settingsPath: settingsDir + "/settings.json"
    property bool _ready: false

    readonly property var _sections: [
        {
            name: "appearance",
            obj: AppearanceSettings,
            keys: [
                "menuOpacity", "tooltipOpacity", "settingsOpacity", "glassBlur",
                "fontFamily", "fontSize", "iconSize", "iconFont",
                "menuRadius", "menuPadding", "menuSpacing", "iconTheme", "iconStyle",
                "themedBarIcons", "barIconsColor", "themeCatColor", "catPermanentColor", "thunarTheme"
            ]
        },
        {
            name: "bar",
            obj: BarSettings,
            keys: [
                "backgroundStyle", "height", "combinedHeight", "verticalWidth", "verticalSide",
                "edgeDocked", "innerModules", "showDividers", "showBorder", "showTray", "showCat", "roamingCat", "roamingCatOnEventsOnly", "roamingCatEventCooldownEnabled", "roamingCatEventCooldownSec", "roamingCatHoverTeleport", "roamingCatStyle", "roamingCatSpeed", "roamingCatPauseSec", "catIdlePauseEnabled", "catIdlePauseSec", "showLauncherButton", "showActiveWindow", "activeWindowMode", "activeWindowTitleStyle", "combineActiveWindow", "showAudioBrightness", "combineResourcesWithBattery", "hoverOpenMenus",
                "radius", "marginLeft", "marginRight", "marginTop",
                "marginBottom", "opacity", "multiMonitor", "entryAnimation", "animationDuration", "grayscaleTrayIcons", "themedTrayIcons", "trayIconBrightness"
            ]
        },
        {
            name: "battery",
            obj: BatterySettings,
            keys: ["high", "midHigh", "mid", "low", "critical", "barMargins"]
        },
        {
            name: "clock",
            obj: ClockSettings,
            keys: ["showClock", "showDate", "use24Hour", "dateFormat", "timeFormat12h", "timeFormat24h", "precision"]
        },
        {
            name: "general",
            obj: GeneralSettings,
            keys: [
                "themeAppearance", "screenCorners", "screenCornerRadius",
                "screenCornersHideTopOnSticky", "screenCornersHideInFullscreen",
                "enableSmartCatMood", "enableRadialMenu", "enableDropzoneShelf",
                "enableFocusTunnel", "enableJarvisOrb",
                "autoDetectCountry", "customCountryCode",
                "weatherLocation", "firstDayOfWeek", "showWeekNumbers", "showHolidays",
                "debounceInterval", "hideTimerInterval"
            ]
        },
        {
            name: "hyprland",
            obj: HyprlandSettings,
            keys: [
                "gapsIn", "gapsOut", "gapsWorkspaces", "borderSize", "rounding",
                "activeOpacity", "inactiveOpacity", "dimInactive", "dimStrength",
                "blurEnabled", "blurSize", "blurPasses", "blurVibrancy", "blurXray",
                "shadowEnabled", "shadowRange", "barMargins",
                "gestureSwipeDistance", "gestureSwipeCancelRatio",
                "gestureSwipeDirectionLock", "gestureSwipeCreateNew"
            ]
        },
        {
            name: "idle",
            obj: IdleSettings,
            keys: [
                "lockTimeout", "screenOffTimeout", "lockedScreenOffTimeout", "suspendTimeout",
                "inhibitWhenAudio", "inhibitWhenCharging", "blurBackground", "profilePicture",
                "lockIdleWidget", "lockGitRepo", "lockShowMedia", "lockShowVisualizer",
                "lockShowWeather", "lockShowClock", "lockShowSnake", "lockShowSystem",
                "lockShowScreenTime", "lockShowNotifications"
            ]
        },
        {
            name: "media",
            obj: MediaSettings,
            keys: ["truncateTrackTitle", "maxTrackTitleLength", "autoManageMediaFocus", "barMargins", "earbudsControlsEnabled", "earbudsMediaFocus"]
        },
        {
            name: "notification",
            obj: NotificationSettings,
            keys: ["enableNotifications", "fullscreenNotification", "fullscreenOSD", "soundEnabled", "soundPreset", "batteryLowSoundEnabled"]
        },
        {
            name: "pill",
            obj: PillSettings,
            keys: ["height", "radius", "padding", "extraPadding", "spacing", "gap", "borderWidth", "hoverBorderWidth"]
        },
        {
            name: "task",
            obj: TaskSettings,
            keys: ["fastPollInterval", "mediumPollInterval", "slowPollInterval", "lazyPollInterval", "idlePollInterval", "adaptivePollingEnabled"]
        },
        {
            name: "widget",
            obj: WidgetSettings,
            keys: ["enableMedia", "enableBattery", "enableResources", "enableNetwork", "showNetSpeedText", "enablePowerProfiles", "enableWeather", "enableScreenTime", "showScreenTimeOnHover"]
        },
        {
            name: "workspace",
            obj: WorkspaceSettings,
            keys: ["backgroundStyle", "displayStyle", "appIconStyle", "height", "activeWidth", "inactiveWidth", "spacing", "barMargins"]
        }
    ]

    function applyJson(rawText) {
        if (!rawText || rawText.trim() === "") {
            _ready = true;
            return;
        }
        try {
            const data = JSON.parse(rawText);
            if (!data || typeof data !== "object") {
                _ready = true;
                return;
            }
            for (const sec of _sections) {
                const src = data[sec.name];
                if (!src || typeof src !== "object") continue;
                for (const key of sec.keys) {
                    if (src[key] !== undefined && sec.obj[key] !== undefined) {
                        sec.obj[key] = src[key];
                    }
                }
            }
        } catch (e) {}
        _ready = true;
    }

    function scheduleSave() {
        if (_ready) saveTimer.restart();
    }

    function saveNow() {
        const out = {};
        for (const sec of _sections) {
            const objOut = {};
            for (const key of sec.keys) {
                objOut[key] = sec.obj[key];
            }
            out[sec.name] = objOut;
        }
        const json = JSON.stringify(out, null, 2);
        saveProc.command = ["sh", "-c", "mkdir -p \"$1\" && printf '%s\\n' \"$2\" > \"$3\"", "sh", settingsDir, json, settingsPath];
        saveProc.running = false;
        saveProc.running = true;
    }

    FileView {
        id: settingsFile
        path: store.settingsPath
        printErrors: false
        onLoaded: store.applyJson(text())
        onLoadFailed: store._ready = true
    }

    Timer {
        id: saveTimer
        interval: 250
        onTriggered: store.saveNow()
    }

    Process {
        id: saveProc
    }

    Component.onCompleted: {
        for (const sec of _sections) {
            for (const key of sec.keys) {
                const sig = sec.obj[key + "Changed"];
                if (sig && typeof sig.connect === "function") {
                    sig.connect(store.scheduleSave);
                }
            }
        }
    }
}
