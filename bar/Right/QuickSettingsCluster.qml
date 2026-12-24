// bar/Right/QuickSettingsCluster.qml
import ".."
import "../.."
import "../../services"
import "../../Settings"
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Item {
    id: root

    height: Theme.pillHeight
    implicitHeight: Theme.pillHeight
    Layout.preferredHeight: Theme.pillHeight
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: outerContainer.implicitWidth
    width: outerContainer.width

    readonly property int batPercent: Math.max(0, Math.min(100, BatteryService.percentage))
    readonly property string batState: BatteryService.status
    readonly property bool acOnline: BatteryService.acOnline
    property bool catDockedOrLanding: false

    readonly property bool wifiConnected: WifiService.currentState === "connected"
    readonly property bool airplaneMode: HardwareService.hasWifi && WifiService.isAirplane
    readonly property bool wiredOnly: !HardwareService.hasWifi && HardwareService.hasEthernet
    readonly property bool wiredUp: wiredOnly && WifiService.ipv4Address !== ""
    readonly property bool netOnline: wifiConnected || wiredUp
    readonly property int netDown: ResourceService.netDown
    readonly property int netUp: ResourceService.netUp

    function formatNetSpeed(kb) {
        if (kb <= 0) return "0K";
        if (kb < 1000) return kb + "K";
        if (kb < 1000000) return (kb / 1024).toFixed(1) + "M";
        return (kb / 1048576).toFixed(1) + "G";
    }

    function wifiSpeedIcon() {
        if (airplaneMode) return "󰀞";
        if (!netOnline) return "󰤮";
        if (wiredOnly) return "󰈀";
        switch (ResourceService.netSpeedTier) {
            case 4: return "󰤨";
            case 3: return "󰤥";
            case 2: return "󰤢";
            default: return "󰤟";
        }
    }
    readonly property color batFillCol: batPercent <= 15 ? "#ef4444" : Qt.rgba(1, 1, 1, 0.22)
    readonly property color batBorderCol: batPercent <= 15 ? "#ef4444" : "#ffffff"

    property bool batteryPopupOpen: false
    property bool batteryPopupHovered: false
    property var lockedBatRect: Qt.rect(0, 0, 0, 0)

    Timer {
        id: batShowTimer
        interval: 90
        repeat: false
        onTriggered: {
            if (batMouse.containsMouse && !QuickSettingsService.qsVisible && !DynamicIslandService.active
                && HardwareService.hasBattery && WidgetSettings.enableBattery) {
                batHideTimer.stop();
                let rect = batSubBtn.mapToItem(null, 0, 0, batSubBtn.width, batSubBtn.height);
                root.lockedBatRect = Qt.rect(rect.x, rect.y, rect.width, rect.height);
                root.batteryPopupOpen = true;
            }
        }
    }

    Timer {
        id: batHideTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (!batMouse.containsMouse && !root.batteryPopupHovered) {
                root.batteryPopupOpen = false;
                root.lockedBatRect = Qt.rect(0, 0, 0, 0);
            }
        }
    }

    Connections {
        target: QuickSettingsService
        function onQsVisibleChanged() {
            if (QuickSettingsService.qsVisible) {
                batShowTimer.stop();
                root.batteryPopupOpen = false;
            }
        }
    }

    Connections {
        target: DynamicIslandService
        function onActiveChanged() {
            if (DynamicIslandService.active) {
                batShowTimer.stop();
                root.batteryPopupOpen = false;
            }
        }
    }

    function batteryIcon(p, state, ac) {
        if (state === "charging" || ac) return "󰚥";
        if (p >= 90) return "";
        if (p >= 65) return "";
        if (p >= 40) return "";
        if (p >= 15) return "";
        return "";
    }

    function batteryColor(p, state, ac) {
        if (state === "charging") return Theme.barIconColor;
        if (p <= 15) return Theme.red;
        return Theme.barIconColor;
    }

    // Outer Glass Container (No line spacers, clean rounded pills layout)
    Rectangle {
        id: outerContainer
        height: Theme.pillHeight
        implicitHeight: Theme.pillHeight
        width: clusterRow.implicitWidth + (Theme.barIsSticky ? Theme.scaled(15) : Theme.scaled(18))
        implicitWidth: width
        radius: Theme.barIsSticky ? 0 : height / 2
        topLeftRadius: Theme.barIsSticky ? 0 : height / 2
        topRightRadius: Theme.barIsSticky ? 0 : height / 2
        bottomLeftRadius: Theme.barIsSticky ? Theme.scaled(14) : height / 2
        bottomRightRadius: Theme.barIsSticky ? 0 : height / 2
        color: Theme.pillColor
        border.color: Theme.barPillBorderColor
        border.width: Theme.barPillBorderWidth
        antialiasing: true

        Behavior on width {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            z: -1
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: QuickSettingsService.toggle("main")
        }

        Timer {
            id: qsHoverOpenTimer
            interval: 240
            repeat: false
            onTriggered: {
                if (BarSettings.hoverOpenMenus && qsClusterHover.hovered && !batMouse.containsMouse && !catMouse.containsMouse
                    && !QuickSettingsService.qsVisible && !DynamicIslandService.active) {
                    QuickSettingsService.hoverOpen("main");
                }
            }
        }

        HoverHandler {
            id: qsClusterHover
            onHoveredChanged: {
                let effectiveHover = hovered && !batMouse.containsMouse && !catMouse.containsMouse;
                QuickSettingsService.barTriggerHovered = effectiveHover;
                if (effectiveHover && BarSettings.hoverOpenMenus && !QuickSettingsService.qsVisible && !DynamicIslandService.active) {
                    qsHoverOpenTimer.restart();
                } else {
                    qsHoverOpenTimer.stop();
                    QuickSettingsService.scheduleHoverCheck();
                }
            }
        }

        RowLayout {
            id: clusterRow
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: Theme.barIsSticky ? Theme.scaled(10) : Theme.scaled(9)
            spacing: Theme.scaled(4)

            // ================= MICROPHONE SUB-WIDGET =================
            Item {
                id: micSubBtn
                height: Theme.scaled(28)
                implicitHeight: Theme.scaled(28)
                implicitWidth: micIcon.implicitWidth + Theme.scaled(6)
                Layout.preferredWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                Layout.alignment: Qt.AlignVCenter
                visible: VolumeService.micActive

                scale: micMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                Text {
                    id: micIcon
                    anchors.centerIn: parent
                    text: VolumeService.micMuted ? "󰍭" : "󰍬"
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.iconSize
                    color: micMouse.containsMouse
                        ? (VolumeService.micMuted ? Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.65) : Qt.rgba(Theme.barIconColor.r, Theme.barIconColor.g, Theme.barIconColor.b, 0.65))
                        : (VolumeService.micMuted ? Theme.red : Theme.barIconColor)
                    Layout.alignment: Qt.AlignVCenter
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }

                    SequentialAnimation on opacity {
                        running: VolumeService.micActive && !VolumeService.micMuted
                        loops: Animation.Infinite
                        NumberAnimation { from: 1.0; to: 0.35; duration: 600; easing.type: Easing.InOutQuad }
                        NumberAnimation { from: 0.35; to: 1.0; duration: 600; easing.type: Easing.InOutQuad }
                    }
                }

                MouseArea {
                    id: micMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton
                    onClicked: VolumeService.toggleMicMute()
                }
            }


            // ================= WIFI + NETSPEED SUB-WIDGET =================
            Item {
                id: wifiSubBtn
                height: Theme.scaled(28)
                implicitHeight: Theme.scaled(28)
                implicitWidth: wifiRow.implicitWidth + Theme.scaled(8)
                Layout.preferredWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                Layout.alignment: Qt.AlignVCenter
                visible: WidgetSettings.enableNetwork && HardwareService.hasNetworking && !HyprlandService.isFullscreen

                scale: wifiMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                RowLayout {
                    id: wifiRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)
                    opacity: wifiMouse.containsMouse ? 0.72 : 1.0
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                    Text {
                        text: root.wifiSpeedIcon()
                        font.family: Theme.iconFont
                        font.pixelSize: (!root.airplaneMode && root.netOnline && !root.wiredOnly)
                            ? Math.max(11, Theme.iconSize - Theme.scaled(2))
                            : Theme.iconSize
                        color: (root.airplaneMode || !root.netOnline) ? Theme.red : Theme.barIconColor
                        Layout.alignment: Qt.AlignVCenter
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }

                    Text {
                        visible: WidgetSettings.showNetSpeedText
                        text: {
                            if (root.airplaneMode) return "OFF";
                            if (!root.netOnline) return "DISC";
                            return root.formatNetSpeed(root.netDown);
                        }
                        font.pixelSize: Theme.scaled(10.5)
                        font.family: "JetBrains Mono"
                        font.weight: Font.DemiBold
                        color: (root.airplaneMode || !root.netOnline)
                            ? Theme.red
                            : ((root.netDown < 5 && root.netUp < 5) ? Theme.subtext0 : Theme.text)
                        Layout.alignment: Qt.AlignVCenter
                    }
                }

                MouseArea {
                    id: wifiMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton
                    onContainsMouseChanged: {
                        if (containsMouse) {
                            qsHoverOpenTimer.stop();
                            QuickSettingsService.barTriggerHovered = false;
                        }
                    }
                    onClicked: QuickSettingsService.toggle("network")
                }
            }

            // ================= BATTERY SUB-WIDGET =================
            Item {
                id: batSubBtn
                height: Theme.scaled(28)
                implicitHeight: Theme.scaled(28)
                implicitWidth: batLayout.implicitWidth + Theme.scaled(8)
                Layout.preferredWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                Layout.alignment: Qt.AlignVCenter
                visible: HardwareService.hasBattery && WidgetSettings.enableBattery
                         && !HyprlandService.isFullscreen

                scale: batMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                RowLayout {
                    id: batLayout
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)
                    opacity: batMouse.containsMouse ? 0.70 : 1.0
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                    // Horizontal Battery Icon
                    Text {
                        text: root.batteryIcon(root.batPercent, root.batState, root.acOnline)
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(18)
                        color: root.batteryColor(root.batPercent, root.batState, root.acOnline)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    // Percentage Text (Only shown when battery goes below 20%)
                    Text {
                        visible: root.batPercent < 20
                        text: (root.batPercent >= 0 ? root.batPercent : 0) + "%"
                        font.pixelSize: Theme.fontSize
                        font.family: Theme.fontFamily
                        font.weight: Font.DemiBold
                        color: root.batteryColor(root.batPercent, root.batState, root.acOnline)
                        Layout.alignment: Qt.AlignVCenter
                    }
                }

                MouseArea {
                    id: batMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onContainsMouseChanged: {
                        if (containsMouse) {
                            if (!QuickSettingsService.qsVisible && !DynamicIslandService.active) {
                                batHideTimer.stop();
                                batShowTimer.restart();
                            }
                        } else {
                            batShowTimer.stop();
                            batHideTimer.restart();
                        }
                    }
                    onClicked: (mouse) => {
                        root.batteryPopupOpen = false;
                        if (mouse.button === Qt.MiddleButton) {
                            QuickSettingsService.toggle("main");
                        } else {
                            QuickSettingsService.toggle("battery");
                        }
                    }
                }
            }

            // ================= CAT WIDGET =================
            Item {
                id: catSubBtn
                visible: BarSettings.showCat && (Theme.barIsVertical || !BarSettings.roamingCat || root.catDockedOrLanding)
                height: Theme.scaled(28)
                implicitHeight: Theme.scaled(28)
                implicitWidth: visible ? Theme.scaled(35) : 0
                Layout.preferredWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                Layout.alignment: Qt.AlignVCenter
                opacity: visible ? 1.0 : 0.0
                Behavior on implicitWidth { NumberAnimation { duration: Theme.animNormal; easing.type: Theme.animEasing } }
                Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Theme.animEasing } }

                scale: catMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                Image {
                    id: catSprite
                    anchors.centerIn: parent
                    source: "../../assets/cat_f" + Math.floor(frameTimer.frameCount % 4) + ".png"
                    width: Theme.scaled(35)
                    height: Theme.scaled(26)
                    fillMode: Image.PreserveAspectFit
                    cache: true // 4 frames cycle constantly; never re-decode
                    sourceSize: Qt.size(Math.round(Theme.scaled(35) * (Screen.devicePixelRatio || 1)),
                                        Math.round(Theme.scaled(26) * (Screen.devicePixelRatio || 1)))
                    opacity: catMouse.containsMouse ? 0.75 : 1.0
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        colorization: 1.0
                        colorizationColor: Theme.catColor
                    }
                }

                Timer {
                    id: frameTimer
                    property int frameCount: 0
                    interval: {
                        switch (PowerProfileService.currentProfile) {
                            case "performance": return 80;
                            case "turbo": return 50;
                            case "powersave": return 220;
                            case "balanced": return 150;
                            default: return 200;
                        }
                    }
                    running: catSubBtn.visible && !HyprlandService.isFullscreen && !LockService.locked
                    repeat: true
                    onTriggered: frameCount++
                }

                MouseArea {
                    id: catMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onContainsMouseChanged: {
                        if (containsMouse) {
                            qsHoverOpenTimer.stop();
                            QuickSettingsService.barTriggerHovered = false;
                        }
                    }
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.LeftButton) {
                            QuickSettingsService.toggle("main");
                        } else if (mouse.button === Qt.RightButton) {
                            QuickSettingsService.toggle("powerprofile");
                        }
                    }
                }
            }
        }
    }

    // Audio Process
    Process {
        id: micMuteExec
        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]
    }

    // --- BATTERY SUMMARY TOOLTIP POPUP ---
    Loader {
        id: batteryTooltipLoader
        active: root.batteryPopupOpen && !QuickSettingsService.qsVisible && !DynamicIslandService.active
                && HardwareService.hasBattery && WidgetSettings.enableBattery

        sourceComponent: PopupWindow {
            id: batTooltipPopup

            visible: true
            color: "transparent"

            function updateHoverState() {
                let isHov = batHoverArea && batHoverArea.containsMouse;
                root.batteryPopupHovered = isHov;
                if (isHov) {
                    batHideTimer.stop();
                } else {
                    batHideTimer.restart();
                }
            }

            Component.onCompleted: {
                batTooltipPopup.updateHoverState();
                batOpenAnim.restart();
            }
            Component.onDestruction: {
                root.batteryPopupHovered = false;
            }

            anchor.window: batSubBtn.QsWindow.window
            anchor.rect: root.lockedBatRect.width > 0
                ? root.lockedBatRect
                : batSubBtn.mapToItem(null, 0, 0, batSubBtn.width, batSubBtn.height)
            anchor.edges: Edges.Bottom
            anchor.gravity: Edges.Bottom

            implicitWidth: batContent.implicitWidth
            implicitHeight: batContent.implicitHeight + Theme.scaled(12)

            Shortcut {
                sequences: ["Escape"]
                onActivated: root.batteryPopupOpen = false
            }

            ParallelAnimation {
                id: batOpenAnim
                NumberAnimation {
                    target: batPopupSurface
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Theme.animNormal
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: batPopTranslate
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
                    id: batPopupSurface
                    y: Theme.scaled(6)
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: batContent.implicitWidth
                    height: batContent.implicitHeight
                    color: Theme.tooltipBackground
                    border.color: root.batteryPopupHovered
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.50)
                        : Theme.glassBorder
                    border.width: 1
                    radius: Theme.cardRadius

                    Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

                    transform: Translate { id: batPopTranslate; y: -8 }

                    BatteryTooltip {
                        id: batContent
                        anchors.fill: parent
                    }
                }

                // Full-window transparent hover detection overlay
                MouseArea {
                    id: batHoverArea
                    anchors.fill: parent
                    z: 99
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onContainsMouseChanged: batTooltipPopup.updateHoverState()
                }
            }
        }
    }
}
