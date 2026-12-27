import QtQuick
import QtQuick.Effects
import Quickshell
import "../../" as Shell // To access Theme
import ".."     // This imports the parent directory where iconfetcher.qml lives

Item {
    id: root
    
    property string appName: ""
    property string desktopEntry: ""
    property string iconName: ""

    // Call the Singleton directly using its QML file name type (IconsFetcher)
    readonly property string resolvedSource: {
        if (!root.appName && !root.desktopEntry && !root.iconName) return "";
        let src = IconsFetcher.getValidIcon(root.appName, root.desktopEntry, root.iconName);
        return src;
    }
    readonly property bool showLetter: resolvedSource === "" || resolvedSource === "image://icon/application-x-executable" || icon.status === Image.Error

    Image {
        id: icon
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        smooth: true
        asynchronous: true
        visible: false
        source: root.resolvedSource
        sourceSize: Qt.size(Math.max(16, Math.round((width > 0 ? width : 32) * (Screen.devicePixelRatio || 1))),
                            Math.max(16, Math.round((height > 0 ? height : 32) * (Screen.devicePixelRatio || 1))))
        autoTransform: true
    }

    Rectangle {
        id: iconMask
        anchors.fill: parent
        radius: Math.max(4, width / 4)
        color: "white"
        layer.enabled: true
        antialiasing: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: icon
        maskEnabled: true
        maskSource: iconMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        visible: !root.showLetter && icon.status === Image.Ready
    }

    Rectangle {
        anchors.fill: parent
        visible: root.showLetter
        color: (Shell.Theme && Shell.Theme.surface0) ? Shell.Theme.surface0 : "#252525"
        radius: width / 4
        border.color: (Shell.Theme && Shell.Theme.surface1) ? Shell.Theme.surface1 : "#353535"
        border.width: 1

        Text {
            anchors.centerIn: parent
            text: (root.appName && root.appName !== "") ? root.appName.charAt(0).toUpperCase() : "?"
            font.pixelSize: parent.height * 0.6
            font.weight: Font.DemiBold
            color: (Shell.Theme && Shell.Theme.text) ? Shell.Theme.text : "#cba6f7"
        }
    }
}