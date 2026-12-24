import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../../Settings"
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
            text: "Tools & HUD"
            font.pixelSize: Shell.Theme.scaled(20)
            font.weight: Font.DemiBold
            color: Shell.Theme.text
        }
    }

    // Helper component for tool row with Open button + Enable/Disable switch
    component ToolRow: SettingRow {
        property string cmdName: ""
        property bool toolEnabled: true
        property bool showOpenBtn: true
        signal toggledTool(bool val)

        RowLayout {
            spacing: Shell.Theme.scaled(10)

            Rectangle {
                visible: showOpenBtn && toolEnabled
                implicitWidth: openLbl.implicitWidth + Shell.Theme.scaled(18)
                height: Shell.Theme.scaled(30)
                radius: Shell.Theme.scaled(10)
                color: openMouse.containsMouse
                    ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.28)
                    : Qt.rgba(1, 1, 1, 0.08)
                border.width: 1
                border.color: openMouse.containsMouse ? Shell.Theme.accentColor : Shell.Theme.glassBorder

                Text {
                    id: openLbl
                    anchors.centerIn: parent
                    text: "Open"
                    font.pixelSize: Shell.Theme.scaled(11)
                    font.weight: Font.DemiBold
                    color: Shell.Theme.text
                }

                MouseArea {
                    id: openMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["quickshell", "ipc", "call", "zenith:menu", cmdName])
                }
            }

            MaterialSwitch {
                checked: toolEnabled
                onClicked: toggledTool(checked)
                onToggled: toggledTool(checked)
            }
        }
    }

    ToolRow {
        label: "Constellation Desktop Particles (Alt + P)"
        description: "Animated cyberpunk particle network above wallpaper reactive to CPU & music"
        cmdName: "constellation"
        showOpenBtn: false
        toolEnabled: GeneralSettings.enableConstellation
        onToggledTool: (v) => GeneralSettings.enableConstellation = v
    }

    ToolRow {
        label: "Smart Cat Mood Companion"
        description: "Bar cat reacts to music (♪ Vibing), low battery (Zzz), and high CPU/temp (🔥)"
        showOpenBtn: false
        toolEnabled: GeneralSettings.enableSmartCatMood
        onToggledTool: (v) => GeneralSettings.enableSmartCatMood = v
    }

    ToolRow {
        label: "Radial Pie Menu (Alt + Space)"
        description: "8-slice circular Sci-Fi HUD at cursor for Launcher, Screenshot, Picker, Terminal, Lock"
        cmdName: "radial"
        toolEnabled: GeneralSettings.enableRadialMenu
        onToggledTool: (v) => GeneralSettings.enableRadialMenu = v
    }

    ToolRow {
        label: "Magnetic Dropzone Shelf (Alt + D)"
        description: "Temporary pocket to drag-and-drop files, images, text, or pin clipboard items"
        cmdName: "dropzone"
        toolEnabled: GeneralSettings.enableDropzoneShelf
        onToggledTool: (v) => GeneralSettings.enableDropzoneShelf = v
    }

    ToolRow {
        label: "Workspace Studio & PiP (Alt + W)"
        description: "1-click workspace mode presets (Coding, Study, Chill, Admin) & corner PiP pin"
        cmdName: "studio"
        toolEnabled: GeneralSettings.enableWorkspaceStudio
        onToggledTool: (v) => GeneralSettings.enableWorkspaceStudio = v
    }

    ToolRow {
        label: "Focus Tunnel Pill (Alt + F)"
        description: "Floating Pomodoro timer with built-in Rain/Brown/White ambient noise & DND toggle"
        cmdName: "focus"
        toolEnabled: GeneralSettings.enableFocusTunnel
        onToggledTool: (v) => GeneralSettings.enableFocusTunnel = v
    }

    ToolRow {
        label: "Screen Loupe 4× & Pixel Ruler (Alt + M)"
        description: "4× zoomed circular magnifier, live HEX color copy, and pixel distance ruler"
        cmdName: "loupe"
        toolEnabled: GeneralSettings.enableScreenLoupe
        onToggledTool: (v) => GeneralSettings.enableScreenLoupe = v
    }

    ToolRow {
        label: "StandBy Desk Clock HUD (Alt + B)"
        description: "Minimalist ambient clock with weather, battery wattage, media controls & Night Red mode"
        cmdName: "standby"
        toolEnabled: GeneralSettings.enableStandbyMode
        onToggledTool: (v) => GeneralSettings.enableStandbyMode = v
    }

    ToolRow {
        label: "Window Orbit Carousel (Alt + Tab)"
        description: "Curved glass cover-flow window switcher with workspace badges, pin & close controls"
        cmdName: "orbit"
        toolEnabled: GeneralSettings.enableWindowOrbit
        onToggledTool: (v) => GeneralSettings.enableWindowOrbit = v
    }

    ToolRow {
        label: "Jarvis Natural Command Orb (Alt + J)"
        description: "Animated core orb supporting voice mic input, math, timers, volume & app commands"
        cmdName: "jarvis"
        toolEnabled: GeneralSettings.enableJarvisOrb
        onToggledTool: (v) => GeneralSettings.enableJarvisOrb = v
    }

    ToolRow {
        label: "Network & Port Radar (Alt + N)"
        description: "Sweeping circular radar showing live established connections, listening ports & speed"
        cmdName: "radar"
        toolEnabled: GeneralSettings.enableNetworkRadar
        onToggledTool: (v) => GeneralSettings.enableNetworkRadar = v
    }

    ToolRow {
        label: "Boss Key Privacy Shield (Alt + X)"
        description: "Instantly covers screen with fake NixOS sync overlay, mutes audio & pauses media"
        cmdName: "boss"
        toolEnabled: GeneralSettings.enableBossShield
        onToggledTool: (v) => GeneralSettings.enableBossShield = v
    }
}
