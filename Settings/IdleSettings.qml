pragma Singleton
import QtQuick

// Idle behaviour, in seconds. 0 disables a step. The order is the usual one:
// lock first, then screen off, then (optionally) suspend.
QtObject {
    property int lockTimeout: 300
    property int screenOffTimeout: 420
    property int lockedScreenOffTimeout: 30
    property int suspendTimeout: 1800

    // Do not go idle while something is playing / while on mains power.
    property bool inhibitWhenAudio: true
    property bool inhibitWhenCharging: false

    // Lock screen look & layout
    property bool blurBackground: true
    property string profilePicture: ""   // empty: ~/.face, then the repo's profilePicture
    property string lockIdleWidget: "quote" // "quote" | "commits" | "countdown" | "hide"
    property string lockGitRepo: "~/zenith"
    property bool lockShowMedia: true
    property bool lockShowVisualizer: true
    property bool lockShowWeather: true
    property bool lockShowClock: true
    property bool lockShowSnake: true
    property bool lockShowSystem: true
    property bool lockShowScreenTime: true
    property bool lockShowNotifications: true
}
