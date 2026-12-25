// windows/ScreenshotOverlay.qml
// End-4 style frozen-screen region / window / fullscreen screenshot & OCR overlay.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../" as Shell
import "../services"

PanelWindow {
    id: overlay
    visible: ScreenshotService.active
    color: "transparent"
    screen: {
        let target = ScreenshotService.monitorName;
        if (target && Quickshell.screens.length > 0) {
            for (let i = 0; i < Quickshell.screens.length; i++) {
                if (Quickshell.screens[i] && Quickshell.screens[i].name === target) return Quickshell.screens[i];
            }
        }
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: ScreenshotService.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "zenith-screenshot-overlay"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    property bool dragging: false
    property real startX: 0
    property real startY: 0
    property real curX: 0
    property real curY: 0
    property var hoveredWin: null

    readonly property rect dragRect: Qt.rect(
        Math.min(startX, curX),
        Math.min(startY, curY),
        Math.abs(curX - startX),
        Math.abs(curY - startY)
    )

    readonly property rect activeRect: {
        if (ScreenshotService.mode === "fullscreen") {
            return Qt.rect(0, 0, overlay.width, overlay.height);
        }
        if (ScreenshotService.mode === "window" && hoveredWin) {
            return Qt.rect(hoveredWin.x, hoveredWin.y, hoveredWin.w, hoveredWin.h);
        }
        if (dragging && dragRect.width > 4 && dragRect.height > 4) {
            return dragRect;
        }
        return Qt.rect(0, 0, 0, 0);
    }

    onVisibleChanged: {
        if (visible) {
            dragging = false;
            hoveredWin = null;
            keySink.forceActiveFocus();
        }
    }

    function updateHoveredWindow(mx, my) {
        let wins = ScreenshotService.windowRects || [];
        let found = null;
        for (let i = 0; i < wins.length; i++) {
            let w = wins[i];
            if (mx >= w.x && mx <= w.x + w.w && my >= w.y && my <= w.y + w.h) {
                found = w;
                break;
            }
        }
        hoveredWin = found;
    }

    Item {
        id: keySink
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: ScreenshotService.cancel()
        Keys.onReturnPressed: {
            if (ScreenshotService.mode === "fullscreen") {
                ScreenshotService.capture(Qt.rect(0, 0, overlay.width, overlay.height), ScreenshotService.action);
            } else if (activeRect.width > 4 && activeRect.height > 4) {
                ScreenshotService.capture(activeRect, ScreenshotService.action);
            }
        }
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_1) ScreenshotService.mode = "region";
            else if (event.key === Qt.Key_2) ScreenshotService.mode = "window";
            else if (event.key === Qt.Key_3) ScreenshotService.mode = "fullscreen";
        }
    }

    // Frozen desktop frame
    Image {
        id: frozenFrame
        anchors.fill: parent
        source: ScreenshotService.active ? ("file://" + ScreenshotService.freezePath + "?rev=" + ScreenshotService.frameRev) : ""
        cache: false
        fillMode: Image.Stretch
        smooth: false
    }

    // Dimmed Scrim with clear cutout around activeRect (4-quadrant mask)
    Item {
        anchors.fill: parent
        readonly property bool hasSel: activeRect.width > 2 && activeRect.height > 2
        readonly property color scrimColor: Qt.rgba(0, 0, 0, 0.50)

        // Full scrim when no selection yet
        Rectangle {
            anchors.fill: parent
            visible: !parent.hasSel
            color: parent.scrimColor
        }

        // Top
        Rectangle {
            visible: parent.hasSel
            x: 0; y: 0
            width: parent.width
            height: Math.max(0, activeRect.y)
            color: parent.scrimColor
        }
        // Bottom
        Rectangle {
            visible: parent.hasSel
            x: 0; y: activeRect.y + activeRect.height
            width: parent.width
            height: Math.max(0, parent.height - (activeRect.y + activeRect.height))
            color: parent.scrimColor
        }
        // Left
        Rectangle {
            visible: parent.hasSel
            x: 0; y: activeRect.y
            width: Math.max(0, activeRect.x)
            height: activeRect.height
            color: parent.scrimColor
        }
        // Right
        Rectangle {
            visible: parent.hasSel
            x: activeRect.x + activeRect.width; y: activeRect.y
            width: Math.max(0, parent.width - (activeRect.x + activeRect.width))
            height: activeRect.height
            color: parent.scrimColor
        }
    }

    // Selection Border + Corner Handles + Size Pill
    Item {
        visible: activeRect.width > 4 && activeRect.height > 4
        x: activeRect.x
        y: activeRect.y
        width: activeRect.width
        height: activeRect.height

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.color: Shell.Colors.primary
            border.width: 2
            radius: ScreenshotService.mode === "window" ? Shell.Theme.scaled(10) : 2
        }

        // Corner accents for region mode
        Repeater {
            model: ScreenshotService.mode === "region" ? 4 : 0
            Rectangle {
                required property int index
                width: 8; height: 8; radius: 4
                color: Shell.Colors.primary
                border.color: Shell.Colors.on_primary
                border.width: 1
                x: (index % 2 === 0) ? -4 : parent.width - 4
                y: (index < 2) ? -4 : parent.height - 4
            }
        }

        // Live Dimensions / Window Title Pill
        Rectangle {
            visible: activeRect.width > 40
            x: Math.max(4, Math.min(parent.width - width, 0))
            y: (parent.y > 32) ? -height - 8 : 8
            implicitWidth: dimRow.implicitWidth + Shell.Theme.scaled(14)
            implicitHeight: Shell.Theme.scaled(24)
            radius: 999
            color: Shell.Theme.glassBackground
            border.color: Shell.Colors.primary
            border.width: 1

            RowLayout {
                id: dimRow
                anchors.centerIn: parent
                spacing: Shell.Theme.scaled(6)

                Text {
                    text: Math.round(activeRect.width * ScreenshotService.monitorScale) + " × " + Math.round(activeRect.height * ScreenshotService.monitorScale)
                    font.family: "JetBrains Mono"
                    font.pixelSize: Shell.Theme.scaled(10.5)
                    font.weight: Font.Bold
                    color: Shell.Theme.text
                }

                Text {
                    visible: ScreenshotService.mode === "window" && hoveredWin && (hoveredWin.appClass || hoveredWin.title)
                    text: hoveredWin ? ("• " + (hoveredWin.appClass || hoveredWin.title)) : ""
                    font.pixelSize: Shell.Theme.scaled(10)
                    color: Shell.Colors.primary
                    elide: Text.ElideRight
                    Layout.maximumWidth: Shell.Theme.scaled(180)
                }
            }
        }
    }

    // Fullscreen Mouse Interaction Layer (underneath toolbar)
    MouseArea {
        id: captureMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: ScreenshotService.mode === "region" ? Qt.CrossCursor : Qt.PointingHandCursor

        onPressed: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                ScreenshotService.cancel();
                return;
            }
            if (ScreenshotService.mode === "fullscreen") {
                ScreenshotService.capture(Qt.rect(0, 0, overlay.width, overlay.height), ScreenshotService.action);
                return;
            }
            if (ScreenshotService.mode === "window") {
                overlay.updateHoveredWindow(mouse.x, mouse.y);
                if (overlay.hoveredWin) {
                    ScreenshotService.capture(Qt.rect(overlay.hoveredWin.x, overlay.hoveredWin.y, overlay.hoveredWin.w, overlay.hoveredWin.h), ScreenshotService.action);
                }
                return;
            }
            overlay.startX = mouse.x;
            overlay.startY = mouse.y;
            overlay.curX = mouse.x;
            overlay.curY = mouse.y;
            overlay.dragging = true;
        }

        onPositionChanged: (mouse) => {
            if (ScreenshotService.mode === "window") {
                overlay.updateHoveredWindow(mouse.x, mouse.y);
            } else if (overlay.dragging) {
                overlay.curX = mouse.x;
                overlay.curY = mouse.y;
            }
        }

        onReleased: (mouse) => {
            if (mouse.button !== Qt.LeftButton || !overlay.dragging) return;
            overlay.curX = mouse.x;
            overlay.curY = mouse.y;
            let r = overlay.dragRect;
            overlay.dragging = false;
            if (r.width >= 6 && r.height >= 6) {
                ScreenshotService.capture(r, ScreenshotService.action);
            }
        }
    }

    // End-4 Style Floating Pill Toolbar at Bottom Center
    Rectangle {
        id: toolbar
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Shell.Theme.scaled(28)
        implicitWidth: tbRow.implicitWidth + Shell.Theme.scaled(16)
        implicitHeight: Shell.Theme.scaled(46)
        radius: 999
        color: Shell.Theme.glassBackground
        border.color: Shell.Theme.glassBorder
        border.width: 1

        // Prevent clicks on toolbar from starting a drag
        MouseArea {
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.AllButtons
            onPressed: (mouse) => mouse.accepted = true
        }

        RowLayout {
            id: tbRow
            anchors.centerIn: parent
            spacing: Shell.Theme.scaled(6)

            // Mode Chips
            Repeater {
                model: [
                    { id: "region",     icon: "󰩭", label: "Region" },
                    { id: "window",     icon: "󰖯", label: "Window" },
                    { id: "fullscreen", icon: "󰍹", label: "Screen" }
                ]

                Rectangle {
                    required property var modelData
                    readonly property bool isAct: ScreenshotService.mode === modelData.id
                    implicitWidth: mRow.implicitWidth + Shell.Theme.scaled(16)
                    implicitHeight: Shell.Theme.scaled(32)
                    radius: 999
                    color: isAct ? Shell.Colors.primary : (mMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")

                    Row {
                        id: mRow
                        anchors.centerIn: parent
                        spacing: Shell.Theme.scaled(5)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.icon
                            font.family: Shell.Theme.iconFont
                            font.pixelSize: Shell.Theme.scaled(13)
                            color: isAct ? Shell.Colors.on_primary : Shell.Theme.text
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            font.pixelSize: Shell.Theme.scaled(11)
                            font.weight: isAct ? Font.Bold : Font.Medium
                            color: isAct ? Shell.Colors.on_primary : Shell.Theme.text
                        }
                    }

                    MouseArea {
                        id: mMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.id === "fullscreen") {
                                ScreenshotService.capture(Qt.rect(0, 0, overlay.width, overlay.height), ScreenshotService.action);
                            } else {
                                ScreenshotService.mode = modelData.id;
                            }
                        }
                    }
                }
            }

            Rectangle { width: 1; height: Shell.Theme.scaled(20); color: Shell.Theme.glassBorder }

            // Action Chips
            Repeater {
                model: [
                    { id: "copy_save", icon: "󰆓", label: "Save & Copy" },
                    { id: "copy",      icon: "󰆏", label: "Copy" },
                    { id: "ocr",       icon: "󰊄", label: "OCR" },
                    { id: "record",    icon: "󰑋", label: "Record" }
                ]

                Rectangle {
                    required property var modelData
                    readonly property bool isAct: ScreenshotService.action === modelData.id
                    implicitWidth: aRow.implicitWidth + Shell.Theme.scaled(16)
                    implicitHeight: Shell.Theme.scaled(32)
                    radius: 999
                    color: isAct ? Qt.rgba(Shell.Colors.secondary.r, Shell.Colors.secondary.g, Shell.Colors.secondary.b, 0.24) : (aMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                    border.color: isAct ? Shell.Colors.secondary : "transparent"
                    border.width: 1

                    Row {
                        id: aRow
                        anchors.centerIn: parent
                        spacing: Shell.Theme.scaled(5)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.icon
                            font.family: Shell.Theme.iconFont
                            font.pixelSize: Shell.Theme.scaled(13)
                            color: isAct ? Shell.Colors.secondary : Shell.Theme.text
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            font.pixelSize: Shell.Theme.scaled(11)
                            font.weight: isAct ? Font.Bold : Font.Medium
                            color: isAct ? Shell.Colors.secondary : Shell.Theme.text
                        }
                    }

                    MouseArea {
                        id: aMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ScreenshotService.action = modelData.id
                    }
                }
            }

            Rectangle { width: 1; height: Shell.Theme.scaled(20); color: Shell.Theme.glassBorder }

            // Cancel Button
            Rectangle {
                implicitWidth: Shell.Theme.scaled(32)
                implicitHeight: Shell.Theme.scaled(32)
                radius: 999
                color: cMouse.containsMouse ? Qt.rgba(Shell.Theme.powerRed.r, Shell.Theme.powerRed.g, Shell.Theme.powerRed.b, 0.22) : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "󰅖"
                    font.family: Shell.Theme.iconFont
                    font.pixelSize: Shell.Theme.scaled(14)
                    color: cMouse.containsMouse ? Shell.Theme.powerRed : Shell.Theme.subtext0
                }

                MouseArea {
                    id: cMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ScreenshotService.cancel()
                }
            }
        }
    }
}
