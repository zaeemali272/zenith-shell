import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../" as Shell
import "../services"

PanelWindow {
    id: bossRoot
    property bool shown: false
    signal dismissed()

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "zenith-boss-shield"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    property real progressVal: 0.34
    property bool mutedByShield: false
    property bool pausedByShield: false

    Timer {
        interval: 250
        repeat: true
        running: bossRoot.visible
        onTriggered: {
            bossRoot.progressVal += 0.004;
            if (bossRoot.progressVal > 0.94) bossRoot.progressVal = 0.28;
        }
    }

    function engageShield() {
        // Mute audio & pause active media immediately
        mutedByShield = true;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "1"]);
        if (MediaPlayerService.isActuallyPlaying && MediaPlayerService.trackedPlayer) {
            pausedByShield = true;
            MediaPlayerService.trackedPlayer.togglePlaying();
        } else {
            pausedByShield = false;
        }
        progressVal = 0.34;
        visible = true;
    }

    function releaseShield() {
        if (mutedByShield) {
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"]);
            mutedByShield = false;
        }
        if (pausedByShield && MediaPlayerService.trackedPlayer && !MediaPlayerService.isActuallyPlaying) {
            MediaPlayerService.trackedPlayer.togglePlaying();
        }
        pausedByShield = false;
        if (!visible) return;
        shown = false;
        visible = false;
        dismissed();
    }

    Component.onCompleted: {
        if (shown) engageShield();
    }

    onShownChanged: {
        if (shown) engageShield();
        else if (visible) releaseShield();
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: bossRoot.visible
        onActivated: bossRoot.releaseShield()
    }

    Rectangle {
        anchors.fill: parent
        color: "#06080d"

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Shell.Theme.scaled(18)
            width: Shell.Theme.scaled(420)

            // NixOS-style spinner / icon
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "󱄅"
                font.family: Shell.Theme.fontFamily
                font.pixelSize: Shell.Theme.scaled(58)
                color: Shell.Theme.accentColor

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 4500
                    loops: Animation.Infinite
                    running: bossRoot.visible
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Synchronizing System Packages..."
                font.family: Shell.Theme.fontFamily
                font.pixelSize: Shell.Theme.scaled(18)
                font.bold: true
                color: "#f8fafc"
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Verifying Nix store derivations (" + Math.round(bossRoot.progressVal * 100) + "%)"
                font.family: Shell.Theme.fontFamily
                font.pixelSize: Shell.Theme.scaled(12)
                color: "#94a3b8"
            }

            // Progress bar
            Rectangle {
                Layout.fillWidth: true
                height: Shell.Theme.scaled(6)
                radius: Shell.Theme.scaled(3)
                color: Qt.rgba(1, 1, 1, 0.10)

                Rectangle {
                    width: parent.width * bossRoot.progressVal
                    height: parent.height
                    radius: parent.radius
                    color: Shell.Theme.accentColor
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Please do not power off your system"
                font.family: Shell.Theme.fontFamily
                font.pixelSize: Shell.Theme.scaled(11)
                color: "#64748b"
            }
        }
    }
}
