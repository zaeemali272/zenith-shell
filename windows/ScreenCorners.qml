import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Settings"
import ".." as Shell

Variants {
    model: GeneralSettings.screenCorners ? Quickshell.screens : []

    delegate: Component {
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            readonly property int r: Math.max(4, Shell.Theme.scaled(GeneralSettings.screenCornerRadius))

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

            onRChanged: {
                tl.requestPaint();
                tr.requestPaint();
                bl.requestPaint();
                br.requestPaint();
            }

            // Top-left corner cutout
            Canvas {
                id: tl
                anchors.top: parent.top
                anchors.left: parent.left
                width: win.r
                height: win.r
                onPaint: {
                    let ctx = getContext("2d");
                    let r = width;
                    ctx.clearRect(0, 0, r, r);
                    ctx.fillStyle = "#000000";
                    ctx.beginPath();
                    ctx.moveTo(0, 0);
                    ctx.lineTo(r, 0);
                    ctx.arc(r, r, r, -Math.PI / 2, Math.PI, true);
                    ctx.closePath();
                    ctx.fill();
                }
            }

            // Top-right corner cutout
            Canvas {
                id: tr
                anchors.top: parent.top
                anchors.right: parent.right
                width: win.r
                height: win.r
                onPaint: {
                    let ctx = getContext("2d");
                    let r = width;
                    ctx.clearRect(0, 0, r, r);
                    ctx.fillStyle = "#000000";
                    ctx.beginPath();
                    ctx.moveTo(r, 0);
                    ctx.lineTo(r, r);
                    ctx.arc(0, r, r, 0, -Math.PI / 2, true);
                    ctx.closePath();
                    ctx.fill();
                }
            }

            // Bottom-left corner cutout
            Canvas {
                id: bl
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                width: win.r
                height: win.r
                onPaint: {
                    let ctx = getContext("2d");
                    let r = width;
                    ctx.clearRect(0, 0, r, r);
                    ctx.fillStyle = "#000000";
                    ctx.beginPath();
                    ctx.moveTo(0, r);
                    ctx.lineTo(0, 0);
                    ctx.arc(r, 0, r, Math.PI, Math.PI / 2, true);
                    ctx.closePath();
                    ctx.fill();
                }
            }

            // Bottom-right corner cutout
            Canvas {
                id: br
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                width: win.r
                height: win.r
                onPaint: {
                    let ctx = getContext("2d");
                    let r = width;
                    ctx.clearRect(0, 0, r, r);
                    ctx.fillStyle = "#000000";
                    ctx.beginPath();
                    ctx.moveTo(r, r);
                    ctx.lineTo(0, r);
                    ctx.arc(0, 0, r, Math.PI / 2, 0, true);
                    ctx.closePath();
                    ctx.fill();
                }
            }
        }
    }
}
