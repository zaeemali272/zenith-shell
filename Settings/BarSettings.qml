pragma Singleton
import "."
import QtQuick

QtObject {
    property string backgroundStyle: "default"
    property int height: 30
    property int radius: 18
    property int marginLeft: 5
    property int marginRight: 5
    property int marginTop: 5
    property int marginBottom: 0
    property real opacity: 0.92
    property bool multiMonitor: true
    property bool entryAnimation: true
    property int animationDuration: 100
    property bool grayscaleTrayIcons: false
    property bool themedTrayIcons: false
}
