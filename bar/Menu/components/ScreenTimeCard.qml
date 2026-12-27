import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../services"
import "../../../Settings"
import "../../../components"

Rectangle {
    id: stCard

    property bool activeWave: visible
    signal opened()

    visible: WidgetSettings.enableScreenTime
    Layout.fillWidth: true
    implicitHeight: stCol.implicitHeight + Theme.scaled(22)
    radius: Theme.cardRadius
    color: stMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground
    border.color: stMouse.containsMouse
        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.55)
        : Theme.glassBorder
    border.width: 1
    antialiasing: true
    scale: stMouse.pressed ? 0.985 : 1.0

    Behavior on color { ColorAnimation { duration: Theme.animInstant } }
    Behavior on border.color { ColorAnimation { duration: Theme.animInstant } }
    Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }

    readonly property var topApps: (ScreenTimeService.appBreakdown || []).slice(0, 3)
    readonly property var appColors: [Theme.accentColor, Theme.lavender, Theme.blue]

    MouseArea {
        id: stMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            stCard.opened();
            ScreenTimeService.windowOpen = true;
        }
    }

    ColumnLayout {
        id: stCol
        anchors.fill: parent
        anchors.margins: Theme.scaled(12)
        spacing: Theme.scaled(8)

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(8)

            Rectangle {
                width: Theme.scaled(24)
                height: Theme.scaled(24)
                radius: 999
                color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.16)
                Text {
                    anchors.centerIn: parent
                    text: "󰔟"
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(13)
                    color: Theme.accentColor
                }
            }

            ColumnLayout {
                spacing: 0
                Text {
                    text: "Screen Time"
                    color: Theme.text
                    font.pixelSize: Theme.scaled(12)
                    font.weight: Font.DemiBold
                }
                Text {
                    visible: stMouse.containsMouse
                    text: "Click for full breakdown 󰁔"
                    color: Theme.accentColor
                    font.pixelSize: Theme.scaled(9)
                }
            }

            Item { Layout.fillWidth: true }

            Text {
                text: ScreenTimeService.todayFormatted
                color: Theme.text
                font.pixelSize: Theme.scaled(13.5)
                font.weight: Font.Bold
                font.family: "JetBrains Mono"
            }

            Rectangle {
                implicitWidth: pctLbl.implicitWidth + Theme.scaled(10)
                height: Theme.scaled(20)
                radius: 999
                color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.16)
                Text {
                    id: pctLbl
                    anchors.centerIn: parent
                    text: Math.round(ScreenTimeService.dailyProgress * 100) + "%"
                    color: Theme.accentColor
                    font.pixelSize: Theme.scaled(9.5)
                    font.weight: Font.Bold
                    font.family: "JetBrains Mono"
                }
            }
        }

        // Daily 24h wave progress
        SquigglyLine {
            Layout.fillWidth: true
            implicitHeight: Theme.scaled(10)
            progress: Math.max(0, Math.min(1, ScreenTimeService.dailyProgress))
            active: stCard.activeWave && ScreenTimeService.dailyProgress > 0
            activeColor: Theme.accentColor
            trackColor: Qt.rgba(1, 1, 1, 0.10)
            strokeWidth: Theme.scaled(2.4)
            trackWidth: Theme.scaled(2.0)
            waveAmplitude: Theme.scaled(1.3)
            waveFrequency: 0.22
        }

        // Segmented Top Apps Breakdown (bar + compact chips)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(6)
            visible: stCard.topApps.length > 0

            Rectangle {
                Layout.fillWidth: true
                height: Theme.scaled(5)
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.06)
                clip: true

                Row {
                    anchors.fill: parent
                    spacing: Theme.scaled(2)
                    Repeater {
                        model: stCard.topApps
                        delegate: Rectangle {
                            required property int index
                            required property var modelData
                            height: parent.height
                            width: Math.max(Theme.scaled(6), parent.width * Math.max(0.05, Math.min(1, modelData ? (modelData.ratio || 0) : 0)))
                            radius: height / 2
                            color: stCard.appColors[index % stCard.appColors.length]
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(6)

                Repeater {
                    model: stCard.topApps
                    delegate: Rectangle {
                        required property int index
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: Theme.scaled(24)
                        radius: Theme.scaled(8)
                        color: Qt.rgba(1, 1, 1, 0.04)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.scaled(7)
                            anchors.rightMargin: Theme.scaled(7)
                            spacing: Theme.scaled(5)

                            Rectangle {
                                width: Theme.scaled(6)
                                height: Theme.scaled(6)
                                radius: 3
                                color: stCard.appColors[index % stCard.appColors.length]
                            }
                            Text {
                                text: modelData ? (modelData.name || modelData.appId || "App") : ""
                                color: Theme.text
                                font.pixelSize: Theme.scaled(9.5)
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                Layout.fillWidth: true
                            }
                            Text {
                                text: modelData ? (modelData.formatted || "") : ""
                                color: Theme.subtext0
                                font.pixelSize: Theme.scaled(9.5)
                                font.weight: Font.DemiBold
                                font.family: "JetBrains Mono"
                            }
                        }
                    }
                }
            }
        }

        // Session & Uptime Chips
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(8)

            Repeater {
                model: [
                    { icon: "󰍹", label: "Session", val: ScreenTimeService.sessionFormatted, col: Theme.lavender },
                    { icon: "󰅐", label: "Uptime",  val: ScreenTimeService.uptimeFormatted,  col: Theme.blue }
                ]
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: Theme.scaled(26)
                    radius: Theme.scaled(9)
                    color: Qt.rgba(1, 1, 1, 0.045)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.scaled(8)
                        anchors.rightMargin: Theme.scaled(8)
                        spacing: Theme.scaled(6)

                        Text {
                            text: modelData ? modelData.icon : ""
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(12)
                            color: modelData ? modelData.col : Theme.accentColor
                        }
                        Text {
                            text: modelData ? modelData.label : ""
                            color: Theme.subtext0
                            font.pixelSize: Theme.scaled(10)
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: modelData ? modelData.val : ""
                            color: Theme.text
                            font.pixelSize: Theme.scaled(10.5)
                            font.weight: Font.DemiBold
                            font.family: "JetBrains Mono"
                        }
                    }
                }
            }
        }
    }
}
