import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../Settings"
import "../services"
import ".." as Shell

Variants {
    model: GeneralSettings.screenCorners ? Quickshell.screens : []

    delegate: Component {
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            readonly property int r: Math.max(4, Shell.Theme.scaled(GeneralSettings.screenCornerRadius))
            readonly property bool hideTop: GeneralSettings.screenCornersHideTopOnSticky && Shell.Theme.barIsSticky

            visible: !(GeneralSettings.screenCornersHideInFullscreen && HyprlandService.isFullscreen)

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "transparent"
            mask: Region {}

            component CornerCutout: Shape {
                property real sx: 0
                property real sy: 0
                property real lx: 0
                property real ly: 0
                property real ax: 0
                property real ay: 0

                width: win.r
                height: win.r
                antialiasing: true
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: "#000000"
                    strokeColor: "transparent"
                    strokeWidth: 0
                    startX: sx
                    startY: sy
                    PathLine { x: lx; y: ly }
                    PathArc {
                        x: ax
                        y: ay
                        radiusX: win.r
                        radiusY: win.r
                        direction: PathArc.Counterclockwise
                    }
                    PathLine { x: sx; y: sy }
                }
            }

            // Top-left corner cutout
            CornerCutout {
                visible: !win.hideTop
                anchors.top: parent.top
                anchors.left: parent.left
                sx: 0; sy: 0
                lx: win.r; ly: 0
                ax: 0; ay: win.r
            }

            // Top-right corner cutout
            CornerCutout {
                visible: !win.hideTop
                anchors.top: parent.top
                anchors.right: parent.right
                sx: win.r; sy: 0
                lx: win.r; ly: win.r
                ax: 0; ay: 0
            }

            // Bottom-left corner cutout
            CornerCutout {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                sx: 0; sy: win.r
                lx: 0; ly: 0
                ax: win.r; ay: win.r
            }

            // Bottom-right corner cutout
            CornerCutout {
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                sx: win.r; sy: win.r
                lx: 0; ly: win.r
                ax: win.r; ay: 0
            }
        }
    }
}
