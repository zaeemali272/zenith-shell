pragma Singleton
import "."
import QtQuick

QtObject {
    // Screen & Theme Appearance
    property string themeAppearance: "night" // "auto", "day", "night", "wall"
    property bool screenCorners: false
    property int screenCornerRadius: 18

    // Feature Toggles
    property bool enableMedia: true
    property bool enableWeather: true
    property bool enableTodoList: true
    property bool enableResources: true
    property bool enablePowerProfiles: true

    // Tools & HUD Toggles
    property bool enableConstellation: true
    property bool enableSmartCatMood: true
    property bool enableRadialMenu: true
    property bool enableDropzoneShelf: true
    property bool enableWorkspaceStudio: true
    property bool enableFocusTunnel: true
    property bool enableScreenLoupe: true
    property bool enableStandbyMode: true
    property bool enableWindowOrbit: true
    property bool enableJarvisOrb: true
    property bool enableNetworkRadar: true
    property bool enableBossShield: true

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
