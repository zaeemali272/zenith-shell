import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../../Settings"
import "../../../services"
import "../components"
import "../../../" as Shell

ColumnLayout {
    spacing: 0
    
    Text { text: "Media Behavior"; font.pixelSize: 18; font.weight: Font.DemiBold; color: Shell.Theme.text; Layout.margins: 20; Layout.topMargin: 20 }
    
    SettingRow {
        label: "Truncate Track Title"
        description: "Ellipsize long music or podcast titles to maintain compact bar proportions"
        MaterialSwitch {
            checked: MediaSettings.truncateTrackTitle
            onClicked: MediaSettings.truncateTrackTitle = checked
            onToggled: MediaSettings.truncateTrackTitle = checked
        }
    }
    
    SettingRow {
        label: "Max Title Length"
        description: "Maximum character length threshold before track title is truncated"
        NumberInput {
            from: 10; to: 200; step: 5
            value: MediaSettings.maxTrackTitleLength
            onValueModified: MediaSettings.maxTrackTitleLength = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        label: "Auto Focus Player"
        description: "Automatically switch active media controls to whatever player began playback"
        MaterialSwitch {
            checked: MediaSettings.autoManageMediaFocus
            onClicked: MediaSettings.autoManageMediaFocus = checked
            onToggled: MediaSettings.autoManageMediaFocus = checked
        }
    }

    SettingRow {
        label: "Bar Margins"
        description: "Reserved margin spacing surrounding the center media and weather pill"
        NumberInput {
            from: 0; to: 50; step: 1
            value: MediaSettings.barMargins
            onValueModified: {
                MediaSettings.barMargins = value;
                BarSettings.marginLeft = value;
                BarSettings.marginRight = value;
            }
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    Text { text: "Earbuds & Headset Controls"; font.pixelSize: 18; font.weight: Font.DemiBold; color: Shell.Theme.text; Layout.margins: 20; Layout.topMargin: 28 }

    SettingRow {
        label: "Enable Earbuds Controls"
        description: "Route Bluetooth earbud and headset media taps (play/pause/skip) through Zenith"
        MaterialSwitch {
            checked: MediaSettings.earbudsControlsEnabled
            onClicked: MediaSettings.earbudsControlsEnabled = checked
            onToggled: MediaSettings.earbudsControlsEnabled = checked
        }
    }

    SettingRow {
        visible: MediaSettings.earbudsControlsEnabled
        label: "Earbuds Media Focus"
        description: "Choose whether earbuds control Spotify/YT-Music/Limusic first or the last played player (current target: " + MediaPlayerService.earbudTargetName + ")"
        Row {
            spacing: Shell.Theme.scaled(8)
            Repeater {
                model: [
                    { id: "music_first", label: "Spotify / YT-Music First" },
                    { id: "last_played", label: "Last Played Player" }
                ]
                delegate: Rectangle {
                    readonly property bool isActive: MediaSettings.earbudsMediaFocus === modelData.id
                    implicitWidth: focusLbl.implicitWidth + Shell.Theme.scaled(22)
                    implicitHeight: Shell.Theme.scaled(32)
                    radius: Shell.Theme.scaled(10)
                    color: isActive ? Shell.Theme.accentColor : (focusM.containsMouse ? Shell.Theme.cardBackgroundHover : Shell.Theme.cardBackground)
                    border.color: isActive ? Shell.Theme.accentColor : Shell.Theme.glassBorder
                    border.width: 1

                    Text {
                        id: focusLbl
                        anchors.centerIn: parent
                        text: modelData.label
                        font.pixelSize: Shell.Theme.scaled(11.5)
                        font.weight: isActive ? Font.DemiBold : Font.Medium
                        color: isActive ? Shell.Colors.on_primary : Shell.Theme.text
                    }

                    MouseArea {
                        id: focusM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MediaSettings.earbudsMediaFocus = modelData.id
                    }
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}
