import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "components"
import "../" as Shell
import "../services" as Services
import "../bar/Menu"
import "../bar/Menu/components"

MenuWindow {
    id: root

    card: stCard
    cardOrigin: Item.Center
    namespaceName: "zenith-screen-time"

    Rectangle {
        id: stCard
        anchors.centerIn: parent
        width: Math.min(parent.width - Shell.Theme.scaled(48), Shell.Theme.scaled(500))
        height: Math.min(parent.height - Shell.Theme.scaled(72), Shell.Theme.scaled(580))
        radius: Shell.Theme.scaled(22)
        color: Shell.Theme.settingsBackground
        border.color: Shell.Theme.glassBorder
        border.width: 1
        clip: true

        // Top subtle accent glow rim
        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width * 0.5, Shell.Theme.scaled(260))
            height: 2
            radius: 1
            opacity: 0.85
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Shell.Colors.primary }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        // Swallow clicks inside the card so they don't dismiss
        MouseArea {
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.AllButtons
            onPressed: (mouse) => mouse.accepted = true
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Shell.Theme.scaled(18)
            spacing: Shell.Theme.scaled(14)

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: Shell.Theme.scaled(10)

                Rectangle {
                    Layout.preferredWidth: Shell.Theme.scaled(32)
                    Layout.preferredHeight: Shell.Theme.scaled(32)
                    radius: Shell.Theme.scaled(10)
                    color: Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.16)
                    border.color: Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.30)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "󰥔"
                        font.family: Shell.Theme.iconFont
                        font.pixelSize: Shell.Theme.scaled(16)
                        color: Shell.Colors.primary
                    }
                }

                ColumnLayout {
                    spacing: 1
                    Text {
                        text: "Screen Time"
                        color: Shell.Theme.text
                        font.pixelSize: Shell.Theme.scaled(15)
                        font.weight: Font.Bold
                    }
                    Text {
                        text: "Per-app active usage today"
                        color: Shell.Theme.subtext0
                        font.pixelSize: Shell.Theme.scaled(10.5)
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: todayBadge.implicitWidth + Shell.Theme.scaled(14)
                    implicitHeight: Shell.Theme.scaled(22)
                    radius: 999
                    color: Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.15)
                    border.color: Qt.rgba(Shell.Colors.primary.r, Shell.Colors.primary.g, Shell.Colors.primary.b, 0.30)
                    border.width: 1

                    Text {
                        id: todayBadge
                        anchors.centerIn: parent
                        text: "TODAY"
                        font.pixelSize: Shell.Theme.scaled(9)
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                        color: Shell.Colors.primary
                    }
                }

                Rectangle {
                    Layout.preferredWidth: Shell.Theme.scaled(28)
                    Layout.preferredHeight: Shell.Theme.scaled(28)
                    radius: 999
                    color: closeBtnMouse.containsMouse ? Shell.Theme.cardBackgroundHover : Shell.Theme.cardBackground
                    border.color: Shell.Theme.glassBorder
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: Shell.Theme.iconFont
                        font.pixelSize: Shell.Theme.scaled(13)
                        color: closeBtnMouse.containsMouse ? Shell.Theme.text : Shell.Theme.subtext0
                    }

                    MouseArea {
                        id: closeBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.dismissed()
                    }
                }
            }

            // Summary Card (Today, Uptime, Session + 8h Bar)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: summaryCol.implicitHeight + Shell.Theme.scaled(24)
                radius: Shell.Theme.scaled(14)
                color: Shell.Theme.cardBackground
                border.color: Shell.Theme.glassBorder
                border.width: 1

                ColumnLayout {
                    id: summaryCol
                    anchors.fill: parent
                    anchors.margins: Shell.Theme.scaled(12)
                    spacing: Shell.Theme.scaled(10)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Shell.Theme.scaled(10)

                        ColumnLayout {
                            spacing: 1
                            Text {
                                text: Services.ScreenTimeService.todayFormatted
                                color: Shell.Theme.text
                                font.pixelSize: Shell.Theme.scaled(22)
                                font.weight: Font.Bold
                            }
                            Text {
                                text: "of 24h  •  " + Math.round(Services.ScreenTimeService.dailyProgress * 100) + "% used  •  " + Services.ScreenTimeService.remaining24hFormatted + " left"
                                color: Shell.Theme.subtext0
                                font.pixelSize: Shell.Theme.scaled(10)
                            }
                        }

                        Item { Layout.fillWidth: true }

                        RowLayout {
                            spacing: Shell.Theme.scaled(8)

                            Repeater {
                                model: [
                                    { icon: "󰔟", label: "Uptime",  val: Services.ScreenTimeService.uptimeFormatted,  col: Shell.Theme.blue },
                                    { icon: "󰍹", label: "Session", val: Services.ScreenTimeService.sessionFormatted, col: Shell.Theme.lavender }
                                ]

                                Rectangle {
                                    required property var modelData
                                    implicitWidth: miniTileCol.implicitWidth + Shell.Theme.scaled(16)
                                    implicitHeight: miniTileCol.implicitHeight + Shell.Theme.scaled(10)
                                    radius: Shell.Theme.scaled(10)
                                    color: Qt.rgba(255, 255, 255, 0.05)
                                    border.color: Qt.rgba(255, 255, 255, 0.08)
                                    border.width: 1

                                    ColumnLayout {
                                        id: miniTileCol
                                        anchors.centerIn: parent
                                        spacing: 1

                                        RowLayout {
                                            spacing: Shell.Theme.scaled(4)
                                            Text {
                                                text: modelData.icon
                                                font.family: Shell.Theme.iconFont
                                                font.pixelSize: Shell.Theme.scaled(10)
                                                color: modelData.col
                                            }
                                            Text {
                                                text: modelData.label
                                                color: Shell.Theme.subtext0
                                                font.pixelSize: Shell.Theme.scaled(9)
                                            }
                                        }

                                        Text {
                                            text: modelData.val
                                            color: Shell.Theme.text
                                            font.pixelSize: Shell.Theme.scaled(11.5)
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: Shell.Theme.scaled(5)
                        radius: 999
                        color: Qt.rgba(255, 255, 255, 0.1)

                        Rectangle {
                            width: parent.width * Services.ScreenTimeService.dailyProgress
                            height: parent.height
                            radius: 999
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: Shell.Colors.primary }
                                GradientStop { position: 1.0; color: Shell.Colors.secondary }
                            }
                            Behavior on width { NumberAnimation { duration: Shell.Theme.animNormal; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }

            // Apps Breakdown Header
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "APPS"
                    color: Shell.Theme.subtext0
                    font.pixelSize: Shell.Theme.scaled(10)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: Services.ScreenTimeService.appBreakdown.length + (Services.ScreenTimeService.appBreakdown.length === 1 ? " app" : " apps")
                    color: Shell.Theme.subtext0
                    font.pixelSize: Shell.Theme.scaled(10)
                }
            }

            // Per-App List
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: appList
                    anchors.fill: parent
                    clip: true
                    spacing: Shell.Theme.scaled(6)
                    boundsBehavior: Flickable.StopAtBounds
                    FastWheel {}
                    model: Services.ScreenTimeService.appBreakdown
                    visible: Services.ScreenTimeService.appBreakdown.length > 0

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        width: 3
                        contentItem: Rectangle { radius: 999; color: Shell.Theme.accentColor; opacity: 0.6 }
                    }

                    delegate: Rectangle {
                        required property var modelData
                        width: appList.width
                        height: Shell.Theme.scaled(52)
                        radius: Shell.Theme.scaled(12)
                        color: Shell.Theme.cardBackground
                        border.color: Shell.Theme.glassBorder
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Shell.Theme.scaled(10)
                            anchors.rightMargin: Shell.Theme.scaled(12)
                            spacing: Shell.Theme.scaled(10)

                            Rectangle {
                                Layout.preferredWidth: Shell.Theme.scaled(32)
                                Layout.preferredHeight: Shell.Theme.scaled(32)
                                radius: Shell.Theme.scaled(8)
                                color: Qt.rgba(255, 255, 255, 0.06)

                                IconImage {
                                    anchors.centerIn: parent
                                    width: Shell.Theme.scaled(22)
                                    height: Shell.Theme.scaled(22)
                                    appName: modelData.name || ""
                                    desktopEntry: modelData.appId || ""
                                    iconName: (modelData.appId || "").toLowerCase()
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Shell.Theme.scaled(4)

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Shell.Theme.scaled(6)

                                    Text {
                                        text: modelData.name || "Unknown"
                                        color: Shell.Theme.text
                                        font.pixelSize: Shell.Theme.scaled(12.5)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        text: (modelData.share || 0) + "%"
                                        color: Shell.Theme.subtext0
                                        font.pixelSize: Shell.Theme.scaled(10)
                                    }

                                    Text {
                                        text: modelData.formatted || "0s"
                                        color: Shell.Colors.primary
                                        font.pixelSize: Shell.Theme.scaled(11.5)
                                        font.weight: Font.Bold
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: Shell.Theme.scaled(4)
                                    radius: 999
                                    color: Qt.rgba(255, 255, 255, 0.08)

                                    Rectangle {
                                        width: parent.width * (modelData.ratio || 0)
                                        height: parent.height
                                        radius: 999
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: Shell.Colors.primary }
                                            GradientStop { position: 1.0; color: Shell.Colors.secondary }
                                        }
                                        Behavior on width { NumberAnimation { duration: Shell.Theme.animNormal; easing.type: Easing.OutCubic } }
                                    }
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Shell.Theme.scaled(6)
                    visible: Services.ScreenTimeService.appBreakdown.length === 0

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "󰥔"
                        font.family: Shell.Theme.iconFont
                        font.pixelSize: Shell.Theme.scaled(26)
                        color: Shell.Theme.subtext0
                        opacity: 0.6
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Tracking active app usage…"
                        color: Shell.Theme.subtext0
                        font.pixelSize: Shell.Theme.scaled(12)
                    }
                }
            }
        }
    }
}
