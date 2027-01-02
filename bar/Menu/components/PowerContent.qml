import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../services"

ColumnLayout {
    id: root
    spacing: Theme.scaled(25)
    Layout.fillWidth: true
    focus: true
    Keys.onPressed: (event) => handleKeys(event)

    function executeAction(modelData) {
        if (!modelData) return;
        // Run the command FIRST, before closing menus.
        // Closing the menu destroys this Loader-managed component,
        // which could prevent the command from ever being dispatched.
        if (modelData.label === "LOCK") {
            LockService.lock();
        } else {
            PowerToolsService.runSessionCommand(modelData.cmd);
        }
        // Now safe to close — the command is already queued on the
        // singleton PowerToolsService.sessionProc.
        QuickSettingsService.close();
        MenuService.closeAll();
    }
    
    function handleKeys(event) {
        let cols = 2;
        let maxIdx = powerButtons.count - 1;
        if (maxIdx < 0) return;

        if (event.key === Qt.Key_Right) {
            root.selectedIndex = Math.min(root.selectedIndex + 1, maxIdx);
            event.accepted = true;
        }
        else if (event.key === Qt.Key_Left) {
            root.selectedIndex = Math.max(root.selectedIndex - 1, 0);
            event.accepted = true;
        }
        else if (event.key === Qt.Key_Down) {
            root.selectedIndex = Math.min(root.selectedIndex + cols, maxIdx);
            event.accepted = true;
        }
        else if (event.key === Qt.Key_Up) {
            root.selectedIndex = Math.max(root.selectedIndex - cols, 0);
            event.accepted = true;
        }
        else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
            executeAction(powerButtons.model[root.selectedIndex]);
            event.accepted = true;
        }
    }
    
    // Explicit sizing for ScrollView integration
    implicitHeight: mainLayout.implicitHeight

    // REBOOT is the default selection.
    //
    // The panel calls forceActiveFocus() when it opens and Enter
    // activates whatever is selected, so opening this menu and pressing Enter
    // reboots the machine. That is the intended behaviour here.
    //
    // Found by label rather than written as a number, so reordering the buttons
    // below cannot silently point this at a different action.
    readonly property int defaultIndex: {
        var buttons = powerButtons.model;
        for (var i = 0; i < buttons.length; i++)
            if (buttons[i].label === "SHUTDOWN") return i;
        return 0;
    }
    property int selectedIndex: defaultIndex

    // Reset selection every time the menu is opened
    onVisibleChanged: {
        if (visible) {
            selectedIndex = defaultIndex;
            root.forceActiveFocus();
        }
    }

    ColumnLayout {
        id: mainLayout
        Layout.fillWidth: true
        spacing: Theme.scaled(12)

        GridLayout {
            columns: 2
            Layout.fillWidth: true
            rowSpacing: Theme.scaled(12)
            columnSpacing: Theme.scaled(12)

            Repeater {
                id: powerButtons
                // Same reason as PowerProfileContent: a Theme.* value inside the model
                // array makes the array itself a palette binding, so a recolour
                // destroys and rebuilds every delegate. Resolved per delegate below.
                model: [
                    { icon: "󰌾", label: "LOCK",     title: "Lock",     desc: "Lock screen",     cmd: "" },
                    { icon: "󰒲", label: "BIOS",     title: "UEFI",     desc: "Firmware setup",  cmd: "systemctl reboot --firmware-setup" },
                    { icon: "󰗼", label: "LOGOUT",   title: "Log Out",  desc: "End session",     cmd: "hyprctl dispatch 'hl.dsp.exit()' || hyprctl dispatch exit || loginctl terminate-session \"$XDG_SESSION_ID\"" },
                    { icon: "󰤄", label: "SUSPEND",  title: "Suspend",  desc: "Sleep to RAM",    cmd: "systemctl suspend" },
                    { icon: "󰑐", label: "REBOOT",   title: "Restart",  desc: "Restart system",  cmd: "systemctl reboot" },
                    { icon: "󰐥", label: "SHUTDOWN", title: "Shut Down",desc: "Power off",       cmd: "systemctl poweroff" }
                ]

                delegate: Rectangle {
                    id: powerBtn
                    required property var modelData
                    required property int index

                    readonly property color accent: modelData.label === "LOGOUT"   ? Theme.powerGreen
                                                  : modelData.label === "REBOOT"   ? Theme.blue
                                                  : modelData.label === "SHUTDOWN" ? Theme.powerRed
                                                  : modelData.label === "BIOS"     ? Theme.mauve
                                                  : Theme.lavender

                    Layout.fillWidth: true
                    height: Theme.scaled(80)

                    property bool isSelected: index === root.selectedIndex

                    color: isSelected
                           ? powerBtn.accent
                           : (m.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground)
                    radius: isSelected ? Theme.scaled(20) : Theme.scaled(16)
                    border.color: isSelected ? "transparent" : (m.containsMouse ? powerBtn.accent : Theme.glassBorder)
                    border.width: 1

                    scale: m.pressed ? 0.95 : 1.0
                    Behavior on radius { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.animInstant } }
                    Behavior on border.color { ColorAnimation { duration: Theme.animInstant } }

                    MouseArea {
                        id: m
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = index
                        onClicked: root.executeAction(powerBtn.modelData)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.scaled(14)
                        anchors.rightMargin: Theme.scaled(12)
                        spacing: Theme.scaled(12)

                        Rectangle {
                            width: Theme.scaled(40)
                            height: Theme.scaled(40)
                            radius: Theme.scaled(13)
                            color: powerBtn.isSelected
                                ? Qt.alpha(Colors.on_primary, 0.16)
                                : Qt.rgba(powerBtn.accent.r, powerBtn.accent.g, powerBtn.accent.b, m.containsMouse ? 0.22 : 0.14)

                            Text {
                                anchors.centerIn: parent
                                text: powerBtn.modelData.icon
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(20)
                                color: powerBtn.isSelected ? Colors.on_primary : powerBtn.accent
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.scaled(2)

                            Text {
                                text: powerBtn.modelData.title
                                font.pixelSize: Theme.scaled(12.5)
                                font.weight: Font.Bold
                                color: powerBtn.isSelected ? Colors.on_primary : Theme.text
                            }

                            Text {
                                text: powerBtn.modelData.desc
                                font.pixelSize: Theme.scaled(10)
                                color: powerBtn.isSelected ? Qt.alpha(Colors.on_primary, 0.82) : Theme.subtext0
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Theme.scaled(4)
            text: "Arrow keys to navigate  •  Enter to run"
            font.pixelSize: Theme.scaled(10)
            color: Theme.subtext1
            opacity: 0.75
        }
    }

    Item { Layout.fillHeight: true }
}
