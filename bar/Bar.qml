// bar/Bar.qml
import ".."
import "./Menu"
import "./Right"
import "../services"
import "../Settings"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: bar


    readonly property int activeTiledCount: {
        let ws = Hyprland.focusedWorkspace;
        if (!ws || !Hyprland.toplevels || !Hyprland.toplevels.values) return 0;
        let count = 0;
        let tls = Hyprland.toplevels.values;
        for (let i = 0; i < tls.length; i++) {
            let t = tls[i];
            if (t && t.workspace && t.workspace.id === ws.id && !t.floating) count++;
        }
        return count;
    }
    readonly property int adaptiveSideInset: Theme.barIsSticky ? 0 : (activeTiledCount > 1 ? Math.max(Theme.scaled(4), Math.round(Theme.barMarginLeft * 0.5)) : Theme.barMarginLeft)
    readonly property int adaptiveRightInset: Theme.barIsSticky ? 0 : (activeTiledCount > 1 ? Math.max(Theme.scaled(4), Math.round(Theme.barMarginRight * 0.5)) : Theme.barMarginRight)

    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Auto
    WlrLayershell.margins {
        top: Theme.barMarginTop
        bottom: Theme.barMarginBottom
        left: bar.adaptiveSideInset
        right: bar.adaptiveRightInset
    }

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Theme.barHeight
    implicitWidth: screen ? screen.width : Theme.screenWidth
    color: "transparent"
    visible: !HyprlandService.isFullscreen && !LockService.locked

    Rectangle {
        id: barVisual

        anchors.fill: parent

        color: Theme.barColor
        radius: Theme.barRadius || 0
        antialiasing: true
        opacity: BarSettings.entryAnimation ? 0 : BarSettings.opacity
        y: BarSettings.entryAnimation ? -Theme.barHeight : 0

        ParallelAnimation {
            id: barEntryAnim

            NumberAnimation {
                target: barVisual
                property: "y"
                to: 0
                duration: BarSettings.animationDuration
                easing.type: Easing.OutQuint
            }

            NumberAnimation {
                target: barVisual
                property: "opacity"
                to: BarSettings.opacity
                duration: BarSettings.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        // --- DISMISS ON BAR CLICK ---
        MouseArea {
            anchors.fill: parent
            z: -1 // Bottom of stack, handles clicks on empty space
            // Ensure we capture clicks even on transparent background
            onPressed: (mouse) => mouse.accepted = true
            onClicked: {
                MenuService.closeAll();
            }
        }

        Component.onCompleted: {
            if (BarSettings.entryAnimation) {
                barEntryAnim.start();
                contentFadeAnim.start();
            }
        }
        
        NumberAnimation {
            id: contentFadeAnim
            targets: [leftSide, centerSide, rightLayout]
            property: "opacity"
            from: 0; to: 1
            duration: Theme.animNormal
            easing.type: Easing.OutCubic
        }

        // --- LEFT SIDE ---
        Left {
            id: leftSide
            anchors.left: parent.left
            anchors.leftMargin: Theme.barIsFilled ? Theme.scaled(8) : 0
            anchors.verticalCenter: parent.verticalCenter
            height: Theme.pillHeight
            opacity: BarSettings.entryAnimation ? 0 : 1
        }

        // --- PERFECT CENTER ---
        Center {
            id: centerSide
            anchors.verticalCenter: parent.verticalCenter
            height: Theme.pillHeight
            opacity: BarSettings.entryAnimation ? 0 : 1
            
            x: {
                let screenW = (screen ? screen.width : Theme.screenWidth);
                let absoluteCenter = screenW / 2;
                let marginLeft = Theme.barMarginLeft;
                
                // Calculate position relative to the bar window
                let preferredX = (absoluteCenter - marginLeft) - (width / 2);
                
                let leftBound = leftSide.x + leftSide.width + Theme.pillGap;
                let rightBound = rightLayout.x - width - Theme.pillGap;
                
                // If it can fit in the absolute center, put it there.
                // If the right side is pushing it, move it left.
                // But don't let it overlap the left side.
                return Math.max(leftBound, Math.min(preferredX, rightBound));
            }

            // Hide only if the available space is smaller than the widget itself
            visible: {
                let availableSpace = rightLayout.x - (leftSide.x + leftSide.width) - (Theme.pillGap * 2);
                return width <= availableSpace;
            }
        }

        // --- RIGHT SIDE ---
        RowLayout {
            id: rightLayout
            anchors.right: parent.right
            anchors.rightMargin: Theme.barIsFilled ? Theme.scaled(8) : 0
            anchors.verticalCenter: parent.verticalCenter
            height: Theme.pillHeight
            spacing: Theme.pillSpacing
            opacity: BarSettings.entryAnimation ? 0 : 1

            Tray { menuRef: trayPopup }
            
            Resources { 
                id: resourcesWidget
                visible: (WidgetSettings.enableResources || (WidgetSettings.enableNetwork && HardwareService.hasNetworking)) && !Theme.isSmallScreen
            }
            
            QuickSettingsCluster {
                id: quickSettingsCluster
            }
        }
    }

    TrayMenu {
        id: trayPopup
        anchor.window: bar
    }
}
