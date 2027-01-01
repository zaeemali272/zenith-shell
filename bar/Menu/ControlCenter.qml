import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../.."
import "../../services"
import "../../Settings"
import "../../components"
import "./components"

MenuWindow {
    id: root

    card: mainContent
    cardOrigin: Theme.barIsVertical ? (Theme.barIsLeft ? Item.TopLeft : Item.TopRight) : Item.Top
    namespaceName: "controlcenter"
    onDismissed: CenterState.close()

    shown: CenterState.qsVisible

    onShownChanged: {
        Variables.controlCenterOpen = shown;
        if (shown) {
            Qt.callLater(() => {
                mainContent.forceActiveFocus();
                updateFocusForTab(CenterState.activeTab);
            });
        } else {
            MenuService.closeRequested();
        }
    }

    onVisibleChanged: {
        if (!visible) {
            CenterState.activeTab = "Default";
            CenterState.focusTool = "Todo";
            CenterState.wallpaperSubTab = "Wallpaper";
            CenterState.settingsSubTab = 0;
        }
    }

    // Outer clicks are dismissed by DismissOverlay; the input mask and the
    // reason a dismiss MouseArea cannot live here are documented in
    // MenuWindow.qml.
    StyledRect {
        id: mainContent
        anchors.top: parent.top
        anchors.horizontalCenter: Theme.barIsVertical ? undefined : parent.horizontalCenter
        anchors.left: (Theme.barIsVertical && Theme.barIsLeft) ? parent.left : undefined
        anchors.right: (Theme.barIsVertical && Theme.barIsRight) ? parent.right : undefined
        anchors.leftMargin: (Theme.barIsVertical && Theme.barIsLeft) ? (Theme.barMarginLeft + Theme.verticalBarWidth + Theme.scaled(8)) : 0
        anchors.rightMargin: (Theme.barIsVertical && Theme.barIsRight) ? (Theme.barMarginRight + Theme.verticalBarWidth + Theme.scaled(8)) : 0
        anchors.topMargin: (Theme.barIsVertical ? Theme.scaled(8) : Theme.barMarginTop) + Theme.scaled(4)

        // Masterwork Adaptive Sizing
        readonly property real maxScreenHeight: (screen ? screen.height : Theme.screenHeight) - (Theme.barIsVertical ? 0 : Theme.barHeight) - Theme.barMarginTop - Theme.scaled(24)
        readonly property real targetHeight: Math.min(Theme.scaled(680), maxScreenHeight)

        width: Math.min(Theme.scaled(900), (screen ? screen.width : Theme.screenWidth) - (Theme.barIsVertical ? Theme.verticalBarWidth + Theme.scaled(24) : Theme.scaled(24)))
        height: targetHeight

        Behavior on height {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        color: Theme.glassBackground
        radius: Theme.cardRadius
        border.color: Theme.glassBorder
        border.width: 1
        antialiasing: true

        focus: true
        Keys.onPressed: (event) => {
            if (CenterState.activeTab === "Wallpaper") {
                let wp = wallpaperLoader.item;
                if (wp && typeof wp.handleKeys === 'function') {
                    wp.handleKeys(event);
                    if (event.accepted) return;
                }
            }
            let currentContent = contentStack.children[contentStack.currentIndex];
            let activeItem = (currentContent && currentContent.item) ? currentContent.item : currentContent;
            if (activeItem && typeof activeItem.handleKeys === 'function') {
                activeItem.handleKeys(event);
                if (event.accepted) return;
            }
            if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
                let tabs = ["Default", "Pomodoro", "Wallpaper", "Settings"];
                let idx = tabs.indexOf(CenterState.activeTab);
                if (idx !== -1) {
                    let nextIdx = (event.key === Qt.Key_Right) ? (idx + 1) % tabs.length : (idx - 1 + tabs.length) % tabs.length;
                    CenterState.activeTab = tabs[nextIdx];
                    event.accepted = true;
                    return;
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.scaled(18)
            spacing: Theme.scaled(14)

            // --- HEADER WITH BUBBLE SWITCHER & CONTROLS ---
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(12)

                // Bubble Tab Switcher Capsule (Transparent on Base Canvas)
                Rectangle {
                    height: Theme.scaled(38)
                    implicitWidth: tabRow.implicitWidth + Theme.scaled(8)
                    radius: 999
                    color: "transparent"
                    border.color: Theme.glassBorder
                    border.width: 1
                    antialiasing: true

                    RowLayout {
                        id: tabRow
                        anchors.centerIn: parent
                        spacing: Theme.scaled(4)

                        Repeater {
                            model: ["Default", "Pomodoro", "Wallpaper", "Settings"]
                            delegate: Rectangle {
                                id: tabRect
                                required property var modelData
                                width: Math.max(Theme.scaled(94), tabBtnRow.implicitWidth + Theme.scaled(22))
                                height: Theme.scaled(30)
                                radius: 999
                                color: CenterState.activeTab === tabRect.modelData ? Theme.accentColor : (tabMouse.containsMouse ? Theme.menuBackground2Hover : "transparent")
                                antialiasing: true
                                scale: tabMouse.pressed ? 0.95 : 1.0
                                
                                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: Theme.animInstant } }

                                RowLayout {
                                    id: tabBtnRow
                                    anchors.centerIn: parent
                                    spacing: Theme.scaled(6)
                                    Text {
                                        text: root.tabIcon(tabRect.modelData)
                                        font.family: Theme.iconFont
                                        font.pixelSize: Theme.scaled(13)
                                        color: CenterState.activeTab === tabRect.modelData ? Colors.on_primary : (tabMouse.containsMouse ? Theme.accentColor : Theme.subtext0)
                                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                                    }
                                    Text {
                                        id: tabText
                                        text: root.tabLabel(tabRect.modelData)
                                        font.pixelSize: Theme.scaled(11)
                                        font.weight: Font.DemiBold
                                        color: CenterState.activeTab === tabRect.modelData ? Colors.on_primary : (tabMouse.containsMouse ? Theme.subtext0 : Theme.text)
                                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                                    }
                                }
                                MouseArea { 
                                    id: tabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: CenterState.activeTab = tabRect.modelData 
                                }
                            }
                        }
                    }
                }
                
                Item { Layout.fillWidth: true }
                
                // --- TOP RIGHT POWER USER TOOLS CAPSULE ---
                Rectangle {
                    id: toolsCluster
                    Layout.alignment: Qt.AlignVCenter
                    height: Theme.scaled(36)
                    implicitWidth: toolsClusterRow.implicitWidth + Theme.scaled(10)
                    radius: height / 2
                    color: Theme.cardBackground
                    border.color: toolsExpanded ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.35) : Theme.glassBorder
                    border.width: 1
                    antialiasing: true
                    clip: true

                    property bool toolsExpanded: false
                    property bool pinnedOpen: false
                    readonly property int activeToolCount:
                        (MediaPlayerService.mediaFocus ? 1 : 0)
                        + (CaffeineService.active ? 1 : 0)
                        + (PowerToolsService.nightLight ? 1 : 0)
                        + (PowerToolsService.dnd ? 1 : 0)

                    Behavior on implicitWidth { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

                    HoverHandler {
                        id: clusterHover
                        onHoveredChanged: {
                            if (hovered) {
                                toolsUnhoverTimer.stop();
                                toolsCluster.toolsExpanded = true;
                            } else if (!toolsCluster.pinnedOpen) {
                                toolsUnhoverTimer.restart();
                            }
                        }
                    }

                    Timer {
                        id: toolsUnhoverTimer
                        interval: 380
                        onTriggered: {
                            if (!clusterHover.hovered && !toolsCluster.pinnedOpen) {
                                toolsCluster.toolsExpanded = false;
                            }
                        }
                    }

                    RowLayout {
                        id: toolsClusterRow
                        anchors.centerIn: parent
                        spacing: Theme.scaled(4)

                        // Expandable tools drawer (left of toggle pill)
                        Item {
                            id: toolsDrawerWrap
                            implicitHeight: Theme.scaled(28)
                            implicitWidth: toolsCluster.toolsExpanded ? toolsRow.implicitWidth : 0
                            Layout.preferredWidth: implicitWidth
                            Layout.preferredHeight: implicitHeight
                            clip: true
                            opacity: toolsCluster.toolsExpanded ? 1.0 : 0.0
                            visible: implicitWidth > 1

                            Behavior on implicitWidth { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                            Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }

                            RowLayout {
                                id: toolsRow
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.right: parent.right
                                spacing: Theme.scaled(4)

                                Repeater {
                                    model: [
                                        {
                                            id: "focus",
                                            icon: MediaPlayerService.mediaFocus ? "󰎆" : "󰎇",
                                            active: MediaPlayerService.mediaFocus,
                                            activeColor: Theme.accentColor,
                                            tip: "Media Auto-Focus: " + (MediaPlayerService.mediaFocus ? "ON" : "OFF")
                                        },
                                        {
                                            id: "caffeine",
                                            icon: CaffeineService.active ? "󰅶" : "󰛊",
                                            active: CaffeineService.active,
                                            activeColor: Theme.accentColor,
                                            tip: "Caffeine (Prevent Sleep): " + (CaffeineService.active ? "ACTIVE" : "OFF")
                                        },
                                        {
                                            id: "nightlight",
                                            icon: PowerToolsService.nightLight ? "󱩌" : "󱩍",
                                            active: PowerToolsService.nightLight,
                                            activeColor: Theme.powerYellow,
                                            tip: "Night Light: " + (PowerToolsService.nightLight ? ("WARM (" + PowerToolsService.nightLightTemp + "K)") : "OFF")
                                        },
                                        {
                                            id: "dnd",
                                            icon: PowerToolsService.dnd ? "󰂛" : "󰂚",
                                            active: PowerToolsService.dnd,
                                            activeColor: Theme.powerRed,
                                            tip: "Do Not Disturb: " + (PowerToolsService.dnd ? "SILENCED" : "NORMAL")
                                        },
                                        {
                                            id: "snip",
                                            icon: "󰹑",
                                            active: false,
                                            activeColor: Theme.accentColor,
                                            tip: "Region Screenshot (grim + slurp)"
                                        },
                                        {
                                            id: "picker",
                                            icon: "󰈊",
                                            active: false,
                                            activeColor: Theme.accentColor,
                                            tip: "Color Picker (hyprpicker)"
                                        }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        width: Theme.scaled(28)
                                        height: Theme.scaled(28)
                                        radius: 999
                                        color: modelData.active
                                            ? modelData.activeColor
                                            : (toolBtnMouse.containsMouse ? Theme.cardBackgroundHover : "transparent")
                                        border.color: modelData.active
                                            ? "transparent"
                                            : (toolBtnMouse.containsMouse ? Theme.glassBorder : "transparent")
                                        border.width: 1
                                        antialiasing: true
                                        scale: toolBtnMouse.pressed ? 0.90 : 1.0

                                        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                                        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.icon
                                            font.family: Theme.iconFont
                                            font.pixelSize: Theme.scaled(15)
                                            color: modelData.active
                                                ? Colors.on_primary
                                                : (toolBtnMouse.containsMouse ? Theme.text : Theme.subtext0)
                                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                                        }

                                        MouseArea {
                                            id: toolBtnMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (modelData.id === "focus") MediaPlayerService.mediaFocus = !MediaPlayerService.mediaFocus;
                                                else if (modelData.id === "caffeine") CaffeineService.toggle();
                                                else if (modelData.id === "nightlight") PowerToolsService.toggleNightLight();
                                                else if (modelData.id === "dnd") PowerToolsService.toggleDnd();
                                                else if (modelData.id === "snip") PowerToolsService.triggerScreenshot("region");
                                                else if (modelData.id === "picker") PowerToolsService.triggerColorPicker();
                                            }
                                        }

                                        ToolTip {
                                            visible: toolBtnMouse.containsMouse
                                            delay: 320; timeout: 3000
                                            y: parent.height + Theme.scaled(8)
                                            contentItem: Text {
                                                text: modelData.tip
                                                color: Theme.text
                                                font.pixelSize: Theme.scaled(10.5)
                                                font.weight: Font.DemiBold
                                            }
                                            background: Rectangle {
                                                color: Theme.tooltipBackground
                                                border.color: Theme.glassBorder
                                                border.width: 1
                                                radius: Theme.scaled(7)
                                                antialiasing: true
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Compact Quick Tools Trigger Pill (shows active indicator dots when collapsed)
                        Rectangle {
                            id: toolsToggleBtn
                            height: Theme.scaled(28)
                            implicitWidth: toggleInnerRow.implicitWidth + Theme.scaled(14)
                            radius: 999
                            color: toolsCluster.pinnedOpen
                                ? Theme.accentColor
                                : (toggleMouse.containsMouse ? Theme.cardBackgroundHover : Qt.rgba(255, 255, 255, 0.04))
                            border.color: toolsCluster.pinnedOpen ? Theme.accentColor : "transparent"
                            border.width: 1
                            antialiasing: true
                            scale: toggleMouse.pressed ? 0.94 : 1.0

                            Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                            Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                            RowLayout {
                                id: toggleInnerRow
                                anchors.centerIn: parent
                                spacing: Theme.scaled(5)

                                Text {
                                    text: toolsCluster.toolsExpanded ? "󰅂" : "󰅁"
                                    font.family: Theme.iconFont
                                    font.pixelSize: Theme.scaled(13)
                                    color: toolsCluster.pinnedOpen
                                        ? Colors.on_primary
                                        : (toolsCluster.toolsExpanded || toggleMouse.containsMouse ? Theme.accentColor : Theme.subtext0)
                                }

                                Text {
                                    visible: !toolsCluster.toolsExpanded
                                    text: "Tools"
                                    font.pixelSize: Theme.scaled(10.5)
                                    font.weight: Font.DemiBold
                                    color: toolsCluster.pinnedOpen
                                        ? Colors.on_primary
                                        : (toggleMouse.containsMouse ? Theme.text : Theme.subtext0)
                                }

                                Rectangle {
                                    visible: !toolsCluster.toolsExpanded && toolsCluster.activeToolCount > 0
                                    width: Theme.scaled(6)
                                    height: Theme.scaled(6)
                                    radius: 3
                                    color: toolsCluster.pinnedOpen ? Colors.on_primary : Theme.accentColor
                                }
                            }

                            MouseArea {
                                id: toggleMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    toolsCluster.pinnedOpen = !toolsCluster.pinnedOpen;
                                    toolsCluster.toolsExpanded = toolsCluster.pinnedOpen || clusterHover.hovered;
                                }
                            }
                        }
                    }
                }
        }

            ParallelAnimation {
                id: fadeAnim
                NumberAnimation { target: contentStack; property: "opacity"; from: 0; to: 1; duration: Theme.animFast; easing.type: Easing.OutCubic }
                NumberAnimation { target: contentTranslate; property: "y"; from: 8; to: 0; duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            // --- CONTENT AREA ---
            StackLayout {
                id: contentStack
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: ["Default", "Pomodoro", "Wallpaper", "Settings"].indexOf(CenterState.activeTab)
                transform: Translate { id: contentTranslate }
                onCurrentIndexChanged: fadeAnim.restart()

                // Default Tab (lazy-loaded on first open, then kept resident)
                Loader {
                    id: defaultTabLoader
                    Layout.fillWidth: true; Layout.fillHeight: true
                    property bool hasBeenActive: false
                    active: root.shown || hasBeenActive
                    onActiveChanged: if (active) hasBeenActive = true
                    sourceComponent: Component {
                        GridLayout {
                    columns: (Theme.isSmallScreen && Theme.isPortrait) ? 1 : 2
                    columnSpacing: Theme.scaled(14)
                    rowSpacing: Theme.scaled(14)

                    // LEFT COLUMN: Notifications (Top) + Media Player (Bottom)
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: (Theme.isSmallScreen && Theme.isPortrait) ? -1 : 55
                        Layout.fillHeight: true
                        Layout.rowSpan: (Theme.isSmallScreen && Theme.isPortrait) ? 1 : 2
                        spacing: Theme.scaled(12)

                        // 1. Notifications Bubble Card
                        Rectangle {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            color: Theme.cardBackground
                            radius: Theme.cardRadius
                            border.color: Theme.glassBorder
                            border.width: 1
                            
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: Theme.scaled(14); spacing: Theme.scaled(8)
                                
                                RowLayout {
                                    Layout.fillWidth: true; spacing: Theme.scaled(6)
                                    Text {
                                        text: PowerToolsService.dnd ? "󰂛" : "󰂚"
                                        font.family: Theme.iconFont
                                        color: PowerToolsService.dnd ? Theme.subtext0 : Theme.accentColor
                                        font.pixelSize: Theme.scaled(18)
                                    }
                                    Text {
                                        text: "NOTIFICATIONS"
                                        color: Theme.subtext0
                                        font.pixelSize: Theme.scaled(10)
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 1
                                    }
                                    Rectangle {
                                        visible: NotificationService.notifications.count > 0
                                        implicitWidth: Math.max(Theme.scaled(20), notifCountLbl.implicitWidth + Theme.scaled(10))
                                        height: Theme.scaled(18)
                                        radius: 999
                                        color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.16)
                                        Label {
                                            id: notifCountLbl
                                            anchors.centerIn: parent
                                            text: NotificationService.notifications.count
                                            color: Theme.accentColor
                                            font.pixelSize: Theme.scaled(10)
                                            font.weight: Font.DemiBold
                                        }
                                    }

                                    Item { Layout.fillWidth: true }

                                    // DND Quick Toggle
                                    Rectangle {
                                        implicitWidth: dndRow.implicitWidth + Theme.scaled(12)
                                        height: Theme.scaled(24)
                                        radius: 999
                                        color: PowerToolsService.dnd
                                            ? Theme.accentColor
                                            : (dndBtnM.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground)
                                        border.color: PowerToolsService.dnd ? Theme.accentColor : Theme.glassBorder
                                        border.width: 1
                                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                                        RowLayout {
                                            id: dndRow
                                            anchors.centerIn: parent
                                            spacing: Theme.scaled(4)
                                            Text {
                                                text: PowerToolsService.dnd ? "󰂛" : "󰂚"
                                                font.family: Theme.iconFont
                                                font.pixelSize: Theme.scaled(11)
                                                color: PowerToolsService.dnd ? Colors.on_primary : Theme.subtext0
                                            }
                                            Text {
                                                text: "DND"
                                                font.pixelSize: Theme.scaled(9.5)
                                                font.weight: Font.DemiBold
                                                color: PowerToolsService.dnd ? Colors.on_primary : Theme.subtext0
                                            }
                                        }
                                        MouseArea {
                                            id: dndBtnM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: PowerToolsService.toggleDnd()
                                        }
                                    }

                                    // Filter / Search Toggle
                                    Rectangle {
                                        visible: NotificationService.notifications.count > 0
                                        width: Theme.scaled(24); height: Theme.scaled(24)
                                        radius: 999
                                        color: notificationList.searchOpen
                                            ? Theme.accentColor
                                            : (searchNotifM.containsMouse ? Theme.cardBackgroundHover : "transparent")
                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰍉"
                                            font.family: Theme.iconFont
                                            font.pixelSize: Theme.scaled(13)
                                            color: notificationList.searchOpen ? Colors.on_primary : (searchNotifM.containsMouse ? Theme.text : Theme.subtext0)
                                        }
                                        MouseArea {
                                            id: searchNotifM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: notificationList.toggleSearch()
                                        }
                                    }

                                    // Clear All Bin
                                    Button {
                                        id: clearBtn
                                        flat: true
                                        enabled: NotificationService.notifications.count > 0
                                        opacity: enabled ? 1.0 : 0.35
                                        padding: Theme.scaled(3)
                                        contentItem: Text { text: "󰆴"; font.family: Theme.iconFont; color: clearBtn.hovered ? Theme.powerRed : Theme.text; font.pixelSize: Theme.scaled(17) }
                                        background: Rectangle { color: clearBtn.hovered ? Theme.cardBackgroundHover : "transparent"; radius: 999; border.width: 0 }
                                        onClicked: NotificationService.clearAll()
                                    }
                                }
                                NotificationList {
                                    id: notificationList
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true 
                                }
                            }
                        }

                        // 2. Active Media Player (when playing/tracked)
                        MprisPlayer {
                            visible: MediaPlayerService.trackedPlayer !== null
                            Layout.fillWidth: true
                        }

                        // 3. Screen Time Overview Bento Card
                        ScreenTimeCard {
                            activeWave: root.shown
                            onOpened: CenterState.close()
                        }
                    }

                    // RIGHT COLUMN: Calendar (Top) + Weather (Bottom)
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 45; Layout.fillHeight: true
                        visible: !Theme.isSmallScreen || !Theme.isPortrait
                        color: Theme.cardBackground
                        radius: Theme.cardRadius
                        border.color: Theme.glassBorder
                        border.width: 1
                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: Theme.scaled(12)
                            CalendarWidget { Layout.fillWidth: true; Layout.fillHeight: true; contentMargins: 0 }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 45; Layout.fillHeight: true
                        visible: (!Theme.isSmallScreen || !Theme.isPortrait) && WidgetSettings.enableWeather
                        color: Theme.cardBackground
                        radius: Theme.cardRadius
                        border.color: Theme.glassBorder
                        border.width: 1
                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: Theme.scaled(12)
                            WeatherWidget {
                                Layout.fillWidth: true; Layout.fillHeight: true
                                contentMargins: 0
                            }
                        }
                    }
                        }
                    }
                }

                // Pomodoro Tab (Focus: Tasks, Roadmap, Timer, Mail, Services)
                Loader {
                    id: pomodoroLoader
                    Layout.fillWidth: true; Layout.fillHeight: true
                    property bool hasBeenActive: false
                    active: CenterState.activeTab === "Pomodoro" || hasBeenActive
                    onActiveChanged: if (active) hasBeenActive = true
                    sourceComponent: Component { PomodoroContent {} }
                }

                // Wallpaper Tab
                Loader {
                    id: wallpaperLoader
                    Layout.fillWidth: true; Layout.fillHeight: true
                    property bool hasBeenActive: false
                    active: CenterState.activeTab === "Wallpaper" || hasBeenActive
                    onActiveChanged: if (active) hasBeenActive = true
                    sourceComponent: Component { WallpaperContent { id: wallpaperContent } }
                }

                // Settings Tab
                Loader {
                    id: settingsLoader
                    Layout.fillWidth: true; Layout.fillHeight: true
                    property bool hasBeenActive: false
                    active: CenterState.activeTab === "Settings" || hasBeenActive
                    onActiveChanged: if (active) hasBeenActive = true
                    sourceComponent: Component { 
                        SettingsContent { 
                            id: settingsContent 
                            activeTab: CenterState.settingsSubTab
                            Connections {
                                target: CenterState
                                function onSettingsSubTabChanged() {
                                    settingsContent.activeTab = CenterState.settingsSubTab;
                                }
                            }
                        } 
                    }
                }
            }
        }
    }

    Connections {
        target: CenterState
        function onActiveTabChanged() {
            if (CenterState.activeTab === "Wallpaper") {
                let wp = wallpaperLoader.item;
                if (wp) mainContent.Keys.forwardTo = [wp];
            } else {
                mainContent.Keys.forwardTo = [];
            }
        }
    }

    // The tab strings double as identifiers, so this maps identifier -> label
    // rather than renaming them. "Default" is meaningless to a reader; the tab
    // shows the overview cards.
    function tabIcon(tabId) {
        if (tabId === "Default") return "󰕮";
        if (tabId === "Pomodoro") return "󰔟";
        if (tabId === "Wallpaper") return "󰸉";
        if (tabId === "Settings") return "󰒓";
        return "󰣆";
    }

    function tabLabel(tabId) {
        // "Pomodoro" names one technique, but the tab holds a todo list and a
        // timer; "Focus" covers both.
        if (tabId === "Default") return "Overview";
        if (tabId === "Pomodoro") return "Focus";
        if (tabId === "Wallpaper") return "Wallpaper";
        if (tabId === "Settings") return "Settings";
        return tabId;
    }

    function updateFocusForTab(tab) {
        if (tab === "Wallpaper" && wallpaperLoader.item) {
            wallpaperLoader.item.forceActiveFocus();
        }
    }
}
