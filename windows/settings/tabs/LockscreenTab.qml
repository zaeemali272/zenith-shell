import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../../Settings"
import "../components"
import "../../../" as Shell

ColumnLayout {
    spacing: 0

    readonly property var idleWidgetIds: ["quote", "commits", "countdown", "hide"]
    readonly property var idleWidgetLabels: ["Daily Quote", "Git Commits (30d)", "Day/Year Progress", "Hide Card"]

    Text {
        text: "Lockscreen"
        font.pixelSize: 18
        font.weight: Font.DemiBold
        color: Shell.Theme.text
        Layout.margins: 20
        Layout.topMargin: 20
    }

    SettingRow {
        label: "Blur Lockscreen Wallpaper"
        description: "Apply Gaussian blur to the desktop background behind lockscreen panels"
        MaterialSwitch {
            checked: IdleSettings.blurBackground
            onClicked: IdleSettings.blurBackground = checked
            onToggled: IdleSettings.blurBackground = checked
        }
    }

    SettingRow {
        label: "Show Clock & Date"
        description: "Display the center digital clock and date on the lockscreen"
        MaterialSwitch {
            checked: IdleSettings.lockShowClock
            onClicked: IdleSettings.lockShowClock = checked
            onToggled: IdleSettings.lockShowClock = checked
        }
    }

    SettingRow {
        label: "Show Media Card"
        description: "Display the music player (or idle widget when nothing is playing)"
        MaterialSwitch {
            checked: IdleSettings.lockShowMedia
            onClicked: IdleSettings.lockShowMedia = checked
            onToggled: IdleSettings.lockShowMedia = checked
        }
    }

    SettingRow {
        label: "Idle Media Card Mode"
        description: "What to show in the media card when no music or video is playing"
        settingEnabled: IdleSettings.lockShowMedia
        SelectionBox {
            model: idleWidgetLabels
            currentIndex: Math.max(0, idleWidgetIds.indexOf(IdleSettings.lockIdleWidget))
            onActivated: (idx) => {
                if (idx >= 0 && idx < idleWidgetIds.length) {
                    IdleSettings.lockIdleWidget = idleWidgetIds[idx];
                }
            }
        }
    }

    SettingRow {
        label: "Git Repo for Commit Graph"
        description: "Repository path used for the 30-day commit heatmap when Idle Mode is Git Commits"
        settingEnabled: IdleSettings.lockShowMedia && IdleSettings.lockIdleWidget === "commits"
        TextInputBox {
            text: IdleSettings.lockGitRepo
            onAccepted: (val) => {
                if (val && val.trim() !== "") IdleSettings.lockGitRepo = val.trim();
            }
        }
    }

    SettingRow {
        label: "Media Equalizer Bars"
        description: "Show animated equalizer bars on the lockscreen music player artwork"
        settingEnabled: IdleSettings.lockShowMedia
        MaterialSwitch {
            checked: IdleSettings.lockShowVisualizer
            onClicked: IdleSettings.lockShowVisualizer = checked
            onToggled: IdleSettings.lockShowVisualizer = checked
        }
    }

    SettingRow {
        label: "Show Weather Card"
        description: "Display weather and 3-day forecast on the top-left of the lockscreen"
        MaterialSwitch {
            checked: IdleSettings.lockShowWeather
            onClicked: IdleSettings.lockShowWeather = checked
            onToggled: IdleSettings.lockShowWeather = checked
        }
    }

    SettingRow {
        label: "Show Pixel Snake Card"
        description: "Display the automated pixel snake mini-game on the lockscreen"
        MaterialSwitch {
            checked: IdleSettings.lockShowSnake
            onClicked: IdleSettings.lockShowSnake = checked
            onToggled: IdleSettings.lockShowSnake = checked
        }
    }

    SettingRow {
        label: "Show System Resources Card"
        description: "Display CPU, memory, and battery telemetry on the lockscreen"
        MaterialSwitch {
            checked: IdleSettings.lockShowSystem
            onClicked: IdleSettings.lockShowSystem = checked
            onToggled: IdleSettings.lockShowSystem = checked
        }
    }

    SettingRow {
        label: "Show Screen Time Card"
        description: "Display daily usage, uptime, and session counters on the lockscreen"
        MaterialSwitch {
            checked: IdleSettings.lockShowScreenTime
            onClicked: IdleSettings.lockShowScreenTime = checked
            onToggled: IdleSettings.lockShowScreenTime = checked
        }
    }

    SettingRow {
        label: "Show Notifications Card"
        description: "Display recent notifications on the bottom-right of the lockscreen"
        MaterialSwitch {
            checked: IdleSettings.lockShowNotifications
            onClicked: IdleSettings.lockShowNotifications = checked
            onToggled: IdleSettings.lockShowNotifications = checked
        }
    }

    Text {
        text: "Power & Idle Timers"
        font.pixelSize: 18
        font.weight: Font.DemiBold
        color: Shell.Theme.text
        Layout.margins: 20
        Layout.topMargin: 24
    }

    SettingRow {
        label: "Auto-Lock Timeout (s)"
        description: "Seconds of inactivity before locking (0 disables)"
        NumberInput {
            from: 0; to: 3600; step: 30
            value: IdleSettings.lockTimeout
            onValueModified: IdleSettings.lockTimeout = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        label: "Screen Off Timeout (s)"
        description: "Seconds of inactivity before turning off the display (0 disables)"
        NumberInput {
            from: 0; to: 7200; step: 30
            value: IdleSettings.screenOffTimeout
            onValueModified: (value) => IdleSettings.screenOffTimeout = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        label: "Locked Screen Off Timeout (s)"
        description: "Seconds of inactivity while locked before turning off the display (0 uses Screen Off Timeout)"
        NumberInput {
            from: 0; to: 1800; step: 5
            value: IdleSettings.lockedScreenOffTimeout
            onValueModified: (value) => IdleSettings.lockedScreenOffTimeout = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        label: "Inhibit When Audio Playing"
        description: "Keep screen awake while media is playing"
        MaterialSwitch {
            checked: IdleSettings.inhibitWhenAudio
            onClicked: IdleSettings.inhibitWhenAudio = checked
            onToggled: IdleSettings.inhibitWhenAudio = checked
        }
    }

    Item { Layout.fillHeight: true }
}
