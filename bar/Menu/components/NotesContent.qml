// bar/Menu/components/NotesContent.qml
// Persistent Quick Notes / Scratchpad inside the Focus tab of Control Center.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../services"
import "../../../Settings"

Item {
    id: root

    readonly property string notesPath: PathSettings.stateDir + "/quick_notes.txt"
    property bool _loaded: false
    property bool copied: false

    function saveNow() {
        if (!_loaded) return;
        saveProc.running = false;
        saveProc.command = [
            "sh", "-c",
            "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"",
            "_", root.notesPath, notesArea.text
        ];
        saveProc.running = true;
    }

    FileView {
        id: notesFile
        path: root.notesPath
        printErrors: false
        onLoaded: {
            notesArea.text = text() || "";
            root._loaded = true;
        }
        onLoadFailed: {
            root._loaded = true;
        }
    }

    Process { id: saveProc }
    Process { id: copyProc }

    Timer {
        id: saveDebounce
        interval: 450
        repeat: false
        onTriggered: root.saveNow()
    }

    Timer {
        id: copyResetTimer
        interval: 1800
        repeat: false
        onTriggered: root.copied = false
    }

    Component.onDestruction: root.saveNow()

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.scaled(10)

        // Header Bar
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(8)

            Text {
                text: "󱞁"
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(15)
                color: Colors.primary
            }

            Text {
                text: "Quick Notes"
                color: Theme.text
                font.pixelSize: Theme.scaled(13)
                font.weight: Font.Bold
            }

            Rectangle {
                implicitWidth: countLbl.implicitWidth + Theme.scaled(12)
                implicitHeight: Theme.scaled(20)
                radius: 999
                color: Theme.cardBackground
                border.color: Theme.glassBorder
                border.width: 1

                Text {
                    id: countLbl
                    anchors.centerIn: parent
                    text: notesArea.text.length + " chars"
                    color: Theme.subtext0
                    font.family: "JetBrains Mono"
                    font.pixelSize: Theme.scaled(9)
                }
            }

            Item { Layout.fillWidth: true }

            // Copy All
            Rectangle {
                implicitWidth: copyRow.implicitWidth + Theme.scaled(14)
                implicitHeight: Theme.scaled(26)
                radius: 999
                color: copyMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground
                border.color: root.copied ? Theme.powerGreen : Theme.glassBorder
                border.width: 1

                Row {
                    id: copyRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.copied ? "󰄬" : "󰆏"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(12)
                        color: root.copied ? Theme.powerGreen : Theme.text
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.copied ? "Copied" : "Copy"
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        color: root.copied ? Theme.powerGreen : Theme.text
                    }
                }

                MouseArea {
                    id: copyMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (notesArea.text !== "") {
                            copyProc.running = false;
                            copyProc.command = ["wl-copy", "--", notesArea.text];
                            copyProc.running = true;
                            root.copied = true;
                            copyResetTimer.restart();
                        }
                    }
                }
            }

            // Clear
            Rectangle {
                implicitWidth: clearRow.implicitWidth + Theme.scaled(14)
                implicitHeight: Theme.scaled(26)
                radius: 999
                color: clearMouse.containsMouse ? Qt.rgba(Theme.powerRed.r, Theme.powerRed.g, Theme.powerRed.b, 0.22) : Theme.cardBackground
                border.color: clearMouse.containsMouse ? Theme.powerRed : Theme.glassBorder
                border.width: 1

                Row {
                    id: clearRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰆴"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(12)
                        color: clearMouse.containsMouse ? Theme.powerRed : Theme.subtext0
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Clear"
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        color: clearMouse.containsMouse ? Theme.powerRed : Theme.subtext0
                    }
                }

                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        notesArea.text = "";
                        root.saveNow();
                    }
                }
            }
        }

        // Notes Editor Card
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.scaled(14)
            color: Theme.cardBackground
            border.color: notesArea.activeFocus ? Theme.accentColor : Theme.glassBorder
            border.width: 1
            clip: true

            Flickable {
                id: notesFlick
                anchors.fill: parent
                anchors.margins: Theme.scaled(10)
                contentWidth: width
                contentHeight: Math.max(height, notesArea.implicitHeight)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                FastWheel {}

                TextArea {
                    id: notesArea
                    width: notesFlick.width
                    height: Math.max(notesFlick.height, implicitHeight)
                    wrapMode: TextEdit.Wrap
                    color: Theme.text
                    selectionColor: Qt.rgba(Colors.primary.r, Colors.primary.g, Colors.primary.b, 0.35)
                    selectedTextColor: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.scaled(12.5)
                    background: Item {}
                    placeholderText: "Type quick notes, commands, links, or reminders here… (auto-saved)"
                    placeholderTextColor: Theme.subtext0
                    onTextChanged: {
                        if (root._loaded) saveDebounce.restart();
                    }
                }
            }
        }
    }
}
