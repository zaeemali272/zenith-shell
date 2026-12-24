import ".."
import "Left"
import "../services"
import "../Settings"
import QtQuick
import Quickshell

Row {
    spacing: Theme.barIsCombined ? Theme.scaled(8) : Theme.scaled(10)

    readonly property alias activeWinHovered: workspacesItem.activeWinHovered
    readonly property alias activeWinAnchorItem: workspacesItem.activeWinAnchorItem
    readonly property alias hoveredWorkspaceId: workspacesItem.hoveredWorkspaceId
    readonly property alias hoveredWorkspaceName: workspacesItem.hoveredWorkspaceName

    // End-4 style Launcher / Overview button
    Rectangle {
        id: launcherBtn
        visible: BarSettings.showLauncherButton && (Theme.barIsCombined || Theme.barIsFilled)
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.pillHeight - Theme.scaled(4)
        height: Theme.pillHeight - Theme.scaled(4)
        radius: height / 2
        color: launcherMouse.containsMouse
            ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.22)
            : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.12)
        border.color: launcherMouse.containsMouse ? Theme.accentColor : "transparent"
        border.width: 1
        scale: launcherMouse.pressed ? 0.90 : 1.0

        Behavior on color { ColorAnimation { duration: Theme.animInstant } }
        Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

        Text {
            anchors.centerIn: parent
            text: "󱄅"
            font.family: Theme.iconFont
            font.pixelSize: Theme.scaled(15)
            color: Theme.accentColor
        }

        MouseArea {
            id: launcherMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) CenterState.toggle("Default");
                else DynamicIslandService.toggle("launcher");
            }
        }
    }

    Workspaces {
        id: workspacesItem
    }

}
