import ".."
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import "../services"
import "../Settings"
import "../components"
import "./Menu/components"

RowLayout {
    id: root

    property bool mediaPopupOpen: false
    property bool mediaPopupHovered: false
    property real lockedMediaWidth: 0
    property var lockedMediaRect: Qt.rect(0, 0, 0, 0)

    property bool calendarPopupOpen: false
    property bool calendarPopupHovered: false
    property real lockedCalendarWidth: 0
    property var lockedCalendarRect: Qt.rect(0, 0, 0, 0)

    // Dynamic Island live-activity states (OSD & Notification/Call pill)
    property string islandOsdType: ""
    property real islandOsdValue: 0
    readonly property bool islandOsdActive: (islandOsdTimer.running || islandOsdMouse.containsMouse || islandOsdMouse.pressed) && !DynamicIslandService.active

    property var islandNotif: null
    property bool islandNotifIsCall: false
    property var islandAcceptAction: null
    property var islandDeclineAction: null
    readonly property bool islandNotifActive: islandNotif !== null && !DynamicIslandService.active && !islandOsdActive && !islandBatteryActive && !islandDeviceActive

    function _callSourceName(notif) {
        if (!notif) return "";
        return notif.displayAppName || NotificationService.resolveDisplayAppName(notif) || notif.appName || "";
    }

    property string islandBatteryKind: ""
    property string islandBatteryLabel: ""
    property int islandBatteryPct: 0
    readonly property bool islandBatteryActive: islandBatteryTimer.running && !DynamicIslandService.active && !islandOsdActive

    property string islandDeviceKind: "" // "bt" or "wifi"
    property string islandDeviceName: ""
    property string islandDeviceIcon: ""
    property bool islandDeviceConnected: false
    readonly property bool islandDeviceActive: islandDeviceTimer.running && !DynamicIslandService.active && !islandOsdActive && !islandBatteryActive
    readonly property color iosGreen: "#34c759"
    readonly property color iosRed: "#ff3b30"
    readonly property color iosAmber: "#ff9f0a"
    readonly property color islandBatteryColor: {
        if (islandBatteryKind === "charging" || islandBatteryKind === "full" || islandBatteryKind === "conservative") return iosGreen;
        if (islandBatteryKind === "low") return iosRed;
        return iosAmber;
    }

    function _findCallActions(notif) {
        let acc = null, dec = null;
        if (!notif || !notif.actions) return { acc: null, dec: null };
        let len = notif.actions.count !== undefined ? notif.actions.count : (notif.actions.length || 0);
        for (let i = 0; i < len; i++) {
            let a = typeof notif.actions.get === "function" ? notif.actions.get(i) : notif.actions[i];
            if (!a) continue;
            let s = ((a.identifier || "") + " " + (a.text || "")).toLowerCase();
            if (!acc && /\b(accept|answer|join|pick\s*up)\b/.test(s)) acc = a;
            if (!dec && /\b(decline|reject|hang\s*up|ignore|end\s*call)\b/.test(s)) dec = a;
        }
        return { acc: acc, dec: dec };
    }

    function _isCallNotif(notif, actionsPair) {
        if (!notif) return false;
        let app = (notif.appName || "").toLowerCase();
        let text = ((notif.summary || "") + " " + (notif.body || "")).toLowerCase();
        if (/\b(missed|ended|declined|cancelled|canceled|busy|no\s+answer|finished)\b/.test(text)) return false;
        if (actionsPair.acc || actionsPair.dec) return true;
        if (/(incoming\s*(voice|video)?\s*call|is\s+calling|voice\s*call|video\s*call|started\s+a\s+call|ringing)/.test(text)) return true;
        let isChatApp = /(discord|vesktop|equibop|telegram|whatsapp|signal|slack|element|teams|zoom|skype|viber|messenger)/.test(app);
        return isChatApp && /\bcall\b/.test(text);
    }

    Timer {
        id: islandOsdTimer
        interval: 2000
    }

    Timer {
        id: islandBatteryTimer
        interval: 3200
    }

    Timer {
        id: islandDeviceTimer
        interval: 2800
    }

    Connections {
        target: BluetoothService
        function onDeviceConnectionChanged(name, icon, connected) {
            root.islandDeviceKind = "bt";
            root.islandDeviceName = name || "Bluetooth";
            root.islandDeviceIcon = icon || "bluetooth";
            root.islandDeviceConnected = connected;
            islandDeviceTimer.restart();
        }
    }

    Connections {
        target: WifiService
        function onNetworkConnectionChanged(ssid, connected) {
            root.islandDeviceKind = "wifi";
            root.islandDeviceName = ssid || "Wi-Fi";
            root.islandDeviceIcon = "wifi";
            root.islandDeviceConnected = connected;
            islandDeviceTimer.restart();
        }
    }

    Connections {
        target: BatteryService
        function onBatteryIslandEvent(kind, label, pct) {
            root.islandBatteryKind = kind;
            root.islandBatteryLabel = label;
            root.islandBatteryPct = pct;
            islandBatteryTimer.restart();
        }
    }

    Connections {
        target: NotificationService
        function onOsdReceived(type, value) {
            mediaShowTimer.stop();
            calendarShowTimer.stop();
            root.mediaPopupOpen = false;
            root.calendarPopupOpen = false;
            root.islandOsdType = type;
            root.islandOsdValue = value;
            islandOsdTimer.restart();
        }
        function onCallNotificationReceived(notifData) {
            if (!notifData) return;
            mediaShowTimer.stop();
            calendarShowTimer.stop();
            root.mediaPopupOpen = false;
            root.calendarPopupOpen = false;
            let pair = root._findCallActions(notifData);
            root.islandNotif = notifData;
            root.islandNotifIsCall = true;
            root.islandAcceptAction = pair.acc;
            root.islandDeclineAction = pair.dec;
        }
        function onNotificationDismissed(id) {
            if (root.islandNotif && root.islandNotif.id === id) {
                root.islandNotif = null;
                root.islandNotifIsCall = false;
                root.islandAcceptAction = null;
                root.islandDeclineAction = null;
            }
        }
    }

    height: Theme.pillHeight
    implicitHeight: Theme.pillHeight
    Layout.preferredHeight: Theme.pillHeight
    Layout.alignment: Qt.AlignVCenter
    spacing: Theme.pillSpacing

    // --- PRODUCTIVITY / POMODORO COUNTDOWN WIDGET ---
    Rectangle {
        visible: (ProductivityService.running || ProductivityService.isBeeping) && !DynamicIslandService.active
        implicitWidth: timerRow.implicitWidth + Theme.scaled(22)
        width: implicitWidth
        height: Theme.pillHeight
        radius: height / 2
        color: ProductivityService.isBeeping ? Theme.powerRed : (ProductivityService.running ? Theme.accentColor : Theme.surfaceContainerHigh)
        border.color: Theme.glassBorder
        border.width: 1
        Layout.alignment: Qt.AlignVCenter

        scale: timerMouse.pressed ? 0.95 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Theme.animEasing } }
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
        
        SequentialAnimation on opacity {
            running: ProductivityService.isBeeping
            loops: Animation.Infinite
            NumberAnimation { from: 1.0; to: 0.4; duration: 400 }
            NumberAnimation { from: 0.4; to: 1.0; duration: 400 }
        }

        RowLayout {
            id: timerRow
            anchors.centerIn: parent
            spacing: Theme.scaled(6)

            Text {
                text: ProductivityService.isBeeping ? "󰂚" : "󰔛"
                font.family: Theme.iconFont
                font.pixelSize: Theme.iconSize
                color: (ProductivityService.running || ProductivityService.isBeeping) ? Colors.on_primary : Theme.barIconColor
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                id: timerText
                text: {
                    if (ProductivityService.isBeeping) return "DONE";
                    let m = Math.floor(ProductivityService.remaining / 60);
                    let s = ProductivityService.remaining % 60;
                    return m + ":" + s.toString().padStart(2, '0');
                }
                font.weight: Font.DemiBold
                font.family: "JetBrains Mono"
                font.pixelSize: Theme.fontSize
                color: (ProductivityService.running || ProductivityService.isBeeping) ? Colors.on_primary : Theme.text
                Layout.alignment: Qt.AlignVCenter
            }
        }

        MouseArea {
            id: timerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (ProductivityService.isBeeping) {
                    ProductivityService.dismissAlarm();
                } else {
                    CenterState.toggle("Pomodoro");
                }
            }
        }
    }

    // --- MASTERWORK JOINED CENTER PILL / DYNAMIC ISLAND ---
    Rectangle {
        id: centerPill
        clip: true
        topLeftRadius: Theme.barIsSticky ? 0 : (Theme.barIsCombined ? Theme.pillRadius : height / 2)
        topRightRadius: Theme.barIsSticky ? 0 : (Theme.barIsCombined ? Theme.pillRadius : height / 2)
        bottomLeftRadius: Theme.barIsSticky ? Theme.scaled(14) : (Theme.barIsCombined ? Theme.pillRadius : height / 2)
        bottomRightRadius: Theme.barIsSticky ? Theme.scaled(14) : (Theme.barIsCombined ? Theme.pillRadius : height / 2)
        color: (Theme.barIsCombined && (DynamicIslandService.active || root.islandOsdActive || root.islandBatteryActive || root.islandDeviceActive || root.islandNotifActive))
            ? Qt.rgba(Colors.surface_container_lowest.r, Colors.surface_container_lowest.g, Colors.surface_container_lowest.b, 0.96)
            : Theme.pillColor
        border.width: (DynamicIslandService.active || root.islandOsdActive || root.islandBatteryActive || root.islandDeviceActive || (root.islandNotifActive && root.islandNotifIsCall))
            ? 1
            : Theme.barPillBorderWidth
        border.color: {
            if ((Theme.barIsFilled || Theme.barIsCombined) && !DynamicIslandService.active && !root.islandOsdActive && !root.islandBatteryActive && !root.islandDeviceActive && !(root.islandNotifActive && root.islandNotifIsCall)) return "transparent";
            if (DynamicIslandService.active) return Theme.accentColor;
            if (root.islandOsdActive) return Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.50);
            if (root.islandBatteryActive) return Qt.rgba(root.islandBatteryColor.r, root.islandBatteryColor.g, root.islandBatteryColor.b, 0.55);
            if (root.islandDeviceActive) {
                let c = root.islandDeviceConnected ? root.iosGreen : root.iosRed;
                return Qt.rgba(c.r, c.g, c.b, 0.55);
            }
            if (root.islandNotifActive && root.islandNotifIsCall) return Qt.rgba(root.iosGreen.r, root.iosGreen.g, root.iosGreen.b, 0.55);
            return Theme.barPillBorderColor;
        }
        height: Theme.pillHeight
        implicitHeight: Theme.pillHeight
        Layout.preferredHeight: Theme.pillHeight
        Layout.alignment: Qt.AlignVCenter
        width: DynamicIslandService.active
            ? Theme.scaled(480)
            : (root.islandOsdActive
                ? Theme.scaled(260)
                : (root.islandBatteryActive
                    ? Theme.scaled(250)
                    : (root.islandDeviceActive
                        ? Theme.scaled(280)
                        : (root.islandNotifActive
                            ? (root.islandNotifIsCall ? Theme.scaled(410) : Theme.scaled(340))
                            : (centerContent.implicitWidth + Theme.pillPadding + Theme.extraPillPadding)))))
        implicitWidth: width

        transformOrigin: Theme.barIsSticky ? Item.Top : Item.Center
        scale: (DynamicIslandService.active || root.islandOsdActive || root.islandBatteryActive || root.islandDeviceActive || root.islandNotifActive) ? 1.0 : ((mprisMouse.pressed || clockMouse.pressed) ? 0.96 : 1.0)

        Behavior on width { enabled: !DynamicIslandService.suppressBarAnim; NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 180 } }

        // --- DEFAULT CENTER CONTENT (Clock/Media/Weather) ---
        RowLayout {
            id: centerContent
            anchors.centerIn: parent
            spacing: Theme.pillGap
            opacity: (DynamicIslandService.active || root.islandOsdActive || root.islandBatteryActive || root.islandDeviceActive || root.islandNotifActive) ? 0.0 : 1.0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }

            // --- MEDIA / WEATHER SECTION ---
            RowLayout {
                id: mediaWeatherSection
                spacing: Theme.pillGap
                visible: WidgetSettings.enableMedia && !Theme.isSmallScreen
                readonly property bool showMedia: !!(MediaPlayerService.trackedPlayer && MediaPlayerService.isActuallyPlaying)

                Item {
                    id: mediaWeatherSwapper
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: mediaWeatherSection.showMedia ? mediaSection.implicitWidth : weatherSection.implicitWidth
                    implicitHeight: Math.max(mediaSection.implicitHeight, weatherSection.implicitHeight)

                    // Active Playing Media Section
                    RowLayout {
                        id: mediaSection
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.scaled(6)
                        opacity: mediaWeatherSection.showMedia ? 1.0 : 0.0
                        scale: mediaWeatherSection.showMedia ? 1.0 : 0.92
                        visible: opacity > 0.01
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                        // Live 4-bar reactive audio equalizer
                        Row {
                            id: eqBars
                            spacing: Theme.scaled(2.5)
                            height: Theme.scaled(14)
                            Layout.alignment: Qt.AlignVCenter

                            Repeater {
                                model: [
                                    { minH: 4, maxH: 12, dur: 260, pause: 40 },
                                    { minH: 3, maxH: 14, dur: 320, pause: 0 },
                                    { minH: 5, maxH: 11, dur: 220, pause: 70 },
                                    { minH: 3, maxH: 13, dur: 290, pause: 20 }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    width: Theme.scaled(2.8)
                                    height: Theme.scaled(modelData.minH)
                                    radius: width / 2
                                    color: mprisMouse.containsMouse 
                                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.65) 
                                        : Theme.accentColor
                                    anchors.bottom: parent.bottom
                                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                                    Behavior on height {
                                        enabled: !MediaPlayerService.isActuallyPlaying
                                        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                                    }

                                    SequentialAnimation on height {
                                        loops: Animation.Infinite
                                        running: eqBars.visible && MediaPlayerService.isActuallyPlaying
                                        PauseAnimation { duration: modelData.pause }
                                        NumberAnimation {
                                            from: Theme.scaled(modelData.minH)
                                            to: Theme.scaled(modelData.maxH)
                                            duration: modelData.dur
                                            easing.type: Easing.InOutSine
                                        }
                                        NumberAnimation {
                                            from: Theme.scaled(modelData.maxH)
                                            to: Theme.scaled(modelData.minH)
                                            duration: modelData.dur
                                            easing.type: Easing.InOutSine
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            text: {
                                let p = MediaPlayerService.trackedPlayer;
                                if (!p) return "";
                                let title = MediaPlayerService.formatMediaTitle(String(p.trackTitle || p.identity || "Unknown"), p.identity);
                                let artist = String(p.trackArtist || "");
                                let full = (artist && artist !== "" && artist !== "undefined") ? title + " • " + artist : title;
                                let limit = Theme.isSmallScreen ? 18 : (MediaSettings.truncateTrackTitle ? MediaSettings.maxTrackTitleLength : 120);
                                return MediaPlayerService.formatMediaMetadata(full, limit, 5);
                            }
                            color: mprisMouse.containsMouse 
                                ? Qt.rgba(Theme.barIconColor.r, Theme.barIconColor.g, Theme.barIconColor.b, 0.65) 
                                : Theme.barIconColor
                            font.pixelSize: Theme.fontSize
                            font.family: Theme.fontFamily
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            Layout.alignment: Qt.AlignVCenter
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                    }

                    // Weather Section (Displayed when media is idle/paused)
                    RowLayout {
                        id: weatherSection
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.scaled(6)
                        opacity: !mediaWeatherSection.showMedia ? 1.0 : 0.0
                        scale: !mediaWeatherSection.showMedia ? 1.0 : 0.92
                        visible: opacity > 0.01
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                        WeatherIcon {
                            weatherCode: WeatherService.weatherCode
                            iconStyle: Theme.iconStyle
                            active: !LockService.locked && !mediaWeatherSection.showMedia && !HyprlandService.isFullscreen && !PowerProfileService.isPowerSaver
                            color: mprisMouse.containsMouse 
                                ? Qt.rgba(Theme.barIconColor.r, Theme.barIconColor.g, Theme.barIconColor.b, 0.65) 
                                : Theme.barIconColor
                            Layout.alignment: Qt.AlignVCenter
                            Layout.topMargin: -1
                        }

                        Text {
                            text: WeatherService.tempC + "°C"
                            color: mprisMouse.containsMouse ? Theme.subtext1 : Theme.text
                            font.pixelSize: Theme.fontSize
                            font.family: Theme.fontFamily
                            font.weight: Font.DemiBold
                            Layout.alignment: Qt.AlignVCenter
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }

                        Text {
                            text: WeatherService.weatherDesc
                            color: mprisMouse.containsMouse ? Theme.subtext2 : Theme.subtext0
                            font.pixelSize: Theme.scaled(11)
                            font.family: Theme.fontFamily
                            visible: text !== "" && !Theme.isSmallScreen
                            Layout.alignment: Qt.AlignVCenter
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                    }
                }

                // Elegant Vertical Glass Separator
                Rectangle {
                    id: sectionSeparator
                    width: 1
                    implicitWidth: 1
                    height: Theme.scaled(14)
                    Layout.alignment: Qt.AlignVCenter
                    Layout.leftMargin: Theme.scaled(2)
                    Layout.rightMargin: Theme.scaled(2)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(255, 255, 255, 0.0) }
                        GradientStop { position: 0.5; color: Qt.rgba(255, 255, 255, 0.35) }
                        GradientStop { position: 1.0; color: Qt.rgba(255, 255, 255, 0.0) }
                    }
                }
            }

            // --- CLOCK SECTION ---
            RowLayout {
                id: clockSection
                spacing: Theme.scaled(6)
                Layout.alignment: Qt.AlignVCenter

                Text {
                    visible: ClockSettings.showDate
                    color: clockMouse.containsMouse ? Theme.subtext0 : Theme.fontColor
                    font.pixelSize: Theme.fontSize
                    font.family: Theme.fontFamily
                    font.weight: Font.Medium
                    Layout.alignment: Qt.AlignVCenter
                    text: Qt.formatDateTime(systemClock.date, ClockSettings.dateFormat)
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }

                AnalogClockIcon {
                    visible: ClockSettings.showClock
                    time: systemClock.date
                    iconStyle: Theme.iconStyle
                    color: clockMouse.containsMouse 
                        ? Qt.rgba(Theme.barIconColor.r, Theme.barIconColor.g, Theme.barIconColor.b, 0.65) 
                        : Theme.barIconColor
                    Layout.alignment: Qt.AlignVCenter
                    Layout.topMargin: -1
                }

                Text {
                    visible: ClockSettings.showClock
                    color: clockMouse.containsMouse ? Theme.subtext0 : Theme.fontColor
                    font.pixelSize: Theme.fontSize
                    font.family: Theme.fontFamily
                    font.weight: Font.DemiBold
                    Layout.alignment: Qt.AlignVCenter
                    text: {
                        let timeFmt = ClockSettings.use24Hour ? ClockSettings.timeFormat24h : ClockSettings.timeFormat12h;
                        return Qt.formatDateTime(systemClock.date, timeFmt);
                    }
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }
            }
        }

        // --- DYNAMIC ISLAND SEARCH BAR CONTENT ---
        RowLayout {
            id: dynamicIslandSearchContent
            anchors.fill: parent
            anchors.leftMargin: Theme.scaled(10)
            anchors.rightMargin: Theme.scaled(10)
            spacing: Theme.scaled(8)
            opacity: DynamicIslandService.active ? 1.0 : 0.0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }

            // Mode Selector Buttons
            RowLayout {
                spacing: Theme.scaled(4)
                Layout.alignment: Qt.AlignVCenter

                // Launcher / Apps Tab
                Rectangle {
                    width: Theme.scaled(28)
                    height: Theme.scaled(22)
                    radius: Theme.scaled(6)
                    color: DynamicIslandService.activeMode === "launcher" ? Theme.accentColor : (appTabMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent")
                    
                    Text {
                        anchors.centerIn: parent
                        text: "󰀻"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(13)
                        color: DynamicIslandService.activeMode === "launcher" ? Colors.on_primary : Theme.barIconColor
                    }

                    MouseArea {
                        id: appTabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            DynamicIslandService.setMode("launcher");
                            searchInput.forceActiveFocus();
                        }
                    }
                }

                // Clipboard Tab
                Rectangle {
                    width: Theme.scaled(28)
                    height: Theme.scaled(22)
                    radius: Theme.scaled(6)
                    color: DynamicIslandService.activeMode === "clipboard" ? Theme.accentColor : (clipTabMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent")
                    
                    Text {
                        anchors.centerIn: parent
                        text: "󰅍"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(13)
                        color: DynamicIslandService.activeMode === "clipboard" ? Colors.on_primary : Theme.barIconColor
                    }

                    MouseArea {
                        id: clipTabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            DynamicIslandService.setMode("clipboard");
                            searchInput.forceActiveFocus();
                        }
                    }
                }

                // Emoji Tab
                Rectangle {
                    width: Theme.scaled(28)
                    height: Theme.scaled(22)
                    radius: Theme.scaled(6)
                    color: DynamicIslandService.activeMode === "emoji" ? Theme.accentColor : (emojiTabMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent")
                    
                    Text {
                        anchors.centerIn: parent
                        text: "󰞅"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(13)
                        color: DynamicIslandService.activeMode === "emoji" ? Colors.on_primary : Theme.barIconColor
                    }

                    MouseArea {
                        id: emojiTabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            DynamicIslandService.setMode("emoji");
                            searchInput.forceActiveFocus();
                        }
                    }
                }
            }

            // Vertical Glass Separator
            Rectangle {
                width: 1
                height: Theme.scaled(14)
                color: Theme.glassBorder
                Layout.alignment: Qt.AlignVCenter
            }

            // Search Input Container
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Timer {
                    id: searchDebounce
                    interval: 15
                    repeat: false
                    onTriggered: {
                        DynamicIslandService.query = searchInput.text;
                        DynamicIslandService.rebuildFiltered();
                    }
                }

                TextInput {
                    id: searchInput
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    font.pixelSize: Theme.fontSize
                    color: Theme.text
                    selectByMouse: true
                    focus: DynamicIslandService.active

                    Connections {
                        target: DynamicIslandService
                        function onActiveChanged() {
                            if (DynamicIslandService.active) {
                                searchDebounce.stop();
                                searchInput.text = DynamicIslandService.query;
                                Qt.callLater(() => searchInput.forceActiveFocus());
                            } else {
                                searchDebounce.stop();
                                searchInput.text = "";
                            }
                        }
                        function onActiveModeChanged() {
                            if (DynamicIslandService.active) {
                                searchDebounce.stop();
                                searchInput.text = "";
                                Qt.callLater(() => searchInput.forceActiveFocus());
                            }
                        }
                    }

                    onTextChanged: {
                        if (!DynamicIslandService.active) return;
                        if (text === "") {
                            searchDebounce.stop();
                            DynamicIslandService.query = "";
                            DynamicIslandService.rebuildFiltered();
                        } else {
                            searchDebounce.restart();
                        }
                    }

                    Keys.onEscapePressed: DynamicIslandService.close()

                    Keys.onTabPressed: (event) => {
                        DynamicIslandService.cycleMode();
                        event.accepted = true;
                    }

                    Keys.onLeftPressed: (event) => {
                        if (DynamicIslandService.activeMode === "emoji") {
                            let maxIdx = DynamicIslandService.displayedEmojis.length - 1;
                            if (maxIdx >= 0) {
                                DynamicIslandService.selectedIndex = Math.max(0, DynamicIslandService.selectedIndex - 1);
                                event.accepted = true;
                            }
                        } else if (DynamicIslandService.activeMode === "clipboard") {
                            if (DynamicIslandService.deleteFocused) {
                                DynamicIslandService.deleteFocused = false;
                                event.accepted = true;
                            }
                        }
                    }

                    Keys.onRightPressed: (event) => {
                        if (DynamicIslandService.activeMode === "emoji") {
                            let maxIdx = DynamicIslandService.displayedEmojis.length - 1;
                            if (maxIdx >= 0) {
                                DynamicIslandService.selectedIndex = Math.min(maxIdx, DynamicIslandService.selectedIndex + 1);
                                event.accepted = true;
                            }
                        } else if (DynamicIslandService.activeMode === "clipboard") {
                            if (!DynamicIslandService.deleteFocused && DynamicIslandService.displayedClips.length > 0) {
                                DynamicIslandService.deleteFocused = true;
                                event.accepted = true;
                            }
                        }
                    }

                    Keys.onDownPressed: (event) => {
                        DynamicIslandService.deleteFocused = false;
                        let maxIdx = 0;
                        if (DynamicIslandService.activeMode === "launcher") {
                            maxIdx = DynamicIslandService.displayedApps.length - 1;
                            if (maxIdx >= 0) DynamicIslandService.selectedIndex = Math.min(maxIdx, DynamicIslandService.selectedIndex + 1);
                        } else if (DynamicIslandService.activeMode === "clipboard") {
                            maxIdx = DynamicIslandService.displayedClips.length - 1;
                            if (maxIdx >= 0) DynamicIslandService.selectedIndex = Math.min(maxIdx, DynamicIslandService.selectedIndex + 1);
                        } else if (DynamicIslandService.activeMode === "emoji") {
                            maxIdx = DynamicIslandService.displayedEmojis.length - 1;
                            if (maxIdx >= 0) DynamicIslandService.selectedIndex = Math.min(maxIdx, DynamicIslandService.selectedIndex + 12);
                        }
                        if (event) event.accepted = true;
                    }

                    Keys.onUpPressed: (event) => {
                        DynamicIslandService.deleteFocused = false;
                        let maxIdx = 0;
                        if (DynamicIslandService.activeMode === "launcher") {
                            maxIdx = DynamicIslandService.displayedApps.length - 1;
                            if (maxIdx >= 0) DynamicIslandService.selectedIndex = Math.max(0, DynamicIslandService.selectedIndex - 1);
                        } else if (DynamicIslandService.activeMode === "clipboard") {
                            maxIdx = DynamicIslandService.displayedClips.length - 1;
                            if (maxIdx >= 0) DynamicIslandService.selectedIndex = Math.max(0, DynamicIslandService.selectedIndex - 1);
                        } else if (DynamicIslandService.activeMode === "emoji") {
                            maxIdx = DynamicIslandService.displayedEmojis.length - 1;
                            if (maxIdx >= 0) DynamicIslandService.selectedIndex = Math.max(0, DynamicIslandService.selectedIndex - 12);
                        }
                        if (event) event.accepted = true;
                    }

                    Keys.onDeletePressed: (event) => {
                        if (DynamicIslandService.activeMode === "clipboard") {
                            let idx = DynamicIslandService.selectedIndex;
                            if (idx >= 0 && idx < DynamicIslandService.displayedClips.length) {
                                DynamicIslandService.deleteClipItem(DynamicIslandService.displayedClips[idx]);
                                DynamicIslandService.deleteFocused = false;
                                if (event) event.accepted = true;
                            }
                        }
                    }

                    Keys.onReturnPressed: (event) => handleEnter(event)
                    Keys.onEnterPressed: (event) => handleEnter(event)

                    function handleEnter(event) {
                        if (searchDebounce.running) {
                            searchDebounce.stop();
                            DynamicIslandService.query = searchInput.text;
                            DynamicIslandService.rebuildFiltered();
                        }

                        let isShift = event && (event.modifiers & Qt.ShiftModifier);
                        if (isShift && DynamicIslandService.activeMode === "launcher") {
                            DynamicIslandService.runInTerminal(searchInput.text || DynamicIslandService.query);
                            DynamicIslandService.close();
                            if (event) event.accepted = true;
                            return;
                        }

                        let idx = DynamicIslandService.selectedIndex;
                        if (DynamicIslandService.activeMode === "launcher") {
                            if (idx >= 0 && idx < DynamicIslandService.displayedApps.length) {
                                DynamicIslandService.launchApp(DynamicIslandService.displayedApps[idx]);
                            } else {
                                let cmd = (searchInput.text || DynamicIslandService.query).trim();
                                if (cmd !== "") {
                                    DynamicIslandService.runInTerminal(cmd);
                                }
                                DynamicIslandService.close();
                            }
                        } else if (DynamicIslandService.activeMode === "clipboard") {
                            if (idx >= 0 && idx < DynamicIslandService.displayedClips.length) {
                                if (DynamicIslandService.deleteFocused) {
                                    DynamicIslandService.deleteClipItem(DynamicIslandService.displayedClips[idx]);
                                    DynamicIslandService.deleteFocused = false;
                                } else {
                                    DynamicIslandService.copyClipItem(DynamicIslandService.displayedClips[idx]);
                                }
                            }
                        } else if (DynamicIslandService.activeMode === "emoji") {
                            if (idx >= 0 && idx < DynamicIslandService.displayedEmojis.length) {
                                DynamicIslandService.copyEmoji(DynamicIslandService.displayedEmojis[idx].emoji);
                            }
                        }
                        if (event) event.accepted = true;
                    }

                    Text {
                        text: {
                            if (DynamicIslandService.activeMode === "launcher") return "Search apps or calc (e.g. 6 + 6)...";
                            if (DynamicIslandService.activeMode === "clipboard") return "Search clipboard history...";
                            if (DynamicIslandService.activeMode === "emoji") return "Search emojis...";
                            return "Search...";
                        }
                        color: Theme.subtext0
                        font.pixelSize: Theme.fontSize
                        visible: searchInput.text.length === 0
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // Close Button
            Text {
                text: "󰅖"
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(13)
                color: closeMouse.containsMouse ? Theme.powerRed : Theme.barIconColor
                Layout.alignment: Qt.AlignVCenter

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    anchors.margins: -Theme.scaled(4)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: DynamicIslandService.close()
                }
            }
        }

        // --- DYNAMIC ISLAND OSD CONTENT ---
        RowLayout {
            id: dynamicIslandOsdContent
            anchors.fill: parent
            anchors.leftMargin: Theme.scaled(8)
            anchors.rightMargin: Theme.scaled(10)
            spacing: Theme.scaled(8)
            opacity: root.islandOsdActive ? 1.0 : 0.0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

            readonly property bool isMutedOrZero: root.islandOsdValue <= 0
            readonly property bool isBoosted: root.islandOsdType === "volume" && root.islandOsdValue > 1.0
            readonly property color osdAccent: isMutedOrZero ? Theme.powerRed : (isBoosted ? Theme.amber : Theme.accentColor)

            // Themed icon
            Text {
                Layout.alignment: Qt.AlignVCenter
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(16)
                color: dynamicIslandOsdContent.osdAccent
                text: {
                    if (root.islandOsdType === "brightness") {
                        if (root.islandOsdValue <= 0.33) return "󰃞";
                        if (root.islandOsdValue <= 0.66) return "󰃟";
                        return "󰃠";
                    }
                    if (root.islandOsdType === "volume") {
                        if (root.islandOsdValue <= 0) return "󰝟";
                        if (root.islandOsdValue <= 0.33) return "󰕿";
                        if (root.islandOsdValue <= 0.66) return "󰖀";
                        return "󰕾";
                    }
                    if (root.islandOsdType === "mic") {
                        return root.islandOsdValue <= 0 ? "󰍭" : "󰍬";
                    }
                    return "󰋽";
                }
            }

            Rectangle {
                id: islandOsdTrack
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                height: Theme.scaled(20)
                color: "transparent"

                function setFromX(mouseX) {
                    let clamped = Math.max(0, Math.min(1.0, mouseX / Math.max(1, width)));
                    let val = clamped;
                    if (root.islandOsdType === "volume") {
                        val = clamped <= 0.75 ? (clamped / 0.75) * 1.0 : 1.0 + ((clamped - 0.75) / 0.25) * 0.5;
                    }
                    root.islandOsdValue = val;
                    NotificationService.updateOSDValue(root.islandOsdType, val);
                    islandOsdTimer.restart();
                }

                readonly property real visualPos: {
                    if (root.islandOsdType === "volume") {
                        if (root.islandOsdValue <= 1.0) return (root.islandOsdValue / 1.0) * 0.75;
                        return 0.75 + Math.min(0.25, ((root.islandOsdValue - 1.0) / 0.5) * 0.25);
                    }
                    return Math.max(0, Math.min(1.0, root.islandOsdValue));
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: Theme.scaled(8)
                    radius: height / 2
                    color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.12)
                    clip: true

                    Rectangle {
                        id: osdFillBar
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: Math.max(0, Math.min(parent.width, islandOsdTrack.visualPos * parent.width))
                        radius: parent.radius
                        color: dynamicIslandOsdContent.osdAccent
                        Behavior on width { enabled: !islandOsdMouse.pressed; SmoothedAnimation { velocity: 2200; duration: -1 } }
                        Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    }
                }

                MouseArea {
                    id: islandOsdMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: islandOsdTimer.stop()
                    onExited: islandOsdTimer.restart()
                    onPressed: (mouse) => islandOsdTrack.setFromX(mouse.x)
                    onPositionChanged: (mouse) => { if (pressed) islandOsdTrack.setFromX(mouse.x); }
                    onWheel: (wheel) => {
                        let step = wheel.angleDelta.y > 0 ? 0.03 : -0.03;
                        let next = Math.max(0, Math.min(root.islandOsdType === "volume" ? 1.5 : 1.0, root.islandOsdValue + step));
                        root.islandOsdValue = next;
                        NotificationService.updateOSDValue(root.islandOsdType, next);
                        islandOsdTimer.restart();
                    }
                }
            }

            Text {
                text: (root.islandOsdType === "mic" && root.islandOsdValue <= 0) ? "MUTE" : (Math.round(root.islandOsdValue * 100) + "%")
                color: dynamicIslandOsdContent.osdAccent
                font.family: "JetBrains Mono"
                font.weight: Font.DemiBold
                font.pixelSize: Theme.scaled(11)
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: Theme.scaled(36)
                horizontalAlignment: Text.AlignRight
            }
        }

        // --- DYNAMIC ISLAND BATTERY CONTENT (macOS / iOS style) ---
        RowLayout {
            id: dynamicIslandBatteryContent
            anchors.fill: parent
            anchors.leftMargin: Theme.scaled(12)
            anchors.rightMargin: Theme.scaled(12)
            spacing: Theme.scaled(8)
            opacity: root.islandBatteryActive ? 1.0 : 0.0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }

            Text {
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(15)
                color: root.islandBatteryColor
                Layout.alignment: Qt.AlignVCenter
                text: {
                    if (root.islandBatteryKind === "charging") return "󰂄";
                    if (root.islandBatteryKind === "full" || root.islandBatteryKind === "conservative") return "󰁹";
                    if (root.islandBatteryKind === "low") return "󰂃";
                    return "󰁿";
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.scaled(12)
                font.weight: Font.DemiBold
                color: "#ffffff"
                text: root.islandBatteryLabel
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                font.family: "JetBrains Mono"
                font.pixelSize: Theme.scaled(11)
                font.weight: Font.DemiBold
                color: root.islandBatteryColor
                text: root.islandBatteryPct + "%"
            }
        }

        // --- DYNAMIC ISLAND DEVICE / NETWORK CONNECTIVITY CONTENT ---
        RowLayout {
            id: dynamicIslandDeviceContent
            anchors.fill: parent
            anchors.leftMargin: Theme.scaled(12)
            anchors.rightMargin: Theme.scaled(12)
            spacing: Theme.scaled(8)
            opacity: root.islandDeviceActive ? 1.0 : 0.0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }

            Text {
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(15)
                color: root.islandDeviceConnected ? root.iosGreen : root.iosRed
                Layout.alignment: Qt.AlignVCenter
                text: {
                    if (root.islandDeviceKind === "wifi") return root.islandDeviceConnected ? "󰤨" : "󰤮";
                    let ic = (root.islandDeviceIcon || "").toLowerCase();
                    if (ic.includes("headset") || ic.includes("headphone") || ic.includes("earbud") || ic.includes("audio")) return "󰋋";
                    if (ic.includes("mouse")) return "󰍽";
                    if (ic.includes("keyboard")) return "󰌌";
                    return root.islandDeviceConnected ? "󰂱" : "󰂲";
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.scaled(12)
                font.weight: Font.DemiBold
                color: "#ffffff"
                text: root.islandDeviceName
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                font.family: Theme.fontFamily
                font.pixelSize: Theme.scaled(10.5)
                font.weight: Font.DemiBold
                color: root.islandDeviceConnected ? root.iosGreen : root.iosRed
                text: root.islandDeviceConnected ? "Connected" : "Disconnected"
            }
        }

        // --- DYNAMIC ISLAND NOTIFICATION / CALL CONTENT ---
        RowLayout {
            id: dynamicIslandNotifContent
            anchors.fill: parent
            anchors.leftMargin: Theme.scaled(12)
            anchors.rightMargin: Theme.scaled(10)
            spacing: Theme.scaled(8)
            opacity: (root.islandNotifActive && !root.islandBatteryActive) ? 1.0 : 0.0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }

            Text {
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(14)
                color: root.islandNotifIsCall ? root.iosGreen : "#ffffff"
                Layout.alignment: Qt.AlignVCenter
                text: root.islandNotifIsCall ? "󰏲" : "󰂚"
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.scaled(12)
                font.weight: Font.DemiBold
                color: "#ffffff"
                text: {
                    if (!root.islandNotif) return "";
                    let src = root._callSourceName(root.islandNotif);
                    let sum = root.islandNotif.summary || "";
                    return (src && sum && sum.toLowerCase() !== src.toLowerCase()) ? (src + " • " + sum) : (sum || src);
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.islandNotif) {
                            NotificationService.invokeDefault(root.islandNotif.id, root.islandNotif);
                        }
                        root.islandNotif = null;
                    }
                }
            }

            // Inline Call Accept / Decline buttons inside Dynamic Island (iOS green/red pills)
            Rectangle {
                visible: root.islandNotifIsCall
                height: Theme.scaled(22)
                implicitWidth: Theme.scaled(28)
                radius: height / 2
                color: islandAcceptMouse.containsMouse ? Qt.rgba(0.20, 0.78, 0.35, 0.95) : root.iosGreen
                Layout.alignment: Qt.AlignVCenter

                Text {
                    anchors.centerIn: parent
                    text: "󰏲"
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(12)
                    color: "#ffffff"
                }

                MouseArea {
                    id: islandAcceptMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.islandNotif) {
                            let acceptedNotif = root.islandNotif;
                            if (root.islandAcceptAction) {
                                NotificationService.invokeAction(acceptedNotif.id, root.islandAcceptAction.identifier, acceptedNotif);
                            } else {
                                NotificationService.invokeDefault(acceptedNotif.id, acceptedNotif);
                            }
                        }
                        root.islandNotif = null;
                    }
                }
            }

            Rectangle {
                visible: root.islandNotifIsCall
                height: Theme.scaled(22)
                implicitWidth: Theme.scaled(28)
                radius: height / 2
                color: islandDeclineMouse.containsMouse ? Qt.rgba(1.0, 0.23, 0.19, 0.95) : root.iosRed
                Layout.alignment: Qt.AlignVCenter

                Text {
                    anchors.centerIn: parent
                    text: "󰏳"
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(12)
                    color: "#ffffff"
                }

                MouseArea {
                    id: islandDeclineMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.islandNotif) {
                            if (root.islandDeclineAction) {
                                NotificationService.invokeAction(root.islandNotif.id, root.islandDeclineAction.identifier, root.islandNotif);
                            } else {
                                NotificationService.dismissNotification(root.islandNotif.id);
                            }
                        }
                        root.islandNotif = null;
                    }
                }
            }
        }

        // Interactive rounded squiggly-snake media progress bar (hover-only larger handle, hidden when paused)
        Item {
            id: mediaProgressTrack
            z: 10
            readonly property var player: MediaPlayerService.trackedPlayer
            readonly property real trackLen: (player && player.length > 0) ? Number(player.length) : 0
            readonly property real trackPos: MediaPlayerService.currentPos > 0 ? MediaPlayerService.currentPos : ((player && player.position > 0) ? Number(player.position) : 0)
            readonly property real progress: trackLen > 0 ? Math.max(0.02, Math.min(1.0, trackPos / trackLen)) : 0
            readonly property bool isPlaying: MediaPlayerService.isActuallyPlaying

            readonly property bool shouldShow: WidgetSettings.enableMedia && !Theme.isSmallScreen && isPlaying && player !== null && trackLen > 0 && !DynamicIslandService.active && !root.islandOsdActive && !root.islandBatteryActive && !root.islandDeviceActive && !root.islandNotifActive
            opacity: shouldShow ? 1.0 : 0.0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Theme.scaled(16)
            anchors.rightMargin: Theme.scaled(16)
            height: Theme.scaled(10)

            function seekAt(mx) {
                if (!player || trackLen <= 0 || width <= 0) return;
                let ratio = Math.max(0, Math.min(1, mx / width));
                let target = trackLen * ratio;
                let cur = (player.position !== undefined) ? Number(player.position) : MediaPlayerService.currentPos;
                if (player.canSeek && typeof player.seek === "function") {
                    player.seek(target - cur);
                } else {
                    try { player.position = target; } catch (e) {}
                }
                MediaPlayerService.currentPos = target;
            }

            SquigglyLine {
                anchors.fill: parent
                progress: mediaProgressTrack.progress
                active: mediaProgressTrack.isPlaying
                activeColor: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.96)
                trackColor: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, (seekMouse.containsMouse || seekMouse.pressed) ? 0.24 : 0.10)
                strokeWidth: Theme.scaled(2.4)
                trackWidth: Theme.scaled(1.8)
                waveAmplitude: Theme.scaled(1.4)
                waveFrequency: 0.22
                hovered: seekMouse.containsMouse || seekMouse.pressed
                showHandleOnHover: true
                handleRadius: Theme.scaled(4.5)
            }

            MouseArea {
                id: seekMouse
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (mouse) => mediaProgressTrack.seekAt(mouse.x)
                onPositionChanged: (mouse) => { if (pressed) mediaProgressTrack.seekAt(mouse.x); }
            }
        }

        SystemClock {
            id: systemClock
            precision: ClockSettings.precision
        }

        // Dual-zone mouse areas: MPRIS/Media on the left, Date/Clock on the right
        Item {
            id: pillMouseAreaContainer
            anchors.fill: parent
            visible: !DynamicIslandService.active && !root.islandOsdActive && !root.islandBatteryActive && !root.islandDeviceActive && !root.islandNotifActive
            enabled: visible

            // Left side: MPRIS / Media hover area
            MouseArea {
                id: mprisMouse
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: mediaWeatherSection.visible 
                    ? Math.max(0, (centerContent.x + mediaWeatherSection.x + mediaWeatherSection.width))
                    : 0
                visible: width > 0
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton

                onContainsMouseChanged: {
                    if (containsMouse) {
                        calendarShowTimer.stop();
                        if (root.calendarPopupOpen) {
                            calendarHideTimer.restart();
                        }
                        if (!CenterState.qsVisible && !DynamicIslandService.active) {
                            mediaHideTimer.stop();
                            mediaShowTimer.restart();
                        }
                    } else {
                        mediaShowTimer.stop();
                        mediaHideTimer.restart();
                    }
                }

                onClicked: (mouse) => {
                    if (mouse.button === Qt.LeftButton) {
                        root.mediaPopupOpen = false;
                        root.calendarPopupOpen = false;
                        CenterState.toggle("Default");
                    } else if (mouse.button === Qt.RightButton && MediaPlayerService.trackedPlayer) {
                        let p = MediaPlayerService.trackedPlayer;
                        if (p.playPause) p.playPause();
                        else if (MediaPlayerService.isActuallyPlaying) p.pause();
                        else p.play();
                    }
                }

                onWheel: (wheel) => {
                    let p = MediaPlayerService.trackedPlayer;
                    if (p && MediaPlayerService.isActuallyPlaying) {
                        if (wheel.angleDelta.y < 0) {
                            if (p.next) p.next();
                        } else if (wheel.angleDelta.y > 0) {
                            if (p.previous) p.previous();
                        }
                    }
                }
            }

            // Right side: Clock / Date hover area
            MouseArea {
                id: clockMouse
                anchors.left: mprisMouse.visible ? mprisMouse.right : parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton

                onContainsMouseChanged: {
                    if (containsMouse) {
                        mediaShowTimer.stop();
                        if (root.mediaPopupOpen) {
                            mediaHideTimer.restart();
                        }
                        if (!CenterState.qsVisible && !DynamicIslandService.active) {
                            calendarHideTimer.stop();
                            calendarShowTimer.restart();
                        }
                    } else {
                        calendarShowTimer.stop();
                        calendarHideTimer.restart();
                    }
                }

                onClicked: (mouse) => {
                    root.mediaPopupOpen = false;
                    root.calendarPopupOpen = false;
                    CenterState.toggle("Default");
                }
            }
        }

        // --- MEDIA / WEATHER TOOLTIP TIMERS ---
        Timer {
            id: mediaShowTimer
            interval: 180
            onTriggered: {
                if (mprisMouse.containsMouse && !CenterState.qsVisible && !DynamicIslandService.active) {
                    calendarShowTimer.stop();
                    root.calendarPopupOpen = false;
                    mediaHideTimer.stop();
                    let pillRect = centerPill.mapToItem(null, 0, 0, centerPill.width, centerPill.height);
                    root.lockedMediaRect = Qt.rect(pillRect.x, pillRect.y, pillRect.width, pillRect.height);
                    let showMpris = !!(MediaPlayerService.trackedPlayer && MediaPlayerService.isActuallyPlaying);
                    root.lockedMediaWidth = showMpris ? Math.max(centerPill.width, Theme.scaled(440)) : Math.max(centerPill.width, Theme.scaled(380));
                    root.mediaPopupOpen = true;
                }
            }
        }

        Timer {
            id: mediaHideTimer
            interval: 420
            onTriggered: {
                if (!mprisMouse.containsMouse && !root.mediaPopupHovered) {
                    root.mediaPopupOpen = false;
                    root.lockedMediaWidth = 0;
                    root.lockedMediaRect = Qt.rect(0, 0, 0, 0);
                }
            }
        }

        // --- CALENDAR TOOLTIP TIMERS ---
        Timer {
            id: calendarShowTimer
            interval: 180
            onTriggered: {
                if (clockMouse.containsMouse && !CenterState.qsVisible && !DynamicIslandService.active) {
                    mediaShowTimer.stop();
                    root.mediaPopupOpen = false;
                    calendarHideTimer.stop();
                    let pillRect = centerPill.mapToItem(null, 0, 0, centerPill.width, centerPill.height);
                    root.lockedCalendarRect = Qt.rect(pillRect.x, pillRect.y, pillRect.width, pillRect.height);
                    root.lockedCalendarWidth = Theme.scaled(340);
                    root.calendarPopupOpen = true;
                }
            }
        }

        Timer {
            id: calendarHideTimer
            interval: 420
            onTriggered: {
                if (!clockMouse.containsMouse && !root.calendarPopupHovered) {
                    root.calendarPopupOpen = false;
                    root.lockedCalendarWidth = 0;
                    root.lockedCalendarRect = Qt.rect(0, 0, 0, 0);
                }
            }
        }

        Connections {
            target: CenterState
            function onQsVisibleChanged() {
                if (CenterState.qsVisible) {
                    root.mediaPopupOpen = false;
                    root.calendarPopupOpen = false;
                }
            }
        }

        Connections {
            target: DynamicIslandService
            function onActiveChanged() {
                if (DynamicIslandService.active) {
                    root.mediaPopupOpen = false;
                    root.calendarPopupOpen = false;
                }
            }
        }

        // --- MEDIA / WEATHER TOOLTIP POPUP ---
        Loader {
            id: mediaTooltipLoader
            active: root.mediaPopupOpen && !CenterState.qsVisible && !DynamicIslandService.active

            sourceComponent: PopupWindow {
                id: mediaTooltipPopup

                readonly property bool showMpris: !!(MediaPlayerService.trackedPlayer && MediaPlayerService.isActuallyPlaying)

                visible: true
                color: "transparent"

                function updateHoverState() {
                    let isHov = (hoverArea && hoverArea.containsMouse) || (showMpris && mprisComp && mprisComp.isPlayerHovered);
                    root.mediaPopupHovered = isHov;
                    if (isHov) {
                        mediaHideTimer.stop();
                    } else {
                        mediaHideTimer.restart();
                    }
                }

                Component.onCompleted: {
                    mediaTooltipPopup.updateHoverState();
                    openAnim.restart();
                }
                Component.onDestruction: {
                    root.mediaPopupHovered = false;
                }

                anchor.window: centerPill.QsWindow.window
                anchor.rect: root.lockedMediaRect.width > 0 
                    ? root.lockedMediaRect 
                    : centerPill.mapToItem(null, 0, 0, centerPill.width, centerPill.height)
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom

                implicitWidth: root.lockedMediaWidth > 0 ? root.lockedMediaWidth : Math.max(centerPill.width, showMpris ? Theme.scaled(480) : Theme.scaled(380))
                implicitHeight: showMpris ? Theme.scaled(132) : Theme.scaled(312)

                Shortcut {
                    sequences: ["Escape"]
                    onActivated: root.mediaPopupOpen = false
                }

                ParallelAnimation {
                    id: openAnim
                    NumberAnimation {
                        target: popupSurface
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: Theme.animNormal
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: popTranslate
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
                        id: popupSurface
                        y: Theme.scaled(6)
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: root.lockedMediaWidth > 0 ? root.lockedMediaWidth : Math.max(centerPill.width, mediaTooltipPopup.showMpris ? Theme.scaled(480) : Theme.scaled(380))
                        height: mediaTooltipPopup.showMpris ? Theme.scaled(120) : Theme.scaled(300)
                        color: Theme.tooltipBackground
                        border.color: root.mediaPopupHovered 
                            ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.50) 
                            : Theme.glassBorder
                        border.width: 1
                        radius: Theme.cardRadius

                        Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

                        transform: Translate { id: popTranslate; y: -8 }

                        MprisPlayer {
                            id: mprisComp
                            visible: mediaTooltipPopup.showMpris
                            showVolumeControl: false
                            anchors.centerIn: parent
                            width: parent.width - Theme.scaled(12)
                            height: parent.height - Theme.scaled(12)
                            active: mediaTooltipPopup.showMpris
                            color: "transparent"
                            border.width: 0

                            onIsPlayerHoveredChanged: mediaTooltipPopup.updateHoverState()
                        }

                        WeatherWidget {
                            visible: !mediaTooltipPopup.showMpris
                            anchors.fill: parent
                            color: "transparent"
                            border.width: 0
                        }
                    }

                    // Full-window transparent hover detection overlay
                    MouseArea {
                        id: hoverArea
                        anchors.fill: parent
                        z: 99
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                        onContainsMouseChanged: mediaTooltipPopup.updateHoverState()
                    }
                }
            }
        }

        // --- CALENDAR TOOLTIP POPUP ---
        Loader {
            id: calendarTooltipLoader
            active: root.calendarPopupOpen && !CenterState.qsVisible && !DynamicIslandService.active

            sourceComponent: PopupWindow {
                id: calendarTooltipPopup

                visible: true
                color: "transparent"

                function updateHoverState() {
                    let isHov = hoverArea && hoverArea.containsMouse;
                    root.calendarPopupHovered = isHov;
                    if (isHov) {
                        calendarHideTimer.stop();
                    } else {
                        calendarHideTimer.restart();
                    }
                }

                Component.onCompleted: {
                    calendarTooltipPopup.updateHoverState();
                    calOpenAnim.restart();
                }
                Component.onDestruction: {
                    root.calendarPopupHovered = false;
                }

                anchor.window: centerPill.QsWindow.window
                anchor.rect: root.lockedCalendarRect.width > 0 
                    ? root.lockedCalendarRect 
                    : centerPill.mapToItem(null, 0, 0, centerPill.width, centerPill.height)
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom

                implicitWidth: root.lockedCalendarWidth > 0 ? root.lockedCalendarWidth : Theme.scaled(360)
                implicitHeight: Theme.scaled(392)

                Shortcut {
                    sequences: ["Escape"]
                    onActivated: root.calendarPopupOpen = false
                }

                ParallelAnimation {
                    id: calOpenAnim
                    NumberAnimation {
                        target: calPopupSurface
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: Theme.animNormal
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: calPopTranslate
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
                        id: calPopupSurface
                        y: Theme.scaled(6)
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: root.lockedCalendarWidth > 0 ? root.lockedCalendarWidth : Theme.scaled(360)
                        height: Theme.scaled(380)
                        color: Theme.tooltipBackground
                        border.color: root.calendarPopupHovered 
                            ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.50) 
                            : Theme.glassBorder
                        border.width: 1
                        radius: Theme.cardRadius

                        Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

                        transform: Translate { id: calPopTranslate; y: -8 }

                        CalendarWidget {
                            id: calComp
                            anchors.fill: parent
                            color: "transparent"
                            border.width: 0
                        }
                    }

                    // Full-window transparent hover detection overlay
                    MouseArea {
                        id: hoverArea
                        anchors.fill: parent
                        z: 99
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                        onContainsMouseChanged: calendarTooltipPopup.updateHoverState()
                    }
                }
            }
        }
    }
}
