import QtQuick
import QtQuick.Controls
import "../../bar/Menu/components"
import "../../" as Shell
import "../../services"

Rectangle {
    id: emojiResultsView
    height: 320
    implicitHeight: height
    radius: Shell.Theme.scaled(14)
    visible: DynamicIslandService.activeMode === "emoji"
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

    Column {
        id: emojiColumn
        width: parent.width - 16
        height: parent.height - 16
        x: 8
        y: 8
        spacing: 8

        ScrollView {
            width: parent.width
            height: 30
            contentHeight: 30
            clip: true
            ScrollBar.vertical.policy: ScrollBar.AlwaysOff
            ScrollBar.horizontal.policy: ScrollBar.AsNeeded

            Row {
                spacing: 6
                height: 26

                Repeater {
                    model: DynamicIslandService.emojiCategories
                    delegate: Rectangle {
                        height: 24
                        width: catText.implicitWidth + 15
                        radius: 12
                        color: DynamicIslandService.selectedCategory === modelData
                            ? Shell.Theme.accentColor
                            : (catMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                        border.width: 0
                        scale: catMouse.pressed ? 0.94 : 1.0

                        Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }

                        Text {
                            id: catText
                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: Shell.Theme.scaled(11)
                            font.weight: DynamicIslandService.selectedCategory === modelData ? Font.DemiBold : Font.Normal
                            color: DynamicIslandService.selectedCategory === modelData
                                ? ((Shell.Colors && Shell.Colors.on_primary) ? Shell.Colors.on_primary : "#ffffff")
                                : Shell.Theme.text
                        }

                        MouseArea {
                            id: catMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: DynamicIslandService.setCategory(modelData)
                        }
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: parent.height - 38

            GridView {
                id: emojiGrid
                FastWheel {}
                anchors.fill: parent
                cellWidth: 48
                cellHeight: 48
                clip: true
                model: DynamicIslandService.displayedEmojis
                currentIndex: DynamicIslandService.selectedIndex

                visible: DynamicIslandService.displayedEmojis.length > 0

                delegate: Rectangle {
                    id: emojiDelegate
                    width: 44
                    height: 44
                    radius: 8

                    required property var modelData
                    required property int index

                    readonly property bool isSelected: index === DynamicIslandService.selectedIndex

                    color: isSelected
                        ? Shell.Theme.accentColor
                        : (eMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                    scale: eMouse.pressed ? 0.92 : 1.0

                    Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }

                    Text {
                        anchors.centerIn: parent
                        text: (emojiDelegate.modelData && emojiDelegate.modelData.emoji) ? emojiDelegate.modelData.emoji : ""
                        font.pixelSize: 26
                    }

                    MouseArea {
                        id: eMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: DynamicIslandService.selectedIndex = index
                        onClicked: DynamicIslandService.copyEmoji(emojiDelegate.modelData.emoji)
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: DynamicIslandService.displayedEmojis.length === 0
                text: "No emojis found"
                color: Shell.Theme.subtext0
                font.pixelSize: Shell.Theme.scaled(13)
            }
        }
    }
}
