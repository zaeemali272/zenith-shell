import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../" as Shell
import "../services"

PanelWindow {
    id: shelfRoot
    property bool shown: false
    signal dismissed()

    visible: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "zenith-dropzone-shelf"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    readonly property string storePath: Quickshell.env("HOME") + "/.cache/zenith_dropzone.json"
    readonly property string imgCacheDir: Quickshell.env("HOME") + "/.cache/zenith_dropzone_imgs"
    property var shelfItems: []
    property bool dragHovering: false
    onDragHoveringChanged: {
        if (dragHovering) autoCloseTimer.stop();
        else if (autoHideOnLeave && visible && shown && !shelfHover.hovered && !cornerStayOpenHover.hovered) autoCloseTimer.restart();
    }
    property string statusToast: ""
    property bool autoHideOnDrop: false
    property bool autoHideOnLeave: false
    property bool _itemsLoaded: false
    property var _pendingUrls: []
    property string _pendingText: ""

    function showToast(msg) {
        statusToast = msg;
        toastTimer.restart();
    }

    Timer {
        id: toastTimer
        interval: 1800
        onTriggered: shelfRoot.statusToast = ""
    }

    function saveItems() {
        saveProc.command = [
            "python3", "-c",
            "import sys, json; open(sys.argv[1], 'w').write(sys.argv[2])",
            storePath,
            JSON.stringify(shelfItems)
        ];
        saveProc.running = true;
    }

    function addUrlItem(urlStr) {
        let clean = urlStr.toString().trim();
        if (!clean) return;
        if (!_itemsLoaded) {
            _pendingUrls = _pendingUrls.concat([clean]);
            return;
        }
        let path = clean.startsWith("file://") ? decodeURIComponent(clean.slice(7)) : clean;
        let name = path.split("/").filter(p => p.length > 0).pop() || path;
        let ext = name.includes(".") ? name.split(".").pop().toLowerCase() : "";
        let isImg = ["png", "jpg", "jpeg", "webp", "gif", "svg", "bmp"].includes(ext);

        // Deduplicate by value
        let next = shelfItems.filter(it => it.value !== path);
        next.unshift({
            kind: isImg ? "image" : (clean.startsWith("file://") || path.startsWith("/") ? "file" : "link"),
            title: name,
            value: path,
            uri: clean.startsWith("file://") ? clean : (path.startsWith("/") ? "file://" + path : clean)
        });
        if (next.length > 24) next = next.slice(0, 24);
        shelfItems = next;
        saveItems();
        showToast("Pinned: " + name);
    }

    function addTextItem(txt) {
        let clean = (txt || "").trim();
        if (!clean) return;
        if (clean.startsWith("http://") || clean.startsWith("https://") || clean.startsWith("file://") || clean.startsWith("/")) {
            addUrlItem(clean);
            return;
        }
        if (!_itemsLoaded) {
            _pendingText = clean;
            return;
        }
        let preview = clean.replace(/\s+/g, " ");
        if (preview.length > 60) preview = preview.slice(0, 57) + "...";
        let next = shelfItems.filter(it => it.value !== clean);
        next.unshift({
            kind: "text",
            title: preview,
            value: clean,
            uri: ""
        });
        if (next.length > 24) next = next.slice(0, 24);
        shelfItems = next;
        saveItems();
        showToast("Pinned text snippet");
    }

    function removeItem(idx) {
        let next = shelfItems.slice();
        next.splice(idx, 1);
        shelfItems = next;
        saveItems();
    }

    function clearAll() {
        shelfItems = [];
        saveItems();
        showToast("Shelf cleared");
    }

    function fileGlyph(item) {
        if (!item) return "󰈔";
        if (item.kind === "link") return "󰌷";
        if (item.kind === "text") return "󰅌";
        let val = (item.value || "").toLowerCase();
        let name = val.split("/").pop() || "";
        if (!name.includes(".") || val.endsWith("/")) return "󰉋";
        let ext = name.split(".").pop();
        if (["mp4", "mkv", "webm", "mov", "avi"].includes(ext)) return "󰕧";
        if (["mp3", "flac", "wav", "ogg", "m4a", "opus"].includes(ext)) return "󰎈";
        if (["zip", "tar", "gz", "xz", "7z", "rar", "zst"].includes(ext)) return "󰀼";
        if (["pdf", "doc", "docx", "md", "txt", "rtf", "odt"].includes(ext)) return "󰈙";
        if (["py", "js", "ts", "qml", "nix", "rs", "go", "c", "cpp", "sh", "json", "yaml", "toml", "html", "css"].includes(ext)) return "󰅩";
        return "󰈔";
    }

    function copyItem(item, forceUri) {
        if (item.kind === "image" && !forceUri && (item.value || "").toLowerCase().endsWith(".png")) {
            copyProc.command = ["sh", "-c", "wl-copy --type image/png < \"$1\"", "sh", item.value];
            copyProc.running = true;
            showToast("Copied image!");
        } else if (item.kind === "file" || item.kind === "image") {
            copyProc.command = ["sh", "-c", "printf '%s\\n' \"$1\" | wl-copy -t text/uri-list", "sh", item.uri];
            copyProc.running = true;
            showToast("Copied file!");
        } else {
            copyProc.command = ["wl-copy", item.value];
            copyProc.running = true;
            showToast("Copied to clipboard!");
        }
    }

    function openItem(item) {
        if (item.kind === "file" || item.kind === "image" || item.kind === "link") {
            Quickshell.execDetached(["xdg-open", item.value]);
        } else {
            copyItem(item);
        }
    }

    function pinFromClipboard() {
        pasteProc.running = true;
    }

    function handleDrop(drop) {
        shelfRoot.dragHovering = false;
        let added = false;
        if (drop.hasUrls && drop.urls.length > 0) {
            for (let i = 0; i < drop.urls.length; i++) {
                shelfRoot.addUrlItem(drop.urls[i]);
                added = true;
            }
        } else if (drop.hasText && drop.text) {
            shelfRoot.addTextItem(drop.text);
            added = true;
        }
        drop.accept();
        if (added && shelfRoot.autoHideOnDrop) {
            shelfRoot.closeShelf();
        }
    }

    function openShelf() {
        if (HyprlandService.isFullscreen) {
            shown = false;
            visible = false;
            dismissed();
            return;
        }
        hideAnim.stop();
        _itemsLoaded = false;
        loadProc.running = true;
        visible = true;
        drawerCard.opacity = 0;
        drawerCard.scale = 0.96;
        drawerSlide.x = drawerCard.width + Shell.Theme.scaled(24);
        showAnim.restart();
        if (autoHideOnLeave) autoCloseTimer.restart();
        else autoCloseTimer.stop();
    }

    function closeShelf() {
        if (!visible || !shown) return;
        autoCloseTimer.stop();
        shown = false;
    }

    Component.onCompleted: {
        if (shown) openShelf();
    }

    onShownChanged: {
        if (shown) {
            openShelf();
        } else if (visible) {
            showAnim.stop();
            hideAnim.restart();
        }
    }

    Process {
        id: loadProc
        command: ["python3", "-c", "import sys, os; p=sys.argv[1]; print(open(p).read() if os.path.exists(p) else '[]')", shelfRoot.storePath]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text.trim());
                    if (Array.isArray(parsed)) shelfRoot.shelfItems = parsed;
                } catch (e) {}
                shelfRoot._itemsLoaded = true;
                if (shelfRoot._pendingUrls.length > 0) {
                    const urls = shelfRoot._pendingUrls.slice();
                    shelfRoot._pendingUrls = [];
                    for (let i = 0; i < urls.length; i++) shelfRoot.addUrlItem(urls[i]);
                }
                if (shelfRoot._pendingText.length > 0) {
                    const t = shelfRoot._pendingText;
                    shelfRoot._pendingText = "";
                    shelfRoot.addTextItem(t);
                }
            }
        }
    }

    Process { id: saveProc }
    Process { id: copyProc }

    Process {
        id: pasteProc
        command: [
            "python3", "-c",
            "import subprocess, os, time, sys\n" +
            "img_dir = sys.argv[1]\n" +
            "types = subprocess.run(['wl-paste', '--list-types'], capture_output=True, text=True).stdout.splitlines()\n" +
            "if 'text/uri-list' in types:\n" +
            "    out = subprocess.run(['wl-paste', '--type', 'text/uri-list'], capture_output=True, text=True).stdout\n" +
            "    for line in out.splitlines():\n" +
            "        line = line.strip()\n" +
            "        if line and not line.startswith('#'): print('URI:' + line)\n" +
            "elif 'image/png' in types:\n" +
            "    os.makedirs(img_dir, exist_ok=True)\n" +
            "    p = os.path.join(img_dir, f'clip_{int(time.time()*1000)}.png')\n" +
            "    data = subprocess.run(['wl-paste', '--type', 'image/png'], capture_output=True).stdout\n" +
            "    if data:\n" +
            "        open(p, 'wb').write(data)\n" +
            "        print('URI:file://' + p)\n" +
            "else:\n" +
            "    txt = subprocess.run(['wl-paste', '--no-newline'], capture_output=True, text=True).stdout\n" +
            "    if txt.strip(): print('TXT:' + txt)\n",
            shelfRoot.imgCacheDir
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                let raw = (text || "").trim();
                if (!raw) {
                    shelfRoot.showToast("Clipboard is empty");
                    return;
                }
                if (raw.startsWith("URI:")) {
                    let lines = raw.split("\n");
                    for (let i = 0; i < lines.length; i++) {
                        let l = lines[i].trim();
                        if (l.startsWith("URI:")) shelfRoot.addUrlItem(l.slice(4));
                    }
                } else if (raw.startsWith("TXT:")) {
                    shelfRoot.addTextItem(raw.slice(4));
                } else {
                    shelfRoot.addTextItem(raw);
                }
            }
        }
    }

    ParallelAnimation {
        id: showAnim
        NumberAnimation {
            target: drawerCard
            property: "opacity"
            to: 1.0
            duration: 220
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: drawerCard
            property: "scale"
            to: 1.0
            duration: 260
            easing.type: Easing.OutQuart
        }
        NumberAnimation {
            target: drawerSlide
            property: "x"
            to: 0
            duration: 260
            easing.type: Easing.OutQuart
        }
    }

    SequentialAnimation {
        id: hideAnim
        ParallelAnimation {
            NumberAnimation {
                target: drawerCard
                property: "opacity"
                to: 0.0
                duration: 180
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: drawerCard
                property: "scale"
                to: 0.96
                duration: 200
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: drawerSlide
                property: "x"
                to: drawerCard.width + Shell.Theme.scaled(24)
                duration: 200
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                if (!shelfRoot.shown) {
                    shelfRoot.visible = false;
                    shelfRoot.dismissed();
                }
            }
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: shelfRoot.visible
        onActivated: shelfRoot.closeShelf()
    }

    // Keep shelf open while cursor remains in the bottom-right hot-corner region
    Item {
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 24
        height: 24
        z: 10

        HoverHandler {
            id: cornerStayOpenHover
            onHoveredChanged: {
                if (hovered) autoCloseTimer.stop();
                else if (shelfRoot.autoHideOnLeave && shelfRoot.visible && shelfRoot.shown && !shelfHover.hovered && !shelfRoot.dragHovering) {
                    autoCloseTimer.restart();
                }
            }
        }
    }

    // Click outside drawerCard to dismiss
    MouseArea {
        anchors.fill: parent
        z: -2
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: shelfRoot.closeShelf()
    }

    Rectangle {
        id: drawerCard
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.topMargin: Shell.Theme.barIsVertical
            ? Shell.Theme.scaled(16)
            : (Shell.Theme.barHeight + Shell.Theme.barMarginTop + Shell.Theme.scaled(10))
        anchors.bottomMargin: Shell.Theme.scaled(16)
        anchors.rightMargin: Shell.Theme.scaled(14)
        width: Shell.Theme.scaled(330)
        radius: Shell.Theme.scaled(18)
        color: Shell.Theme.settingsBackground
        border.width: shelfRoot.dragHovering ? 2 : 1
        border.color: shelfRoot.dragHovering ? Shell.Theme.accentColor : Qt.rgba(1, 1, 1, 0.14)
        antialiasing: true
        opacity: 0

        transform: Translate {
            id: drawerSlide
            x: 0
        }

        Timer {
            id: autoCloseTimer
            interval: 500
            onTriggered: {
                if (shelfRoot.autoHideOnLeave && !shelfHover.hovered && !cornerStayOpenHover.hovered && !shelfRoot.dragHovering) {
                    shelfRoot.closeShelf();
                }
            }
        }

        HoverHandler {
            id: shelfHover
            onHoveredChanged: {
                if (hovered) autoCloseTimer.stop();
                else if (shelfRoot.autoHideOnLeave && shelfRoot.visible && shelfRoot.shown && !cornerStayOpenHover.hovered && !shelfRoot.dragHovering) autoCloseTimer.restart();
            }
        }

        // Prevent clicks inside card from passing through
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            z: -1
            onPressed: (mouse) => mouse.accepted = true
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Shell.Theme.scaled(14)
            spacing: Shell.Theme.scaled(10)

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: Shell.Theme.scaled(8)

                Text {
                    text: "󰆏"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(18)
                    color: Shell.Theme.accentColor
                }

                Column {
                    Layout.fillWidth: true
                    Text {
                        text: "Magnetic Shelf"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(14)
                        font.bold: true
                        color: Shell.Theme.text
                    }
                    Text {
                        text: shelfRoot.shelfItems.length + " pinned item" + (shelfRoot.shelfItems.length === 1 ? "" : "s")
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(10)
                        color: Shell.Theme.subtext0
                    }
                }

                // Pin from clipboard button
                Rectangle {
                    implicitWidth: pinRow.implicitWidth + Shell.Theme.scaled(14)
                    implicitHeight: Shell.Theme.scaled(28)
                    radius: Shell.Theme.scaled(8)
                    color: pinMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.10)

                    Row {
                        id: pinRow
                        anchors.centerIn: parent
                        spacing: Shell.Theme.scaled(4)
                        Text {
                            text: "󰐃"
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(12)
                            color: Shell.Theme.accentColor
                        }
                        Text {
                            text: "Pin"
                            font.family: Shell.Theme.fontFamily
                            font.pixelSize: Shell.Theme.scaled(11)
                            font.bold: true
                            color: Shell.Theme.text
                        }
                    }

                    MouseArea {
                        id: pinMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: shelfRoot.pinFromClipboard()
                    }
                }

                // Auto-hide toggle button
                Rectangle {
                    width: Shell.Theme.scaled(28)
                    height: Shell.Theme.scaled(28)
                    radius: Shell.Theme.scaled(8)
                    color: shelfRoot.autoHideOnDrop
                        ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.22)
                        : (autoHideMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06))
                    border.width: 1
                    border.color: shelfRoot.autoHideOnDrop ? Shell.Theme.accentColor : Qt.rgba(1, 1, 1, 0.10)

                    Text {
                        anchors.centerIn: parent
                        text: shelfRoot.autoHideOnDrop ? "󰐃" : "󰤱"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(12)
                        color: shelfRoot.autoHideOnDrop ? Shell.Theme.accentColor : Shell.Theme.subtext0
                    }

                    MouseArea {
                        id: autoHideMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            shelfRoot.autoHideOnDrop = !shelfRoot.autoHideOnDrop;
                            shelfRoot.showToast(shelfRoot.autoHideOnDrop ? "Auto-hide on drop" : "Stay open");
                        }
                    }
                }

                // Close button
                Rectangle {
                    width: Shell.Theme.scaled(28)
                    height: Shell.Theme.scaled(28)
                    radius: Shell.Theme.scaled(8)
                    color: closeMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.25) : Qt.rgba(1, 1, 1, 0.06)

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(12)
                        color: Shell.Theme.text
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: shelfRoot.closeShelf()
                    }
                }
            }

            // Dropzone target box
            Rectangle {
                Layout.fillWidth: true
                height: Shell.Theme.scaled(68)
                radius: Shell.Theme.scaled(12)
                color: shelfRoot.dragHovering
                    ? Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.18)
                    : Qt.rgba(1, 1, 1, 0.04)
                border.width: 1.5
                border.color: shelfRoot.dragHovering ? Shell.Theme.accentColor : Qt.rgba(1, 1, 1, 0.14)

                Column {
                    anchors.centerIn: parent
                    spacing: Shell.Theme.scaled(3)
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: shelfRoot.dragHovering ? "󰜷  Release to Pin!" : "󰇚  Drop files, images, or text here"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(12)
                        font.bold: true
                        color: shelfRoot.dragHovering ? Shell.Theme.accentColor : Shell.Theme.text
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Or click 'Pin' above to stash clipboard"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(10)
                        color: Shell.Theme.subtext0
                    }
                }

                DropArea {
                    anchors.fill: parent
                    onEntered: (drag) => {
                        shelfRoot.dragHovering = true;
                        drag.accept();
                    }
                    onExited: shelfRoot.dragHovering = false
                    onDropped: (drop) => shelfRoot.handleDrop(drop)
                }
            }

            // Toast notification bar
            Rectangle {
                Layout.fillWidth: true
                visible: shelfRoot.statusToast.length > 0
                height: Shell.Theme.scaled(26)
                radius: Shell.Theme.scaled(8)
                color: Qt.rgba(Shell.Theme.accentColor.r, Shell.Theme.accentColor.g, Shell.Theme.accentColor.b, 0.22)
                Text {
                    anchors.centerIn: parent
                    text: shelfRoot.statusToast
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(11)
                    color: Shell.Theme.text
                }
            }

            // Items list + Empty State + Full-drawer DropArea
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                DropArea {
                    anchors.fill: parent
                    z: 2
                    onEntered: (drag) => {
                        shelfRoot.dragHovering = true;
                        drag.accept();
                    }
                    onExited: shelfRoot.dragHovering = false
                    onDropped: (drop) => shelfRoot.handleDrop(drop)
                }

                Column {
                    anchors.centerIn: parent
                    spacing: Shell.Theme.scaled(6)
                    visible: shelfRoot.shelfItems.length === 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "󰆏"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(28)
                        color: Qt.rgba(Shell.Theme.subtext0.r, Shell.Theme.subtext0.g, Shell.Theme.subtext0.b, 0.45)
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Shelf is empty"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(12)
                        font.bold: true
                        color: Shell.Theme.subtext0
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Drag files, images, or links here"
                        font.family: Shell.Theme.fontFamily
                        font.pixelSize: Shell.Theme.scaled(10)
                        color: Qt.rgba(Shell.Theme.subtext0.r, Shell.Theme.subtext0.g, Shell.Theme.subtext0.b, 0.7)
                    }
                }

            ListView {
                id: itemsList
                anchors.fill: parent
                clip: true
                spacing: Shell.Theme.scaled(8)
                model: shelfRoot.shelfItems

                delegate: Rectangle {
                    id: itemCard
                    required property var modelData
                    required property int index
                    property url dragPreviewUrl: (modelData && modelData.kind === "image") ? modelData.uri : ""

                    width: itemsList.width
                    height: Shell.Theme.scaled(58)
                    radius: Shell.Theme.scaled(12)
                    color: cardMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.05)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.08)
                    opacity: cardMouse.drag.active ? 0.55 : 1.0

                    Item {
                        id: dragProxy
                        width: 1
                        height: 1
                        Drag.active: cardMouse.drag.active
                        Drag.dragType: Drag.Automatic
                        Drag.proposedAction: Qt.CopyAction
                        Drag.imageSource: itemCard.dragPreviewUrl
                        Drag.hotSpot: Qt.point(48, 48)
                        Drag.mimeData: (itemCard.modelData.kind === "file" || itemCard.modelData.kind === "image")
                            ? ({ "text/uri-list": itemCard.modelData.uri })
                            : ({ "text/plain": itemCard.modelData.value })
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(8)
                        spacing: Shell.Theme.scaled(10)

                        // Thumbnail or icon
                        Rectangle {
                            id: thumbBox
                            width: Shell.Theme.scaled(40)
                            height: Shell.Theme.scaled(40)
                            radius: Shell.Theme.scaled(9)
                            color: itemCard.modelData.kind === "image" ? "transparent" : Qt.rgba(0, 0, 0, 0.25)

                            Image {
                                id: thumbImage
                                anchors.fill: parent
                                source: itemCard.modelData.kind === "image" ? itemCard.modelData.uri : ""
                                sourceSize: Qt.size(Math.max(32, Math.round(thumbBox.width * (Screen.devicePixelRatio || 1))),
                                                    Math.max(32, Math.round(thumbBox.height * (Screen.devicePixelRatio || 1))))
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                visible: false
                            }

                            Rectangle {
                                id: thumbMask
                                anchors.fill: parent
                                radius: thumbBox.radius
                                color: "white"
                                layer.enabled: true
                                antialiasing: true
                                visible: false
                            }

                            MultiEffect {
                                anchors.fill: parent
                                source: thumbImage
                                maskEnabled: true
                                maskSource: thumbMask
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                                visible: itemCard.modelData.kind === "image" && thumbImage.status === Image.Ready
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: itemCard.modelData.kind !== "image"
                                text: shelfRoot.fileGlyph(itemCard.modelData)
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(18)
                                color: Shell.Theme.accentColor
                            }
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: Shell.Theme.scaled(2)

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: itemCard.modelData.title
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(12)
                                font.bold: true
                                color: Shell.Theme.text
                            }

                            Text {
                                width: parent.width
                                elide: Text.ElideMiddle
                                text: itemCard.modelData.value
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(10)
                                color: Shell.Theme.subtext0
                            }
                        }

                        // Copy button
                        Rectangle {
                            width: Shell.Theme.scaled(26)
                            height: Shell.Theme.scaled(26)
                            radius: Shell.Theme.scaled(7)
                            color: copyBtnMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.06)
                            Text {
                                anchors.centerIn: parent
                                text: "󰆏"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(13)
                                color: Shell.Theme.text
                            }
                            MouseArea {
                                id: copyBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: shelfRoot.copyItem(itemCard.modelData)
                            }
                        }

                        // Delete button
                        Rectangle {
                            width: Shell.Theme.scaled(26)
                            height: Shell.Theme.scaled(26)
                            radius: Shell.Theme.scaled(7)
                            color: delBtnMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.25) : Qt.rgba(1, 1, 1, 0.06)
                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                font.family: Shell.Theme.fontFamily
                                font.pixelSize: Shell.Theme.scaled(11)
                                color: Shell.Theme.subtext0
                            }
                            MouseArea {
                                id: delBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: shelfRoot.removeItem(itemCard.index)
                            }
                        }
                    }

                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        z: -1
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        drag.target: dragProxy
                        drag.threshold: 6
                        onPressed: (mouse) => {
                            if (mouse.button === Qt.LeftButton) {
                                thumbBox.grabToImage(function(result) {
                                    if (result && result.url) {
                                        itemCard.dragPreviewUrl = result.url;
                                    }
                                }, Qt.size(96, 96));
                            }
                        }
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.MiddleButton) {
                                shelfRoot.copyItem(itemCard.modelData, true);
                            } else {
                                shelfRoot.openItem(itemCard.modelData);
                            }
                        }
                    }
                }
            }
            }

            // Footer Clear All
            Rectangle {
                Layout.fillWidth: true
                visible: shelfRoot.shelfItems.length > 0
                height: Shell.Theme.scaled(32)
                radius: Shell.Theme.scaled(10)
                color: clearMouse.containsMouse ? Qt.rgba(1, 0.3, 0.3, 0.22) : Qt.rgba(1, 1, 1, 0.06)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.08)

                Text {
                    anchors.centerIn: parent
                    text: "Clear Shelf"
                    font.family: Shell.Theme.fontFamily
                    font.pixelSize: Shell.Theme.scaled(11)
                    font.bold: true
                    color: Shell.Theme.text
                }

                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: shelfRoot.clearAll()
                }
            }
        }
    }
}
