// bar/Right/QuickSettingsCluster.qml
import ".."
import "../.."
import "../../components"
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
    property bool catDocked: false
    property bool joinedInCluster: false
    readonly property color batFillCol: batPercent <= 15 ? "#ef4444" : Qt.rgba(1, 1, 1, 0.22)
    readonly property color batBorderCol: batPercent <= 15 ? "#ef4444" : "#ffffff"

    property bool batteryPopupOpen: false
    property bool batteryPopupHovered: false
    property var lockedBatRect: Qt.rect(0, 0, 0, 0)

    Timer {
        id: batShowTimer
        interval: 180
        repeat: false
        onTriggered: {
            if (batMouse.containsMouse && !QuickSettingsService.qsVisible && !DynamicIslandService.active
                && HardwareService.hasBattery && WidgetSettings.enableBattery) {
                batHideTimer.stop();
                MenuService.activeBarTooltip = "battery";
                let rect = batSubBtn.mapToItem(null, 0, 0, batSubBtn.width, batSubBtn.height);
                root.lockedBatRect = Qt.rect(rect.x, rect.y, rect.width, rect.height);
                root.batteryPopupOpen = true;
            }
        }
    }

    Connections {
        target: MenuService
        function onActiveBarTooltipChanged() {
            if (MenuService.activeBarTooltip !== "battery") {
                batShowTimer.stop();
                root.batteryPopupOpen = false;
            }
        }
    }

    Timer {
        id: batHideTimer
        interval: 420
        repeat: false
        onTriggered: {
            if (!batMouse.containsMouse && !root.batteryPopupHovered) {
                root.batteryPopupOpen = false;
                root.lockedBatRect = Qt.rect(0, 0, 0, 0);
                if (MenuService.activeBarTooltip === "battery") MenuService.activeBarTooltip = "";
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
        if (state === "charging" || ac) return Theme.pluggedIcon;
        return Theme.batteryIcon(p, false);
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
        width: clusterRow.implicitWidth + (root.joinedInCluster ? 0 : (Theme.barIsSticky ? Theme.scaled(15) : Theme.scaled(18)))
        implicitWidth: width
        topLeftRadius: Theme.barIsSticky ? 0 : height / 2
        topRightRadius: Theme.barIsSticky ? 0 : height / 2
        bottomLeftRadius: Theme.barIsSticky ? Theme.scaled(14) : height / 2
        bottomRightRadius: Theme.barIsSticky ? 0 : height / 2
        color: root.joinedInCluster ? "transparent" : Theme.pillColor
        border.color: root.joinedInCluster ? "transparent" : Theme.barPillBorderColor
        border.width: root.joinedInCluster ? 0 : Theme.barPillBorderWidth
        antialiasing: true

        Behavior on width {
            NumberAnimation {
                duration: 280
                easing.type: Easing.InOutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            z: -1
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: QuickSettingsService.toggle("main")
        }

        HoverHandler {
            id: qsClusterHover
            onHoveredChanged: {
                QuickSettingsService.barTriggerHovered = hovered && !batMouse.containsMouse && !catMouse.containsMouse;
            }
        }

        RowLayout {
            id: clusterRow
            anchors.verticalCenter: parent.verticalCenter
            anchors.horizontalCenter: Theme.barIsSticky ? undefined : parent.horizontalCenter
            anchors.left: Theme.barIsSticky ? parent.left : undefined
            anchors.leftMargin: Theme.barIsSticky ? Theme.scaled(10) : 0
            spacing: root.joinedInCluster ? Theme.scaled(8) : Theme.scaled(6)

            // ================= MICROPHONE SUB-WIDGET =================
            Item {
                id: micSubBtn
                height: Theme.scaled(28)
                implicitHeight: Theme.scaled(28)
                implicitWidth: micIcon.implicitWidth + (root.joinedInCluster ? 0 : Theme.scaled(6))
                Layout.preferredWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                Layout.alignment: Qt.AlignVCenter
                visible: VolumeService.micActive

                scale: micMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

                Text {
                    id: micIcon
                    anchors.centerIn: parent
                    text: Theme.micIconFor(VolumeService.micMuted)
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.barStatusIconSize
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


            // ================= BATTERY SUB-WIDGET =================
            Item {
                id: batSubBtn
                height: Theme.scaled(28)
                implicitHeight: Theme.scaled(28)
                implicitWidth: batLayout.implicitWidth + (root.joinedInCluster ? 0 : Theme.scaled(8))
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
                    spacing: root.joinedInCluster ? Theme.scaled(8) : Theme.scaled(6)
                    opacity: batMouse.containsMouse ? 0.70 : 1.0
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                    // Pill-Rounded Battery on battery; solid Plug on AC; blinking Plug when actively charging
                    BatteryGlyph {
                        visible: !root.acOnline && root.batState !== "charging"
                        percentage: root.batPercent
                        charging: false
                        iconColor: root.batteryColor(root.batPercent, root.batState, root.acOnline)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        id: acPlugIcon
                        visible: root.acOnline || root.batState === "charging"
                        text: Theme.pluggedIcon
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(18)
                        color: root.batteryColor(root.batPercent, root.batState, root.acOnline)
                        Layout.alignment: Qt.AlignVCenter

                        SequentialAnimation on opacity {
                            running: acPlugIcon.visible && root.batState === "charging" && !HyprlandService.isFullscreen && !LockService.locked
                            loops: Animation.Infinite
                            NumberAnimation { from: 1.0; to: 0.35; duration: 750; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.35; to: 1.0; duration: 750; easing.type: Easing.InOutSine }
                        }
                        onVisibleChanged: if (!visible || root.batState !== "charging") opacity = 1.0
                    }

                    // Percentage Text (Only shown when battery goes below 20%)
                    Text {
                        visible: root.batPercent < 20
                        text: (root.batPercent >= 0 ? root.batPercent : 0) + "%"
                        font.pixelSize: Theme.barStatusTextSize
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
                readonly property bool catSlotActive: BarSettings.showCat && (Theme.barIsVertical || !BarSettings.roamingCat || root.catDockedOrLanding)
                visible: implicitWidth > 1
                height: Theme.scaled(28)
                implicitHeight: Theme.scaled(28)
                implicitWidth: catSlotActive ? Theme.scaled(26) : 0
                Layout.preferredWidth: implicitWidth
                Layout.preferredHeight: implicitHeight
                Layout.alignment: Qt.AlignVCenter
                opacity: catSlotActive ? 1.0 : 0.0
                Behavior on implicitWidth { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                scale: catMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Theme.animEasing } }

                readonly property bool isOnFire: ResourceService.cpu >= 80 || ResourceService.temp >= 75
                readonly property string catMood: {
                    if (isOnFire) return "hot";
                    if (!GeneralSettings.enableSmartCatMood) return "normal";
                    if (BatteryService.percentage > 0 && BatteryService.percentage <= BatterySettings.low && BatteryService.status !== "charging") return "sleepy";
                    if (MediaPlayerService.isActuallyPlaying) return "vibing";
                    return "normal";
                }

                Canvas {
                    id: dockedFireCanvas
                    visible: catSubBtn.isOnFire && catSprite.visible
                    anchors.centerIn: catSprite
                    width: Theme.scaled(46)
                    height: Theme.scaled(34)
                    property real flicker: 0
                    Timer {
                        interval: 40
                        repeat: true
                        running: dockedFireCanvas.visible && !IdleService.catPausedByIdle
                        onTriggered: dockedFireCanvas.flicker = (dockedFireCanvas.flicker + (Math.PI * 2) * (40 / 420)) % (Math.PI * 2)
                    }
                    onFlickerChanged: if (visible) requestPaint()
                    onPaint: {
                        let ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        let cx = width / 2, cy = height * 0.65;
                        for (let k = 0; k < 4; k++) {
                            let ox = (k - 1.5) * Theme.scaled(6) + Math.sin(flicker + k * 1.3) * Theme.scaled(1.8);
                            let h = Theme.scaled(10 + (k % 2) * 4) + Math.cos(flicker * 1.3 + k) * Theme.scaled(2.5);
                            let g = ctx.createRadialGradient(cx + ox, cy - h * 0.3, 1, cx + ox, cy - h * 0.3, h);
                            g.addColorStop(0.0, "rgba(254, 240, 138, 0.92)");
                            g.addColorStop(0.45, "rgba(251, 146, 60, 0.78)");
                            g.addColorStop(1.0, "rgba(239, 68, 68, 0.0)");
                            ctx.fillStyle = g;
                            ctx.beginPath();
                            ctx.arc(cx + ox, cy - h * 0.3, h, 0, Math.PI * 2);
                            ctx.fill();
                        }
                    }
                }

                Image {
                    id: catSprite
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: 0
                    visible: BarSettings.showCat && (Theme.barIsVertical || !BarSettings.roamingCat || root.catDocked)
                    source: (catSubBtn.catMood === "sleepy")
                        ? "../../assets/cat_f0.png"
                        : ("../../assets/cat_f" + Math.floor(frameTimer.frameCount % 4) + ".png")
                    width: Theme.scaled(38)
                    height: Theme.scaled(28)
                    fillMode: Image.PreserveAspectFit
                    cache: true // 4 frames cycle constantly; never re-decode
                    sourceSize: Qt.size(Math.round(Theme.scaled(38) * (Screen.devicePixelRatio || 1)),
                                        Math.round(Theme.scaled(28) * (Screen.devicePixelRatio || 1)))
                    opacity: catMouse.containsMouse ? 0.75 : 1.0
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        colorization: 1.0
                        colorizationColor: {
                            if (catSubBtn.isOnFire) return "#ff5722";
                            if (catSubBtn.catMood === "vibing") return "#c084fc";
                            if (catSubBtn.catMood === "sleepy") return Theme.subtext0;
                            return Theme.catColor;
                        }
                    }
                }

                CatMoodOverlay {
                    anchors.fill: catSprite
                    visible: catSprite.visible && (catSubBtn.catMood === "vibing" || catSubBtn.catMood === "sleepy")
                    mood: catSubBtn.catMood
                    paused: (catSubBtn.catMood !== "sleepy") && IdleService.catPausedByIdle
                    z: 2
                }

                Timer {
                    id: frameTimer
                    property int frameCount: 0
                    property int idleDecelStep: 0
                    property bool idleSettled: false
                    readonly property int baseInterval: {
                        switch (PowerProfileService.currentProfile) {
                            case "performance": return 80;
                            case "turbo": return 50;
                            case "powersave": return 220;
                            case "balanced": return 150;
                            default: return 200;
                        }
                    }
                    interval: Math.round(baseInterval * Math.pow(1.38, idleDecelStep))
                    running: catSubBtn.visible && !HyprlandService.isFullscreen && !LockService.locked && (catSubBtn.catMood !== "sleepy") && (!IdleService.catPausedByIdle || !idleSettled)
                    repeat: true
                    onTriggered: {
                        frameCount++;
                        if (IdleService.catPausedByIdle) {
                            idleDecelStep = Math.min(5, idleDecelStep + 1);
                            if (idleDecelStep >= 4 && (frameCount % 4) === 0) {
                                idleSettled = true;
                            }
                        } else {
                            idleDecelStep = 0;
                            idleSettled = false;
                        }
                    }
                }

                Connections {
                    target: IdleService
                    function onCatPausedByIdleChanged() {
                        if (!IdleService.catPausedByIdle) {
                            frameTimer.idleDecelStep = 0;
                            frameTimer.idleSettled = false;
                        }
                    }
                }

                MouseArea {
                    id: catMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onContainsMouseChanged: {
                        if (containsMouse) {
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

            implicitWidth: batContent.item ? batContent.item.implicitWidth : Theme.scaled(220)
            implicitHeight: (batContent.item ? batContent.item.implicitHeight : Theme.scaled(120)) + Theme.scaled(12)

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
                    width: batContent.item ? batContent.item.implicitWidth : Theme.scaled(220)
                    height: batContent.item ? batContent.item.implicitHeight : Theme.scaled(120)
                    color: Theme.tooltipBackground
                    border.color: root.batteryPopupHovered
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.50)
                        : Theme.glassBorder
                    border.width: 1
                    radius: Theme.cardRadius

                    Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

                    transform: Translate { id: batPopTranslate; y: -8 }

                    Loader {
                        id: batContent
                        anchors.fill: parent
                        active: batTooltipPopup.visible
                        source: active ? Qt.resolvedUrl("BatteryTooltip.qml") : ""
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
