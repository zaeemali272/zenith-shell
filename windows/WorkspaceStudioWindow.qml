import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../" as Shell
import "../services"

PanelWindow {
    id: studioRoot
    property bool shown: false
    signal dismissed()

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "zenith-workspace-studio"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    property string toastText: ""

    function showToast(msg) {
        toastText = msg;
        toastTimer.restart();
    }

    Timer {
        id: toastTimer
        interval: 1800
        onTriggered: studioRoot.toastText = ""
    }

    readonly property var presets: [
        {
            id: "coding",
            icon: "󰨞",
            title: "Coding Mode",
            desc: "Kitty + Brave on fresh workspace",
            color: "#38bdf8"
        },
        {
            id: "study",
            icon: "󰑴",
            title: "Study / Focus",
            desc: "Kitty + Night Light + Balanced",
            color: "#a78bfa"
        },
        {
            id: "chill",
            icon: "󰝚",
            title: "Chill / Media",
            desc: "Brave + Power Saver profile",
            color: "#4ade80"
        },
        {
            id: "admin",
            icon: "󰍛",
            title: "System Admin",
            desc: "Kitty + Zenith System Monitor",
            color: "#fb923c"
        }
    ]

    function launchPreset(id) {
        closeStudio();
        if (id === "coding") {
            Quickshell.execDetached(["sh", "-c", "hyprctl dispatch workspace empty && kitty & sleep 0.25 && brave &"]);
        } else if (id === "study") {
            PowerToolsService.toggleNightLight();
            Quickshell.execDetached(["sh", "-c", "hyprctl dispatch workspace empty && kitty &"]);
        } else if (id === "chill") {
            Quickshell.execDetached(["sh", "-c", "hyprctl dispatch workspace empty && brave &"]);
        } else if (id === "admin") {
            ResourceService.monitorOpen = true;
            Quickshell.execDetached(["kitty"]);
        }
    }

    function togglePipPin() {
        // Float, pin across all workspaces, resize to compact corner PiP, and place bottom-right
        const mw = Math.max(800, studioRoot.width);
        const mh = Math.max(600, studioRoot.height);
        const pw = 460;
        const ph = 260;
        const px = mw - pw - 20;
        const py = mh - ph - 20;
        Quickshell.execDetached([
            "sh", "-c",
            "hyprctl --batch \"dispatch setfloating active; dispatch pin active; dispatch resizeactive exact " + pw + " " + ph + "; dispatch moveactive exact " + px + " " + py + "\""
        ]);
        showToast("Active window pinned to corner PiP!");
    }

    function unfloatWindow() {
        Quickshell.execDetached(["sh", "-c", "hyprctl --batch \"dispatch pin active; dispatch settiled active\""]);
        showToast("Restored to tiled layout");
    }

    function moveToNewWorkspace() {
        closeStudio();
        Quickshell.execDetached(["hyprctl", "dispatch", "movetoworkspace", "empty"]);
    }

    function centerFloating() {
        Quickshell.execDetached(["hyprctl", "dispatch", "centerwindow"]);
        showToast("Centered active window");
    }

    function openStudio() {
        hideAnim.stop();
        visible = true;
        studioCard.opacity = 0;
        studioCard.scale = 0.94;
        showAnim.restart();
    }

    function closeStudio() {
        if (!visible) return;
        shown = false;
        dismissed();
    }

    Component.onCompleted: {
        if (shown) openStudio();
    }

    onShownChanged: {
        if (shown) {
            openStudio();
        } else if (visible) {
            showAnim.stop();
            hideAnim.restart();
        }
    }

    ParallelAnimation {
        id: showAnim
        NumberAnimation {
            target: studioCard
            property: "opacity"
            to: 1.0
            duration: 150
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: studioCard
            property: "scale"
            to: 1.0
            duration: 200
            easing.type: Easing.OutBack
            easing.overshoot: 1.15
        }
    }

    SequentialAnimation {
        id: hideAnim
        ParallelAnimation {
            NumberAnimation {
                target: studioCard
                property: "opacity"
                to: 0.0
                duration: 110
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: studioCard
                property: "scale"
                to: 0.94
                duration: 110
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                if (!studioRoot.shown) studioRoot.visible = false;
            }
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: studioRoot.visible
        onActivated: studioRoot.closeStudio()
    }

    // Backdrop click to dismiss
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.36)
        opacity: studioCard.opacity
        MouseArea {
            anchors.fill: parent
            onClicked: studioRoot.closeStudio()
        }
    }

    Rectangle {
        id: studioCard
        anchors.centerIn: parent
        width: Shell.Theme.scaled(520)
        height: contentCol.implicitHeight + Shell.Theme.scaled(32)
        radius: Shell.Theme.scaled(20)
        color: Shell.Theme.glassBackground
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
        antialiasing: true
        opacity: 0
        scale: 0.94

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            z: -1
            onPressed: (mouse) => mouse.accepted = true
        }

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Shell.Theme.scaled(16)
            spacing: Shell.Theme.scaled(14)

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: Shell.Theme.scaled(10)

                Text {
                    text: "󰕮"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(20)
                    color: Shell.Theme.accentColor
                }

                Column {
                    Layout.fillWidth: true
                    Text {
                        text: "Workspace Studio & Window Pin"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(15)
                        font.bold: true
                        color: Shell.Theme.text
                    }
                    Text {
                        text: "1-click workspace modes & floating PiP controls"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(11)
                        color: Shell.Theme.subtext0
                    }
                }

                Rectangle {
                    width: Shell.Theme.scaled(28)
                    height: Shell.Theme.scaled(28)
                    radius: Shell.Theme.scaled(8)
                    color: closeHover.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.25) : Qt.rgba(1, 1, 1, 0.06)
                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(12)
                        color: Shell.Theme.text
                    }
                    MouseArea {
                        id: closeHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: studioRoot.closeStudio()
                    }
                }
            }

            // Section 1: Mode Presets Grid
            Text {
                text: "WORKSPACE MODE PRESETS"
                font.family: Shell.Theme.fontFamily
                font.pixelSize: Shell.Theme.scaled(10)
                font.bold: true
                color: Shell.Theme.subtext0
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: Shell.Theme.scaled(10)
                columnSpacing: Shell.Theme.scaled(10)

                Repeater {
                    model: studioRoot.presets
                    delegate: Rectangle {
                        id: presetBtn
                        required property var modelData
                        Layout.fillWidth: true
                        height: Shell.Theme.scaled(68)
                        radius: Shell.Theme.scaled(14)
                        color: presetMouse.containsMouse
                            ? Qt.rgba(1, 1, 1, 0.11)
                            : Qt.rgba(1, 1, 1, 0.05)
                        border.width: 1
                        border.color: presetMouse.containsMouse ? presetBtn.modelData.color : Qt.rgba(1, 1, 1, 0.09)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: Shell.Theme.scaled(12)
                            spacing: Shell.Theme.scaled(10)

                            Rectangle {
                                width: Shell.Theme.scaled(38)
                                height: Shell.Theme.scaled(38)
                                radius: Shell.Theme.scaled(10)
                                color: Qt.rgba(Qt.color(presetBtn.modelData.color).r, Qt.color(presetBtn.modelData.color).g, Qt.color(presetBtn.modelData.color).b, 0.18)
                                Text {
                                    anchors.centerIn: parent
                                    text: presetBtn.modelData.icon
                                    font.family: Shell.Theme.fontFamily
                                    font.pixelSize: Shell.Theme.scaled(18)
                                    color: presetBtn.modelData.color
                                }
                            }

                            Column {
                                Layout.fillWidth: true
                                spacing: Shell.Theme.scaled(2)
                                Text {
                                    text: presetBtn.modelData.title
                                    font.family: Shell.Theme.fontFamily
                                    font.pixelSize: Shell.Theme.scaled(12)
                                    font.bold: true
                                    color: Shell.Theme.text
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: presetBtn.modelData.desc
                                    font.family: Shell.Theme.fontFamily
                                    font.pixelSize: Shell.Theme.scaled(10)
                                    color: Shell.Theme.subtext0
                                }
                            }
                        }

                        MouseArea {
                            id: presetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: studioRoot.launchPreset(presetBtn.modelData.id)
                        }
                    }
                }
            }

            // Section 2: Window Pin / PiP & Quick Layout
            Text {
                text: "ACTIVE WINDOW PIN & LAYOUT"
                font.family: Shell.Theme.fontFamily
                font.pixelSize: Shell.Theme.scaled(10)
                font.bold: true
                color: Shell.Theme.subtext0
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Shell.Theme.scaled(8)

                Rectangle {
                    Layout.fillWidth: true
                    height: Shell.Theme.scaled(40)
                    radius: Shell.Theme.scaled(12)
                    color: pipMouse.containsMouse
                        ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.28)
                        : Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.16)
                    border.width: 1
                    border.color: Shell.Theme.accentColor

                    Text {
                        anchors.centerIn: parent
                        text: "󰐃  Pin as Corner PiP"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(12)
                        font.bold: true
                        color: Shell.Theme.text
                    }
                    MouseArea {
                        id: pipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: studioRoot.togglePipPin()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: Shell.Theme.scaled(40)
                    radius: Shell.Theme.scaled(12)
                    color: tileMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.10)

                    Text {
                        anchors.centerIn: parent
                        text: "󰖯  Unpin / Tile"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(12)
                        font.bold: true
                        color: Shell.Theme.text
                    }
                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: studioRoot.unfloatWindow()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Shell.Theme.scaled(8)

                Rectangle {
                    Layout.fillWidth: true
                    height: Shell.Theme.scaled(36)
                    radius: Shell.Theme.scaled(10)
                    color: newWsMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(1, 1, 1, 0.05)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.08)

                    Text {
                        anchors.centerIn: parent
                        text: "󰓍  Move to Empty Workspace"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(11)
                        color: Shell.Theme.text
                    }
                    MouseArea {
                        id: newWsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: studioRoot.moveToNewWorkspace()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: Shell.Theme.scaled(36)
                    radius: Shell.Theme.scaled(10)
                    color: ctrMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(1, 1, 1, 0.05)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.08)

                    Text {
                        anchors.centerIn: parent
                        text: "󰆟  Center Window"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(11)
                        color: Shell.Theme.text
                    }
                    MouseArea {
                        id: ctrMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: studioRoot.centerFloating()
                    }
                }
            }

            // Toast
            Rectangle {
                Layout.fillWidth: true
                visible: studioRoot.toastText.length > 0
                height: Shell.Theme.scaled(26)
                radius: Shell.Theme.scaled(8)
                color: Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.22)
                Text {
                    anchors.centerIn: parent
                    text: studioRoot.toastText
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(11)
                    color: Shell.Theme.text
                }
            }
        }
    }
}
