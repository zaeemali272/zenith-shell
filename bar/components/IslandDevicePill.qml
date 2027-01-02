import QtQuick
import QtQuick.Layouts
import "../.."

// Dynamic Island device / network connectivity pill (Bluetooth / Wi-Fi).
RowLayout {
    id: pill

    property bool active: false
    property string kind: ""
    property string deviceName: ""
    property string deviceIcon: ""
    property bool connected: false
    property color connectedColor: "#34c759"
    property color disconnectedColor: "#ff3b30"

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
        color: pill.connected ? pill.connectedColor : pill.disconnectedColor
        Layout.alignment: Qt.AlignVCenter
        text: {
            if (pill.kind === "wifi") return pill.connected ? "󰤨" : "󰤮";
            let ic = (pill.deviceIcon || "").toLowerCase();
            if (ic.includes("headset") || ic.includes("headphone") || ic.includes("earbud") || ic.includes("audio")) return "󰋋";
            if (ic.includes("mouse")) return "󰍽";
            if (ic.includes("keyboard")) return "󰌌";
            return pill.connected ? "󰂱" : "󰂲";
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
        text: pill.deviceName
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        font.family: Theme.fontFamily
        font.pixelSize: Theme.scaled(10.5)
        font.weight: Font.DemiBold
        color: pill.connected ? pill.connectedColor : pill.disconnectedColor
        text: pill.connected ? "Connected" : "Disconnected"
    }
}
