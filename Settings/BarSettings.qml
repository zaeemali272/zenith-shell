pragma Singleton
import "."
import QtQuick

QtObject {
    property string backgroundStyle: "default" // "default" | "filled" | "sticky" | "combined" | "vertical"
    property int height: 30
    property int combinedHeight: 54
    property int verticalWidth: 60
    property string verticalSide: "left" // "left" | "right"
    property bool edgeDocked: true
    property bool innerModules: true
    property bool showDividers: true
    property bool showBorder: true
    property bool showTray: true
    property bool showCat: true
    property bool roamingCat: true
    property bool roamingCatOnEventsOnly: false
    property bool roamingCatEventCooldownEnabled: true
    property int roamingCatEventCooldownSec: 5
    property bool roamingCatHoverTeleport: true
    property string roamingCatStyle: "swoop" // "swoop" | "portal"
    property real roamingCatSpeed: 2.0
    property int roamingCatPauseSec: 3
    property bool catIdlePauseEnabled: true
    property int catIdlePauseSec: 10
    property bool showLauncherButton: true
    property bool showActiveWindow: true
    property string activeWindowMode: "combined" // "separate" | "combined" | "workspace"
    property string activeWindowTitleStyle: "full" // "topic" | "app" | "full"
    property bool combineActiveWindow: true
    property bool showAudioBrightness: true
    property bool combineResourcesWithBattery: true
    property bool hoverOpenMenus: true
    property int radius: 18
    property int marginLeft: 5
    property int marginRight: 5
    property int marginTop: 8
    property int marginBottom: 0
    property real opacity: 0.92
    property bool multiMonitor: false
    property bool entryAnimation: true
    property int animationDuration: 100
    property bool grayscaleTrayIcons: false
    property bool themedTrayIcons: false
    property int trayIconBrightness: 0
}
