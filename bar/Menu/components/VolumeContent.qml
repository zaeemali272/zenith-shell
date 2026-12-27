import "../.."
import "../../../"
import "../../../services"
import "../../../windows/components"
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: root
    spacing: Theme.scaled(14)
    Layout.fillWidth: true
    implicitHeight: mainControlsGrid.implicitHeight + (appsCol.visible ? (appsCol.implicitHeight + root.spacing) : 0)

    opacity: 0
    scale: 0.98
    onVisibleChanged: {
        if (visible) {
            VolumeService.update();
        } else {
            outputCard.closeDropdown();
            inputCard.closeDropdown();
        }
    }
    Component.onCompleted: {
        VolumeService.update();
        entryAnim.start();
    }

    ParallelAnimation {
        id: entryAnim
        NumberAnimation { target: root; property: "opacity"; to: 1; duration: Theme.animNormal; easing.type: Theme.animEasing }
        NumberAnimation { target: root; property: "scale"; to: 1; duration: Theme.animNormal; easing.type: Theme.elasticEasing }
    }

    // Modern M3 Pill Slider
    component M3VolumeBar: Item {
        id: barRoot
        property int value: 0
        property bool muted: false
        property color fillColor: Theme.accentColor
        signal changed(int newValue)

        Layout.fillWidth: true
        height: Theme.scaled(28)

        Rectangle {
            anchors.fill: parent
            radius: Theme.scaled(10)
            color: Qt.rgba(1, 1, 1, 0.06)
            border.color: barMouse.containsMouse || barMouse.pressed ? Qt.rgba(barRoot.fillColor.r, barRoot.fillColor.g, barRoot.fillColor.b, 0.45) : Theme.glassBorder
            border.width: 1
            clip: true

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(0, Math.min(parent.width, parent.width * (Math.min(100, Math.max(0, barRoot.value)) / 100.0)))
                radius: parent.radius
                color: barRoot.muted
                    ? Qt.rgba(Theme.subtext0.r, Theme.subtext0.g, Theme.subtext0.b, 0.35)
                    : Qt.rgba(barRoot.fillColor.r, barRoot.fillColor.g, barRoot.fillColor.b, barMouse.containsMouse || barMouse.pressed ? 0.92 : 0.78)
                Behavior on width {
                    enabled: !barMouse.pressed
                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }
            }

            // Thumb indicator notch at fill edge
            Rectangle {
                visible: barRoot.value > 3 && !barRoot.muted
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(Theme.scaled(4), Math.min(parent.width - Theme.scaled(8), parent.width * (Math.min(100, Math.max(0, barRoot.value)) / 100.0) - Theme.scaled(7)))
                width: Theme.scaled(3)
                height: Theme.scaled(14)
                radius: 999
                color: Colors.on_primary
                opacity: 0.9
            }
        }

        MouseArea {
            id: barMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            function updateFromX(mx) {
                let pct = Math.round(Math.max(0, Math.min(1, mx / Math.max(1, width))) * 100);
                barRoot.changed(pct);
            }
            onPressed: (mouse) => updateFromX(mouse.x)
            onPositionChanged: (mouse) => { if (pressed) updateFromX(mouse.x); }
            onWheel: (wheel) => {
                let step = wheel.angleDelta.y > 0 ? 5 : -5;
                barRoot.changed(Math.max(0, Math.min(100, barRoot.value + step)));
                wheel.accepted = true;
            }
        }
    }

    // Reusable Output / Input Device Card
    component AudioDeviceCard: Rectangle {
        id: devCard
        property string title: ""
        property string activeIcon: "󰕾"
        property string mutedIcon: "󰝟"
        property string deviceGlyph: "󰓃"
        property string emptyLabel: "Select Device"
        property int volume: 0
        property bool muted: false
        property var devicesModel: []
        signal toggleMute()
        signal setVolume(int val)

        readonly property int targetHeight: Theme.scaled(154)
        readonly property bool dropdownOpen: devPopup.visible
        function closeDropdown() { devPopup.close(); }

        Layout.fillWidth: true
        implicitHeight: targetHeight
        Layout.preferredHeight: targetHeight
        height: targetHeight
        color: Theme.cardBackground
        radius: Theme.scaled(16)
        border.color: dropdownOpen ? Theme.accentColor : Theme.glassBorder
        border.width: 1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.scaled(14)
            spacing: Theme.scaled(10)

            // Header row: icon badge, title, % badge, mute pill
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(10)

                Item {
                    width: Theme.scaled(24)
                    height: Theme.scaled(24)

                    Text {
                        anchors.centerIn: parent
                        text: devCard.muted ? devCard.mutedIcon : devCard.activeIcon
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(18)
                        color: devCard.muted ? Theme.powerRed : Theme.accentColor
                    }
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: devCard.title
                        color: Theme.text
                        font.pixelSize: Theme.scaled(13)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: devCard.muted ? "Muted" : (devCard.volume + "%")
                        color: devCard.muted ? Theme.powerRed : Theme.accentColor
                        font.pixelSize: Theme.scaled(11)
                        font.weight: Font.DemiBold
                    }
                }

                // Mute Pill
                Rectangle {
                    width: Theme.scaled(38)
                    height: Theme.scaled(30)
                    radius: 999
                    color: devCard.muted
                        ? Qt.rgba(Theme.powerRed.r, Theme.powerRed.g, Theme.powerRed.b, 0.22)
                        : (cardMuteM.containsMouse ? Theme.cardBackgroundHover : Qt.rgba(1, 1, 1, 0.06))
                    border.color: devCard.muted ? Theme.powerRed : Theme.glassBorder
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: devCard.muted ? devCard.mutedIcon : devCard.activeIcon
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(15)
                        color: devCard.muted ? Theme.powerRed : Theme.text
                    }

                    MouseArea {
                        id: cardMuteM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: devCard.toggleMute()
                    }
                }
            }

            // Modern M3 Volume Bar
            M3VolumeBar {
                value: devCard.volume
                muted: devCard.muted
                fillColor: Theme.accentColor
                onChanged: (v) => devCard.setVolume(v)
            }

            // Device Selector Pill
            Rectangle {
                id: devSelectorPill
                Layout.fillWidth: true
                height: Theme.scaled(34)
                radius: Theme.scaled(10)
                color: devDropM.containsMouse || devCard.dropdownOpen ? Theme.cardBackgroundHover : Qt.rgba(1, 1, 1, 0.04)
                border.color: devCard.dropdownOpen ? Theme.accentColor : Theme.glassBorder
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.scaled(10)
                    anchors.rightMargin: Theme.scaled(10)
                    spacing: Theme.scaled(8)

                    Text {
                        text: devCard.deviceGlyph
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(14)
                        color: Theme.accentColor
                    }

                    Text {
                        Layout.fillWidth: true
                        text: {
                            for (let s of devCard.devicesModel) {
                                if (s.isDefault) return s.name;
                            }
                            return devCard.devicesModel.length > 0 ? devCard.devicesModel[0].name : devCard.emptyLabel;
                        }
                        color: Theme.text
                        font.pixelSize: Theme.scaled(11)
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Text {
                        text: devCard.dropdownOpen ? "󰅃" : "󰅀"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(14)
                        color: Theme.subtext0
                    }
                }

                MouseArea {
                    id: devDropM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (devPopup.visible) {
                            devPopup.close();
                        } else {
                            VolumeService.update();
                            devPopup.open();
                        }
                    }
                }

                // Floating Device Selector Popup
                Popup {
                    id: devPopup
                    x: 0
                    y: devSelectorPill.height + Theme.scaled(6)
                    width: devSelectorPill.width
                    height: Math.min(Theme.scaled(180), Math.max(Theme.scaled(48), devCard.devicesModel.length * Theme.scaled(36) + Theme.scaled(12)))
                    padding: Theme.scaled(6)
                    modal: false
                    dim: false
                    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

                    background: Rectangle {
                        radius: Theme.scaled(12)
                        color: Theme.settingsBackground
                        border.color: Theme.accentColor
                        border.width: 1
                    }

                    contentItem: ListView {
                        id: devList
                        FastWheel {}
                        clip: true
                        model: devCard.devicesModel
                        spacing: Theme.scaled(4)

                        ScrollBar.vertical: ScrollBar {
                            parent: devList
                            anchors.top: devList.top
                            anchors.bottom: devList.bottom
                            anchors.right: devList.right
                            anchors.rightMargin: 1
                            policy: ScrollBar.AsNeeded
                            width: 3
                            contentItem: Rectangle { radius: 999; color: Theme.accentColor; opacity: 0.6 }
                        }

                        delegate: Rectangle {
                            width: ListView.view.width
                            height: Theme.scaled(32)
                            radius: Theme.scaled(9)
                            color: modelData.isDefault
                                ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.20)
                                : (devItemM.containsMouse ? Theme.cardBackgroundHover : "transparent")
                            border.color: modelData.isDefault ? Theme.accentColor : "transparent"
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.scaled(8)
                                anchors.rightMargin: Theme.scaled(8)
                                spacing: Theme.scaled(8)

                                Text {
                                    text: modelData.isDefault ? "󰄬" : devCard.deviceGlyph
                                    font.family: Theme.iconFont
                                    font.pixelSize: Theme.scaled(13)
                                    color: modelData.isDefault ? Theme.accentColor : Theme.subtext0
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: modelData.isDefault ? Theme.accentColor : Theme.text
                                    font.pixelSize: Theme.scaled(10.5)
                                    font.weight: modelData.isDefault ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: devItemM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    VolumeService.setDefaultDevice(modelData.id);
                                    devPopup.close();
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Main Controls Grid (Output & Input Cards)
    GridLayout {
        id: mainControlsGrid
        columns: (Theme.isSmallScreen && Theme.isPortrait) ? 1 : 2
        Layout.fillWidth: true
        columnSpacing: Theme.scaled(12)
        rowSpacing: Theme.scaled(12)
        implicitHeight: ((Theme.isSmallScreen && Theme.isPortrait)
            ? (outputCard.targetHeight + inputCard.targetHeight + rowSpacing)
            : Math.max(outputCard.targetHeight, inputCard.targetHeight))

        AudioDeviceCard {
            id: outputCard
            title: "Output"
            activeIcon: VolumeService.btActive ? "󰓃" : "󰕾"
            mutedIcon: "󰝟"
            deviceGlyph: VolumeService.btActive ? "󰂯" : "󰓃"
            emptyLabel: "Select Output"
            volume: VolumeService.outputVolume
            muted: VolumeService.muted
            devicesModel: VolumeService.sinks
            onToggleMute: VolumeService.toggleMute()
            onSetVolume: (v) => VolumeService.setOutputVolume(v)
        }

        AudioDeviceCard {
            id: inputCard
            title: "Microphone"
            activeIcon: "󰍬"
            mutedIcon: "󰍭"
            deviceGlyph: "󰍬"
            emptyLabel: "Select Input"
            volume: VolumeService.micVolume
            muted: VolumeService.micMuted
            devicesModel: VolumeService.sources
            onToggleMute: VolumeService.toggleMicMute()
            onSetVolume: (v) => VolumeService.setMicVolume(v)
        }
    }

    // Application Streams Volume Mixer
    ColumnLayout {
        id: appsCol
        Layout.fillWidth: true
        spacing: Theme.scaled(10)
        visible: VolumeService.appsModel.count > 0

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(8)

            Text {
                text: "App Mixer"
                color: Theme.text
                font.pixelSize: Theme.scaled(12.5)
                font.weight: Font.DemiBold
            }

            Rectangle {
                implicitWidth: streamCountLbl.implicitWidth + Theme.scaled(12)
                implicitHeight: Theme.scaled(18)
                radius: 999
                color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.16)
                Text {
                    id: streamCountLbl
                    anchors.centerIn: parent
                    text: VolumeService.appsModel.count
                    font.pixelSize: Theme.scaled(10)
                    font.weight: Font.DemiBold
                    color: Theme.accentColor
                }
            }
        }

        GridLayout {
            columns: (Theme.isSmallScreen && Theme.isPortrait) ? 1 : 2
            Layout.fillWidth: true
            columnSpacing: Theme.scaled(12)
            rowSpacing: Theme.scaled(10)

            Repeater {
                model: VolumeService.appsModel
                delegate: Rectangle {
                    Layout.fillWidth: true
                    height: Theme.scaled(76)
                    color: Theme.cardBackground
                    radius: Theme.scaled(14)
                    border.color: Theme.glassBorder
                    border.width: 1

                    required property string name
                    required property int volume
                    required property int appId
                    required property string icon

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.scaled(10)
                        spacing: Theme.scaled(8)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.scaled(8)

                            IconImage {
                                width: Theme.scaled(20)
                                height: Theme.scaled(20)
                                appName: name
                                iconName: icon
                            }

                            Text {
                                Layout.fillWidth: true
                                text: name || "App"
                                color: Theme.text
                                font.pixelSize: Theme.scaled(11.5)
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                text: volume + "%"
                                color: Theme.accentColor
                                font.pixelSize: Theme.scaled(11)
                                font.weight: Font.DemiBold
                            }
                        }

                        M3VolumeBar {
                            value: volume
                            fillColor: Theme.accentColor
                            Layout.preferredHeight: Theme.scaled(22)
                            onChanged: (v) => {
                                setAppVol.command = ["sh", "-c", "wpctl set-volume " + appId + " " + (v / 100).toFixed(2) + " 2>/dev/null"];
                                setAppVol.running = false;
                                setAppVol.running = true;
                            }
                        }
                    }
                    Process { id: setAppVol }
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}
