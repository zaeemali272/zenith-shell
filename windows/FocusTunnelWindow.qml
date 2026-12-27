import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../" as Shell
import "../services"

PanelWindow {
    id: focusRoot
    property bool shown: false
    signal dismissed()

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "zenith-timer-pill"

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: pillCard.height + pillCard.anchors.topMargin + Shell.Theme.scaled(12)
    mask: Region { item: pillCard }

    property int durationMins: 25
    property bool ambientOn: false
    property string ambientMode: "Rain" // Rain | Brown | White
    property int goalIndex: 0
    readonly property var goalPresets: ["Deep Work", "Coding", "Study", "Writing", "Design"]

    function formatTime(secs) {
        const s = Math.max(0, Math.floor(secs));
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        const r = s % 60;
        if (h > 0) return h + ":" + (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r;
        return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r;
    }

    function cycleDuration() {
        if (ProductivityService.running) return;
        if (durationMins === 25) durationMins = 50;
        else if (durationMins === 50) durationMins = 15;
        else durationMins = 25;
        ProductivityService.setMode("focus", durationMins * 60);
    }

    function resetTimer() {
        ProductivityService.resetTimer();
    }

    function toggleAmbient() {
        ambientOn = !ambientOn;
        if (ambientOn) {
            startAmbient();
        } else {
            ambientProc.running = false;
        }
    }

    function cycleAmbientMode() {
        if (ambientMode === "Rain") ambientMode = "Brown";
        else if (ambientMode === "Brown") ambientMode = "White";
        else ambientMode = "Rain";
        if (ambientOn) {
            ambientProc.running = false;
            restartAmbientTimer.restart();
        }
    }

    function startAmbient() {
        let filter = "anoisesrc=color=pink:amplitude=0.12,lowpass=f=650";
        if (ambientMode === "Brown") filter = "anoisesrc=color=brown:amplitude=0.16";
        else if (ambientMode === "White") filter = "anoisesrc=color=white:amplitude=0.05,lowpass=f=1800";
        ambientProc.command = ["ffplay", "-nodisp", "-loglevel", "quiet", "-f", "lavfi", "-i", filter];
        ambientProc.running = true;
    }

    Timer {
        id: restartAmbientTimer
        interval: 120
        onTriggered: {
            if (focusRoot.ambientOn) focusRoot.startAmbient();
        }
    }

    Process {
        id: ambientProc
        onExited: {
            if (focusRoot.ambientOn && focusRoot.visible) {
                restartAmbientTimer.restart();
            }
        }
    }

    function openFocus() {
        hideAnim.stop();
        visible = true;
        pillCard.opacity = 0;
        pillSlide.y = -Shell.Theme.scaled(22);
        showAnim.restart();
    }

    function closeFocus() {
        ambientOn = false;
        ambientProc.running = false;
        if (!visible) return;
        shown = false;
        dismissed();
    }

    Component.onCompleted: {
        if (shown) openFocus();
    }

    Component.onDestruction: {
        ambientProc.running = false;
    }

    onShownChanged: {
        if (shown) {
            openFocus();
        } else if (visible) {
            ambientOn = false;
            ambientProc.running = false;
            showAnim.stop();
            hideAnim.restart();
        }
    }

    ParallelAnimation {
        id: showAnim
        NumberAnimation {
            target: pillCard
            property: "opacity"
            to: 1.0
            duration: 160
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: pillSlide
            property: "y"
            to: 0
            duration: 210
            easing.type: Easing.OutBack
            easing.overshoot: 1.15
        }
    }

    SequentialAnimation {
        id: hideAnim
        ParallelAnimation {
            NumberAnimation {
                target: pillCard
                property: "opacity"
                to: 0.0
                duration: 120
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: pillSlide
                property: "y"
                to: -Shell.Theme.scaled(20)
                duration: 120
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                if (!focusRoot.shown) focusRoot.visible = false;
            }
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: focusRoot.visible
        onActivated: focusRoot.closeFocus()
    }

    Rectangle {
        id: pillCard
        anchors.top: parent.top
        anchors.topMargin: Shell.Theme.barIsVertical
            ? Shell.Theme.scaled(14)
            : (Shell.Theme.barHeight + Shell.Theme.barMarginTop + Shell.Theme.scaled(8))
        anchors.horizontalCenter: parent.horizontalCenter
        width: pillRow.implicitWidth + Shell.Theme.scaled(28)
        height: Shell.Theme.scaled(52)
        radius: Shell.Theme.scaled(26)
        color: Shell.Theme.settingsBackground
        border.width: 1.5
        border.color: ProductivityService.running ? Shell.Theme.accentColor : Qt.rgba(1, 1, 1, 0.14)
        antialiasing: true
        opacity: 0

        transform: Translate {
            id: pillSlide
            y: 0
        }

        RowLayout {
            id: pillRow
            anchors.centerIn: parent
            spacing: Shell.Theme.scaled(12)

            // Goal badge (click to cycle)
            Rectangle {
                implicitWidth: goalRow.implicitWidth + Shell.Theme.scaled(14)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(16)
                color: goalMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)

                Row {
                    id: goalRow
                    anchors.centerIn: parent
                    spacing: Shell.Theme.scaled(6)
                    Text {
                        text: "󰚀"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(14)
                        color: Shell.Theme.accentColor
                    }
                    Text {
                        text: focusRoot.goalPresets[focusRoot.goalIndex]
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(12)
                        font.bold: true
                        color: Shell.Theme.text
                    }
                }
                MouseArea {
                    id: goalMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: focusRoot.goalIndex = (focusRoot.goalIndex + 1) % focusRoot.goalPresets.length
                }
            }

            // Countdown timer (synced with ProductivityService; click to cycle 25/50/15 when paused)
            Text {
                text: focusRoot.formatTime(ProductivityService.remaining)
                font.family: Shell.Theme.fontFamily
                font.pixelSize: Shell.Theme.scaled(18)
                font.bold: true
                color: ProductivityService.isBeeping
                    ? Shell.Theme.powerRed
                    : (ProductivityService.running ? Shell.Theme.accentColor : Shell.Theme.text)
                MouseArea {
                    anchors.fill: parent
                    cursorShape: ProductivityService.running ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onClicked: focusRoot.cycleDuration()
                }
            }

            // Play/Pause (or Dismiss Alarm)
            Rectangle {
                width: Shell.Theme.scaled(32)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(16)
                color: playMouse.containsMouse
                    ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.30)
                    : Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.18)
                Text {
                    anchors.centerIn: parent
                    text: ProductivityService.isBeeping ? "󰂚" : (ProductivityService.running ? "󰏤" : "󰐊")
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(15)
                    color: ProductivityService.isBeeping ? Shell.Theme.powerRed : Shell.Theme.text
                }
                MouseArea {
                    id: playMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ProductivityService.isBeeping ? ProductivityService.dismissAlarm() : ProductivityService.toggleTimer()
                }
            }

            // Reset
            Rectangle {
                width: Shell.Theme.scaled(30)
                height: Shell.Theme.scaled(30)
                radius: Shell.Theme.scaled(15)
                color: resetMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.05)
                Text {
                    anchors.centerIn: parent
                    text: "󰑓"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(14)
                    color: Shell.Theme.subtext0
                }
                MouseArea {
                    id: resetMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: focusRoot.resetTimer()
                }
            }

            // Ambient Sound toggle (left click: toggle, right click: switch Rain/Brown/White)
            Rectangle {
                implicitWidth: ambRow.implicitWidth + Shell.Theme.scaled(14)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(16)
                color: focusRoot.ambientOn
                    ? Qt.rgba(0.29, 0.87, 0.50, 0.22)
                    : (ambMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06))
                border.width: focusRoot.ambientOn ? 1 : 0
                border.color: "#4ade80"

                Row {
                    id: ambRow
                    anchors.centerIn: parent
                    spacing: Shell.Theme.scaled(5)
                    Text {
                        text: focusRoot.ambientOn ? "󰖌" : "󰖓"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(14)
                        color: focusRoot.ambientOn ? "#4ade80" : Shell.Theme.subtext0
                    }
                    Text {
                        text: focusRoot.ambientMode
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(11)
                        font.bold: true
                        color: focusRoot.ambientOn ? "#4ade80" : Shell.Theme.text
                    }
                }
                MouseArea {
                    id: ambMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.RightButton) {
                            focusRoot.cycleAmbientMode();
                        } else {
                            focusRoot.toggleAmbient();
                        }
                    }
                }
            }

            // DND Toggle
            Rectangle {
                width: Shell.Theme.scaled(32)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(16)
                color: dndMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06)
                Text {
                    anchors.centerIn: parent
                    text: "󰂛"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(14)
                    color: Shell.Theme.text
                }
                MouseArea {
                    id: dndMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: PowerToolsService.toggleDnd()
                }
            }

            // Close
            Rectangle {
                width: Shell.Theme.scaled(28)
                height: Shell.Theme.scaled(28)
                radius: Shell.Theme.scaled(14)
                color: closeFocusMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.25) : Qt.rgba(1, 1, 1, 0.05)
                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(11)
                    color: Shell.Theme.text
                }
                MouseArea {
                    id: closeFocusMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: focusRoot.closeFocus()
                }
            }
        }
    }
}
