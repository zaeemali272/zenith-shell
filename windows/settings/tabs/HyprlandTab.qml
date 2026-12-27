import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../../Settings"
import "../components"
import "../../../" as Shell

ColumnLayout {
    spacing: 0

    Text {
        text: "Hyprland Overrides (Real-time)"
        font.pixelSize: Shell.Theme.scaled(18)
        font.weight: Font.DemiBold
        color: Shell.Theme.text
        Layout.margins: 20
        Layout.topMargin: 20
    }

    // --- LAYOUT & BORDERS ---
    Text {
        text: "Layout & Borders"
        font.pixelSize: Shell.Theme.scaled(14)
        font.weight: Font.DemiBold
        color: Shell.Theme.accentColor
        Layout.leftMargin: 20
        Layout.topMargin: 4
        Layout.bottomMargin: 4
    }

    SettingRow {
        label: "Gaps In"
        description: "Pixel separation gap between adjacent tiled Hyprland windows"
        NumberInput {
            from: 0; to: 50; step: 1
            value: HyprlandSettings.gapsIn
            onValueModified: HyprlandSettings.gapsIn = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        label: "Gaps Out"
        description: "Outer perimeter gap between tiled windows and the screen edges"
        NumberInput {
            from: 0; to: 100; step: 2
            value: HyprlandSettings.gapsOut
            onValueModified: HyprlandSettings.gapsOut = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        label: "Rounding"
        description: "Window corner rounding radius applied across all Hyprland client surfaces"
        NumberInput {
            from: 0; to: 30; step: 1
            value: HyprlandSettings.rounding
            onValueModified: HyprlandSettings.rounding = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        label: "Border Size"
        description: "Pixel border thickness rendered around active and inactive windows"
        NumberInput {
            from: 0; to: 10; step: 1
            value: HyprlandSettings.borderSize
            onValueModified: HyprlandSettings.borderSize = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        label: "Bar Margins"
        description: "Reserved edge padding for the status bar layer in Hyprland"
        NumberInput {
            from: 0; to: 50; step: 1
            value: HyprlandSettings.barMargins
            onValueModified: HyprlandSettings.barMargins = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    // --- OPACITY & DIMMING ---
    Text {
        text: "Opacity & Dimming"
        font.pixelSize: Shell.Theme.scaled(14)
        font.weight: Font.DemiBold
        color: Shell.Theme.accentColor
        Layout.leftMargin: 20
        Layout.topMargin: 16
        Layout.bottomMargin: 4
    }

    SettingRow {
        label: "Active Opacity"
        description: "Opacity of the currently focused window (0.30 - 1.00)"
        MaterialSlider {
            from: 0.3; to: 1.0; stepSize: 0.05
            value: HyprlandSettings.activeOpacity
            onMoved: HyprlandSettings.activeOpacity = value
            onValueChanged: if (pressed) HyprlandSettings.activeOpacity = value
        }
    }

    SettingRow {
        label: "Inactive Opacity"
        description: "Opacity of unfocused windows (0.30 - 1.00)"
        MaterialSlider {
            from: 0.3; to: 1.0; stepSize: 0.05
            value: HyprlandSettings.inactiveOpacity
            onMoved: HyprlandSettings.inactiveOpacity = value
            onValueChanged: if (pressed) HyprlandSettings.inactiveOpacity = value
        }
    }

    SettingRow {
        label: "Dim Inactive"
        description: "Subtly darken unfocused windows to highlight the active window"
        MaterialSwitch {
            checked: HyprlandSettings.dimInactive
            onClicked: HyprlandSettings.dimInactive = checked
            onToggled: HyprlandSettings.dimInactive = checked
        }
    }

    SettingRow {
        visible: HyprlandSettings.dimInactive
        label: "Dim Strength"
        description: "How strongly unfocused windows are dimmed (0.00 - 0.80)"
        MaterialSlider {
            from: 0.0; to: 0.8; stepSize: 0.02
            value: HyprlandSettings.dimStrength
            onMoved: HyprlandSettings.dimStrength = value
            onValueChanged: if (pressed) HyprlandSettings.dimStrength = value
        }
    }

    // --- BLUR & SHADOWS ---
    Text {
        text: "Blur & Shadows"
        font.pixelSize: Shell.Theme.scaled(14)
        font.weight: Font.DemiBold
        color: Shell.Theme.accentColor
        Layout.leftMargin: 20
        Layout.topMargin: 16
        Layout.bottomMargin: 4
    }

    SettingRow {
        label: "Enable Blur"
        description: "Apply Kawase background blur behind translucent windows"
        MaterialSwitch {
            checked: HyprlandSettings.blurEnabled
            onClicked: HyprlandSettings.blurEnabled = checked
            onToggled: HyprlandSettings.blurEnabled = checked
        }
    }

    SettingRow {
        visible: HyprlandSettings.blurEnabled
        label: "Blur Size"
        description: "Blur kernel radius (higher values produce softer glass)"
        NumberInput {
            from: 0; to: 20; step: 1
            value: HyprlandSettings.blurSize
            onValueModified: HyprlandSettings.blurSize = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        visible: HyprlandSettings.blurEnabled
        label: "Blur Passes"
        description: "Number of blur passes (more passes look smoother, uses more GPU)"
        NumberInput {
            from: 1; to: 6; step: 1
            value: HyprlandSettings.blurPasses
            onValueModified: HyprlandSettings.blurPasses = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        visible: HyprlandSettings.blurEnabled
        label: "Blur Vibrancy"
        description: "Color saturation boost for blurred window backgrounds"
        MaterialSlider {
            from: 0.0; to: 1.0; stepSize: 0.05
            value: HyprlandSettings.blurVibrancy
            onMoved: HyprlandSettings.blurVibrancy = value
            onValueChanged: if (pressed) HyprlandSettings.blurVibrancy = value
        }
    }

    SettingRow {
        visible: HyprlandSettings.blurEnabled
        label: "Blur X-Ray"
        description: "Ignore other windows beneath floating surfaces when computing blur"
        MaterialSwitch {
            checked: HyprlandSettings.blurXray
            onClicked: HyprlandSettings.blurXray = checked
            onToggled: HyprlandSettings.blurXray = checked
        }
    }

    SettingRow {
        label: "Window Shadows"
        description: "Render drop shadows behind Hyprland windows"
        MaterialSwitch {
            checked: HyprlandSettings.shadowEnabled
            onClicked: HyprlandSettings.shadowEnabled = checked
            onToggled: HyprlandSettings.shadowEnabled = checked
        }
    }

    SettingRow {
        visible: HyprlandSettings.shadowEnabled
        label: "Shadow Range"
        description: "Drop shadow blur radius cast behind floating application windows"
        NumberInput {
            from: 0; to: 100; step: 2
            value: HyprlandSettings.shadowRange
            onValueModified: HyprlandSettings.shadowRange = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    Text { text: "Touchpad Gestures"; font.pixelSize: 18; font.weight: Font.DemiBold; color: Shell.Theme.text; Layout.margins: 20; Layout.topMargin: 28 }

    SettingRow {
        label: "Workspace Swipe Distance"
        description: "Touchpad travel distance (px) required to complete a workspace swipe"
        NumberInput {
            from: 200; to: 1500; step: 50
            value: HyprlandSettings.gestureSwipeDistance
            onValueModified: HyprlandSettings.gestureSwipeDistance = value
            Layout.preferredWidth: Shell.Theme.scaled(150)
        }
    }

    SettingRow {
        label: "Swipe Cancel Ratio"
        description: "Minimum swipe progress required before committing to the next workspace (" + Math.round(HyprlandSettings.gestureSwipeCancelRatio * 100) + "%)"
        Slider {
            from: 0.05; to: 0.50; stepSize: 0.05
            value: HyprlandSettings.gestureSwipeCancelRatio
            onMoved: HyprlandSettings.gestureSwipeCancelRatio = value
            onValueChanged: if (pressed) HyprlandSettings.gestureSwipeCancelRatio = value
            Layout.preferredWidth: Shell.Theme.scaled(180)
        }
    }

    SettingRow {
        label: "Swipe Direction Lock"
        description: "Lock gesture axis after initial movement to prevent accidental diagonal swipes"
        MaterialSwitch {
            checked: HyprlandSettings.gestureSwipeDirectionLock
            onClicked: HyprlandSettings.gestureSwipeDirectionLock = checked
            onToggled: HyprlandSettings.gestureSwipeDirectionLock = checked
        }
    }

    SettingRow {
        label: "Create New Workspace on Swipe"
        description: "Allow swiping past the last active workspace to open a fresh workspace"
        MaterialSwitch {
            checked: HyprlandSettings.gestureSwipeCreateNew
            onClicked: HyprlandSettings.gestureSwipeCreateNew = checked
            onToggled: HyprlandSettings.gestureSwipeCreateNew = checked
        }
    }

    Item { Layout.fillHeight: true }
}
