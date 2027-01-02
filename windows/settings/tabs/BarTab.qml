import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../../Settings"
import "../../../services"
import "../components"
import "../../../" as Shell

ColumnLayout {
    id: barRoot
    spacing: 0

    property int subTab: 0

    // Header + Modular Sub-Section Switcher
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Shell.Theme.scaled(20)
        Layout.rightMargin: Shell.Theme.scaled(20)
        Layout.topMargin: Shell.Theme.scaled(16)
        Layout.bottomMargin: Shell.Theme.scaled(12)
        spacing: Shell.Theme.scaled(12)

        Text {
            text: "Bar & Widgets"
            font.pixelSize: Shell.Theme.scaled(20)
            font.weight: Font.DemiBold
            color: Shell.Theme.text
        }

        Item { Layout.fillWidth: true }

        Rectangle {
            implicitWidth: subRow.implicitWidth + Shell.Theme.scaled(8)
            height: Shell.Theme.scaled(30)
            radius: 999
            color: Shell.Theme.cardBackground
            border.color: Shell.Theme.glassBorder
            border.width: 1

            Row {
                id: subRow
                anchors.centerIn: parent
                spacing: Shell.Theme.scaled(4)

                Repeater {
                    model: ["Layout", "Widgets", "Workspaces", "Media"]
                    delegate: Rectangle {
                        readonly property bool active: barRoot.subTab === index
                        width: subLbl.implicitWidth + Shell.Theme.scaled(16)
                        height: Shell.Theme.scaled(22)
                        radius: 999
                        color: active ? Shell.Theme.accentColor : (subM.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                        Text {
                            id: subLbl
                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: Shell.Theme.scaled(10)
                            font.weight: Font.DemiBold
                            color: active ? Shell.Colors.on_primary : Shell.Theme.subtext0
                        }
                        MouseArea {
                            id: subM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: barRoot.subTab = index
                        }
                    }
                }
            }
        }
    }

    // 0: Bar Layout
    ColumnLayout {
        visible: barRoot.subTab === 0
        Layout.fillWidth: true
        spacing: 0

        // Background Style: visible 5-mode segmented selector
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Shell.Theme.scaled(20)
            Layout.rightMargin: Shell.Theme.scaled(20)
            Layout.topMargin: Shell.Theme.scaled(12)
            Layout.bottomMargin: Shell.Theme.scaled(12)
            spacing: Shell.Theme.scaled(10)

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Shell.Theme.scaled(2)
                Text {
                    text: "Background Style"
                    font.pixelSize: Shell.Theme.scaled(14)
                    font.weight: Font.Medium
                    color: Shell.Theme.text
                }
                Text {
                    text: "Choose bar layout: floating pills, filled/sticky bar, horizontal combined strip, or Caelestia vertical rail"
                    font.pixelSize: Shell.Theme.scaled(11)
                    color: Shell.Theme.subtext1
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: Shell.Theme.scaled(38)
                radius: Shell.Theme.scaled(12)
                color: Shell.Theme.cardBackground
                border.color: Shell.Theme.glassBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Shell.Theme.scaled(4)
                    spacing: Shell.Theme.scaled(4)

                    Repeater {
                        model: [
                            { id: "default",  label: "Default" },
                            { id: "filled",   label: "Filled" },
                            { id: "sticky",   label: "Sticky" },
                            { id: "combined", label: "Combined" },
                            { id: "vertical", label: "Vertical" }
                        ]
                        delegate: Rectangle {
                            readonly property bool active: (BarSettings.backgroundStyle || "default") === modelData.id
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Shell.Theme.scaled(9)
                            color: active ? Shell.Theme.accentColor : (styleMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                            scale: styleMouse.pressed ? 0.96 : 1.0
                            Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
                            Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.pixelSize: Shell.Theme.scaled(11)
                                font.weight: active ? Font.DemiBold : Font.Medium
                                color: active ? Shell.Colors.on_primary : (styleMouse.containsMouse ? Shell.Theme.text : Shell.Theme.subtext0)
                            }

                            MouseArea {
                                id: styleMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BarSettings.backgroundStyle = modelData.id
                            }
                        }
                    }
                }
            }
        }

        // Section: Dimensions & Position
        Text {
            text: "DIMENSIONS & POSITION"
            font.pixelSize: Shell.Theme.scaled(10)
            font.weight: Font.Bold
            font.letterSpacing: 1.2
            color: Shell.Theme.accentColor
            Layout.leftMargin: Shell.Theme.scaled(20)
            Layout.topMargin: Shell.Theme.scaled(8)
            Layout.bottomMargin: Shell.Theme.scaled(2)
        }

        SettingRow {
            visible: !Shell.Theme.barIsVertical && !Shell.Theme.barIsCombined
            label: "Height"
            description: "Vertical thickness in pixels of the status bar and floating pill containers"
            NumberInput {
                from: 20; to: 100; step: 2
                value: BarSettings.height
                onValueModified: {
                    BarSettings.height = value;
                    PillSettings.height = value;
                }
            }
        }

        SettingRow {
            visible: Shell.Theme.barIsCombined
            label: "Combined Bar Height"
            description: "Vertical thickness in pixels of the unified horizontal combined bar"
            NumberInput {
                from: 36; to: 84; step: 2
                value: BarSettings.combinedHeight
                onValueModified: BarSettings.combinedHeight = value
            }
        }

        SettingRow {
            visible: Shell.Theme.barIsVertical
            label: "Vertical Rail Width"
            description: "Horizontal thickness in pixels of the continuous vertical rail"
            NumberInput {
                from: 44; to: 96; step: 2
                value: BarSettings.verticalWidth
                onValueModified: BarSettings.verticalWidth = value
            }
        }

        SettingRow {
            visible: Shell.Theme.barIsVertical
            label: "Vertical Rail Side"
            description: "Screen edge where the vertical rail is anchored"
            Rectangle {
                width: Shell.Theme.scaled(150)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(10)
                color: Shell.Theme.cardBackground
                border.color: Shell.Theme.glassBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Shell.Theme.scaled(3)
                    spacing: Shell.Theme.scaled(3)

                    Repeater {
                        model: [
                            { id: "left", label: "Left" },
                            { id: "right", label: "Right" }
                        ]
                        delegate: Rectangle {
                            readonly property bool active: (BarSettings.verticalSide || "left") === modelData.id
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Shell.Theme.scaled(7)
                            color: active ? Shell.Theme.accentColor : (sideMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.pixelSize: Shell.Theme.scaled(11)
                                font.weight: active ? Font.DemiBold : Font.Medium
                                color: active ? Shell.Colors.on_primary : Shell.Theme.subtext0
                            }
                            MouseArea {
                                id: sideMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BarSettings.verticalSide = modelData.id
                            }
                        }
                    }
                }
            }
        }

        SettingRow {
            visible: Shell.Theme.barIsCombined || Shell.Theme.barIsVertical
            label: "Edge Docked"
            description: "Attach flush to screen edge with zero outer gap; disable for a floating rounded bar"
            MaterialSwitch {
                checked: BarSettings.edgeDocked
                onClicked: BarSettings.edgeDocked = checked
                onToggled: BarSettings.edgeDocked = checked
            }
        }

        // Section: Visual Polish
        Text {
            text: "VISUAL POLISH"
            font.pixelSize: Shell.Theme.scaled(10)
            font.weight: Font.Bold
            font.letterSpacing: 1.2
            color: Shell.Theme.accentColor
            Layout.leftMargin: Shell.Theme.scaled(20)
            Layout.topMargin: Shell.Theme.scaled(10)
            Layout.bottomMargin: Shell.Theme.scaled(2)
        }

        SettingRow {
            visible: Shell.Theme.barIsCombined || Shell.Theme.barIsVertical
            label: "Inner Module Capsules"
            description: "Wrap workspace, clock, and status clusters in subtle tonal capsules"
            MaterialSwitch {
                checked: BarSettings.innerModules
                onClicked: BarSettings.innerModules = checked
                onToggled: BarSettings.innerModules = checked
            }
        }

        SettingRow {
            visible: Shell.Theme.barIsCombined || Shell.Theme.barIsVertical
            label: "Section Dividers"
            description: "Show hairline gradient dividers between bar sections and modules"
            MaterialSwitch {
                checked: BarSettings.showDividers
                onClicked: BarSettings.showDividers = checked
                onToggled: BarSettings.showDividers = checked
            }
        }

        SettingRow {
            visible: Shell.Theme.barIsCombined || Shell.Theme.barIsVertical
            label: "Rim Border & Accent Glow"
            description: "Show subtle rim border and centered accent shimmer line on the bar"
            MaterialSwitch {
                checked: BarSettings.showBorder
                onClicked: BarSettings.showBorder = checked
                onToggled: BarSettings.showBorder = checked
            }
        }

        SettingRow {
            visible: !Shell.Theme.barIsSticky && !((Shell.Theme.barIsCombined || Shell.Theme.barIsVertical) && BarSettings.edgeDocked)
            label: "Radius"
            description: "Corner curvature radius for the bar surface and capsule pill islands"
            NumberInput {
                from: 0; to: 50; step: 2
                value: BarSettings.radius
                onValueModified: {
                    BarSettings.radius = value;
                    PillSettings.radius = value;
                }
            }
        }

        SettingRow {
            label: "Opacity"
            description: "Overall translucency and glassmorphism alpha channel of the status bar"
            MaterialSlider {
                from: 0.1; to: 1.0; stepSize: 0.05
                value: BarSettings.opacity
                onMoved: BarSettings.opacity = value
                onValueChanged: if (pressed) BarSettings.opacity = value
            }
        }

        SettingRow {
            settingEnabled: !Shell.Theme.barIsSticky && !((Shell.Theme.barIsCombined || Shell.Theme.barIsVertical) && BarSettings.edgeDocked)
            label: "Top Margin"
            description: "Outer gap between the top screen edge and the bar"
            NumberInput {
                from: 0; to: 40; step: 1
                value: BarSettings.marginTop
                onValueModified: BarSettings.marginTop = value
            }
        }

        SettingRow {
            settingEnabled: !Shell.Theme.barIsSticky && !(Shell.Theme.barIsVertical && BarSettings.edgeDocked)
            label: "Bottom Margin"
            description: "Outer gap below the bar (or from the bottom edge in vertical mode)"
            NumberInput {
                from: 0; to: 40; step: 1
                value: BarSettings.marginBottom
                onValueModified: BarSettings.marginBottom = value
            }
        }

        SettingRow {
            settingEnabled: !Shell.Theme.barIsSticky && !((Shell.Theme.barIsCombined || Shell.Theme.barIsVertical) && BarSettings.edgeDocked) && (!Shell.Theme.barIsVertical || Shell.Theme.barIsLeft)
            label: "Left Margin"
            description: "Outer gap from the left screen edge"
            NumberInput {
                from: 0; to: 40; step: 1
                value: BarSettings.marginLeft
                onValueModified: BarSettings.marginLeft = value
            }
        }

        SettingRow {
            settingEnabled: !Shell.Theme.barIsSticky && !((Shell.Theme.barIsCombined || Shell.Theme.barIsVertical) && BarSettings.edgeDocked) && (!Shell.Theme.barIsVertical || Shell.Theme.barIsRight)
            label: "Right Margin"
            description: "Outer gap from the right screen edge"
            NumberInput {
                from: 0; to: 40; step: 1
                value: BarSettings.marginRight
                onValueModified: BarSettings.marginRight = value
            }
        }

        // Section: Behavior
        Text {
            text: "BEHAVIOR"
            font.pixelSize: Shell.Theme.scaled(10)
            font.weight: Font.Bold
            font.letterSpacing: 1.2
            color: Shell.Theme.accentColor
            Layout.leftMargin: Shell.Theme.scaled(20)
            Layout.topMargin: Shell.Theme.scaled(10)
            Layout.bottomMargin: Shell.Theme.scaled(2)
        }

        SettingRow {
            label: "Hover Auto-Open Menus"
            description: "Automatically open bar popups and Quick Settings on mouse hover like Caelestia"
            MaterialSwitch {
                checked: BarSettings.hoverOpenMenus
                onClicked: BarSettings.hoverOpenMenus = checked
                onToggled: BarSettings.hoverOpenMenus = checked
            }
        }

        SettingRow {
            label: "Multi-Monitor Bar"
            description: "Display the status bar across all connected monitors"
            MaterialSwitch {
                checked: BarSettings.multiMonitor
                onClicked: BarSettings.multiMonitor = checked
                onToggled: BarSettings.multiMonitor = checked
            }
        }

        SettingRow {
            label: "Entry Animation"
            description: "Play smooth slide-in easing animation when the status bar first loads"
            MaterialSwitch {
                checked: BarSettings.entryAnimation
                onClicked: BarSettings.entryAnimation = checked
                onToggled: BarSettings.entryAnimation = checked
            }
        }

        SettingRow {
            label: "Duration (ms)"
            description: "Milliseconds for status bar enter, exit, and hide transitions"
            NumberInput {
                from: 100; to: 3000; step: 100
                value: BarSettings.animationDuration
                onValueModified: BarSettings.animationDuration = value
            }
        }
    }

    // 1: Bar Widgets
    ColumnLayout {
        visible: barRoot.subTab === 1
        Layout.fillWidth: true
        spacing: 0

        SettingRow {
            label: "Show Launcher Button"
            description: "Show an end-4 style app launcher / overview button at the start of the bar"
            MaterialSwitch {
                checked: BarSettings.showLauncherButton
                onClicked: BarSettings.showLauncherButton = checked
                onToggled: BarSettings.showLauncherButton = checked
            }
        }

        SettingRow {
            label: "Show Active Window Title"
            description: "Display the focused window icon and title in the status bar"
            MaterialSwitch {
                checked: BarSettings.showActiveWindow
                onClicked: BarSettings.showActiveWindow = checked
                onToggled: BarSettings.showActiveWindow = checked
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showActiveWindow
            label: "Active Window Layout"
            description: "Choose separate pill, combined next to workspaces, or embedded inside the active workspace pill"

            Rectangle {
                width: Shell.Theme.scaled(276)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(9)
                color: Shell.Theme.cardBackground
                border.color: Shell.Theme.cardBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Shell.Theme.scaled(3)
                    spacing: Shell.Theme.scaled(3)

                    Repeater {
                        model: [
                            { id: "separate", label: "Separate" },
                            { id: "combined", label: "Combined" },
                            { id: "workspace", label: "In Workspace" }
                        ]
                        delegate: Rectangle {
                            readonly property bool active: (BarSettings.activeWindowMode || (BarSettings.combineActiveWindow ? "combined" : "separate")) === modelData.id
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Shell.Theme.scaled(6)
                            color: active ? Shell.Theme.accentColor : (awModeMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.pixelSize: Shell.Theme.scaled(10)
                                font.weight: active ? Font.DemiBold : Font.Medium
                                color: active ? Shell.Colors.on_primary : Shell.Theme.subtext0
                            }
                            MouseArea {
                                id: awModeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    BarSettings.activeWindowMode = modelData.id;
                                    BarSettings.combineActiveWindow = (modelData.id === "combined");
                                }
                            }
                        }
                    }
                }
            }
        }

        SettingRow {
            label: "Window Text Format"
            description: "Choose whether the active window/workspace label shows only the tab topic, app name, or complete title"
            settingEnabled: BarSettings.showActiveWindow

            Rectangle {
                width: Shell.Theme.scaled(240)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(9)
                color: Shell.Theme.cardBackground
                border.color: Shell.Theme.cardBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Shell.Theme.scaled(3)
                    spacing: Shell.Theme.scaled(3)

                    Repeater {
                        model: [
                            { id: "topic", label: "Topic" },
                            { id: "app",   label: "App" },
                            { id: "full",  label: "Full Title" }
                        ]
                        delegate: Rectangle {
                            id: awStyleBtn
                            required property var modelData
                            readonly property bool active: (BarSettings.activeWindowTitleStyle || "full") === awStyleBtn.modelData.id
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Shell.Theme.scaled(6)
                            color: active ? Shell.Theme.accentColor : (awStyleM.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                            Text {
                                anchors.centerIn: parent
                                text: awStyleBtn.modelData.label
                                font.pixelSize: Shell.Theme.scaled(10)
                                font.weight: awStyleBtn.active ? Font.DemiBold : Font.Medium
                                color: awStyleBtn.active ? Shell.Colors.on_primary : Shell.Theme.subtext0
                            }
                            MouseArea {
                                id: awStyleM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BarSettings.activeWindowTitleStyle = awStyleBtn.modelData.id
                            }
                        }
                    }
                }
            }
        }

        SettingRow {
            label: "Show Volume & Brightness"
            description: "Display interactive volume and brightness percentage chips (scroll to adjust)"
            MaterialSwitch {
                checked: BarSettings.showAudioBrightness
                onClicked: BarSettings.showAudioBrightness = checked
                onToggled: BarSettings.showAudioBrightness = checked
            }
        }

        SettingRow {
            label: "Show Clock"
            description: "Display time and date in the center of the status bar"
            MaterialSwitch {
                checked: ClockSettings.showClock
                onClicked: ClockSettings.showClock = checked
                onToggled: ClockSettings.showClock = checked
            }
        }

        SettingRow {
            label: "Show System Tray"
            description: "Display running background application icons in the system tray"
            MaterialSwitch {
                checked: BarSettings.showTray
                onClicked: BarSettings.showTray = checked
                onToggled: BarSettings.showTray = checked
            }
        }

        SettingRow {
            label: "Show Bar Mascot (Cat)"
            description: "Show the animated cat mascot button in the quick settings cluster"
            MaterialSwitch {
                checked: BarSettings.showCat
                onClicked: BarSettings.showCat = checked
                onToggled: BarSettings.showCat = checked
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showCat
            label: "Roaming Bar Cat"
            description: "Let the cat patrol across the bar and leap into the battery pill; disable to keep her inside the pill"
            MaterialSwitch {
                checked: BarSettings.roamingCat
                onClicked: BarSettings.roamingCat = checked
                onToggled: BarSettings.roamingCat = checked
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showCat && BarSettings.roamingCat
            label: "Cat Roam Style"
            description: "Under Swoop arcs beneath widgets; Portal Hop opens entry/exit portals around widgets"

            Rectangle {
                width: Shell.Theme.scaled(196)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(9)
                color: Shell.Theme.cardBackground
                border.color: Shell.Theme.cardBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Shell.Theme.scaled(3)
                    spacing: Shell.Theme.scaled(3)

                    Repeater {
                        model: [
                            { id: "swoop", label: "Under Swoop" },
                            { id: "portal", label: "Portal Hop" }
                        ]
                        delegate: Rectangle {
                            readonly property bool active: (BarSettings.roamingCatStyle || "swoop") === modelData.id
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Shell.Theme.scaled(6)
                            color: active ? Shell.Theme.accentColor : (catStyleMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.pixelSize: Shell.Theme.scaled(10)
                                font.weight: active ? Font.DemiBold : Font.Medium
                                color: active ? Shell.Colors.on_primary : Shell.Theme.subtext0
                            }
                            MouseArea {
                                id: catStyleMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BarSettings.roamingCatStyle = modelData.id
                            }
                        }
                    }
                }
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showCat && BarSettings.roamingCat
            label: "Roam Only On Events"
            description: "Keep the cat running inside the battery pill and only patrol when a workspace, window, volume, or notification event occurs"
            MaterialSwitch {
                checked: BarSettings.roamingCatOnEventsOnly
                onClicked: BarSettings.roamingCatOnEventsOnly = checked
                onToggled: BarSettings.roamingCatOnEventsOnly = checked
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showCat && BarSettings.roamingCat && BarSettings.roamingCatOnEventsOnly
            label: "Enable Event Roam Cooldown"
            description: BarSettings.roamingCatOnEventsOnly
                ? "Wait for the cooldown interval before an event-triggered roam can repeat"
                : "Available when Roam Only On Events is enabled"
            MaterialSwitch {
                checked: BarSettings.roamingCatEventCooldownEnabled
                onClicked: BarSettings.roamingCatEventCooldownEnabled = checked
                onToggled: BarSettings.roamingCatEventCooldownEnabled = checked
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showCat && BarSettings.roamingCat && BarSettings.roamingCatOnEventsOnly && BarSettings.roamingCatEventCooldownEnabled
            label: "Event Roam Cooldown (s)"
            description: "Minimum seconds before an event-triggered roam can repeat"
            NumberInput {
                from: 1; to: 120; step: 1
                value: BarSettings.roamingCatEventCooldownSec
                onValueModified: (value) => BarSettings.roamingCatEventCooldownSec = value
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showCat && BarSettings.roamingCat
            label: "Portal Recall on Right Pill Hover"
            description: "Teleport the roaming cat straight back to the right pill through a portal when hovering the right pill"
            MaterialSwitch {
                checked: BarSettings.roamingCatHoverTeleport
                onClicked: BarSettings.roamingCatHoverTeleport = checked
                onToggled: BarSettings.roamingCatHoverTeleport = checked
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showCat && BarSettings.roamingCat
            label: "Cat Run Speed"
            description: "How fast the roaming cat runs across the bar (1 = slow, 8 = fast)"
            NumberInput {
                from: 1; to: 8; step: 1
                value: Math.round(BarSettings.roamingCatSpeed)
                onValueModified: (value) => BarSettings.roamingCatSpeed = value
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showCat && BarSettings.roamingCat && !BarSettings.roamingCatOnEventsOnly
            label: "Cat Rest Time (s)"
            description: BarSettings.roamingCatOnEventsOnly
                ? "Disabled in Event-Only mode (cat stays running in the battery pill until the next event)"
                : "Seconds the cat runs inside the battery pill before starting the next round (0 = brief hop)"
            NumberInput {
                from: 0; to: 15; step: 1
                value: BarSettings.roamingCatPauseSec
                onValueModified: (value) => BarSettings.roamingCatPauseSec = value
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showCat
            label: "Pause Cat on Inactivity"
            description: "Slow down and pause the cat on her 1st frame when there is no cursor or keyboard movement"
            MaterialSwitch {
                checked: BarSettings.catIdlePauseEnabled
                onClicked: BarSettings.catIdlePauseEnabled = checked
                onToggled: BarSettings.catIdlePauseEnabled = checked
            }
        }

        SettingRow {
            settingEnabled: BarSettings.showCat && BarSettings.catIdlePauseEnabled
            label: "Cat Inactivity Timeout (s)"
            description: "Seconds with no cursor or keyboard movement before pausing the cat"
            NumberInput {
                from: 1; to: 300; step: 1
                value: BarSettings.catIdlePauseSec
                onValueModified: (value) => BarSettings.catIdlePauseSec = value
            }
        }

        SettingRow {
            label: "Enable Media/Weather"
            description: "Display currently playing media tracks and live weather updates in the bar center"
            MaterialSwitch {
                checked: WidgetSettings.enableMedia
                onClicked: WidgetSettings.enableMedia = checked
                onToggled: WidgetSettings.enableMedia = checked
            }
        }

        SettingRow {
            label: "Enable Weather"
            description: "Display live temperature and weather icon in the status bar"
            MaterialSwitch {
                checked: WidgetSettings.enableWeather
                onClicked: WidgetSettings.enableWeather = checked
                onToggled: WidgetSettings.enableWeather = checked
            }
        }

        SettingRow {
            visible: HardwareService.hasBattery
            label: "Enable Battery"
            description: "Show battery percentage, remaining time, and charge status in the status bar"
            MaterialSwitch {
                checked: WidgetSettings.enableBattery
                onClicked: WidgetSettings.enableBattery = checked
                onToggled: WidgetSettings.enableBattery = checked
            }
        }

        SettingRow {
            settingEnabled: !Shell.Theme.barIsUnified
            label: "Combine Resources & Battery Pill"
            description: "Join WiFi/Resources and Battery/Cat into one shared pill in Default mode"
            MaterialSwitch {
                checked: BarSettings.combineResourcesWithBattery
                onClicked: BarSettings.combineResourcesWithBattery = checked
                onToggled: BarSettings.combineResourcesWithBattery = checked
            }
        }

        SettingRow {
            settingEnabled: WidgetSettings.enableNetwork
            label: "Show Live Net Speed Text"
            description: "Display numeric KB/s or MB/s next to the WiFi icon (hidden by default)"
            MaterialSwitch {
                checked: WidgetSettings.showNetSpeedText
                onClicked: WidgetSettings.showNetSpeedText = checked
                onToggled: WidgetSettings.showNetSpeedText = checked
            }
        }

        SettingRow {
            settingEnabled: WidgetSettings.enableResources
            label: "Show Screen Time on Hover"
            description: "Reveal today's screen time inside the resources pill when hovering (off by default)"
            MaterialSwitch {
                checked: WidgetSettings.showScreenTimeOnHover
                onClicked: WidgetSettings.showScreenTimeOnHover = checked
                onToggled: WidgetSettings.showScreenTimeOnHover = checked
            }
        }

        SettingRow {
            label: "Enable Resources"
            description: "Monitor live CPU load and RAM allocation in the status bar"
            MaterialSwitch {
                checked: WidgetSettings.enableResources
                onClicked: WidgetSettings.enableResources = checked
                onToggled: WidgetSettings.enableResources = checked
            }
        }

        SettingRow {
            label: "Enable Network Speed"
            description: "Display live network download/upload telemetry in the status bar"
            MaterialSwitch {
                checked: WidgetSettings.enableNetwork
                onClicked: WidgetSettings.enableNetwork = checked
                onToggled: WidgetSettings.enableNetwork = checked
            }
        }

        SettingRow {
            label: "Enable Screen Time"
            description: "Track app usage and show screen time on the lock screen"
            MaterialSwitch {
                checked: WidgetSettings.enableScreenTime
                onClicked: WidgetSettings.enableScreenTime = checked
                onToggled: WidgetSettings.enableScreenTime = checked
            }
        }

        SettingRow {
            label: "Grayscale Systray Icons"
            description: "Desaturate system tray icons to monochrome grayscale"
            MaterialSwitch {
                checked: BarSettings.grayscaleTrayIcons
                onClicked: BarSettings.grayscaleTrayIcons = checked
                onToggled: BarSettings.grayscaleTrayIcons = checked
            }
        }

        SettingRow {
            label: "Themed Systray Icons"
            description: "Tint system tray icons with the active theme accent color"
            MaterialSwitch {
                checked: BarSettings.themedTrayIcons
                onClicked: BarSettings.themedTrayIcons = checked
                onToggled: BarSettings.themedTrayIcons = checked
            }
        }

        SettingRow {
            label: "Systray Icon Brightness"
            description: "Adjust brightness for system tray icons only (-100 to 100; positive brightens dull icons)"
            NumberInput {
                from: -100; to: 100; step: 5
                value: BarSettings.trayIconBrightness
                onValueModified: (value) => { BarSettings.trayIconBrightness = value; }
                Layout.preferredWidth: Shell.Theme.scaled(150)
            }
        }
    }

    // 2: Workspaces
    WorkspaceTab {
        visible: barRoot.subTab === 2
        Layout.fillWidth: true
    }

    // 3: Media in Bar
    MediaTab {
        visible: barRoot.subTab === 3
        Layout.fillWidth: true
    }

    Item { Layout.fillHeight: true }
}
