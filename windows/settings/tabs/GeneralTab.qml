import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../../Settings"
import "../../../services" as Services
import "../components"
import "../../../" as Shell

ColumnLayout {
    spacing: 0
    
    // Header
    Rectangle {
        Layout.fillWidth: true
        height: Shell.Theme.scaled(60)
        color: "transparent"
        Text {
            anchors.left: parent.left
            anchors.leftMargin: Shell.Theme.scaled(20)
            anchors.verticalCenter: parent.verticalCenter
            text: "General"
            font.pixelSize: Shell.Theme.scaled(20)
            font.weight: Font.DemiBold
            color: Shell.Theme.text
        }
    }
    
    SettingRow {
        label: "Theme Mode"
        description: "Auto (time-based), Day (Liquid Glass), Night (Dark), or match Wallpaper brightness"
        SelectionBox {
            readonly property var modeIds: ["auto", "day", "night", "wall"]
            model: ["Auto", "Day (Liquid Glass)", "Night", "Wallpaper"]
            currentIndex: {
                let idx = modeIds.indexOf(GeneralSettings.themeAppearance);
                return idx >= 0 ? idx : 2;
            }
            onActivated: (idx) => {
                let nextMode = modeIds[idx] || "night";
                Services.ThemeService.setAppearanceMode(nextMode);
            }
        }
    }

    SettingRow {
        label: "Screen Rounded Corners"
        description: "Draw smooth rounded bezel corners at the four edges of each monitor"
        MaterialSwitch {
            checked: GeneralSettings.screenCorners
            onClicked: GeneralSettings.screenCorners = checked
            onToggled: GeneralSettings.screenCorners = checked
        }
    }

    SettingRow {
        visible: GeneralSettings.screenCorners
        label: "Corner Radius"
        description: "Pixel curvature radius for the screen corner cutouts"
        NumberInput {
            from: 4; to: 40; step: 2
            value: GeneralSettings.screenCornerRadius
            onValueModified: GeneralSettings.screenCornerRadius = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        visible: GeneralSettings.screenCorners
        label: "Hide Top Corners on Sticky Bar"
        description: "Disable top-left and top-right rounded screen corners while sticky bar mode is active"
        MaterialSwitch {
            checked: GeneralSettings.screenCornersHideTopOnSticky
            onClicked: GeneralSettings.screenCornersHideTopOnSticky = checked
            onToggled: GeneralSettings.screenCornersHideTopOnSticky = checked
        }
    }

    SettingRow {
        visible: GeneralSettings.screenCorners
        label: "Hide Corners in Fullscreen"
        description: "Hide all rounded screen corners whenever a window is fullscreen"
        MaterialSwitch {
            checked: GeneralSettings.screenCornersHideInFullscreen
            onClicked: GeneralSettings.screenCornersHideInFullscreen = checked
            onToggled: GeneralSettings.screenCornersHideInFullscreen = checked
        }
    }

    SettingRow {
        label: "Fullscreen Notifications"
        description: "Show notification popups while a window is fullscreen"
        MaterialSwitch {
            checked: NotificationSettings.fullscreenNotification
            onClicked: NotificationSettings.fullscreenNotification = checked
            onToggled: NotificationSettings.fullscreenNotification = checked
        }
    }

    SettingRow {
        label: "Fullscreen OSD"
        description: "Show volume and brightness OSD popups while a window is fullscreen"
        MaterialSwitch {
            checked: NotificationSettings.fullscreenOSD
            onClicked: NotificationSettings.fullscreenOSD = checked
            onToggled: NotificationSettings.fullscreenOSD = checked
        }
    }

    SettingRow {
        label: "Notification Sounds"
        description: "Play a sound for incoming notifications and calls (muted during Do Not Disturb)"
        MaterialSwitch {
            checked: NotificationSettings.soundEnabled
            onClicked: NotificationSettings.soundEnabled = checked
            onToggled: NotificationSettings.soundEnabled = checked
        }
    }

    SettingRow {
        visible: NotificationSettings.soundEnabled
        label: "Notification Sound"
        description: "Sound preset from your system freedesktop sound theme (plays a preview when changed)"
        SelectionBox {
            readonly property var presetIds: ["message-new-instant", "message", "bell", "complete", "dialog-information"]
            model: ["Instant", "Soft Message", "Bell", "Complete", "Chime"]
            currentIndex: {
                let idx = presetIds.indexOf(NotificationSettings.soundPreset);
                return idx >= 0 ? idx : 0;
            }
            onActivated: (idx) => {
                let preset = presetIds[idx] || "message-new-instant";
                NotificationSettings.soundPreset = preset;
                Services.NotificationService.testNotificationSound(preset);
            }
        }
    }

    // Calendar & Location Section Header
    Rectangle {
        Layout.fillWidth: true
        height: Shell.Theme.scaled(48)
        color: "transparent"
        Text {
            anchors.left: parent.left
            anchors.leftMargin: Shell.Theme.scaled(20)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Shell.Theme.scaled(6)
            text: "Calendar & Location"
            font.pixelSize: Shell.Theme.scaled(16)
            font.weight: Font.DemiBold
            color: Shell.Theme.text
        }
    }

    SettingRow {
        label: "Auto-Detect Location"
        description: "Automatically detect your country from timezone/locale for calendar holidays"
        MaterialSwitch {
            checked: GeneralSettings.autoDetectCountry
            onClicked: GeneralSettings.autoDetectCountry = checked
            onToggled: GeneralSettings.autoDetectCountry = checked
        }
    }

    SettingRow {
        visible: !GeneralSettings.autoDetectCountry
        label: "Country Code"
        description: "Two-letter ISO country code (e.g. PK, US, GB, DE, JP) used for holiday lookups"
        TextInputBox {
            text: GeneralSettings.customCountryCode
            onAccepted: (val) => {
                let cleaned = val.trim().toUpperCase().slice(0, 2);
                if (cleaned.length > 0) GeneralSettings.customCountryCode = cleaned;
            }
        }
    }

    SettingRow {
        label: "Weather Location"
        description: "Saved city used for weather (clear and press Enter to re-detect automatically)"
        TextInputBox {
            text: GeneralSettings.weatherLocation
            onAccepted: (val) => {
                GeneralSettings.weatherLocation = val.trim();
                Services.WeatherService.refresh();
            }
        }
    }

    SettingRow {
        label: "Show Official Holidays"
        description: "Display national and religious holidays in the calendar grid and agenda"
        MaterialSwitch {
            checked: GeneralSettings.showHolidays
            onClicked: GeneralSettings.showHolidays = checked
            onToggled: GeneralSettings.showHolidays = checked
        }
    }

    SettingRow {
        label: "First Day of Week"
        description: "Choose whether the calendar week starts on Sunday, Monday, or Saturday"
        SelectionBox {
            model: ["Sunday", "Monday", "Saturday"]
            currentIndex: GeneralSettings.firstDayOfWeek === 1 ? 1 : (GeneralSettings.firstDayOfWeek === 6 ? 2 : 0)
            onActivated: (idx) => {
                GeneralSettings.firstDayOfWeek = idx === 1 ? 1 : (idx === 2 ? 6 : 0);
            }
        }
    }

    SettingRow {
        label: "Show Week Numbers"
        description: "Display ISO week numbers along the left side of the calendar grid"
        MaterialSwitch {
            checked: GeneralSettings.showWeekNumbers
            onClicked: GeneralSettings.showWeekNumbers = checked
            onToggled: GeneralSettings.showWeekNumbers = checked
        }
    }

    Item { Layout.fillHeight: true }
}
