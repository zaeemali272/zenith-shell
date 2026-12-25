// bar/ActiveWindowPopup.qml
import ".."
import "../services"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

Item {
    id: root

    property bool hovered: false
    property int targetWorkspaceId: -1
    property string targetWorkspaceName: ""
    signal requestClose()

    property int _refreshTick: 0
    property string expandedMoveAddr: ""

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() { root._refreshTick++; }
        function onActiveToplevelChanged() { root._refreshTick++; }
        function onRawEvent(event) {
            if (!event) return;
            let n = event.name || "";
            if (n.includes("window") || n.includes("workspace")) root._refreshTick++;
        }
    }

    readonly property int effectiveWsId: {
        _refreshTick;
        if (targetWorkspaceId > 0) return targetWorkspaceId;
        if (Hyprland.focusedWorkspace) return Hyprland.focusedWorkspace.id;
        return 1;
    }

    readonly property string effectiveWsLabel: targetWorkspaceName !== "" ? targetWorkspaceName : String(effectiveWsId)
    readonly property bool isViewingFocusedWs: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === effectiveWsId
    property string searchQuery: ""

    readonly property var filteredWindows: {
        let q = searchQuery.trim().toLowerCase();
        if (q === "") return workspaceWindows;
        return workspaceWindows.filter(w =>
            (w.title && w.title.toLowerCase().includes(q)) ||
            (w.prettyApp && w.prettyApp.toLowerCase().includes(q)) ||
            (w.appClass && w.appClass.toLowerCase().includes(q))
        );
    }

    readonly property var workspaceWindows: {
        _refreshTick;
        let list = [];
        let tls = (Hyprland.toplevels && Hyprland.toplevels.values) ? Hyprland.toplevels.values : [];
        let activeTl = Hyprland.activeToplevel;
        for (let i = 0; i < tls.length; i++) {
            let tl = tls[i];
            if (!tl) continue;
            let ipc = tl.lastIpcObject || null;
            let wsId = (tl.workspace && tl.workspace.id !== undefined)
                ? tl.workspace.id
                : ((ipc && ipc.workspace && ipc.workspace.id !== undefined) ? ipc.workspace.id : -1);
            if (wsId !== effectiveWsId) continue;
            let addr = (ipc && ipc.address) ? String(ipc.address) : "";
            let cls = (ipc && (ipc.initialClass || ipc.class)) || (tl.wayland && tl.wayland.appId) || tl.appId || "";
            let title = tl.title || cls || "Window";
            list.push({
                tl: tl,
                address: addr,
                appClass: cls,
                title: title,
                prettyApp: prettyNameFor(cls),
                glyph: glyphFor(cls, title),
                isActive: tl === activeTl,
                isFloating: !!(tl.floating || (ipc && ipc.floating)),
                isFullscreen: !!(ipc && ipc.fullscreen),
                isPinned: !!(ipc && ipc.pinned)
            });
        }
        list.sort((a, b) => (a.isActive === b.isActive) ? 0 : (a.isActive ? -1 : 1));
        return list;
    }

    readonly property var availableWorkspaces: {
        _refreshTick;
        let ids = [];
        let wss = (Hyprland.workspaces && Hyprland.workspaces.values) ? Hyprland.workspaces.values : [];
        for (let i = 0; i < wss.length; i++) {
            if (wss[i] && wss[i].id > 0 && wss[i].id !== effectiveWsId) {
                ids.push(wss[i].id);
            }
        }
        ids.sort((a, b) => a - b);
        return ids.slice(0, 8);
    }

    function glyphFor(cls, title) {
        let c = (cls || "").toLowerCase();
        let t = (title || "").toLowerCase();
        if (c.includes("kitty") || c.includes("alacritty") || c.includes("foot") || c.includes("wezterm") || c.includes("ghostty") || c.includes("konsole") || c.includes("term")) return "󰆍";
        if (c.includes("firefox") || c === "zen" || c.includes("zen-browser") || c.includes("chrom") || c.includes("brave") || c.includes("vivaldi") || c.includes("edge")) return "󰈹";
        if (c.includes("code") || c.includes("vscod") || c.includes("zed") || c.includes("nvim") || c.includes("cursor") || t.startsWith("nvim")) return "󰨞";
        if (c.includes("discord") || c.includes("vesktop") || c.includes("telegram") || c.includes("slack")) return "󰙯";
        if (c.includes("spotify") || c.includes("music") || c.includes("mpv") || c.includes("vlc")) return "󰎆";
        if (c.includes("thunar") || c.includes("nautilus") || c.includes("dolphin") || c.includes("files")) return "󰉋";
        if (c.includes("obsidian") || c.includes("notion") || c.includes("note")) return "󰎚";
        return "󰣆";
    }

    function prettyNameFor(cls) {
        let c = (cls || "").trim();
        if (!c) return "Window";
        let name = c.includes(".") ? c.split(".").pop() : c;
        name = name.replace(/[-_]+/g, " ");
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    function dispatchForAddr(action, addr) {
        if (action === "focuswindow") {
            HyprlandService.focusWindow(addr);
        } else if (action === "togglefloating") {
            HyprlandService.toggleFloating(addr);
        } else if (action === "pin") {
            HyprlandService.togglePin(addr);
        } else if (action === "closewindow") {
            HyprlandService.closeWindow(addr);
        }
        root._refreshTick++;
    }

    implicitWidth: Theme.scaled(368)
    implicitHeight: Math.min(Theme.scaled(460), mainCol.implicitHeight + Theme.scaled(28))

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.scaled(18)
        color: Qt.rgba(Theme.tooltipBackground.r, Theme.tooltipBackground.g, Theme.tooltipBackground.b, 0.96)
        border.color: root.hovered
            ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.45)
            : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.10)
        border.width: 1
        clip: true

        Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

        // Soft Caelestia-style ambient accent glow at the top
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Theme.scaled(72)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.15) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        // Crisp top accent hairline
        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.48
            height: 2
            radius: 1
            color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.65)
        }

        ColumnLayout {
            id: mainCol
            anchors.fill: parent
            anchors.margins: Theme.scaled(14)
            spacing: Theme.scaled(10)

            // --- WORKSPACE HEADER ---
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(8)

                Rectangle {
                    implicitWidth: wsHeaderRow.implicitWidth + Theme.scaled(14)
                    implicitHeight: Theme.scaled(24)
                    radius: height / 2
                    color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.18)
                    border.color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.40)
                    border.width: 1

                    Row {
                        id: wsHeaderRow
                        anchors.centerIn: parent
                        spacing: Theme.scaled(5)

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰖯"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(11)
                            color: Theme.accentColor
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Workspace " + root.effectiveWsLabel
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.scaled(11.5)
                            font.weight: Font.DemiBold
                            color: Theme.accentColor
                        }
                    }
                }

                Text {
                    text: root.workspaceWindows.length === 0
                        ? "Empty"
                        : (root.workspaceWindows.length + (root.workspaceWindows.length === 1 ? " window" : " windows"))
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.scaled(11)
                    color: Theme.subtext0
                    Layout.fillWidth: true
                }

                // Batch workspace actions when multiple windows are present
                Rectangle {
                    visible: root.workspaceWindows.length >= 2
                    implicitWidth: tileAllLbl.implicitWidth + Theme.scaled(12)
                    implicitHeight: Theme.scaled(22)
                    radius: height / 2
                    color: tileAllMouse.containsMouse
                        ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.22)
                        : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                    Behavior on color { ColorAnimation { duration: Theme.animEffectsFast } }

                    Text {
                        id: tileAllLbl
                        anchors.centerIn: parent
                        text: "Tile All"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        color: tileAllMouse.containsMouse ? Theme.accentColor : Theme.subtext1
                    }

                    MouseArea {
                        id: tileAllMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            for (let i = 0; i < root.workspaceWindows.length; i++) {
                                let w = root.workspaceWindows[i];
                                if (w && w.isFloating) {
                                    HyprlandService.toggleFloating(w.address);
                                }
                            }
                            root._refreshTick++;
                        }
                    }
                }

                Rectangle {
                    visible: root.workspaceWindows.length >= 2
                    implicitWidth: closeAllLbl.implicitWidth + Theme.scaled(12)
                    implicitHeight: Theme.scaled(22)
                    radius: height / 2
                    color: closeAllMouse.containsMouse
                        ? Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.24)
                        : Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.10)
                    Behavior on color { ColorAnimation { duration: Theme.animEffectsFast } }

                    Text {
                        id: closeAllLbl
                        anchors.centerIn: parent
                        text: "Close All"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        color: Theme.red
                    }

                    MouseArea {
                        id: closeAllMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            for (let i = 0; i < root.workspaceWindows.length; i++) {
                                let w = root.workspaceWindows[i];
                                if (w && w.address) {
                                    HyprlandService.closeWindow(w.address);
                                }
                            }
                            root._refreshTick++;
                            root.requestClose();
                        }
                    }
                }

                Rectangle {
                    visible: !root.isViewingFocusedWs
                    implicitWidth: switchLbl.implicitWidth + Theme.scaled(14)
                    implicitHeight: Theme.scaled(24)
                    radius: height / 2
                    color: switchWsMouse.containsMouse
                        ? Theme.accentColor
                        : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.08)
                    Behavior on color { ColorAnimation { duration: Theme.animEffectsFast } }

                    Text {
                        id: switchLbl
                        anchors.centerIn: parent
                        text: "Switch"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.scaled(10.5)
                        font.weight: Font.DemiBold
                        color: switchWsMouse.containsMouse ? Theme.onPrimary : Theme.text
                    }

                    MouseArea {
                        id: switchWsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            HyprlandService.focusWorkspace(root.effectiveWsId);
                            root.requestClose();
                        }
                    }
                }
            }

            // --- EMPTY WORKSPACE STATE ---
            Rectangle {
                visible: root.workspaceWindows.length === 0
                Layout.fillWidth: true
                implicitHeight: Theme.scaled(52)
                radius: Theme.scaled(12)
                color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.50)
                border.color: Theme.cardBorder
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: "No windows on Workspace " + root.effectiveWsLabel
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.scaled(11.5)
                    color: Theme.subtext0
                }
            }

            // --- WINDOW SEARCH (when 4+ windows on workspace) ---
            Rectangle {
                visible: root.workspaceWindows.length >= 4
                Layout.fillWidth: true
                implicitHeight: Theme.scaled(28)
                radius: Theme.scaled(8)
                color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.72)
                border.color: searchInput.activeFocus ? Theme.accentColor : Theme.cardBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.scaled(8)
                    anchors.rightMargin: Theme.scaled(8)
                    spacing: Theme.scaled(6)

                    Text {
                        text: "󰍉"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(12)
                        color: Theme.subtext0
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        text: root.searchQuery
                        onTextChanged: root.searchQuery = text
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.scaled(11)
                        clip: true
                        selectByMouse: true

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: "Filter windows..."
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.scaled(11)
                            color: Theme.subtext0
                            visible: searchInput.text === ""
                        }
                    }

                    Text {
                        visible: root.searchQuery !== ""
                        text: "✕"
                        font.pixelSize: Theme.scaled(10)
                        color: Theme.subtext0
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.searchQuery = ""
                        }
                    }
                }
            }

            // --- WINDOWS LIST ---
            Flickable {
                visible: root.workspaceWindows.length > 0
                Layout.fillWidth: true
                implicitHeight: Math.min(Theme.scaled(350), winListCol.implicitHeight)
                contentHeight: winListCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: winListCol
                    width: parent.width
                    spacing: Theme.scaled(7)

                    Repeater {
                        model: root.filteredWindows

                        delegate: Rectangle {
                            id: winCard
                            required property var modelData
                            readonly property bool moveOpen: root.expandedMoveAddr === modelData.address && modelData.address !== ""

                            Layout.fillWidth: true
                            implicitHeight: winCardCol.implicitHeight + Theme.scaled(14)
                            radius: Theme.scaled(12)
                            color: modelData.isActive
                                ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.14)
                                : (rowFocusMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground)
                            border.color: modelData.isActive
                                ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.42)
                                : Theme.cardBorder
                            border.width: 1
                            Behavior on color { ColorAnimation { duration: Theme.animEffectsFast } }

                            ColumnLayout {
                                id: winCardCol
                                anchors.fill: parent
                                anchors.margins: Theme.scaled(8)
                                spacing: Theme.scaled(6)

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.scaled(8)

                                    // Focus click area (icon + title)
                                    Item {
                                        Layout.fillWidth: true
                                        implicitHeight: Theme.scaled(32)

                                        MouseArea {
                                            id: rowFocusMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.dispatchForAddr("focuswindow", winCard.modelData.address);
                                                root.requestClose();
                                            }
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            spacing: Theme.scaled(8)

                                            Rectangle {
                                                width: Theme.scaled(28)
                                                height: Theme.scaled(28)
                                                radius: Theme.scaled(8)
                                                color: winCard.modelData.isActive
                                                    ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.22)
                                                    : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.08)

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: winCard.modelData.glyph
                                                    font.family: Theme.iconFont
                                                    font.pixelSize: Theme.scaled(14)
                                                    color: winCard.modelData.isActive ? Theme.accentColor : Theme.text
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: Theme.scaled(1)

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: Theme.scaled(5)

                                                    Text {
                                                        text: winCard.modelData.prettyApp
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Theme.scaled(11.5)
                                                        font.weight: Font.DemiBold
                                                        color: Theme.text
                                                        elide: Text.ElideRight
                                                    }

                                                    Rectangle {
                                                        visible: winCard.modelData.isFloating || winCard.modelData.isPinned || winCard.modelData.isFullscreen
                                                        implicitWidth: badgeTxt.implicitWidth + Theme.scaled(8)
                                                        implicitHeight: Theme.scaled(14)
                                                        radius: height / 2
                                                        color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.20)

                                                        Text {
                                                            id: badgeTxt
                                                            anchors.centerIn: parent
                                                            text: winCard.modelData.isFullscreen ? "FS" : (winCard.modelData.isPinned ? "PIN" : "FLT")
                                                            font.family: "JetBrains Mono"
                                                            font.pixelSize: Theme.scaled(7.5)
                                                            font.weight: Font.Bold
                                                            color: Theme.accentColor
                                                        }
                                                    }

                                                    Item { Layout.fillWidth: true }
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: winCard.modelData.title
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.scaled(10)
                                                    color: Theme.subtext0
                                                    elide: Text.ElideRight
                                                }
                                            }
                                        }
                                    }

                                    // Inline Window Actions: Float, Pin, Move WS, Close
                                    Row {
                                        spacing: Theme.scaled(4)

                                        // Float / Tile
                                        Rectangle {
                                            width: Theme.scaled(24)
                                            height: Theme.scaled(24)
                                            radius: Theme.scaled(7)
                                            color: fltM.containsMouse || winCard.modelData.isFloating
                                                ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.22)
                                                : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰖯"
                                                font.family: Theme.iconFont
                                                font.pixelSize: Theme.scaled(11)
                                                color: (fltM.containsMouse || winCard.modelData.isFloating) ? Theme.accentColor : Theme.subtext0
                                            }
                                            MouseArea {
                                                id: fltM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.dispatchForAddr("togglefloating", winCard.modelData.address)
                                            }
                                        }

                                        // Pin
                                        Rectangle {
                                            width: Theme.scaled(24)
                                            height: Theme.scaled(24)
                                            radius: Theme.scaled(7)
                                            color: pinM.containsMouse || winCard.modelData.isPinned
                                                ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.22)
                                                : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰐃"
                                                font.family: Theme.iconFont
                                                font.pixelSize: Theme.scaled(11)
                                                color: (pinM.containsMouse || winCard.modelData.isPinned) ? Theme.accentColor : Theme.subtext0
                                            }
                                            MouseArea {
                                                id: pinM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.dispatchForAddr("pin", winCard.modelData.address)
                                            }
                                        }

                                        // Move to Workspace
                                        Rectangle {
                                            width: Theme.scaled(24)
                                            height: Theme.scaled(24)
                                            radius: Theme.scaled(7)
                                            color: moveM.containsMouse || winCard.moveOpen
                                                ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.22)
                                                : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰒃"
                                                font.family: Theme.iconFont
                                                font.pixelSize: Theme.scaled(11)
                                                color: (moveM.containsMouse || winCard.moveOpen) ? Theme.accentColor : Theme.subtext0
                                            }
                                            MouseArea {
                                                id: moveM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    root.expandedMoveAddr = winCard.moveOpen ? "" : winCard.modelData.address;
                                                }
                                            }
                                        }

                                        // Close
                                        Rectangle {
                                            width: Theme.scaled(24)
                                            height: Theme.scaled(24)
                                            radius: Theme.scaled(7)
                                            color: clsM.containsMouse
                                                ? Qt.rgba(Theme.powerRed.r, Theme.powerRed.g, Theme.powerRed.b, 0.26)
                                                : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰅖"
                                                font.family: Theme.iconFont
                                                font.pixelSize: Theme.scaled(11)
                                                color: clsM.containsMouse ? Theme.powerRed : Theme.subtext0
                                            }
                                            MouseArea {
                                                id: clsM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.dispatchForAddr("closewindow", winCard.modelData.address)
                                            }
                                        }
                                    }
                                }

                                // Expandable Move-to-Workspace bar
                                RowLayout {
                                    visible: winCard.moveOpen
                                    Layout.fillWidth: true
                                    spacing: Theme.scaled(4)

                                    Text {
                                        text: "Move to:"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.scaled(9.5)
                                        color: Theme.subtext0
                                    }

                                    Repeater {
                                        model: root.availableWorkspaces
                                        delegate: Rectangle {
                                            required property int modelData
                                            width: Theme.scaled(22)
                                            height: Theme.scaled(20)
                                            radius: Theme.scaled(6)
                                            color: wsPickM.containsMouse
                                                ? Theme.accentColor
                                                : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.08)
                                            Text {
                                                anchors.centerIn: parent
                                                text: String(modelData)
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: Theme.scaled(9.5)
                                                font.weight: Font.DemiBold
                                                color: wsPickM.containsMouse ? Theme.onPrimary : Theme.text
                                            }
                                            MouseArea {
                                                id: wsPickM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    HyprlandService.moveToWorkspace(modelData, winCard.modelData.address, true);
                                                    root.expandedMoveAddr = "";
                                                    root._refreshTick++;
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: emptyLbl.implicitWidth + Theme.scaled(10)
                                        height: Theme.scaled(20)
                                        radius: Theme.scaled(6)
                                        color: emptyPickM.containsMouse
                                            ? Theme.accentColor
                                            : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.16)
                                        Text {
                                            id: emptyLbl
                                            anchors.centerIn: parent
                                            text: "+ New"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.scaled(9.5)
                                            font.weight: Font.DemiBold
                                            color: emptyPickM.containsMouse ? Theme.onPrimary : Theme.accentColor
                                        }
                                        MouseArea {
                                            id: emptyPickM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                HyprlandService.moveToWorkspace("empty", winCard.modelData.address, true);
                                                root.expandedMoveAddr = "";
                                                root._refreshTick++;
                                            }
                                        }
                                    }

                                    Item { Layout.fillWidth: true }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
