import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "components"
import "../bar/Menu/components"
import "../" as Shell
import "../services"

PanelWindow {
    id: overlayRoot
    property bool shown: DynamicIslandService.active
    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (Shell.Theme.barIsVertical && DynamicIslandService.active) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "zenith-dynamic-island-overlay"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // Dismissal here is a click catcher, not a focus grab.
    //
    // A HyprlandFocusGrab is wrong for this window. Bar.qml already takes
    // exclusive keyboard focus while the island is open --
    //     keyboardFocus: DynamicIslandService.active ? Exclusive : None
    // -- because the search field the user types into lives in the bar, not
    // here. Engaging a grab took focus routing away from the bar a moment after
    // opening, so the launcher accepted a keystroke or two and then went deaf.
    //
    // Instead the window drops its input mask and catches clicks itself: the
    // card swallows its own, anything outside it closes. That is the ordinary
    // launcher behaviour and it does not touch focus at all.
    // The backdrop that does this already exists further down, declared before
    // mainCard so the card stacks above it. It never fired because of the mask.

    Shortcut {
        sequences: ["Escape"]
        enabled: overlayRoot.visible
        onActivated: DynamicIslandService.close()
    }

    // No mask on purpose: the window has to receive clicks outside the card in
    // order to dismiss on them. A mask limited input to the card, which is why
    // outside clicks reached the desktop instead of closing the launcher.


    // This window is deliberately NOT registered with MenuService.
    //
    // Its visibility is a binding -- `visible: DynamicIslandService.active`
    // in shell.qml -- and that binding is the only thing that ever shows it.
    // MenuService.closeAll() closes registered menus by assigning
    // `menu.visible = false`, and in QML an imperative assignment
    // permanently replaces the binding underneath it. So the first time
    // anything called closeAll() -- the `close` keybind, clicking outside a
    // menu, or entering fullscreen -- this window's binding was destroyed and
    // the launcher, clipboard and emoji picker could never open again for the
    // rest of the session. The service still flipped to active (the dismiss
    // overlay kept appearing), but no window was left listening.
    //
    // Registering bought nothing anyway: DismissOverlay, the only reader of
    // MenuService.openMenus, already tests DynamicIslandService.active
    // separately. Closing is handled by DynamicIslandService.close(), which
    // closeAll() calls directly.
    onShownChanged: {
        if (shown) {
            hideAnim.stop();
            mainCard.opacity = 0;
            mainCard.scale = 0.96;
            slideTranslate.y = -Shell.Theme.scaled(14);
            visible = true;
            showAnim.restart();
        } else if (visible) {
            showAnim.stop();
            hideAnim.restart();
        }
    }


    // Fast, buttery-smooth entrance animation
    ParallelAnimation {
        id: showAnim
        onStarted: {
            mainCard.layer.enabled = true;
            mainCard.layer.smooth = true;
        }
        onFinished: {
            mainCard.layer.enabled = false;
        }
        NumberAnimation {
            target: mainCard
            property: "opacity"
            from: 0
            to: 1
            duration: 120
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: mainCard
            property: "scale"
            from: 0.96
            to: 1.0
            duration: Shell.Theme.animNormal
            easing.type: Easing.OutQuint
        }
        NumberAnimation {
            target: slideTranslate
            property: "y"
            from: -Shell.Theme.scaled(14)
            to: 0
            duration: Shell.Theme.animNormal
            easing.type: Easing.OutQuint
        }
    }

    SequentialAnimation {
        id: hideAnim
        onStarted: {
            mainCard.layer.enabled = true;
            mainCard.layer.smooth = true;
        }
        ParallelAnimation {
            NumberAnimation {
                target: mainCard
                property: "opacity"
                to: 0
                duration: Shell.Theme.animFast
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: mainCard
                property: "scale"
                to: 0.96
                duration: Shell.Theme.animNormal
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: slideTranslate
                property: "y"
                to: -Shell.Theme.scaled(14)
                duration: Shell.Theme.animNormal
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                mainCard.layer.enabled = false;
                if (!overlayRoot.shown) {
                    overlayRoot.visible = false;
                }
            }
        }
    }

    // Subtle dimmed scrim when centered in Vertical mode
    Rectangle {
        anchors.fill: parent
        visible: Shell.Theme.barIsVertical
        color: Qt.rgba(0, 0, 0, 0.28)
        opacity: mainCard.opacity
        z: -2
    }

    // Dismiss overlay backdrop click
    MouseArea {
        id: backdropMouseArea
        anchors.fill: parent
        onClicked: DynamicIslandService.close()
    }


    // Centered Results Container (middle of screen in Vertical mode, below Top Bar in Horizontal mode)
    Item {
        id: mainCard

        transform: Translate {
            id: slideTranslate
            y: 0
        }

        // Swallows clicks that land on the card padding but miss a control.
        // With z: -1 it sits underneath child controls so it never blocks them.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            z: -1
            onPressed: (mouse) => mouse.accepted = true
        }

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Shell.Theme.barIsVertical ? Shell.Theme.scaled(10) : Shell.Theme.scaled(6)
        width: DynamicIslandService.activeMode === "launcher" ? Shell.Theme.scaled(560) : Shell.Theme.scaled(593)
        Behavior on width { NumberAnimation { duration: Shell.Theme.animFast; easing.type: Easing.OutCubic } }
        height: {
            let headerH = Shell.Theme.barIsVertical ? (islandSearchHeader.height + cardColumn.spacing) : 0;
            if (DynamicIslandService.activeMode === "launcher") return headerH + launcherResultsView.height;
            if (DynamicIslandService.activeMode === "clipboard") return headerH + clipboardResultsView.height;
            if (DynamicIslandService.activeMode === "emoji") return headerH + emojiResultsView.height;
            return 0;
        }
        opacity: 0
        scale: 0.95

        Column {
            id: cardColumn
            width: parent.width
            height: parent.height
            spacing: Shell.Theme.scaled(8)

            // Dedicated Search Bar Header when Vertical Rail is active (replaces Center.qml island)
            Rectangle {
                id: islandSearchHeader
                visible: Shell.Theme.barIsVertical
                width: parent.width
                height: Shell.Theme.scaled(46)
                radius: Shell.Theme.scaled(14)
                color: Shell.Theme.glassBackground
                border.color: Shell.Theme.accentColor
                border.width: 1
                antialiasing: true

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Shell.Theme.scaled(10)
                    anchors.rightMargin: Shell.Theme.scaled(12)
                    spacing: Shell.Theme.scaled(8)

                    // Mode Switcher Pills
                    Row {
                        spacing: Shell.Theme.scaled(4)
                        Repeater {
                            model: [
                                { id: "launcher", icon: "󰀻" },
                                { id: "clipboard", icon: "󰅌" },
                                { id: "emoji", icon: "󰞅" }
                            ]
                            delegate: Rectangle {
                                readonly property bool isActiveMode: DynamicIslandService.activeMode === modelData.id
                                width: Shell.Theme.scaled(30)
                                height: Shell.Theme.scaled(30)
                                radius: Shell.Theme.scaled(9)
                                color: isActiveMode ? Shell.Theme.accentColor : (mTabMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    font.family: Shell.Theme.iconFont
                                    font.pixelSize: Shell.Theme.scaled(14)
                                    color: isActiveMode ? Shell.Colors.on_primary : Shell.Theme.subtext1
                                }
                                MouseArea {
                                    id: mTabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        DynamicIslandService.setMode(modelData.id);
                                        overlaySearchInput.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: 1
                        Layout.preferredHeight: Shell.Theme.scaled(18)
                        color: Shell.Theme.glassBorder
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Timer {
                            id: overlaySearchDebounce
                            interval: 15
                            repeat: false
                            onTriggered: {
                                DynamicIslandService.query = overlaySearchInput.text;
                                DynamicIslandService.rebuildFiltered();
                            }
                        }

                        TextInput {
                            id: overlaySearchInput
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            font.pixelSize: Shell.Theme.scaled(13.5)
                            color: Shell.Theme.text
                            selectByMouse: true
                            focus: Shell.Theme.barIsVertical && DynamicIslandService.active

                            Connections {
                                target: DynamicIslandService
                                function onActiveChanged() {
                                    if (Shell.Theme.barIsVertical && DynamicIslandService.active) {
                                        overlaySearchDebounce.stop();
                                        overlaySearchInput.text = DynamicIslandService.query;
                                        Qt.callLater(() => overlaySearchInput.forceActiveFocus());
                                    } else {
                                        overlaySearchDebounce.stop();
                                        overlaySearchInput.text = "";
                                    }
                                }
                                function onActiveModeChanged() {
                                    if (Shell.Theme.barIsVertical && DynamicIslandService.active) {
                                        overlaySearchDebounce.stop();
                                        overlaySearchInput.text = "";
                                        Qt.callLater(() => overlaySearchInput.forceActiveFocus());
                                    }
                                }
                            }

                            onTextChanged: {
                                if (!Shell.Theme.barIsVertical || !DynamicIslandService.active) return;
                                if (text === "") {
                                    overlaySearchDebounce.stop();
                                    DynamicIslandService.query = "";
                                    DynamicIslandService.rebuildFiltered();
                                } else {
                                    overlaySearchDebounce.restart();
                                }
                            }

                            Keys.onEscapePressed: DynamicIslandService.close()
                            Keys.onUpPressed: {
                                if (DynamicIslandService.activeMode === "launcher") {
                                    let maxLen = DynamicIslandService.displayedApps.length;
                                    if (maxLen > 0) DynamicIslandService.selectedIndex = (DynamicIslandService.selectedIndex - 1 + maxLen) % maxLen;
                                } else if (DynamicIslandService.activeMode === "clipboard") {
                                    let maxLen = DynamicIslandService.displayedClips.length;
                                    if (maxLen > 0) DynamicIslandService.selectedIndex = (DynamicIslandService.selectedIndex - 1 + maxLen) % maxLen;
                                }
                            }
                            Keys.onDownPressed: {
                                if (DynamicIslandService.activeMode === "launcher") {
                                    let maxLen = DynamicIslandService.displayedApps.length;
                                    if (maxLen > 0) DynamicIslandService.selectedIndex = (DynamicIslandService.selectedIndex + 1) % maxLen;
                                } else if (DynamicIslandService.activeMode === "clipboard") {
                                    let maxLen = DynamicIslandService.displayedClips.length;
                                    if (maxLen > 0) DynamicIslandService.selectedIndex = (DynamicIslandService.selectedIndex + 1) % maxLen;
                                }
                            }
                            Keys.onTabPressed: (event) => {
                                DynamicIslandService.cycleMode();
                                event.accepted = true;
                            }
                            Keys.onReturnPressed: (event) => {
                                overlaySearchDebounce.stop();
                                if (DynamicIslandService.query !== overlaySearchInput.text) {
                                    DynamicIslandService.query = overlaySearchInput.text;
                                    DynamicIslandService.rebuildFiltered();
                                }
                                if ((event.modifiers & Qt.ShiftModifier) && DynamicIslandService.activeMode === "launcher") {
                                    DynamicIslandService.runInTerminal(overlaySearchInput.text);
                                    DynamicIslandService.close();
                                    return;
                                }
                                if (DynamicIslandService.activeMode === "launcher") {
                                    let list = DynamicIslandService.displayedApps;
                                    if (list.length > 0 && DynamicIslandService.selectedIndex < list.length) {
                                        DynamicIslandService.launchApp(list[DynamicIslandService.selectedIndex]);
                                    }
                                } else if (DynamicIslandService.activeMode === "clipboard") {
                                    let list = DynamicIslandService.displayedClips;
                                    if (list.length > 0 && DynamicIslandService.selectedIndex < list.length) {
                                        DynamicIslandService.copyClipItem(list[DynamicIslandService.selectedIndex]);
                                    }
                                } else if (DynamicIslandService.activeMode === "emoji") {
                                    let list = DynamicIslandService.displayedEmojis;
                                    if (list.length > 0 && DynamicIslandService.selectedIndex < list.length) {
                                        DynamicIslandService.copyEmoji(list[DynamicIslandService.selectedIndex].char);
                                    }
                                }
                            }

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                text: {
                                    if (DynamicIslandService.activeMode === "launcher") return "Search apps, >actions, ?web, or calc...";
                                    if (DynamicIslandService.activeMode === "clipboard") return "Search clipboard history...";
                                    if (DynamicIslandService.activeMode === "emoji") return "Search emojis...";
                                    return "";
                                }
                                font.pixelSize: Shell.Theme.scaled(13)
                                color: Shell.Theme.subtext0
                                visible: overlaySearchInput.text.length === 0
                            }
                        }
                    }

                    Text {
                        visible: overlaySearchInput.text.length > 0
                        text: "󰅖"
                        font.family: Shell.Theme.iconFont
                        font.pixelSize: Shell.Theme.scaled(14)
                        color: Shell.Theme.subtext0
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                overlaySearchInput.text = "";
                                overlaySearchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            // --- LAUNCHER RESULTS VIEW ---
            Rectangle {
                id: launcherResultsView
                width: parent.width
                readonly property int listDesiredHeight: {
                    let count = DynamicIslandService.displayedApps.length;
                    if (count === 0) return Shell.Theme.scaled(64);
                    if (DynamicIslandService.launcherGridView) {
                        let rows = Math.ceil(count / 4);
                        return Math.min(Shell.Theme.scaled(368), Math.max(Shell.Theme.scaled(104), rows * Shell.Theme.scaled(96) + Shell.Theme.scaled(8)));
                    }
                    return Math.min(Shell.Theme.scaled(368), Math.max(Shell.Theme.scaled(64), count * Shell.Theme.scaled(54) + Shell.Theme.scaled(8)));
                }
                height: listDesiredHeight + Shell.Theme.scaled(74)
                implicitHeight: height
                radius: Shell.Theme.scaled(16)
                visible: DynamicIslandService.activeMode === "launcher"
                color: Shell.Theme.glassBackground
                border.color: Shell.Theme.glassBorder
                border.width: 1
                antialiasing: true

                // Top centered accent shimmer rim
                Rectangle {
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(parent.width * 0.55, Shell.Theme.scaled(280))
                    height: 2
                    radius: 1
                    opacity: 0.75
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Shell.Theme.accentColor }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                    z: 5
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Shell.Theme.scaled(8)
                    spacing: Shell.Theme.scaled(6)

                    // Top Filter & Mode Chips Bar
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Shell.Theme.scaled(28)
                        spacing: Shell.Theme.scaled(6)

                        Repeater {
                            model: DynamicIslandService.launcherCategories
                            delegate: Rectangle {
                                readonly property bool catActive: DynamicIslandService.launcherCategory === modelData
                                Layout.preferredWidth: catLbl.implicitWidth + Shell.Theme.scaled(18)
                                Layout.preferredHeight: Shell.Theme.scaled(24)
                                radius: 999
                                color: catActive
                                    ? Shell.Theme.accentColor
                                    : (catMouse.containsMouse ? Shell.Theme.cardBackgroundHover : Shell.Theme.cardBackground)
                                border.color: catActive ? Shell.Theme.accentColor : Shell.Theme.glassBorder
                                border.width: 1
                                Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }

                                Text {
                                    id: catLbl
                                    anchors.centerIn: parent
                                    text: modelData === "Actions" ? "Actions (>)" : modelData
                                    font.pixelSize: Shell.Theme.scaled(10.5)
                                    font.weight: catActive ? Font.DemiBold : Font.Medium
                                    color: catActive ? Shell.Colors.on_primary : Shell.Theme.subtext1
                                }

                                MouseArea {
                                    id: catMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: DynamicIslandService.setLauncherCategory(modelData)
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: DynamicIslandService.displayedApps.length + (DynamicIslandService.displayedApps.length === 1 ? " result" : " results")
                            font.pixelSize: Shell.Theme.scaled(10)
                            font.weight: Font.Medium
                            color: Shell.Theme.subtext0
                            Layout.rightMargin: Shell.Theme.scaled(4)
                        }

                        // List / Grid view toggle
                        Rectangle {
                            Layout.preferredWidth: viewToggleRow.implicitWidth + Shell.Theme.scaled(14)
                            Layout.preferredHeight: Shell.Theme.scaled(24)
                            radius: 999
                            color: DynamicIslandService.launcherGridView
                                ? Shell.Theme.accentColor
                                : (viewToggleMouse.containsMouse ? Shell.Theme.cardBackgroundHover : Shell.Theme.cardBackground)
                            border.color: DynamicIslandService.launcherGridView ? Shell.Theme.accentColor : Shell.Theme.glassBorder
                            border.width: 1
                            Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }

                            Row {
                                id: viewToggleRow
                                anchors.centerIn: parent
                                spacing: Shell.Theme.scaled(4)
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: DynamicIslandService.launcherGridView ? "󰕰" : "󰉹"
                                    font.family: Shell.Theme.iconFont
                                    font.pixelSize: Shell.Theme.scaled(11)
                                    color: DynamicIslandService.launcherGridView ? Shell.Colors.on_primary : Shell.Theme.subtext1
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: DynamicIslandService.launcherGridView ? "Grid" : "List"
                                    font.pixelSize: Shell.Theme.scaled(10)
                                    font.weight: Font.DemiBold
                                    color: DynamicIslandService.launcherGridView ? Shell.Colors.on_primary : Shell.Theme.subtext1
                                }
                            }

                            MouseArea {
                                id: viewToggleMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: DynamicIslandService.launcherGridView = !DynamicIslandService.launcherGridView
                            }
                        }
                    }

                    // Main Results List
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        // Grid View (4 columns)
                        GridView {
                            id: appGridView
                            FastWheel {}
                            anchors.fill: parent
                            clip: true
                            model: DynamicIslandService.displayedApps
                            cellWidth: Math.floor(width / 4)
                            cellHeight: Shell.Theme.scaled(96)
                            boundsBehavior: Flickable.StopAtBounds
                            currentIndex: DynamicIslandService.selectedIndex
                            visible: DynamicIslandService.launcherGridView && DynamicIslandService.displayedApps.length > 0

                            ScrollBar.vertical: ScrollBar {
                                parent: appGridView
                                anchors.top: appGridView.top
                                anchors.bottom: appGridView.bottom
                                anchors.right: appGridView.right
                                anchors.rightMargin: 1
                                policy: ScrollBar.AsNeeded
                                width: 3
                                contentItem: Rectangle { radius: 999; color: Shell.Theme.accentColor; opacity: 0.6 }
                            }

                            delegate: Item {
                                id: gridSlot
                                width: appGridView.cellWidth
                                height: appGridView.cellHeight
                                required property var modelData
                                required property int index
                                readonly property bool isSelected: index === DynamicIslandService.selectedIndex
                                readonly property bool hasGlyph: !!(modelData && (modelData.isMath || modelData.isTerminal || modelData.isAction || modelData.isWeb))

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: Shell.Theme.scaled(3)
                                    radius: Shell.Theme.scaled(12)
                                    color: gridSlot.isSelected
                                        ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.22)
                                        : (gridMouse.containsMouse ? Shell.Theme.cardBackgroundHover : Qt.rgba(1, 1, 1, 0.03))
                                    border.color: gridSlot.isSelected ? Shell.Theme.accentColor : "transparent"
                                    border.width: 1

                                    Column {
                                        anchors.centerIn: parent
                                        width: parent.width - Shell.Theme.scaled(12)
                                        spacing: Shell.Theme.scaled(6)

                                        Item {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: Shell.Theme.scaled(42)
                                            height: Shell.Theme.scaled(42)

                                            Text {
                                                anchors.centerIn: parent
                                                visible: gridSlot.hasGlyph
                                                text: {
                                                    if (!gridSlot.modelData) return "";
                                                    if (gridSlot.modelData.isMath) return "󰪚";
                                                    if (gridSlot.modelData.isTerminal) return "󰆍";
                                                    if (gridSlot.modelData.glyph) return gridSlot.modelData.glyph;
                                                    return "󰀻";
                                                }
                                                font.family: Shell.Theme.iconFont
                                                font.pixelSize: Shell.Theme.scaled(20)
                                                color: (gridSlot.modelData && (gridSlot.modelData.isMath || gridSlot.modelData.isAction || gridSlot.modelData.isWeb))
                                                    ? Shell.Theme.accentColor
                                                    : Shell.Theme.text
                                            }

                                            Loader {
                                                anchors.centerIn: parent
                                                width: Shell.Theme.scaled(30)
                                                height: Shell.Theme.scaled(30)
                                                active: !!(gridSlot.modelData && !gridSlot.hasGlyph)
                                                sourceComponent: IconImage {
                                                    appName: (gridSlot.modelData && gridSlot.modelData.name) ? gridSlot.modelData.name : ""
                                                    desktopEntry: (gridSlot.modelData && gridSlot.modelData.id) ? gridSlot.modelData.id : ""
                                                    iconName: (gridSlot.modelData && gridSlot.modelData.icon) ? gridSlot.modelData.icon : ""
                                                }
                                            }
                                        }

                                        Text {
                                            width: parent.width
                                            horizontalAlignment: Text.AlignHCenter
                                            elide: Text.ElideRight
                                            text: (gridSlot.modelData && gridSlot.modelData.name) ? gridSlot.modelData.name : "Unknown"
                                            color: gridSlot.isSelected ? Shell.Theme.accentColor : Shell.Theme.text
                                            font.pixelSize: Shell.Theme.scaled(11)
                                            font.weight: gridSlot.isSelected ? Font.DemiBold : Font.Medium
                                        }
                                    }

                                    MouseArea {
                                        id: gridMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onEntered: DynamicIslandService.selectedIndex = gridSlot.index
                                        onClicked: {
                                            let item = DynamicIslandService.displayedApps[gridSlot.index] || gridSlot.modelData;
                                            DynamicIslandService.launchApp(item);
                                        }
                                    }
                                }
                            }
                        }

                        ListView {
                            id: appListView
                            reuseItems: true
                            FastWheel {}
                            anchors.fill: parent
                            clip: true
                            model: DynamicIslandService.displayedApps
                            spacing: Shell.Theme.scaled(4)
                            boundsBehavior: Flickable.StopAtBounds
                            currentIndex: DynamicIslandService.selectedIndex

                            ScrollBar.vertical: ScrollBar {
                                parent: appListView
                                anchors.top: appListView.top
                                anchors.bottom: appListView.bottom
                                anchors.right: appListView.right
                                anchors.rightMargin: 1
                                policy: ScrollBar.AsNeeded
                                width: 3
                                contentItem: Rectangle { radius: 999; color: Shell.Theme.accentColor; opacity: 0.6 }
                            }

                            visible: !DynamicIslandService.launcherGridView && DynamicIslandService.displayedApps.length > 0

                            delegate: Rectangle {
                                id: appDelegate
                                width: appListView.width
                                height: Shell.Theme.scaled(50)
                                radius: Shell.Theme.scaled(11)

                                required property var modelData
                                required property int index

                                readonly property bool isSelected: index === DynamicIslandService.selectedIndex
                                readonly property bool hasGlyph: !!(modelData && (modelData.isMath || modelData.isTerminal || modelData.isAction || modelData.isWeb))
                                readonly property string badgeText: (modelData && modelData.badge) ? modelData.badge : ""

                                color: isSelected
                                    ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.20)
                                    : (hoverArea.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")

                                border.color: isSelected ? Shell.Theme.accentColor : "transparent"
                                border.width: 1
                                scale: hoverArea.pressed ? 0.97 : 1.0

                                Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
                                Behavior on border.color { ColorAnimation { duration: Shell.Theme.animInstant } }

                                MouseArea {
                                    id: hoverArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor

                                    onEntered: DynamicIslandService.selectedIndex = index
                                    onClicked: {
                                        let item = DynamicIslandService.displayedApps[index] || appDelegate.modelData;
                                        DynamicIslandService.launchApp(item);
                                    }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Shell.Theme.scaled(10)
                                    anchors.rightMargin: Shell.Theme.scaled(10)
                                    spacing: Shell.Theme.scaled(10)

                                    // Crisp left accent indicator bar on selected item
                                    Rectangle {
                                        Layout.preferredWidth: Shell.Theme.scaled(3)
                                        Layout.preferredHeight: Shell.Theme.scaled(22)
                                        radius: 999
                                        color: Shell.Theme.accentColor
                                        opacity: appDelegate.isSelected ? 1.0 : 0.0
                                        Behavior on opacity { NumberAnimation { duration: Shell.Theme.animInstant } }
                                    }

                                    // Icon / Glyph Container
                                    Rectangle {
                                        Layout.preferredWidth: Shell.Theme.scaled(34)
                                        Layout.preferredHeight: Shell.Theme.scaled(34)
                                        radius: Shell.Theme.scaled(9)
                                        color: appDelegate.isSelected
                                            ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.16)
                                            : Shell.Theme.cardBackground
                                        border.color: appDelegate.isSelected ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.35) : "transparent"
                                        border.width: 1

                                        Text {
                                            anchors.centerIn: parent
                                            visible: appDelegate.hasGlyph
                                            text: {
                                                if (!appDelegate.modelData) return "";
                                                if (appDelegate.modelData.isMath) return "󰪚";
                                                if (appDelegate.modelData.isTerminal) return "󰆍";
                                                if (appDelegate.modelData.glyph) return appDelegate.modelData.glyph;
                                                return "󰀻";
                                            }
                                            font.family: Shell.Theme.iconFont
                                            font.pixelSize: Shell.Theme.scaled(18)
                                            color: (appDelegate.modelData && (appDelegate.modelData.isMath || appDelegate.modelData.isAction || appDelegate.modelData.isWeb))
                                                ? Shell.Theme.accentColor
                                                : Shell.Theme.text
                                        }

                                        Loader {
                                            anchors.centerIn: parent
                                            width: Shell.Theme.scaled(26)
                                            height: Shell.Theme.scaled(26)
                                            active: !!(appDelegate.modelData && !appDelegate.hasGlyph)
                                            sourceComponent: IconImage {
                                                appName: (appDelegate.modelData && appDelegate.modelData.name) ? appDelegate.modelData.name : ""
                                                desktopEntry: (appDelegate.modelData && appDelegate.modelData.id) ? appDelegate.modelData.id : ""
                                                iconName: (appDelegate.modelData && appDelegate.modelData.icon) ? appDelegate.modelData.icon : ""
                                            }
                                        }
                                    }

                                    // Title + Subtitle
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1

                                        Text {
                                            Layout.fillWidth: true
                                            text: (appDelegate.modelData && appDelegate.modelData.name) ? appDelegate.modelData.name : "Unknown"
                                            color: appDelegate.isSelected ? Shell.Theme.accentColor : Shell.Theme.text
                                            font.pixelSize: Shell.Theme.scaled(13)
                                            font.weight: appDelegate.isSelected ? Font.DemiBold : Font.Medium
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: (appDelegate.modelData) ? (appDelegate.modelData.genericName || appDelegate.modelData.comment || "") : ""
                                            color: Shell.Theme.subtext0
                                            font.pixelSize: Shell.Theme.scaled(10.5)
                                            maximumLineCount: 1
                                            elide: Text.ElideRight
                                            visible: text !== ""
                                        }
                                    }

                                    // Right Type / Result Badge
                                    Rectangle {
                                        visible: appDelegate.badgeText !== ""
                                        Layout.preferredWidth: badgeLbl.implicitWidth + Shell.Theme.scaled(12)
                                        Layout.preferredHeight: Shell.Theme.scaled(20)
                                        radius: 999
                                        color: (appDelegate.modelData && appDelegate.modelData.isMath)
                                            ? Shell.Theme.accentColor
                                            : Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.14)

                                        Text {
                                            id: badgeLbl
                                            anchors.centerIn: parent
                                            text: appDelegate.badgeText
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: Shell.Theme.scaled(9)
                                            font.weight: Font.Bold
                                            color: (appDelegate.modelData && appDelegate.modelData.isMath)
                                                ? Shell.Colors.on_primary
                                                : Shell.Theme.accentColor
                                        }
                                    }

                                    // Selected Enter Hint
                                    Text {
                                        visible: appDelegate.isSelected
                                        text: "↵"
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: Shell.Theme.scaled(12)
                                        font.weight: Font.Bold
                                        color: Shell.Theme.accentColor
                                        opacity: 0.85
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: DynamicIslandService.displayedApps.length === 0
                            text: DynamicIslandService.query.trim() === "" ? "Type to search apps, >actions, or ?web..." : "No matching results"
                            color: Shell.Theme.subtext0
                            font.pixelSize: Shell.Theme.scaled(12.5)
                        }
                    }

                    // Bottom Keyboard Shortcut Footer
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Shell.Theme.glassBorder
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Shell.Theme.scaled(18)
                        spacing: Shell.Theme.scaled(10)

                        Text {
                            text: "↑↓ Navigate   ↵ Launch   Shift+↵ Terminal   > Actions   ? Google   yt: YouTube   gh: GitHub"
                            font.pixelSize: Shell.Theme.scaled(9.5)
                            color: Shell.Theme.subtext0
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: "Esc Close"
                            font.pixelSize: Shell.Theme.scaled(9.5)
                            font.weight: Font.Medium
                            color: Shell.Theme.subtext1
                        }
                    }
                }
            }

            // --- CLIPBOARD RESULTS VIEW ---
            Rectangle {
                id: clipboardResultsView
                width: parent.width
                height: Math.min(360, Math.max(54, DynamicIslandService.displayedClips.length * 48 + 12))
                implicitHeight: height
                radius: Shell.Theme.scaled(14)
                visible: DynamicIslandService.activeMode === "clipboard"
                color: Shell.Theme.glassBackground
                border.color: Shell.Theme.glassBorder
                border.width: 1
                antialiasing: true

                // Top centered accent shimmer rim
                Rectangle {
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(parent.width * 0.55, Shell.Theme.scaled(280))
                    height: 2
                    radius: 1
                    opacity: 0.75
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Shell.Theme.accentColor }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                    z: 5
                }

                ListView {
                    id: clipListView
                    reuseItems: true
                    FastWheel {}
                    anchors.fill: parent
                    anchors.margins: 6
                    clip: true
                    model: DynamicIslandService.displayedClips
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    currentIndex: DynamicIslandService.selectedIndex

                    ScrollBar.vertical: ScrollBar {
                        parent: clipListView
                        anchors.top: clipListView.top
                        anchors.bottom: clipListView.bottom
                        anchors.right: clipListView.right
                        anchors.rightMargin: 1
                        policy: ScrollBar.AsNeeded
                        width: 3
                        contentItem: Rectangle { radius: 999; color: Shell.Theme.accentColor; opacity: 0.6 }
                    }

                    visible: DynamicIslandService.displayedClips.length > 0

                    delegate: Rectangle {
                        id: clipDelegate
                        width: clipListView.width
                        height: 44
                        radius: Shell.Theme.scaled(10)

                        required property var modelData
                        required property int index

                        readonly property bool isSelected: index === DynamicIslandService.selectedIndex
                        readonly property bool isDeleteFocused: isSelected && (delMouse.containsMouse || DynamicIslandService.deleteFocused)

                        color: isSelected
                            ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.20)
                            : ((rowMouse.containsMouse || delMouse.containsMouse) ? Shell.Theme.cardBackgroundHover : "transparent")

                        border.color: isSelected
                            ? Shell.Theme.accentColor
                            : "transparent"
                        scale: (rowMouse.pressed || delMouse.pressed) ? 0.98 : 1.0

                        Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
                        Behavior on border.color { ColorAnimation { duration: Shell.Theme.animInstant } }

                        // 1. Primary row click & hover area (Copies clip to clipboard, stops before deleteBtn)
                        MouseArea {
                            id: rowMouse
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.right: deleteBtn.left
                            anchors.rightMargin: Shell.Theme.scaled(4)
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onEntered: {
                                DynamicIslandService.selectedIndex = index;
                                DynamicIslandService.deleteFocused = false;
                            }
                            onClicked: {
                                let item = DynamicIslandService.displayedClips[index] || clipDelegate.modelData;
                                DynamicIslandService.copyClipItem(item);
                            }
                        }

                        // 2. Row Content: Icon & Preview Text
                        RowLayout {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.right: deleteBtn.left
                            anchors.rightMargin: Shell.Theme.scaled(8)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10

                            Text {
                                text: "󰅍"
                                font.family: Shell.Theme.iconFont
                                font.pixelSize: Shell.Theme.scaled(20)
                                color: clipDelegate.isSelected ? Shell.Theme.accentColor : Shell.Theme.subtext0
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Text {
                                text: (clipDelegate.modelData && clipDelegate.modelData.preview) ? clipDelegate.modelData.preview : ""
                                color: clipDelegate.isSelected ? Shell.Theme.text : Shell.Theme.subtext0
                                font.pixelSize: Shell.Theme.scaled(12)
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }

                        // 3. Dedicated Delete Bin Button (Shows focus pill on hover/focus, dulls text icon)
                        Rectangle {
                            id: deleteBtn
                            anchors.right: parent.right
                            anchors.rightMargin: Shell.Theme.scaled(6)
                            anchors.verticalCenter: parent.verticalCenter
                            width: Shell.Theme.scaled(32)
                            height: Shell.Theme.scaled(32)
                            radius: Shell.Theme.scaled(8)
                            z: 20

                            color: clipDelegate.isDeleteFocused
                                ? Qt.rgba(255, 255, 255, 0.16)
                                : "transparent"
                            border.color: clipDelegate.isDeleteFocused
                                ? Qt.rgba(255, 255, 255, 0.32)
                                : "transparent"
                            border.width: 1

                            scale: delMouse.pressed ? 0.90 : (clipDelegate.isDeleteFocused ? 1.05 : 1.0)

                            Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
                            Behavior on border.color { ColorAnimation { duration: Shell.Theme.animInstant } }

                            Text {
                                anchors.centerIn: parent
                                text: "󰆴"
                                font.family: Shell.Theme.iconFont
                                font.pixelSize: Shell.Theme.scaled(17)
                                color: clipDelegate.isDeleteFocused ? Shell.Theme.subtext0 : (clipDelegate.isSelected ? Shell.Theme.text : Shell.Theme.subtext0)
                                opacity: delMouse.pressed ? 0.6 : 1.0
                                Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }
                                Behavior on opacity { NumberAnimation { duration: Shell.Theme.animInstant } }
                            }

                            MouseArea {
                                id: delMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                preventStealing: true

                                onEntered: {
                                    DynamicIslandService.selectedIndex = index;
                                    DynamicIslandService.deleteFocused = true;
                                }
                                onExited: {
                                    DynamicIslandService.deleteFocused = false;
                                }
                                onClicked: (mouse) => {
                                    mouse.accepted = true;
                                    let item = DynamicIslandService.displayedClips[index] || clipDelegate.modelData;
                                    DynamicIslandService.deleteClipItem(item);
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: DynamicIslandService.displayedClips.length === 0
                    text: "No clipboard history found"
                    color: Shell.Theme.subtext0
                    font.pixelSize: Shell.Theme.scaled(13)
                }
            }

            // --- EMOJI RESULTS VIEW ---
            Rectangle {
                id: emojiResultsView
                width: parent.width
                height: 320
                implicitHeight: height
                radius: Shell.Theme.scaled(14)
                visible: DynamicIslandService.activeMode === "emoji"
                color: Shell.Theme.glassBackground
                border.color: Shell.Theme.glassBorder
                border.width: 1
                antialiasing: true

                // Top centered accent shimmer rim
                Rectangle {
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(parent.width * 0.55, Shell.Theme.scaled(280))
                    height: 2
                    radius: 1
                    opacity: 0.75
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Shell.Theme.accentColor }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                    z: 5
                }

                Column {
                    id: emojiColumn
                    width: parent.width - 16
                    height: parent.height - 16
                    x: 8
                    y: 8
                    spacing: 8

                    // Category Selector Pills Bar
                    ScrollView {
                        width: parent.width
                        height: 30
                        contentHeight: 30
                        clip: true
                        ScrollBar.vertical.policy: ScrollBar.AlwaysOff
                        ScrollBar.horizontal.policy: ScrollBar.AsNeeded

                        Row {
                            spacing: 6
                            height: 26

                            Repeater {
                                model: DynamicIslandService.emojiCategories
                                delegate: Rectangle {
                                    height: 24
                                    width: catText.implicitWidth + 15
                                    radius: 12
                                    color: DynamicIslandService.selectedCategory === modelData
                                        ? Shell.Theme.accentColor
                                        : (catMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                                    border.width: 0
                                    scale: catMouse.pressed ? 0.94 : 1.0

                                    Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }
                                    Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }

                                    Text {
                                        id: catText
                                        anchors.centerIn: parent
                                        text: modelData
                                        font.pixelSize: Shell.Theme.scaled(11)
                                        font.weight: DynamicIslandService.selectedCategory === modelData ? Font.DemiBold : Font.Normal
                                        color: DynamicIslandService.selectedCategory === modelData
                                            ? ((Shell.Colors && Shell.Colors.on_primary) ? Shell.Colors.on_primary : "#ffffff")
                                            : Shell.Theme.text
                                    }

                                    MouseArea {
                                        id: catMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: DynamicIslandService.setCategory(modelData)
                                    }
                                }
                            }
                        }
                    }

                    // Emoji Grid Container
                    Item {
                        width: parent.width
                        height: parent.height - 38

                        GridView {
                            id: emojiGrid
                            FastWheel {}
                            anchors.fill: parent
                            cellWidth: 48
                            cellHeight: 48
                            clip: true
                            model: DynamicIslandService.displayedEmojis
                            currentIndex: DynamicIslandService.selectedIndex

                            visible: DynamicIslandService.displayedEmojis.length > 0

                            delegate: Rectangle {
                                id: emojiDelegate
                                width: 44
                                height: 44
                                radius: 8

                                required property var modelData
                                required property int index

                                readonly property bool isSelected: index === DynamicIslandService.selectedIndex

                                color: isSelected
                                    ? Shell.Theme.accentColor
                                    : (eMouse.containsMouse ? Shell.Theme.cardBackgroundHover : "transparent")
                                scale: eMouse.pressed ? 0.92 : 1.0

                                Behavior on scale { NumberAnimation { duration: Shell.Theme.animInstant; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: Shell.Theme.animInstant } }

                                Text {
                                    anchors.centerIn: parent
                                    text: (emojiDelegate.modelData && emojiDelegate.modelData.emoji) ? emojiDelegate.modelData.emoji : ""
                                    font.pixelSize: 26
                                }

                                MouseArea {
                                    id: eMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: DynamicIslandService.selectedIndex = index
                                    onClicked: DynamicIslandService.copyEmoji(emojiDelegate.modelData.emoji)
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: DynamicIslandService.displayedEmojis.length === 0
                            text: "No emojis found"
                            color: Shell.Theme.subtext0
                            font.pixelSize: Shell.Theme.scaled(13)
                        }
                    }
                }
            }
        }
    }
}
