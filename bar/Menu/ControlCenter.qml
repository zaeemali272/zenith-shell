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
        }
    }

    // Outer clicks are dismissed by DismissOverlay; the input mask and the
    // reason a dismiss MouseArea cannot live here are documented in
    // MenuWindow.qml.
    StyledRect {
        id: mainContent
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: (Theme.barIsVertical ? Theme.scaled(8) : Theme.barMarginTop) + Theme.scaled(4)

        // Masterwork Adaptive Sizing
        readonly property real maxScreenHeight: (screen ? screen.height : Theme.screenHeight) - (Theme.barIsVertical ? 0 : Theme.barHeight) - Theme.barMarginTop - Theme.scaled(24)
        readonly property real targetHeight: Math.min(Theme.scaled(680), maxScreenHeight)

        width: Math.min(Theme.scaled(840), (screen ? screen.width : Theme.screenWidth) - Theme.scaled(24))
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
                
                // --- TOP RIGHT POWER USER TOOLS ICON CLUSTER ---
                RowLayout {
                    id: toolsCluster
                    spacing: Theme.scaled(6)
                    Layout.alignment: Qt.AlignVCenter

                    property bool toolsExpanded: false
                    property bool pinnedOpen: false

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
                        interval: 400
                        onTriggered: {
                            if (!clusterHover.hovered && !toolsCluster.pinnedOpen) {
                                toolsCluster.toolsExpanded = false;
                            }
                        }
                    }

                    // Dropleft arrow button
                    Rectangle {
                        id: toolsToggleBtn
                        width: Theme.scaled(32)
                        height: Theme.scaled(32)
                        radius: 999
                        color: toolsCluster.toolsExpanded ? Theme.accentColor : (toggleMouse.containsMouse ? Theme.cardBackgroundHover : "transparent")
                        border.color: Theme.glassBorder
                        border.width: 1
                        antialiasing: true
                        scale: toggleMouse.pressed ? 0.94 : 1.0

                        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: toolsCluster.toolsExpanded ? "󰅂" : "󰅁"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(16)
                            color: toolsCluster.toolsExpanded ? Colors.on_primary : (toggleMouse.containsMouse ? Theme.accentColor : Theme.subtext0)
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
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

                        ToolTip {
                            visible: toggleMouse.containsMouse && !toolsCluster.toolsExpanded
                            delay: 350; timeout: 2500
                            y: parent.height + Theme.scaled(6)
                            contentItem: Text { text: "Quick Tools"; color: Theme.text; font.pixelSize: Theme.scaled(10.5); font.weight: Font.DemiBold }
                            background: Rectangle { color: Theme.tooltipBackground; border.color: Theme.glassBorder; border.width: 1; radius: Theme.scaled(7); antialiasing: true }
                        }
                    }

                    // Tools row shown to the right of the dropleft arrow
                    RowLayout {
                        id: toolsRow
                        spacing: Theme.scaled(6)
                        visible: opacity > 0
                        opacity: toolsCluster.toolsExpanded ? 1.0 : 0.0
                        scale: toolsCluster.toolsExpanded ? 1.0 : 0.85
                        transformOrigin: Item.Left

                        Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }

                    // 1. Media Player Auto-Focus
                    Rectangle {
                        id: focusRect
                        width: Theme.scaled(36); height: Theme.scaled(36)
                        radius: 999
                        color: MediaPlayerService.mediaFocus ? Theme.accentColor : (focusMouse.containsMouse ? Theme.menuDarkHover : "transparent")
                        border.width: 0
                        antialiasing: true
                        scale: focusMouse.pressed ? 0.94 : 1.0
                        
                        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: MediaPlayerService.mediaFocus ? "󰎆" : "󰎇"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(20)
                            color: MediaPlayerService.mediaFocus ? Colors.on_primary : (focusMouse.containsMouse ? Theme.subtext0 : "#ffffff")
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        MouseArea { 
                            id: focusMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MediaPlayerService.mediaFocus = !MediaPlayerService.mediaFocus
                        }
                        ToolTip {
                            visible: focusMouse.containsMouse
                            delay: 350; timeout: 3000
                            y: parent.height + Theme.scaled(6)
                            contentItem: Text { text: "Media Auto-Focus: " + (MediaPlayerService.mediaFocus ? "ON" : "OFF"); color: Theme.text; font.pixelSize: Theme.scaled(10.5); font.weight: Font.DemiBold }
                            background: Rectangle { color: Theme.tooltipBackground; border.color: Theme.glassBorder; border.width: 1; radius: Theme.scaled(7); antialiasing: true }
                        }
                    }

                    // 2. Caffeine (Keep Awake)
                    Rectangle {
                        id: caffeineRect
                        width: Theme.scaled(36); height: Theme.scaled(36)
                        radius: CaffeineService.active ? Theme.scaled(14) : Theme.scaled(11)
                        color: CaffeineService.active ? Theme.accentColor : (caffeineMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground)
                        border.color: CaffeineService.active ? "transparent" : Theme.glassBorder
                        border.width: 1
                        antialiasing: true
                        scale: caffeineMouse.pressed ? 0.94 : 1.0
                        
                        Behavior on radius { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: CaffeineService.active ? "󰅶" : "󰛊"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(20)
                            color: CaffeineService.active ? Colors.on_primary : (caffeineMouse.containsMouse ? Theme.subtext0 : "#ffffff")
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        MouseArea { 
                            id: caffeineMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: CaffeineService.toggle() 
                        }
                        ToolTip {
                            visible: caffeineMouse.containsMouse
                            delay: 350; timeout: 3000
                            y: parent.height + Theme.scaled(6)
                            contentItem: Text { text: "Caffeine (Prevent Sleep): " + (CaffeineService.active ? "ACTIVE" : "OFF"); color: Theme.text; font.pixelSize: Theme.scaled(10.5); font.weight: Font.DemiBold }
                            background: Rectangle { color: Theme.tooltipBackground; border.color: Theme.glassBorder; border.width: 1; radius: Theme.scaled(7); antialiasing: true }
                        }
                    }

                    // 3. Night Light Toggle (Gammastep)
                    Rectangle {
                        id: nlRect
                        width: Theme.scaled(36); height: Theme.scaled(36)
                        radius: PowerToolsService.nightLight ? Theme.scaled(14) : Theme.scaled(11)
                        color: PowerToolsService.nightLight ? Theme.powerYellow : (nlMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground)
                        border.color: PowerToolsService.nightLight ? "transparent" : Theme.glassBorder
                        border.width: 1
                        antialiasing: true
                        scale: nlMouse.pressed ? 0.94 : 1.0
                        
                        Behavior on radius { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: PowerToolsService.nightLight ? "󱩌" : "󱩍"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(20)
                            color: PowerToolsService.nightLight ? Colors.on_primary : (nlMouse.containsMouse ? Theme.text : Theme.subtext0)
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        MouseArea { 
                            id: nlMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PowerToolsService.toggleNightLight()
                        }
                        ToolTip {
                            visible: nlMouse.containsMouse
                            delay: 350; timeout: 3000
                            y: parent.height + Theme.scaled(6)
                            contentItem: Text { text: "Night Light: " + (PowerToolsService.nightLight ? ("WARM (" + PowerToolsService.nightLightTemp + "K)") : "OFF"); color: Theme.text; font.pixelSize: Theme.scaled(10.5); font.weight: Font.DemiBold }
                            background: Rectangle { color: Theme.tooltipBackground; border.color: Theme.glassBorder; border.width: 1; radius: Theme.scaled(7); antialiasing: true }
                        }
                    }

                    // 4. Do Not Disturb Toggle
                    Rectangle {
                        id: dndRect
                        width: Theme.scaled(36); height: Theme.scaled(36)
                        radius: PowerToolsService.dnd ? Theme.scaled(14) : Theme.scaled(11)
                        color: PowerToolsService.dnd ? Theme.powerRed : (dndMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground)
                        border.color: PowerToolsService.dnd ? "transparent" : Theme.glassBorder
                        border.width: 1
                        antialiasing: true
                        scale: dndMouse.pressed ? 0.94 : 1.0
                        
                        Behavior on radius { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: PowerToolsService.dnd ? "󰂛" : "󰂚"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(20)
                            color: PowerToolsService.dnd ? Colors.on_primary : (dndMouse.containsMouse ? Theme.text : Theme.subtext0)
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        MouseArea { 
                            id: dndMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PowerToolsService.toggleDnd()
                        }
                        ToolTip {
                            visible: dndMouse.containsMouse
                            delay: 350; timeout: 3000
                            y: parent.height + Theme.scaled(6)
                            contentItem: Text { text: "Do Not Disturb: " + (PowerToolsService.dnd ? "SILENCED" : "NORMAL"); color: Theme.text; font.pixelSize: Theme.scaled(10.5); font.weight: Font.DemiBold }
                            background: Rectangle { color: Theme.tooltipBackground; border.color: Theme.glassBorder; border.width: 1; radius: Theme.scaled(7); antialiasing: true }
                        }
                    }

                    // 5. Region Screenshot Snip
                    Rectangle {
                        id: snipRect
                        width: Theme.scaled(36); height: Theme.scaled(36)
                        radius: 999
                        color: snipMouse.containsMouse ? Theme.cardBackgroundHover : "transparent"
                        border.width: 0
                        antialiasing: true
                        scale: snipMouse.pressed ? 0.94 : 1.0
                        
                        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰹑"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(20)
                            color: snipMouse.containsMouse ? Theme.accentColor : "#ffffff"
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        MouseArea { 
                            id: snipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PowerToolsService.triggerScreenshot("region")
                        }
                        ToolTip {
                            visible: snipMouse.containsMouse
                            delay: 350; timeout: 3000
                            y: parent.height + Theme.scaled(6)
                            contentItem: Text { text: "Region Screenshot (grim + slurp)"; color: Theme.text; font.pixelSize: Theme.scaled(10.5); font.weight: Font.DemiBold }
                            background: Rectangle { color: Theme.tooltipBackground; border.color: Theme.glassBorder; border.width: 1; radius: Theme.scaled(7); antialiasing: true }
                        }
                    }

                    // 6. Color Picker
                    Rectangle {
                        id: pickRect
                        width: Theme.scaled(36); height: Theme.scaled(36)
                        radius: 999
                        color: pickMouse.containsMouse ? Theme.cardBackgroundHover : "transparent"
                        border.width: 0
                        antialiasing: true
                        scale: pickMouse.pressed ? 0.94 : 1.0
                        
                        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰈊"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(20)
                            color: pickMouse.containsMouse ? Theme.accentColor : "#ffffff"
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        MouseArea { 
                            id: pickMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PowerToolsService.triggerColorPicker()
                        }
                        ToolTip {
                            visible: pickMouse.containsMouse
                            delay: 350; timeout: 3000
                            y: parent.height + Theme.scaled(6)
                            contentItem: Text { text: "Color Picker (hyprpicker to clipboard)"; color: Theme.text; font.pixelSize: Theme.scaled(10.5); font.weight: Font.DemiBold }
                            background: Rectangle { color: Theme.tooltipBackground; border.color: Theme.glassBorder; border.width: 1; radius: Theme.scaled(7); antialiasing: true }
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
                        Rectangle {
                            visible: WidgetSettings.enableScreenTime
                            Layout.fillWidth: true
                            implicitHeight: dashStCol.implicitHeight + Theme.scaled(22)
                            color: Theme.cardBackground
                            radius: Theme.cardRadius
                            border.color: Theme.glassBorder
                            border.width: 1

                            ColumnLayout {
                                id: dashStCol
                                anchors.fill: parent
                                anchors.margins: Theme.scaled(12)
                                spacing: Theme.scaled(8)

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.scaled(7)
                                    Text {
                                        text: "󰔟"
                                        font.family: Theme.iconFont
                                        font.pixelSize: Theme.scaled(15)
                                        color: Theme.accentColor
                                    }
                                    Text {
                                        text: "Screen Time"
                                        color: Theme.text
                                        font.pixelSize: Theme.scaled(12)
                                        font.weight: Font.DemiBold
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: ScreenTimeService.todayFormatted
                                        color: Theme.accentColor
                                        font.pixelSize: Theme.scaled(13)
                                        font.weight: Font.Bold
                                        font.family: "JetBrains Mono"
                                    }
                                    Text {
                                        text: "· " + Math.round(ScreenTimeService.dailyProgress * 100) + "%"
                                        color: Theme.subtext0
                                        font.pixelSize: Theme.scaled(10)
                                        font.family: "JetBrains Mono"
                                    }
                                }

                                SquigglyLine {
                                    Layout.fillWidth: true
                                    implicitHeight: Theme.scaled(10)
                                    progress: Math.max(0, Math.min(1, ScreenTimeService.dailyProgress))
                                    active: root.shown && ScreenTimeService.dailyProgress > 0
                                    activeColor: Theme.accentColor
                                    trackColor: Qt.rgba(1, 1, 1, 0.10)
                                    strokeWidth: Theme.scaled(2.4)
                                    trackWidth: Theme.scaled(2.0)
                                    waveAmplitude: Theme.scaled(1.3)
                                    waveFrequency: 0.22
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.scaled(8)

                                    Repeater {
                                        model: [
                                            { icon: "󰍹", label: "Session", val: ScreenTimeService.sessionFormatted, col: Theme.lavender },
                                            { icon: "󰅐", label: "Uptime",  val: ScreenTimeService.uptimeFormatted,  col: Theme.blue }
                                        ]
                                        Rectangle {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: Theme.scaled(28)
                                            radius: Theme.scaled(9)
                                            color: Qt.rgba(1, 1, 1, 0.05)

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: Theme.scaled(9)
                                                anchors.rightMargin: Theme.scaled(9)
                                                spacing: Theme.scaled(6)
                                                Text {
                                                    text: modelData ? modelData.icon : ""
                                                    font.family: Theme.iconFont
                                                    font.pixelSize: Theme.scaled(12)
                                                    color: modelData ? modelData.col : Theme.accentColor
                                                }
                                                Text {
                                                    text: modelData ? modelData.label : ""
                                                    color: Theme.subtext0
                                                    font.pixelSize: Theme.scaled(10)
                                                }
                                                Item { Layout.fillWidth: true }
                                                Text {
                                                    text: modelData ? modelData.val : ""
                                                    color: Theme.text
                                                    font.pixelSize: Theme.scaled(10.5)
                                                    font.weight: Font.DemiBold
                                                    font.family: "JetBrains Mono"
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // RIGHT COLUMN: Calendar (Top) + Weather (Bottom)
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        visible: !Theme.isSmallScreen || !Theme.isPortrait
                        color: Theme.cardBackground
                        radius: Theme.cardRadius
                        border.color: Theme.glassBorder
                        border.width: 1
                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: Theme.scaled(14)
                            CalendarWidget { Layout.fillWidth: true; Layout.fillHeight: true }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        visible: (!Theme.isSmallScreen || !Theme.isPortrait) && WidgetSettings.enableWeather
                        color: Theme.cardBackground
                        radius: Theme.cardRadius
                        border.color: Theme.glassBorder
                        border.width: 1
                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: Theme.scaled(14)
                            WeatherWidget {
                                Layout.fillWidth: true; Layout.fillHeight: true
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
