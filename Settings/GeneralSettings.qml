pragma Singleton
import "."
import QtQuick

QtObject {
    // Screen & Theme Appearance
    property string themeAppearance: "night" // "auto", "day", "night", "wall"
    property bool screenCorners: false
    property int screenCornerRadius: 18

    // Tools & HUD Toggles
    property bool enableSmartCatMood: true
    property bool enableRadialMenu: true
    property bool enableDropzoneShelf: false
    property bool enableWorkspaceStudio: false
    property bool enableFocusTunnel: true
    property bool enableScreenLoupe: true
    property bool enableStandbyMode: false
    property bool enableWindowOrbit: true
    property bool enableJarvisOrb: false
    property bool enableNetworkRadar: false
    property bool enableBossShield: false

    // Location & Calendar
    property bool autoDetectCountry: true
    property string customCountryCode: "PK"
    property string weatherLocation: ""
    property int firstDayOfWeek: 0        // 0 = Sunday, 1 = Monday, 6 = Saturday
    property bool showWeekNumbers: false
    property bool showHolidays: true
    
    // Quick Settings
    property int debounceInterval: 200
    property int hideTimerInterval: 250
}
