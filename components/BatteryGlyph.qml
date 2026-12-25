import QtQuick
import ".."

// Crisp iOS/macOS-style pill-rounded battery glyph with pixel-snapped fill and charging bolt.
Item {
    id: root

    property int percentage: 100
    property bool charging: false
    property color iconColor: Theme.barIconColor

    implicitWidth: Math.round(Theme.scaled(20))
    implicitHeight: Math.round(Theme.scaled(12))

    readonly property real clampedPct: Math.max(0, Math.min(100, percentage)) / 100.0
    readonly property int borderW: Math.max(1, Math.round(Theme.scaled(1.5)))
    readonly property int nubW: Math.max(2, Math.round(Theme.scaled(2)))
    readonly property int gapW: 1

    Row {
        anchors.centerIn: parent
        spacing: root.gapW

        Rectangle {
            id: body
            width: root.implicitWidth - root.nubW - root.gapW
            height: root.implicitHeight
            radius: Math.round(height * 0.41)
            color: Qt.rgba(root.iconColor.r, root.iconColor.g, root.iconColor.b, 0.14)
            border.color: root.iconColor
            border.width: root.borderW
            antialiasing: true

            // Inner rounded clip area so the fill hugs the outer capsule evenly
            Rectangle {
                id: innerTrack
                anchors.fill: parent
                anchors.margins: root.borderW + 1
                radius: Math.max(1, body.radius - root.borderW - 1)
                color: "transparent"
                clip: true

                Rectangle {
                    id: fillBar
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.round(parent.width * root.clampedPct)
                    radius: root.clampedPct >= 0.96 ? innerTrack.radius : Math.max(1, Math.round(innerTrack.radius * 0.6))
                    color: root.iconColor
                    antialiasing: true
                    Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.InOutCubic } }
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
            }

            Text {
                visible: root.charging
                anchors.centerIn: parent
                text: "󱐋"
                font.family: Theme.iconFont
                font.pixelSize: Math.max(8, Math.round(body.height * 0.78))
                color: root.clampedPct > 0.48 ? Colors.on_primary : root.iconColor
                style: Text.Outline
                styleColor: Qt.rgba(0, 0, 0, 0.40)
            }
        }

        // Crisp rounded positive terminal nub
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: root.nubW
            height: Math.max(4, Math.round(body.height * 0.42))
            radius: Math.round(width / 2)
            color: Qt.rgba(root.iconColor.r, root.iconColor.g, root.iconColor.b, 0.85)
            antialiasing: true
        }
    }
}
