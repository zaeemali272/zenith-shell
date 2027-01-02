// bar/Right/TrayItem.qml
//
// Design note: this deliberately does NOT try to move windows between
// Hyprland workspaces to fake show/hide. That fights Electron/Chromium's
// own window lifecycle and is unreliable across apps. Instead it always
// calls the StatusNotifierItem's Activate()/SecondaryActivate() methods,
// which is the actual protocol signal apps use to know "become visible /
// toggle visibility now". Well-behaved tray apps (including most Electron
// apps, when the app itself implements tray support properly) handle this
// correctly on their own. Apps that don't (e.g. plain Discord on Linux)
// need to be fixed at the app level (see the settings note below), not
// papered over here.

import "../.."
import "../../Settings"
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Services.SystemTray

MouseArea {
    id: root

    property var item
    property var menuRef

    visible: root.item !== undefined && root.item !== null
    implicitWidth: visible ? Theme.iconSize + Theme.scaled(8) : 0
    implicitHeight: visible ? Theme.pillHeight : 0
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    scale: root.pressed ? 0.92 : 1.0
    Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

    onClicked: (mouse) => {
        if (!root.item) return;

        if (mouse.button === Qt.LeftButton) {
            try {
                if (typeof root.item.activate === "function") {
                    root.item.activate();
                }
            } catch (e) {
                console.warn("Tray activate error:", e);
            }
        } else if (mouse.button === Qt.RightButton) {
            if (root.item.hasMenu && menuRef) {
                let edge = Theme.barIsVertical ? (Theme.barIsLeft ? Edges.Right : Edges.Left) : Edges.Bottom;
                menuRef.openFor(root.item, root, edge);
            } else {
                try {
                    if (typeof root.item.contextMenu === "function") {
                        root.item.contextMenu(0, 0);
                    } else if (typeof root.item.secondaryActivate === "function") {
                        root.item.secondaryActivate();
                    }
                } catch (e) {
                    console.warn("Tray contextMenu error:", e);
                }
            }
        } else if (mouse.button === Qt.MiddleButton) {
            try {
                if (typeof root.item.secondaryActivate === "function") {
                    root.item.secondaryActivate();
                }
            } catch (e) {
                console.warn("Tray secondaryActivate error:", e);
            }
        }
    }

    // Icon Container
    Item {
        anchors.centerIn: parent
        width: Theme.iconSize
        height: Theme.iconSize
        opacity: root.containsMouse ? 0.70 : 1.0
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

        Image {
            id: trayIcon

            anchors.fill: parent
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            layer.enabled: BarSettings.grayscaleTrayIcons || BarSettings.themedTrayIcons || BarSettings.trayIconBrightness !== 0
            layer.effect: MultiEffect {
                saturation: BarSettings.grayscaleTrayIcons ? -1.0 : 0.0
                colorization: BarSettings.themedTrayIcons ? 1.0 : 0.0
                colorizationColor: Theme.barIconColor
                brightness: Math.max(-1.0, Math.min(1.0, BarSettings.trayIconBrightness / 100.0))
            }
            sourceSize: Qt.size(Math.max(16, Math.round(Theme.iconSize * (Screen.devicePixelRatio || 1))),
                                Math.max(16, Math.round(Theme.iconSize * (Screen.devicePixelRatio || 1))))

            source: {
                if (!root.item) return "";

                var icon = root.item.icon;
                var iconName = "";

                if (icon !== null && icon !== undefined) {
                    iconName = String(icon);
                    if (iconName.startsWith("image://") || iconName.startsWith("/") || iconName.startsWith("file://"))
                        return iconName;
                }

                if (root.item.iconPixmap && !iconName) {
                    return "image://qspixmap/" + root.item.id;
                }

                if (iconName) {
                    if (iconName.endsWith("-symbolic")) {
                        return "image://icon/" + iconName;
                    }
                    if (Quickshell.hasThemeIcon(iconName + "-symbolic")) {
                        return "image://icon/" + iconName + "-symbolic";
                    }
                    return "image://icon/" + iconName;
                }

                return "";
            }

            onStatusChanged: {
                if (status === Image.Error) {
                    let iconName = String(root.item && root.item.icon ? root.item.icon : "");
                    if (iconName && !iconName.includes("://") && !iconName.startsWith("/")) {
                        if (!iconName.endsWith("-symbolic") && Quickshell.hasThemeIcon(iconName + "-symbolic")) {
                            source = "image://icon/" + iconName + "-symbolic";
                            return;
                        }
                        let quickshellSource = Quickshell.iconPath(iconName + "-symbolic") || Quickshell.iconPath(iconName);
                        if (quickshellSource && source.toString() !== quickshellSource) {
                            source = quickshellSource;
                            return;
                        }
                    }
                    let genericApp = Quickshell.iconPath("application-x-executable-symbolic") || Quickshell.iconPath("application-x-executable");
                    if (genericApp && source.toString() !== genericApp) {
                        source = genericApp;
                    }
                }
            }
        }

        // Fallback text glyph if image fails completely
        Text {
            anchors.centerIn: parent
            text: "󰏤"
            font.family: Theme.iconFont
            font.pixelSize: Theme.iconSize
            color: Theme.accentColor
            visible: trayIcon.status === Image.Error && trayIcon.source.toString() === ""
        }
    }

    // Attention indicator dot (NeedsAttention status)
    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: Theme.scaled(3)
        anchors.right: parent.right
        anchors.rightMargin: Theme.scaled(2)
        width: Theme.scaled(6)
        height: Theme.scaled(6)
        radius: width / 2
        color: Theme.red
        border.color: Theme.surface0
        border.width: 1
        visible: root.item !== undefined && root.item !== null && (root.item.status === Status.NeedsAttention || root.item.status === 2)

        SequentialAnimation on opacity {
            running: parent.visible
            loops: Animation.Infinite
            NumberAnimation { from: 1.0; to: 0.3; duration: 600; easing.type: Easing.InOutSine }
            NumberAnimation { from: 0.3; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
        }
    }
}
