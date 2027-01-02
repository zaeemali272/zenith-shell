pragma Singleton
import "."
import QtQuick

QtObject {
    property bool enableNotifications: true
    property bool fullscreenNotification: true
    property bool fullscreenOSD: true
    property bool soundEnabled: true
    property string soundPreset: "message-new-instant"
    property bool batteryLowSoundEnabled: true
}
