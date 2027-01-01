import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../" as Shell
import "../Settings" as Settings
import "./settings/tabs" as Tabs
import "../bar/Menu"
import "../bar/Menu/components" as MenuComponents
import "../components"

FloatingWindow {
    id: win
    title: "Zenith Settings"
    implicitWidth: 960
    implicitHeight: 680
    color: "transparent"
    visible: true

    signal dismissed()

    property alias currentIndex: view.currentIndex
    property int targetTab: 0

    Component.onCompleted: {
        if (targetTab > 0) {
            view.currentIndex = targetTab;
        }
        settingsFlickable.forceActiveFocus();
    }

    onVisibleChanged: {
        if (visible) {
            settingsFlickable.forceActiveFocus();
        } else {
            view.currentIndex = 0;
            dismissed();
        }
    }

    StyledRect {
        id: container
        anchors.fill: parent
        radius: 24
        clip: true
        color: Shell.Theme.settingsBackground
        border.color: Shell.Theme.glassBorder
        border.width: 1
        Keys.onEscapePressed: win.dismissed()

        // Top-right symbolic close button
        Rectangle {
            id: topCloseBtn
            z: 10
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 16
            anchors.rightMargin: 16
            width: 32
            height: 32
            radius: 16
            color: topCloseMouse.containsMouse ? Shell.Theme.menuBackground2Hover : "transparent"
            border.color: topCloseMouse.containsMouse ? Shell.Theme.glassBorder : "transparent"
            border.width: 1
            scale: topCloseMouse.pressed ? 0.92 : 1.0

            Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
            Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }

            Text {
                anchors.centerIn: parent
                text: "󰅖"
                font.family: Shell.Theme.iconFont
                font.pixelSize: 16
                color: topCloseMouse.containsMouse ? Shell.Theme.powerRed : Shell.Theme.subtext1
                Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
            }

            MouseArea {
                id: topCloseMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: win.dismissed()
            }
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // --- SIDEBAR ---
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 240
                color: "transparent"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 12

                    Text {
                        text: "ZENITH"
                        font.pixelSize: 26
                        font.weight: Font.DemiBold
                        color: Shell.Theme.text
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 4
                        Layout.bottomMargin: 6
                    }

                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        contentWidth: width
                        contentHeight: sidebarCol.implicitHeight

                        ColumnLayout {
                            id: sidebarCol
                            width: parent.width
                            spacing: 6

                            Repeater {
                                model: [
                                    { name: "General", icon: "󰘚" },
                                    { name: "Bar", icon: "󰇄" },
                                    { name: "Appearance", icon: "󰏘" },
                                    { name: "Workspace", icon: "󰨇" },
                                    { name: "Battery", icon: "󰁹" },
                                    { name: "Media", icon: "󰎆" },
                                    { name: "Hyprland", icon: "󱓞" },
                                    { name: "Displays", icon: "󰍹" },
                                    { name: "Lockscreen", icon: "󰌾" },
                                    { name: "Tools & HUD", icon: "󱁤" }
                                ]
                                delegate: Rectangle {
                                    id: tabBtn
                                    Layout.fillWidth: true
                                    height: 44
                                    radius: 12
                                    color: view.currentIndex === index ? Shell.Theme.accentColor : (tabMouse.containsMouse ? Shell.Theme.menuBackground2Hover : "transparent")
                                    scale: tabMouse.pressed ? 0.96 : 1.0

                                    Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
                                    Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 12
                                        spacing: 12
                                        Text {
                                            text: modelData.icon
                                            font.family: Shell.Theme.iconFont
                                            font.pixelSize: 18
                                            Layout.preferredWidth: 24
                                            horizontalAlignment: Text.AlignHCenter
                                            color: view.currentIndex === index ? Shell.Colors.on_primary : (tabMouse.containsMouse ? Shell.Theme.text : Shell.Theme.subtext1)
                                        }
                                        Text {
                                            text: modelData.name
                                            Layout.fillWidth: true
                                            font.pixelSize: 14
                                            font.weight: view.currentIndex === index ? Font.DemiBold : Font.Normal
                                            color: view.currentIndex === index ? Shell.Colors.on_primary : (tabMouse.containsMouse ? Shell.Theme.text : Shell.Theme.subtext1)
                                        }
                                    }

                                    MouseArea {
                                        id: tabMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: view.currentIndex = index
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Hairline separator
            Rectangle {
                Layout.fillHeight: true
                width: 1
                color: Shell.Theme.glassBorder
            }

            // --- MAIN CONTENT AREA ---
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                Flickable {
                    id: settingsFlickable
                    focus: true
                    MenuComponents.FastWheel {}
                    anchors.fill: parent
                    anchors.margins: 10
                    anchors.topMargin: 14
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: width
                    contentHeight: (view.children && view.children[view.currentIndex] ? view.children[view.currentIndex].implicitHeight : 0) + 40

                    function scrollBy(delta) {
                        let maxY = Math.max(0, contentHeight - height);
                        contentY = Math.max(0, Math.min(maxY, contentY + delta));
                    }

                    Keys.onDownPressed: (event) => {
                        view.currentIndex = Math.min(view.count - 1, view.currentIndex + 1);
                        event.accepted = true;
                    }
                    Keys.onUpPressed: (event) => {
                        view.currentIndex = Math.max(0, view.currentIndex - 1);
                        event.accepted = true;
                    }
                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_PageDown) { scrollBy(height * 0.8); event.accepted = true; }
                        else if (event.key === Qt.Key_PageUp) { scrollBy(-height * 0.8); event.accepted = true; }
                        else if (event.key === Qt.Key_Home) { contentY = 0; event.accepted = true; }
                        else if (event.key === Qt.Key_End) { contentY = Math.max(0, contentHeight - height); event.accepted = true; }
                        else if (event.key === Qt.Key_Escape || (event.key === Qt.Key_Q && (event.modifiers & Qt.MetaModifier))) {
                            win.dismissed();
                            event.accepted = true;
                        }
                    }

                    ScrollBar.vertical: ScrollBar {
                        parent: settingsFlickable
                        anchors.top: settingsFlickable.top
                        anchors.bottom: settingsFlickable.bottom
                        anchors.right: settingsFlickable.right
                        anchors.rightMargin: 2
                        policy: ScrollBar.AsNeeded
                        width: 4
                        contentItem: Rectangle {
                            radius: 999
                            color: Shell.Theme.accentColor
                            opacity: 0.7
                        }
                    }

                    StackLayout {
                        id: view
                        width: settingsFlickable.width - 14
                        currentIndex: 0

                        onCurrentIndexChanged: settingsFlickable.contentY = 0

                        Tabs.GeneralTab { Layout.fillWidth: true }
                        Tabs.BarTab { Layout.fillWidth: true }
                        Tabs.AppearanceTab { Layout.fillWidth: true }
                        Tabs.WorkspaceTab { Layout.fillWidth: true }
                        Tabs.BatteryTab { Layout.fillWidth: true }
                        Tabs.MediaTab { Layout.fillWidth: true }
                        Tabs.HyprlandTab { Layout.fillWidth: true }
                        Tabs.DisplayTab { Layout.fillWidth: true }
                        Tabs.LockscreenTab { Layout.fillWidth: true }
                        Tabs.ToolsTab { Layout.fillWidth: true }
                    }
                }
            }
        }
    }
}
