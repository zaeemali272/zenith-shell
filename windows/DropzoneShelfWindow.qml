import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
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
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "zenith-dropzone-shelf"

    anchors {
        top: true
        bottom: true
        right: true
    }

    implicitWidth: Shell.Theme.scaled(360)

    readonly property string storePath: Quickshell.env("HOME") + "/.cache/zenith_dropzone.json"
    property var shelfItems: []
    property bool dragHovering: false
    property string statusToast: ""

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

    function copyItem(item) {
        if (item.kind === "file" || item.kind === "image") {
            copyProc.command = ["sh", "-c", "printf '%s\\n' \"$1\" | wl-copy -t text/uri-list", "sh", item.uri];
        } else {
            copyProc.command = ["wl-copy", item.value];
        }
        copyProc.running = true;
        showToast("Copied to clipboard!");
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

    function openShelf() {
        hideAnim.stop();
        loadProc.running = true;
        visible = true;
        drawerCard.opacity = 0;
        drawerSlide.x = Shell.Theme.scaled(48);
        showAnim.restart();
    }

    function closeShelf() {
        if (!visible) return;
        shown = false;
        dismissed();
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
            }
        }
    }

    Process { id: saveProc }
    Process { id: copyProc }

    Process {
        id: pasteProc
        command: ["wl-paste", "--no-newline"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    shelfRoot.addTextItem(text);
                } else {
                    shelfRoot.showToast("Clipboard is empty");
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
            duration: 160
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: drawerSlide
            property: "x"
            to: 0
            duration: 210
            easing.type: Easing.OutQuint
        }
    }

    SequentialAnimation {
        id: hideAnim
        ParallelAnimation {
            NumberAnimation {
                target: drawerCard
                property: "opacity"
                to: 0.0
                duration: 120
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: drawerSlide
                property: "x"
                to: Shell.Theme.scaled(48)
                duration: 120
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                if (!shelfRoot.shown) {
                    shelfRoot.visible = false;
                }
            }
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: shelfRoot.visible
        onActivated: shelfRoot.closeShelf()
    }

    Rectangle {
        id: drawerCard
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.topMargin: Shell.Theme.scaled(16)
        anchors.bottomMargin: Shell.Theme.scaled(16)
        anchors.rightMargin: Shell.Theme.scaled(14)
        width: Shell.Theme.scaled(330)
        radius: Shell.Theme.scaled(18)
        color: Shell.Theme.glassBackground
        border.width: shelfRoot.dragHovering ? 2 : 1
        border.color: shelfRoot.dragHovering ? Shell.Theme.accentColor : Qt.rgba(1, 1, 1, 0.14)
        antialiasing: true
        opacity: 0

        transform: Translate {
            id: drawerSlide
            x: 0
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
                    onDropped: (drop) => {
                        shelfRoot.dragHovering = false;
                        if (drop.hasUrls && drop.urls.length > 0) {
                            for (let i = 0; i < drop.urls.length; i++) {
                                shelfRoot.addUrlItem(drop.urls[i]);
                            }
                        } else if (drop.hasText && drop.text) {
                            shelfRoot.addTextItem(drop.text);
                        }
                        drop.accept();
                    }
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

            // Items list
            ListView {
                id: itemsList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Shell.Theme.scaled(8)
                model: shelfRoot.shelfItems

                delegate: Rectangle {
                    id: itemCard
                    required property var modelData
                    required property int index

                    width: itemsList.width
                    height: Shell.Theme.scaled(58)
                    radius: Shell.Theme.scaled(12)
                    color: cardMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.05)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.08)

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Shell.Theme.scaled(8)
                        spacing: Shell.Theme.scaled(10)

                        // Thumbnail or icon
                        Rectangle {
                            width: Shell.Theme.scaled(40)
                            height: Shell.Theme.scaled(40)
                            radius: Shell.Theme.scaled(9)
                            color: Qt.rgba(0, 0, 0, 0.25)
                            clip: true

                            Image {
                                anchors.fill: parent
                                visible: itemCard.modelData.kind === "image"
                                source: itemCard.modelData.kind === "image" ? itemCard.modelData.uri : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: itemCard.modelData.kind !== "image"
                                text: itemCard.modelData.kind === "file" ? "󰈔" : (itemCard.modelData.kind === "link" ? "󰌷" : "󰅌")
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
                        cursorShape: Qt.PointingHandCursor
                        onClicked: shelfRoot.openItem(itemCard.modelData)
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
