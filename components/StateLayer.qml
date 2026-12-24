import QtQuick
import ".." as Shell

// Standardized Material-style hover and press feedback overlay.
MouseArea {
    id: root

    property bool disabled: false
    property color stateColor: Shell.Theme.onSurface
    property real radius: parent ? (parent.radius !== undefined ? parent.radius : 0) : 0
    property real hoverOpacity: 0.08
    property real pressOpacity: 0.14
    property bool manualHoverOverride: false

    anchors.fill: parent
    enabled: !disabled
    hoverEnabled: true
    cursorShape: disabled ? Qt.ArrowCursor : Qt.PointingHandCursor

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.stateColor
        opacity: root.disabled
            ? 0
            : (root.pressed
                ? root.pressOpacity
                : ((root.containsMouse || root.manualHoverOverride) ? root.hoverOpacity : 0))

        Behavior on opacity {
            NumberAnimation {
                duration: Shell.Theme.animEffectsFast
                easing.type: Shell.Theme.animEasing
            }
        }
    }
}
