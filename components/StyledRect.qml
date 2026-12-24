import QtQuick
import ".." as Shell

// Rectangle with smooth theme/state color transitions.
Rectangle {
    id: root

    color: "transparent"
    antialiasing: true

    Behavior on color {
        ColorAnimation {
            duration: Shell.Theme.animEffects
            easing.type: Shell.Theme.animEasing
        }
    }

    Behavior on border.color {
        ColorAnimation {
            duration: Shell.Theme.animEffects
            easing.type: Shell.Theme.animEasing
        }
    }
}
