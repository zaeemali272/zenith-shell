import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../bar/Menu/components"
import "../../" as Shell
import "../../services"

Rectangle {
    id: clipboardResultsView
    height: Math.min(360, Math.max(54, DynamicIslandService.displayedClips.length * 48 + 12))
    implicitHeight: height
    radius: Shell.Theme.scaled(14)
    visible: DynamicIslandService.activeMode === "clipboard"
    color: Shell.Theme.glassBackground
    border.color: Shell.Theme.glassBorder
    border.width: 1
    antialiasing: true

    // Top centered accent shimmer rim
    Rectangle {
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width * 0.55, Shell.Theme.scaled(280))
        height: 2
        radius: 1
        opacity: 0.75
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Shell.Theme.accentColor }
            GradientStop { position: 1.0; color: "transparent" }
        }
        z: 5
    }

    ListView {
        id: clipListView
        reuseItems: true
        FastWheel {}
        anchors.fill: parent
        anchors.margins: 6
        clip: true
        model: DynamicIslandService.displayedClips
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: DynamicIslandService.selectedIndex

        ScrollBar.vertical: ScrollBar {
            parent: clipListView
            anchors.top: clipListView.top
            anchors.bottom: clipListView.bottom
            anchors.right: clipListView.right
            anchors.rightMargin: 1
            policy: ScrollBar.AsNeeded
            width: 3
            contentItem: Rectangle { radius: 999; color: Shell.Theme.accentColor; opacity: 0.6 }
        }

        visible: DynamicIslandService.displayedClips.length > 0

        delegate: Rectangle {
            id: clipDelegate
            width: clipListView.width
            height: 44
            radius: Shell.Theme.scaled(10)

            required property var modelData
            required property int index

            readonly property bool isSelected: index === DynamicIslandService.selectedIndex
            readonly property bool isDeleteFocused: isSelected && (delMouse.containsMouse || DynamicIslandService.deleteFocused)

            color: isSelected
                ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.20)
                : ((rowMouse.containsMouse || delMouse.containsMouse) ? Shell.Theme.cardBackgroundHover : "transparent")

            border.color: isSelected ? Shell.Theme.accentColor : "transparent"
            scale: (rowMouse.pressed || delMouse.pressed) ? 0.98 : 1.0

            Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
            Behavior on border.color { ColorAnimation { duration: Shell.Theme.animInstant } }

            MouseArea {
                id: rowMouse
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: deleteBtn.left
                anchors.rightMargin: Shell.Theme.scaled(4)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onEntered: {
                    DynamicIslandService.selectedIndex = index;
                    DynamicIslandService.deleteFocused = false;
                }
                onClicked: {
                    let item = DynamicIslandService.displayedClips[index] || clipDelegate.modelData;
                    DynamicIslandService.copyClipItem(item);
                }
            }

            RowLayout {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.right: deleteBtn.left
                anchors.rightMargin: Shell.Theme.scaled(8)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Text {
                    text: "󰅍"
                    font.family: Shell.Theme.iconFont
                    font.pixelSize: Shell.Theme.scaled(20)
                    color: clipDelegate.isSelected ? Shell.Theme.accentColor : Shell.Theme.subtext0
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: (clipDelegate.modelData && clipDelegate.modelData.preview) ? clipDelegate.modelData.preview : ""
                    color: clipDelegate.isSelected ? Shell.Theme.text : Shell.Theme.subtext0
                    font.pixelSize: Shell.Theme.scaled(12)
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            Rectangle {
                id: deleteBtn
                anchors.right: parent.right
                anchors.rightMargin: Shell.Theme.scaled(6)
                anchors.verticalCenter: parent.verticalCenter
                width: Shell.Theme.scaled(32)
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(8)
                z: 20

                color: clipDelegate.isDeleteFocused ? Qt.rgba(255, 255, 255, 0.16) : "transparent"
                border.color: clipDelegate.isDeleteFocused ? Qt.rgba(255, 255, 255, 0.32) : "transparent"
                border.width: 1
                scale: delMouse.pressed ? 0.90 : (clipDelegate.isDeleteFocused ? 1.05 : 1.0)

                Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
                Behavior on border.color { ColorAnimation { duration: Shell.Theme.animInstant } }

                Text {
                    anchors.centerIn: parent
                    text: "󰆴"
                    font.family: Shell.Theme.iconFont
                    font.pixelSize: Shell.Theme.scaled(17)
                    color: clipDelegate.isDeleteFocused ? Shell.Theme.subtext0 : (clipDelegate.isSelected ? Shell.Theme.text : Shell.Theme.subtext0)
                    opacity: delMouse.pressed ? 0.6 : 1.0
                    Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
                    Behavior on opacity { NumberAnimation { duration: Shell.Theme.animInstant } }
                }

                MouseArea {
                    id: delMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    preventStealing: true

                    onEntered: {
                        DynamicIslandService.selectedIndex = index;
                        DynamicIslandService.deleteFocused = true;
                    }
                    onExited: {
                        DynamicIslandService.deleteFocused = false;
                    }
                    onClicked: (mouse) => {
                        mouse.accepted = true;
                        let item = DynamicIslandService.displayedClips[index] || clipDelegate.modelData;
                        DynamicIslandService.deleteClipItem(item);
                    }
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: DynamicIslandService.displayedClips.length === 0
        text: "No clipboard history found"
        color: Shell.Theme.subtext0
        font.pixelSize: Shell.Theme.scaled(13)
    }
}
