import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../" as Shell
import "../services"

PanelWindow {
    id: standbyRoot
    property bool shown: false
    signal dismissed()

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "zenith-standby"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    property bool nightRedMode: false
    property string timeStr: Qt.formatTime(new Date(), "hh:mm")
    property string secStr: Qt.formatTime(new Date(), "ss")
    property string ampmStr: Qt.formatTime(new Date(), "AP")
    property string dateStr: Qt.formatDate(new Date(), "dddd, MMM d")
    property real driftX: 0
    property real driftY: 0

    readonly property color primaryInk: nightRedMode ? "#ef4444" : "#f8fafc"
    readonly property color accentInk: nightRedMode ? "#dc2626" : Shell.Theme.accentColor
    readonly property color mutedInk: nightRedMode ? "#991b1b" : "#94a3b8"
    readonly property color cardBg: nightRedMode ? Qt.rgba(0.12, 0.02, 0.02, 0.55) : Qt.rgba(1, 1, 1, 0.045)
    readonly property color cardBorder: nightRedMode ? Qt.rgba(0.93, 0.26, 0.26, 0.25) : Qt.rgba(1, 1, 1, 0.09)

    Timer {
        interval: 1000
        repeat: true
        running: standbyRoot.visible
        onTriggered: {
            const now = new Date();
            standbyRoot.timeStr = Qt.formatTime(now, "hh:mm");
            standbyRoot.secStr = Qt.formatTime(now, "ss");
            standbyRoot.ampmStr = Qt.formatTime(now, "AP");
            standbyRoot.dateStr = Qt.formatDate(now, "dddd, MMM d");
        }
    }

    // Subtle pixel drift every 30s
    Timer {
        interval: 30000
        repeat: true
        running: standbyRoot.visible
        onTriggered: {
            standbyRoot.driftX = (Math.random() - 0.5) * 8;
            standbyRoot.driftY = (Math.random() - 0.5) * 6;
        }
    }

    function openStandby() {
        hideAnim.stop();
        const now = new Date();
        timeStr = Qt.formatTime(now, "hh:mm");
        secStr = Qt.formatTime(now, "ss");
        ampmStr = Qt.formatTime(now, "AP");
        dateStr = Qt.formatDate(now, "dddd, MMM d");
        visible = true;
        bgRect.opacity = 0;
        mainGrid.scale = 0.96;
        showAnim.restart();
    }

    function closeStandby() {
        if (!visible) return;
        shown = false;
        dismissed();
    }

    Component.onCompleted: {
        if (shown) openStandby();
    }

    onShownChanged: {
        if (shown) {
            openStandby();
        } else if (visible) {
            showAnim.stop();
            hideAnim.restart();
        }
    }

    ParallelAnimation {
        id: showAnim
        NumberAnimation {
            target: bgRect
            property: "opacity"
            to: 1.0
            duration: 240
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: mainGrid
            property: "scale"
            to: 1.0
            duration: 280
            easing.type: Easing.OutQuint
        }
    }

    SequentialAnimation {
        id: hideAnim
        ParallelAnimation {
            NumberAnimation {
                target: bgRect
                property: "opacity"
                to: 0.0
                duration: 160
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: mainGrid
                property: "scale"
                to: 0.96
                duration: 160
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                if (!standbyRoot.shown) standbyRoot.visible = false;
            }
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: standbyRoot.visible
        onActivated: standbyRoot.closeStandby()
    }

    Shortcut {
        sequences: ["r", "R"]
        enabled: standbyRoot.visible
        onActivated: standbyRoot.nightRedMode = !standbyRoot.nightRedMode
    }

    Rectangle {
        id: bgRect
        anchors.fill: parent
        color: "#050608"
        opacity: 0

        // Ambient subtle corner glow
        Rectangle {
            width: Shell.Theme.scaled(480)
            height: Shell.Theme.scaled(480)
            radius: width / 2
            x: -width * 0.25
            y: -height * 0.25
            color: Qt.rgba(Qt.color(standbyRoot.accentInk).r, Qt.color(standbyRoot.accentInk).g, Qt.color(standbyRoot.accentInk).b, 0.08)
        }

        // Top-right controls (Night Red Toggle + Exit)
        Row {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Shell.Theme.scaled(22)
            spacing: Shell.Theme.scaled(10)
            z: 10

            Rectangle {
                implicitWidth: redRow.implicitWidth + Shell.Theme.scaled(16)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(16)
                color: standbyRoot.cardBg
                border.width: 1
                border.color: standbyRoot.nightRedMode ? standbyRoot.accentInk : standbyRoot.cardBorder

                Row {
                    id: redRow
                    anchors.centerIn: parent
                    spacing: Shell.Theme.scaled(6)
                    Text {
                        text: "󰖔"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(13)
                        color: standbyRoot.accentInk
                    }
                    Text {
                        text: standbyRoot.nightRedMode ? "Night Red ON" : "Night Red"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(11)
                        font.bold: true
                        color: standbyRoot.primaryInk
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: standbyRoot.nightRedMode = !standbyRoot.nightRedMode
                }
            }

            Rectangle {
                width: Shell.Theme.scaled(32)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(16)
                color: exitMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.25) : standbyRoot.cardBg
                border.width: 1
                border.color: standbyRoot.cardBorder
                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(12)
                    color: standbyRoot.primaryInk
                }
                MouseArea {
                    id: exitMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: standbyRoot.closeStandby()
                }
            }
        }

        // Main StandBy HUD
        RowLayout {
            id: mainGrid
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: standbyRoot.driftX
            anchors.verticalCenterOffset: standbyRoot.driftY
            width: Math.min(parent.width - Shell.Theme.scaled(96), Shell.Theme.scaled(980))
            spacing: Shell.Theme.scaled(36)

            Behavior on anchors.horizontalCenterOffset { NumberAnimation { duration: 1200; easing.type: Easing.InOutSine } }
            Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 1200; easing.type: Easing.InOutSine } }

            // LEFT: Giant Clock + Date + Battery Wattage
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Shell.Theme.scaled(16)

                Text {
                    text: standbyRoot.dateStr.toUpperCase()
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(16)
                    font.bold: true
                    font.letterSpacing: 3
                    color: standbyRoot.accentInk
                }

                Row {
                    spacing: Shell.Theme.scaled(10)
                    Text {
                        text: standbyRoot.timeStr
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(116)
                        font.bold: true
                        color: standbyRoot.primaryInk
                    }
                    Column {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Shell.Theme.scaled(22)
                        spacing: Shell.Theme.scaled(4)
                        Text {
                            text: standbyRoot.secStr
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(28)
                            font.bold: true
                            color: standbyRoot.accentInk
                        }
                        Text {
                            text: standbyRoot.ampmStr
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(15)
                            font.bold: true
                            color: standbyRoot.mutedInk
                        }
                    }
                }

                // Battery & Wattage Card
                Rectangle {
                    Layout.fillWidth: true
                    height: Shell.Theme.scaled(74)
                    radius: Shell.Theme.scaled(20)
                    color: standbyRoot.cardBg
                    border.width: 1
                    border.color: standbyRoot.cardBorder

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(16)
                        spacing: Shell.Theme.scaled(14)

                        Text {
                            text: BatteryService.status === "charging" ? "󰂄" : "󰁹"
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(26)
                            color: standbyRoot.accentInk
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: Shell.Theme.scaled(2)
                            Text {
                                text: (BatteryService.percentage >= 0 ? BatteryService.percentage + "%" : "AC")
                                    + "  •  "
                                    + (BatteryService.status === "charging" ? "Charging" : (BatteryService.status === "full" ? "Full" : "Discharging"))
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(14)
                                font.bold: true
                                color: standbyRoot.primaryInk
                            }
                            Text {
                                text: BatteryService.timeRemaining
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(11)
                                color: standbyRoot.mutedInk
                            }
                        }

                        Text {
                            text: BatteryService.wattage > 0.1 ? (BatteryService.wattage.toFixed(1) + " W") : "—"
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(20)
                            font.bold: true
                            color: standbyRoot.accentInk
                        }
                    }
                }
            }

            // RIGHT: Weather + Now Playing Cards
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Shell.Theme.scaled(18)

                // Weather Card
                Rectangle {
                    Layout.fillWidth: true
                    height: Shell.Theme.scaled(144)
                    radius: Shell.Theme.scaled(24)
                    color: standbyRoot.cardBg
                    border.width: 1
                    border.color: standbyRoot.cardBorder

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(22)
                        spacing: Shell.Theme.scaled(16)

                        Column {
                            Layout.fillWidth: true
                            spacing: Shell.Theme.scaled(4)
                            Text {
                                text: WeatherService.areaName.toUpperCase()
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(11)
                                font.bold: true
                                font.letterSpacing: 1.5
                                color: standbyRoot.accentInk
                            }
                            Text {
                                text: WeatherService.tempC + "°C"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(44)
                                font.bold: true
                                color: standbyRoot.primaryInk
                            }
                            Text {
                                text: (WeatherService.weatherDesc || "Clear")
                                    + "  •  Feels " + WeatherService.feelsLikeC + "°  •  " + WeatherService.humidity + "% RH"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(12)
                                color: standbyRoot.mutedInk
                            }
                        }

                        Text {
                            text: "󰖙"
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(48)
                            color: standbyRoot.accentInk
                        }
                    }
                }

                // Now Playing Card
                Rectangle {
                    Layout.fillWidth: true
                    height: Shell.Theme.scaled(144)
                    radius: Shell.Theme.scaled(24)
                    color: standbyRoot.cardBg
                    border.width: 1
                    border.color: standbyRoot.cardBorder

                    readonly property var player: MediaPlayerService.trackedPlayer

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(20)
                        spacing: Shell.Theme.scaled(16)

                        // Album Art
                        Rectangle {
                            width: Shell.Theme.scaled(96)
                            height: Shell.Theme.scaled(96)
                            radius: Shell.Theme.scaled(16)
                            color: Qt.rgba(1, 1, 1, 0.06)
                            clip: true

                            Image {
                                anchors.fill: parent
                                visible: parent.parent.parent.player && parent.parent.parent.player.trackArtUrl !== ""
                                source: (parent.parent.parent.player && parent.parent.parent.player.trackArtUrl) ? parent.parent.parent.player.trackArtUrl : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: !(parent.parent.parent.player && parent.parent.parent.player.trackArtUrl !== "")
                                text: "󰝚"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(36)
                                color: standbyRoot.accentInk
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Shell.Theme.scaled(6)

                            Text {
                                text: MediaPlayerService.isActuallyPlaying ? "NOW PLAYING" : "MEDIA"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(10)
                                font.bold: true
                                font.letterSpacing: 1.5
                                color: standbyRoot.accentInk
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: (MediaPlayerService.trackedPlayer && MediaPlayerService.trackedPlayer.trackTitle)
                                    ? MediaPlayerService.trackedPlayer.trackTitle
                                    : "Nothing Playing"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(16)
                                font.bold: true
                                color: standbyRoot.primaryInk
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: (MediaPlayerService.trackedPlayer && MediaPlayerService.trackedPlayer.trackArtist)
                                    ? MediaPlayerService.trackedPlayer.trackArtist
                                    : "Play music or video to see controls"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(12)
                                color: standbyRoot.mutedInk
                            }

                            Row {
                                spacing: Shell.Theme.scaled(10)
                                visible: MediaPlayerService.trackedPlayer !== null

                                Rectangle {
                                    width: Shell.Theme.scaled(32)
                                    height: Shell.Theme.scaled(32)
                                    radius: Shell.Theme.scaled(16)
                                    color: Qt.rgba(1, 1, 1, 0.08)
                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰒮"
                                        font.family: Shell.Theme.fontFamily
                                        font.pixelSize: Shell.Theme.scaled(16)
                                        color: standbyRoot.primaryInk
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: if (MediaPlayerService.trackedPlayer) MediaPlayerService.trackedPlayer.previous()
                                    }
                                }

                                Rectangle {
                                    width: Shell.Theme.scaled(36)
                                    height: Shell.Theme.scaled(32)
                                    radius: Shell.Theme.scaled(16)
                                    color: Qt.rgba(Qt.color(standbyRoot.accentInk).r, Qt.color(standbyRoot.accentInk).g, Qt.color(standbyRoot.accentInk).b, 0.25)
                                    Text {
                                        anchors.centerIn: parent
                                        text: MediaPlayerService.isActuallyPlaying ? "󰏤" : "󰐊"
                                        font.family: Shell.Theme.fontFamily
                                        font.pixelSize: Shell.Theme.scaled(18)
                                        color: standbyRoot.primaryInk
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: if (MediaPlayerService.trackedPlayer) MediaPlayerService.trackedPlayer.togglePlaying()
                                    }
                                }

                                Rectangle {
                                    width: Shell.Theme.scaled(32)
                                    height: Shell.Theme.scaled(32)
                                    radius: Shell.Theme.scaled(16)
                                    color: Qt.rgba(1, 1, 1, 0.08)
                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰒭"
                                        font.family: Shell.Theme.fontFamily
                                        font.pixelSize: Shell.Theme.scaled(16)
                                        color: standbyRoot.primaryInk
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: if (MediaPlayerService.trackedPlayer) MediaPlayerService.trackedPlayer.next()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Bottom hint
        Text {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Shell.Theme.scaled(18)
            anchors.horizontalCenter: parent.horizontalCenter
            text: "R: Night Red Mode   •   Esc: Exit StandBy"
            font.family: Shell.Theme.fontFamily
            font.pixelSize: Shell.Theme.scaled(11)
            color: standbyRoot.mutedInk
        }
    }
}
