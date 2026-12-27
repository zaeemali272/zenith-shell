// bar/Right/Resources.qml
import ".."
import "../.."
import "../../services"
import "../../Settings"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root

    // ================= TELEMETRY PROPERTIES =================
    // Network
    // netMode: 0 = Download (default), 1 = Upload, 2 = Dual (compact)
    property int netMode: 0
    readonly property int downSpeed: ResourceService.netDown
    readonly property int upSpeed: ResourceService.netUp

    readonly property bool wifiConnected: WifiService.currentState === "connected"
    readonly property string wifiSSID: WifiService.currentSsid
    readonly property bool airplaneMode: HardwareService.hasWifi && WifiService.isAirplane
    readonly property bool wiredOnly: !HardwareService.hasWifi && HardwareService.hasEthernet
    readonly property bool wiredUp: wiredOnly && WifiService.ipv4Address !== ""
    readonly property bool online: wifiConnected || wiredUp

    // Hover state: do not expand bar pill on hover; show btop/glances tooltip instead
    readonly property bool anyHovered: pillMouse.containsMouse || netMouse.containsMouse
                                       || (cpuItem.visible && cpuMouse.containsMouse)
                                       || (memItem.visible && memMouse.containsMouse)
                                       || (tempItem.visible && tempMouse.containsMouse)
                                       || stMouse.containsMouse
    property bool tooltipOpen: false
    property bool tooltipHovered: false
    property var lockedTooltipRect: Qt.rect(0, 0, 0, 0)

    onAnyHoveredChanged: {
        if (anyHovered) {
            if (!QuickSettingsService.qsVisible && !DynamicIslandService.active) {
                tooltipHideTimer.stop();
                tooltipShowTimer.restart();
            }
        } else {
            tooltipShowTimer.stop();
            tooltipHideTimer.restart();
        }
    }

    Timer {
        id: tooltipShowTimer
        interval: 90
        repeat: false
        onTriggered: {
            if (root.anyHovered && !QuickSettingsService.qsVisible && !DynamicIslandService.active) {
                tooltipHideTimer.stop();
                MenuService.activeBarTooltip = "resources";
                let rect = outerContainer.mapToItem(null, 0, 0, outerContainer.width, outerContainer.height);
                root.lockedTooltipRect = Qt.rect(rect.x, rect.y, rect.width, rect.height);
                root.tooltipOpen = true;
            }
        }
    }

    Connections {
        target: MenuService
        function onActiveBarTooltipChanged() {
            if (MenuService.activeBarTooltip !== "resources") {
                tooltipShowTimer.stop();
                root.tooltipOpen = false;
            }
        }
    }

    Timer {
        id: tooltipHideTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (!root.anyHovered && !root.tooltipHovered) {
                root.tooltipOpen = false;
                root.lockedTooltipRect = Qt.rect(0, 0, 0, 0);
                if (MenuService.activeBarTooltip === "resources") MenuService.activeBarTooltip = "";
            }
        }
    }

    Connections {
        target: QuickSettingsService
        function onQsVisibleChanged() {
            if (QuickSettingsService.qsVisible) {
                tooltipShowTimer.stop();
                root.tooltipOpen = false;
            }
        }
    }

    Connections {
        target: DynamicIslandService
        function onActiveChanged() {
            if (DynamicIslandService.active) {
                tooltipShowTimer.stop();
                root.tooltipOpen = false;
            }
        }
    }

    readonly property bool showNetwork: WidgetSettings.enableNetwork && HardwareService.hasNetworking
    property bool joinedInCluster: false

    // Alert thresholds: auto-show individual resource alongside netspeed when above limit
    readonly property int cpuAlertThreshold: 80
    readonly property int memAlertThreshold: 70
    readonly property int tempAlertThreshold: 95

    readonly property bool cpuAlert: cpu >= cpuAlertThreshold
    readonly property bool memAlert: mem >= memAlertThreshold
    readonly property bool tempAlert: temp >= tempAlertThreshold

    readonly property bool showCpu: WidgetSettings.enableResources && cpuAlert
    readonly property bool showMem: WidgetSettings.enableResources && memAlert
    readonly property bool showTemp: WidgetSettings.enableResources && tempAlert

    // System Resources
    readonly property int cpu: ResourceService.cpu
    readonly property int mem: ResourceService.mem
    readonly property int temp: ResourceService.temp

    // User toggleable units (toggled via Right-Click)
    property bool ramShowGb: false
    property bool tempShowLoad: false

    function formatSpeed(kb) {
        if (kb <= 0) return "0K";
        if (kb < 1000) return kb + "K";
        if (kb < 1000000) return (kb / 1024).toFixed(1) + "M";
        return (kb / 1048576).toFixed(1) + "G";
    }

    function formatSpeedCompact(kb) {
        if (kb <= 0) return "0K";
        if (kb < 1000) return kb + "K";
        if (kb < 1000000) return (kb / 1024).toFixed(1) + "M";
        return (kb / 1048576).toFixed(1) + "G";
    }

    // High load warning color helpers
    function cpuColor(val) {
        if (val >= 80) return Theme.powerRed;
        if (val >= 60) return Theme.powerYellow;
        return Theme.barIconColor;
    }

    function memColor(val) {
        if (val >= 85) return Theme.powerRed;
        if (val >= 70) return Theme.powerYellow;
        return Theme.barIconColor;
    }

    function tempColor(val) {
        if (val >= 90) return Theme.powerRed;
        if (val >= 75) return Theme.powerYellow;
        return Theme.barIconColor;
    }

    // Launch btop system monitor
    Process {
        id: btopProc
        command: ["kitty", "-e", "btop"]
    }

    function launchBtop() {
        if (btopProc.running) return;
        btopProc.running = true;
    }

    height: Theme.pillHeight
    implicitHeight: Theme.pillHeight
    Layout.preferredHeight: Theme.pillHeight
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: outerContainer.width

    // Outer Glass Container
    Rectangle {
        id: outerContainer
        height: Theme.pillHeight
        implicitHeight: Theme.pillHeight
        width: contentLayout.implicitWidth + (root.joinedInCluster ? 0 : (Theme.barIsSticky ? Theme.scaled(15) : Theme.scaled(20)))
        implicitWidth: width
        topLeftRadius: Theme.barIsSticky ? 0 : height / 2
        topRightRadius: Theme.barIsSticky ? 0 : height / 2
        bottomLeftRadius: Theme.barIsSticky ? Theme.scaled(14) : height / 2
        bottomRightRadius: Theme.barIsSticky ? Theme.scaled(14) : height / 2
        color: root.joinedInCluster ? "transparent" : Theme.pillColor
        border.color: root.joinedInCluster ? "transparent" : Theme.barPillBorderColor
        border.width: root.joinedInCluster ? 0 : Theme.barPillBorderWidth
        antialiasing: true

        Behavior on width {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        // Pill background click handler
        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            z: -1
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    CenterState.focusTool = "Services";
                    CenterState.toggle("Pomodoro");
                } else if (mouse.button === Qt.MiddleButton) {
                    root.launchBtop();
                } else {
                    QuickSettingsService.toggle("main");
                }
            }
        }

        RowLayout {
            id: contentLayout
            anchors.centerIn: parent
            spacing: Theme.scaled(4)

            // ================= NETWORK / NETSPEED =================
            Item {
                id: netItem
                visible: root.showNetwork
                implicitHeight: Theme.scaled(26)
                implicitWidth: netRow.implicitWidth + (root.joinedInCluster ? 0 : Theme.scaled(10))
                Layout.alignment: Qt.AlignVCenter

                scale: netMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.scaled(6)
                    color: netMouse.containsMouse ? Theme.cardBackgroundHover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }

                RowLayout {
                    id: netRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)

                    // Network Icon
                    Text {
                        text: root.airplaneMode ? "󰀞" : (!root.online ? "󰤮" : (root.wiredOnly ? "󰈀" : Theme.wifiIconForTier(ResourceService.netSpeedTier)))
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.barStatusIconSize
                        color: (root.airplaneMode || !root.online) ? Theme.powerRed : Theme.barIconColor
                        Layout.alignment: Qt.AlignVCenter
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }

                    // Network Reading (hidden by default; opt-in via WidgetSettings.showNetSpeedText)
                    Text {
                        visible: WidgetSettings.showNetSpeedText
                        text: {
                            if (root.airplaneMode) return "OFF";
                            if (!root.netOnline) return "DISC";
                            if (root.netMode === 0) return root.formatSpeed(root.downSpeed);
                            if (root.netMode === 1) return root.formatSpeed(root.upSpeed);
                            return root.formatSpeedCompact(root.downSpeed) + " " + root.formatSpeedCompact(root.upSpeed);
                        }
                        font.pixelSize: Theme.barStatusTextSize
                        font.family: "JetBrains Mono"
                        font.weight: Font.DemiBold
                        color: (root.airplaneMode || !root.online)
                               ? Theme.powerRed
                               : ((root.downSpeed < 5 && root.upSpeed < 5) ? Theme.subtext0 : Theme.fontColor)
                        Layout.alignment: Qt.AlignVCenter
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }
                }

                MouseArea {
                    id: netMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) {
                            root.netMode = (root.netMode + 1) % 3;
                        } else if (mouse.button === Qt.MiddleButton) {
                            root.launchBtop();
                        } else {
                            QuickSettingsService.toggle("network");
                        }
                    }
                }
            }

            // Divider: Net | CPU
            Rectangle {
                visible: cpuItem.visible && netItem.visible
                width: 1
                height: Theme.scaled(12)
                color: Theme.glassBorder
                opacity: 0.5
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: Theme.scaled(1)
                Layout.rightMargin: Theme.scaled(1)
            }

            // ================= CPU STATS (Shown on hover or alert >= 80%) =================
            Item {
                id: cpuItem
                visible: root.showCpu
                implicitHeight: Theme.scaled(26)
                implicitWidth: cpuRow.implicitWidth + Theme.scaled(10)
                Layout.alignment: Qt.AlignVCenter

                scale: cpuMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.scaled(6)
                    color: cpuMouse.containsMouse ? Theme.cardBackgroundHover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }

                RowLayout {
                    id: cpuRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)

                    Text {
                        text: Theme.cpuIcon
                        color: root.cpuColor(root.cpu)
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.barStatusIconSize
                        Layout.alignment: Qt.AlignVCenter
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }

                    Text {
                        text: root.cpu + "%"
                        color: root.cpu >= 80 ? Theme.powerRed : (root.cpu >= 60 ? Theme.powerYellow : Theme.fontColor)
                        font.pixelSize: Theme.barStatusTextSize
                        font.family: Theme.fontFamily
                        font.weight: Font.DemiBold
                        Layout.alignment: Qt.AlignVCenter
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }
                }

                MouseArea {
                    id: cpuMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.MiddleButton) {
                            root.launchBtop();
                        } else if (mouse.button === Qt.RightButton) {
                            CenterState.focusTool = "Services";
                            CenterState.toggle("Pomodoro");
                        } else {
                            QuickSettingsService.toggle("powerprofile");
                        }
                    }
                }
            }

            // Divider: (Net or CPU) | RAM
            Rectangle {
                visible: memItem.visible && (cpuItem.visible || netItem.visible)
                width: 1
                height: Theme.scaled(12)
                color: Theme.glassBorder
                opacity: 0.5
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: Theme.scaled(1)
                Layout.rightMargin: Theme.scaled(1)
            }

            // ================= RAM STATS (Shown on hover or alert >= 70%) =================
            Item {
                id: memItem
                visible: root.showMem
                implicitHeight: Theme.scaled(26)
                implicitWidth: memRow.implicitWidth + Theme.scaled(10)
                Layout.alignment: Qt.AlignVCenter

                scale: memMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.scaled(6)
                    color: memMouse.containsMouse ? Theme.cardBackgroundHover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }

                RowLayout {
                    id: memRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)

                    Text {
                        text: Theme.memIcon
                        color: root.memColor(root.mem)
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.barStatusIconSize
                        Layout.alignment: Qt.AlignVCenter
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }

                    Text {
                        text: root.ramShowGb ? (ResourceService.memUsedGb.toFixed(1) + "G") : (root.mem + "%")
                        color: root.mem >= 85 ? Theme.powerRed : (root.mem >= 70 ? Theme.powerYellow : Theme.fontColor)
                        font.pixelSize: Theme.barStatusTextSize
                        font.family: Theme.fontFamily
                        font.weight: Font.DemiBold
                        Layout.alignment: Qt.AlignVCenter
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }
                }

                MouseArea {
                    id: memMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.MiddleButton) {
                            root.launchBtop();
                        } else if (mouse.button === Qt.RightButton) {
                            root.ramShowGb = !root.ramShowGb;
                        } else {
                            QuickSettingsService.toggle("powerprofile");
                        }
                    }
                }
            }

            // Divider: (Net or CPU or RAM) | Temp
            Rectangle {
                visible: tempItem.visible && (memItem.visible || cpuItem.visible || netItem.visible)
                width: 1
                height: Theme.scaled(12)
                color: Theme.glassBorder
                opacity: 0.5
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: Theme.scaled(1)
                Layout.rightMargin: Theme.scaled(1)
            }

            // ================= TEMP STATS (Shown on hover or alert >= 95°C) =================
            Item {
                id: tempItem
                visible: root.showTemp
                implicitHeight: Theme.scaled(26)
                implicitWidth: tempRow.implicitWidth + Theme.scaled(10)
                Layout.alignment: Qt.AlignVCenter

                scale: tempMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.scaled(6)
                    color: tempMouse.containsMouse ? Theme.cardBackgroundHover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }

                RowLayout {
                    id: tempRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)

                    Text {
                        text: Theme.tempIcon
                        color: root.tempColor(root.temp)
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.barStatusIconSize
                        Layout.alignment: Qt.AlignVCenter
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }

                    Text {
                        text: root.tempShowLoad ? (ResourceService.load.toFixed(1) + "L") : (root.temp + "°C")
                        color: root.temp >= 90 ? Theme.powerRed : (root.temp >= 75 ? Theme.powerYellow : Theme.fontColor)
                        font.pixelSize: Theme.barStatusTextSize
                        font.family: Theme.fontFamily
                        font.weight: Font.DemiBold
                        Layout.alignment: Qt.AlignVCenter
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }
                }

                MouseArea {
                    id: tempMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: (mouse) => {
                        root.tooltipOpen = false;
                        if (mouse.button === Qt.MiddleButton) {
                            root.launchBtop();
                        } else if (mouse.button === Qt.RightButton) {
                            root.tempShowLoad = !root.tempShowLoad;
                        } else {
                            QuickSettingsService.toggle("powerprofile");
                        }
                    }
                }
            }

            // Divider before Screen Time
            Rectangle {
                visible: screenTimeItem.visible && (netItem.visible || cpuItem.visible || memItem.visible || tempItem.visible)
                width: 1
                height: Theme.scaled(12)
                color: Theme.glassBorder
                Layout.alignment: Qt.AlignVCenter
            }

            // ================= SCREEN TIME (COMPACT, HOVER ONLY) =================
            Item {
                id: screenTimeItem
                visible: WidgetSettings.enableResources && WidgetSettings.showScreenTimeOnHover && root.anyHovered
                implicitWidth: stBarRow.implicitWidth + Theme.scaled(10)
                height: Theme.pillHeight - Theme.scaled(6)
                Layout.alignment: Qt.AlignVCenter
                scale: stMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: stMouse.containsMouse ? Theme.cardBackgroundHover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                }

                Row {
                    id: stBarRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)

                    Text {
                        text: "󰥔"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(12.5)
                        color: Colors.primary
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: ScreenTimeService.todayFormatted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.scaled(11)
                        font.weight: Font.Medium
                        color: Theme.text
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                MouseArea {
                    id: stMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.tooltipOpen = false;
                        ScreenTimeService.windowOpen = !ScreenTimeService.windowOpen;
                    }
                }
            }
        }
    }

    // --- BTOP / GLANCES TOOLTIP POPUP ---
    Loader {
        id: resourcesTooltipLoader
        active: root.tooltipOpen && !QuickSettingsService.qsVisible && !DynamicIslandService.active

        sourceComponent: PopupWindow {
            id: resTooltipPopup

            visible: true
            color: "transparent"

            function updateHoverState() {
                let isHov = resHoverArea && resHoverArea.containsMouse;
                root.tooltipHovered = isHov;
                if (isHov) {
                    tooltipHideTimer.stop();
                } else {
                    tooltipHideTimer.restart();
                }
            }

            Component.onCompleted: {
                resTooltipPopup.updateHoverState();
                resOpenAnim.restart();
            }
            Component.onDestruction: {
                root.tooltipHovered = false;
            }

            anchor.window: outerContainer.QsWindow.window
            anchor.rect: root.lockedTooltipRect.width > 0
                ? root.lockedTooltipRect
                : outerContainer.mapToItem(null, 0, 0, outerContainer.width, outerContainer.height)
            anchor.edges: Edges.Bottom
            anchor.gravity: Edges.Bottom

            implicitWidth: resContent.item ? resContent.item.implicitWidth : Theme.scaled(220)
            implicitHeight: (resContent.item ? resContent.item.implicitHeight : Theme.scaled(120)) + Theme.scaled(12)

            Shortcut {
                sequences: ["Escape"]
                onActivated: root.tooltipOpen = false
            }

            ParallelAnimation {
                id: resOpenAnim
                NumberAnimation {
                    target: resPopupSurface
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Theme.animNormal
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: resPopTranslate
                    property: "y"
                    from: -8
                    to: 0
                    duration: Theme.animNormal
                    easing.type: Easing.OutCubic
                }
            }

            Item {
                anchors.fill: parent

                Rectangle {
                    id: resPopupSurface
                    y: Theme.scaled(6)
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: resContent.item ? resContent.item.implicitWidth : Theme.scaled(220)
                    height: resContent.item ? resContent.item.implicitHeight : Theme.scaled(120)
                    color: Theme.tooltipBackground
                    border.color: root.tooltipHovered
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.50)
                        : Theme.glassBorder
                    border.width: 1
                    radius: Theme.cardRadius

                    Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

                    transform: Translate { id: resPopTranslate; y: -8 }

                    Loader {
                        id: resContent
                        anchors.fill: parent
                        active: resTooltipPopup.visible
                        source: active ? Qt.resolvedUrl("ResourcesTooltip.qml") : ""
                    }
                }

                // Full-window transparent hover & click overlay
                MouseArea {
                    id: resHoverArea
                    anchors.fill: parent
                    z: 99
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onContainsMouseChanged: resTooltipPopup.updateHoverState()
                    onClicked: (mouse) => {
                        root.tooltipOpen = false;
                        if (mouse.button === Qt.MiddleButton) {
                            root.launchBtop();
                        } else {
                            ResourceService.monitorOpen = true;
                        }
                    }
                }
            }
        }
    }
}
