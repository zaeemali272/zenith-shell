import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../.."
import "../../../"
import "../../../services"

Item {
    id: root
    property string activeTool: CenterState.focusTool

    onActiveToolChanged: CenterState.focusTool = activeTool

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.scaled(20)

        // Tools Tabs
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(8)
            Repeater {
                model: ["Todo", "Notes", "Roadmap", "Timer", "Mail", "Services"]
                delegate: Rectangle {
                    id: toolTabRect
                    implicitWidth: tabRow.implicitWidth + Theme.scaled(26)
                    height: Theme.scaled(32)
                    radius: Theme.bubbleRadiusPill
                    color: root.activeTool === modelData ? Theme.accentColor : (toolTabMouse.containsMouse ? Theme.cardBackgroundHover : "transparent")
                    border.width: 0
                    antialiasing: true
                    scale: toolTabMouse.pressed ? 0.94 : 1.0

                    Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.animInstant } }

                    Row {
                        id: tabRow
                        anchors.centerIn: parent
                        spacing: Theme.scaled(7)

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData === "Services" ? "󰒍" : (modelData === "Todo" ? "󰄲" : (modelData === "Notes" ? "󱞁" : (modelData === "Roadmap" ? "󰙅" : (modelData === "Mail" ? "󰇮" : "󱎫"))))
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(14)
                            color: root.activeTool === modelData ? Colors.on_primary : (toolTabMouse.containsMouse ? Theme.text : Theme.subtext0)
                        }

                        Text { 
                            id: toolTabText
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData === "Services" ? "Services" : (modelData === "Todo" ? "Tasks" : (modelData === "Mail" ? "Mail" : modelData))
                            font.pixelSize: Theme.scaled(11)
                            font.weight: Font.DemiBold
                            color: root.activeTool === modelData ? Colors.on_primary : (toolTabMouse.containsMouse ? Theme.text : Theme.subtext0) 
                        }
                    }

                    MouseArea { 
                        id: toolTabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeTool = modelData 
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        StackLayout {
            id: toolStack
            Layout.fillWidth: true; Layout.fillHeight: true
            currentIndex: ["Todo", "Notes", "Roadmap", "Timer", "Mail", "Services"].indexOf(root.activeTool)

            TodoContent { id: todoContent; Layout.fillWidth: true; Layout.fillHeight: true }
            Loader {
                Layout.fillWidth: true; Layout.fillHeight: true
                property bool hasBeenActive: false
                onActiveChanged: if (active) hasBeenActive = true
                active: root.activeTool === "Notes" || hasBeenActive
                sourceComponent: Component { NotesContent {} }
            }

            Loader {
                id: roadmapLoader
                Layout.fillWidth: true; Layout.fillHeight: true
                property bool hasBeenActive: false
                active: root.activeTool === "Roadmap" || hasBeenActive
                onActiveChanged: if (active) hasBeenActive = true
                sourceComponent: Component { RoadmapContent {} }
            }

            TimerContent { id: timerContent; Layout.fillWidth: true; Layout.fillHeight: true }

            Loader {
                id: mailLoader
                Layout.fillWidth: true; Layout.fillHeight: true
                property bool hasBeenActive: false
                active: root.activeTool === "Mail" || hasBeenActive
                onActiveChanged: if (active) hasBeenActive = true
                sourceComponent: Component { MailContent {} }
            }

            Loader {
                id: servicesLoader
                Layout.fillWidth: true; Layout.fillHeight: true
                property bool hasBeenActive: false
                active: root.activeTool === "Services" || hasBeenActive
                onActiveChanged: if (active) hasBeenActive = true
                sourceComponent: Component { ServicesContent {} }
            }
        }

    }

    function handleKeys(event) {
        if (root.activeTool === "Todo" && typeof todoContent.handleKeys === 'function') {
            todoContent.handleKeys(event);
        } else if (root.activeTool === "Timer" && typeof timerContent.handleKeys === 'function') {
            timerContent.handleKeys(event);
        }
    }

    function resetScroll() {
        root.activeTool = "Todo";
    }
}
