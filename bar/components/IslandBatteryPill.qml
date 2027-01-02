import QtQuick
import QtQuick.Layouts
import "../.."

// Dynamic Island battery event pill (charging / full / low / conservative).
RowLayout {
    id: pill

    property bool active: false
    property string kind: ""
    property string label: ""
    property int percent: 0
    property color accentColor: "#34c759"

    anchors.fill: parent
    anchors.leftMargin: Theme.scaled(12)
    anchors.rightMargin: Theme.scaled(12)
    spacing: Theme.scaled(8)
    opacity: pill.active ? 1.0 : 0.0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }

    Text {
        font.family: Theme.iconFont
        font.pixelSize: Theme.scaled(15)
        color: pill.accentColor
        Layout.alignment: Qt.AlignVCenter
        text: {
            if (pill.kind === "charging") return "󰂄";
            if (pill.kind === "full" || pill.kind === "conservative") return "󰁹";
            if (pill.kind === "low") return "󰂃";
            return "󰁿";
        }
    }

    Text {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.scaled(12)
        font.weight: Font.DemiBold
        color: "#ffffff"
        text: pill.label
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        font.family: "JetBrains Mono"
        font.pixelSize: Theme.scaled(11)
        font.weight: Font.DemiBold
        color: pill.accentColor
        text: pill.percent + "%"
    }
}
