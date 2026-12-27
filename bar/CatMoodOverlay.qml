import QtQuick
import ".."

Item {
    id: moodOverlay
    property string mood: "normal"
    property bool paused: false

    visible: mood === "vibing" || mood === "sleepy"
    property real phase: 0

    Timer {
        interval: 60
        repeat: true
        running: moodOverlay.visible && !moodOverlay.paused
        onTriggered: moodOverlay.phase = (moodOverlay.phase + 0.14) % (Math.PI * 2)
    }

    // Floating music notes when vibing
    Text {
        visible: moodOverlay.mood === "vibing"
        text: "♪"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.scaled(10)
        font.bold: true
        color: "#c084fc"
        x: parent.width * 0.68 + Math.sin(moodOverlay.phase) * Theme.scaled(2)
        y: Theme.scaled(1) - Math.abs(Math.sin(moodOverlay.phase)) * Theme.scaled(3)
        opacity: 0.75 + 0.25 * Math.cos(moodOverlay.phase)
    }

    Text {
        visible: moodOverlay.mood === "vibing"
        text: "♫"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.scaled(9)
        font.bold: true
        color: "#e879f9"
        x: parent.width * 0.16 + Math.cos(moodOverlay.phase) * Theme.scaled(2)
        y: Theme.scaled(2) - Math.abs(Math.cos(moodOverlay.phase)) * Theme.scaled(3)
        opacity: 0.75 + 0.25 * Math.sin(moodOverlay.phase)
    }

    // Floating Zzz when sleepy (low battery)
    Text {
        visible: moodOverlay.mood === "sleepy"
        text: "z"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.scaled(9)
        font.bold: true
        color: Theme.subtext0
        x: parent.width * 0.68
        y: Theme.scaled(4) - ((moodOverlay.phase / (Math.PI * 2)) * Theme.scaled(6))
        opacity: 1.0 - (moodOverlay.phase / (Math.PI * 2)) * 0.7
    }

    Text {
        visible: moodOverlay.mood === "sleepy"
        text: "Z"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.scaled(10)
        font.bold: true
        color: Theme.subtext0
        x: parent.width * 0.78
        y: Theme.scaled(1) - (((moodOverlay.phase + Math.PI) % (Math.PI * 2)) / (Math.PI * 2)) * Theme.scaled(6)
        opacity: 1.0 - (((moodOverlay.phase + Math.PI) % (Math.PI * 2)) / (Math.PI * 2)) * 0.7
    }
}
