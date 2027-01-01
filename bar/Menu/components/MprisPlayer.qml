import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import "../../../components"
import "../../../services"
import "../../../"

Rectangle {
    id: mprisPlayer
    color: Theme.cardBackground
    radius: Theme.bubbleRadiusMedium
    border.color: Theme.glassBorder
    border.width: 1
    antialiasing: true
    Layout.fillWidth: true
    implicitHeight: Theme.scaled(110)

    // --- State & Logic ---
    property bool active: false
    property bool showVolumeControl: true
    readonly property var player: MediaPlayerService.trackedPlayer
    
    // Bindings to unified service state
    readonly property real currentPos: MediaPlayerService.currentPos
    readonly property bool isActuallyPlaying: MediaPlayerService.isActuallyPlaying

    property bool switcherHovered: false
    readonly property bool isPlayerHovered: bgHover.hovered || posSlider.hovered || posSlider.pressed || prevBtn.hovered || prevBtn.pressed || playBtn.hovered || playBtn.pressed || nextBtn.hovered || nextBtn.pressed || switcherHovered

    HoverHandler {
        id: bgHover
    }

    function formatTime(s) {
        if (s < 0 || isNaN(s)) return "0:00";
        let total = Math.floor(s);
        let hrs = Math.floor(total / 3600);
        let mins = Math.floor((total % 3600) / 60);
        let secs = total % 60;
        let mm = (hrs > 0 && mins < 10) ? ("0" + mins) : ("" + mins);
        let ss = (secs < 10 ? "0" : "") + secs;
        return hrs > 0 ? (hrs + ":" + mm + ":" + ss) : (mm + ":" + ss);
    }

    // --- UI Layout ---
    RowLayout {
        anchors.centerIn: parent
        width: parent.width - Theme.scaled(24)
        spacing: Theme.scaled(15)

        Rectangle {
            id: artBox
            width: Theme.isSmallScreen ? Theme.scaled(76) : Theme.scaled(90)
            height: width
            radius: Theme.scaled(14)
            color: Qt.rgba(255, 255, 255, 0.04)
            antialiasing: true
            Layout.alignment: Qt.AlignVCenter

            // 1. Raw artwork image (hidden: MultiEffect renders it masked)
            Image {
                id: artImage
                anchors.fill: parent
                source: player ? String(player.trackArtUrl || "") : ""
                sourceSize: Qt.size(Math.max(32, Math.round(artBox.width * (Screen.devicePixelRatio || 1))),
                                    Math.max(32, Math.round(artBox.height * (Screen.devicePixelRatio || 1))))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
            }

            // 2. Rounded mask (hidden: MultiEffect reads its alpha texture)
            Rectangle {
                id: artMask
                anchors.fill: parent
                radius: artBox.radius
                color: "white"
                layer.enabled: true
                antialiasing: true
                visible: false
            }

            // 3. MultiEffect renders the true rounded masked artwork
            MultiEffect {
                anchors.fill: parent
                source: artImage
                maskEnabled: true
                maskSource: artMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                opacity: (player && player.trackArtUrl && artImage.status === Image.Ready) ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }
                visible: opacity > 0
            }

            Text { 
                anchors.centerIn: parent
                text: "󰎆"
                font.family: Theme.iconFont
                color: Theme.subtext0
                font.pixelSize: Theme.isSmallScreen ? Theme.scaled(26) : Theme.scaled(34)
                visible: !player || !player.trackArtUrl || artImage.status !== Image.Ready
            }

            Rectangle {
                anchors.fill: parent
                radius: artBox.radius
                color: "transparent"
                border.color: Theme.glassBorder
                border.width: 1
                antialiasing: true
                z: 2
            }
        }

        ColumnLayout {
            Layout.fillWidth: true; spacing: Theme.scaled(2)
            Layout.alignment: Qt.AlignVCenter
            
            Label {
                text: player ? MediaPlayerService.formatMediaTitle(String(player.trackTitle || "Media"), player.identity) : "Idle"
                color: Theme.text; font.weight: Font.DemiBold; font.pixelSize: Theme.scaled(13); elide: Text.ElideRight; maximumLineCount: 1; clip: true; Layout.fillWidth: true
            }

            ColumnLayout {
                Layout.fillWidth: true; spacing: 0
                Item {
                    id: posSliderWrap
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.scaled(18)
                    readonly property real ratio: (player && player.length > 0) ? Math.max(0, Math.min(1, mprisPlayer.currentPos / player.length)) : 0

                    SquigglyLine {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Theme.scaled(4)
                        anchors.rightMargin: Theme.scaled(4)
                        height: Theme.scaled(14)
                        progress: posSliderWrap.ratio
                        active: mprisPlayer.visible && mprisPlayer.isActuallyPlaying
                        activeColor: Theme.accentColor
                        trackColor: Qt.rgba(255, 255, 255, 0.14)
                        strokeWidth: Theme.scaled(2.4)
                        trackWidth: Theme.scaled(2.0)
                        waveAmplitude: Theme.scaled(1.4)
                        waveFrequency: 0.24
                    }

                    Rectangle {
                        x: Theme.scaled(4) + posSliderWrap.ratio * Math.max(0, parent.width - Theme.scaled(8) - width)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.scaled(10); height: Theme.scaled(10); radius: Theme.scaled(5); color: Theme.accentColor
                        visible: posSlider.containsMouse || posSlider.pressed
                    }

                    MouseArea {
                        id: posSlider
                        readonly property bool hovered: containsMouse
                        anchors.fill: parent
                        enabled: !mprisVolWrap.volOpen && !!(player && player.canSeek && player.length > 0)
                        hoverEnabled: true
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        function seekToX(mx) {
                            if (!player || !player.canSeek || player.length <= 0) return;
                            let pad = Theme.scaled(4);
                            let usable = Math.max(1, width - pad * 2);
                            let r = Math.max(0, Math.min(1, (mx - pad) / usable));
                            let target = r * player.length;
                            let cur = Number(player.position !== undefined ? player.position : mprisPlayer.currentPos) || 0;
                            if (player.seek) player.seek(target - cur);
                            else player.position = target;
                        }
                        onPressed: (mouse) => seekToX(mouse.x)
                        onPositionChanged: (mouse) => { if (pressed) seekToX(mouse.x); }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: mprisPlayer.formatTime(mprisPlayer.currentPos); color: Theme.subtext1; font.pixelSize: Theme.scaled(9) }
                    Item { Layout.fillWidth: true }
                    Label { text: mprisPlayer.formatTime(player ? player.length : 0); color: Theme.subtext1; font.pixelSize: Theme.scaled(9) }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                RowLayout {
                    spacing: Theme.scaled(4)
                    Button {
                        id: seekBackBtn
                        visible: !mprisVolWrap.volOpen
                        flat: true
                        implicitWidth: Theme.scaled(30)
                        implicitHeight: Theme.scaled(30)
                        hoverEnabled: true
                        enabled: !!(player && player.canSeek && player.length > 0)
                        opacity: enabled ? 1.0 : 0.4
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        onClicked: {
                            if (!player || !player.canSeek || player.length <= 0) return;
                            if (player.seek) player.seek(-10);
                            else player.position = Math.max(0, Number(player.position || 0) - 10);
                        }
                        background: Rectangle {
                            radius: height / 2
                            color: seekBackBtn.pressed ? Theme.accentColor : (seekBackBtn.hovered ? Theme.cardBackgroundHover : "transparent")
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        contentItem: Text {
                            text: "󰒫"
                            font.family: Theme.iconFont
                            color: seekBackBtn.hovered ? Theme.accentColor : Theme.text
                            font.pixelSize: Theme.scaled(16)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                    Button { 
                        id: prevBtn
                        flat: true
                        implicitWidth: Theme.scaled(34)
                        implicitHeight: Theme.scaled(34)
                        hoverEnabled: true
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        scale: pressed ? 0.90 : 1.0
                        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                        onClicked: { if(player) player.previous() }
                        background: Rectangle {
                            radius: height / 2
                            color: prevBtn.pressed 
                                ? Theme.accentColor
                                : (prevBtn.hovered ? Theme.cardBackgroundHover : "transparent")
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        contentItem: Text { 
                            text: "󰒮"
                            font.family: Theme.iconFont
                            color: prevBtn.hovered ? Theme.subtext1 : Theme.text
                            font.pixelSize: Theme.scaled(20)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter 
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        } 
                    }
                    Button { 
                        id: playBtn
                        flat: true
                        implicitWidth: Theme.scaled(42)
                        implicitHeight: Theme.scaled(42)
                        hoverEnabled: true
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        scale: pressed ? 0.90 : 1.0
                        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                        onClicked: { 
                            if(player) {
                                if (player.playPause) player.playPause();
                                else if (mprisPlayer.isActuallyPlaying) player.pause();
                                else player.play();
                            }
                        }
                        background: Rectangle {
                            radius: height / 2
                            color: playBtn.pressed 
                                ? Qt.darker(Theme.accentColor, 1.25)
                                : (playBtn.hovered ? Theme.accentColor : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.20))
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        contentItem: Text { 
                            text: mprisPlayer.isActuallyPlaying ? "󰏤" : "󰐊"
                            font.family: Theme.iconFont
                            color: (playBtn.hovered || playBtn.pressed) ? Colors.on_primary : Theme.accentColor
                            opacity: playBtn.hovered ? 0.80 : 1.0
                            font.pixelSize: Theme.scaled(22)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter 
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                        } 
                    }
                    Button { 
                        id: nextBtn
                        flat: true
                        implicitWidth: Theme.scaled(34)
                        implicitHeight: Theme.scaled(34)
                        hoverEnabled: true
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        scale: pressed ? 0.90 : 1.0
                        Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                        onClicked: { if(player) player.next() }
                        background: Rectangle {
                            radius: height / 2
                            color: nextBtn.pressed 
                                ? Theme.accentColor
                                : (nextBtn.hovered ? Theme.cardBackgroundHover : "transparent")
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        contentItem: Text { 
                            text: "󰒭"
                            font.family: Theme.iconFont
                            color: nextBtn.hovered ? Theme.subtext1 : Theme.text
                            font.pixelSize: Theme.scaled(20)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter 
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        } 
                    }
                    Button {
                        id: seekFwdBtn
                        visible: !mprisVolWrap.volOpen
                        flat: true
                        implicitWidth: Theme.scaled(30)
                        implicitHeight: Theme.scaled(30)
                        hoverEnabled: true
                        enabled: !!(player && player.canSeek && player.length > 0)
                        opacity: enabled ? 1.0 : 0.4
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        onClicked: {
                            if (!player || !player.canSeek || player.length <= 0) return;
                            if (player.seek) player.seek(10);
                            else player.position = Math.min(player.length, Number(player.position || 0) + 10);
                        }
                        background: Rectangle {
                            radius: height / 2
                            color: seekFwdBtn.pressed ? Theme.accentColor : (seekFwdBtn.hovered ? Theme.cardBackgroundHover : "transparent")
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                        }
                        contentItem: Text {
                            text: "󰒬"
                            font.family: Theme.iconFont
                            color: seekFwdBtn.hovered ? Theme.accentColor : Theme.text
                            font.pixelSize: Theme.scaled(16)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                    RowLayout {
                        id: mprisVolWrap
                        visible: mprisPlayer.showVolumeControl
                        spacing: volOpen ? Theme.scaled(6) : 0
                        property real savedVol: 1.0
                        readonly property bool canVol: player !== null && player.volume !== undefined
                        readonly property real playerVol: canVol ? Math.max(0, Math.min(1, Number(player.volume))) : 1.0
                        readonly property bool playerMuted: canVol && playerVol <= 0.01
                        readonly property bool isHoveringAny: canVol && (mprisVolM.containsMouse || mprisVolDragM.containsMouse || mprisVolDragM.pressed)
                        property bool volOpen: false
                        onIsHoveringAnyChanged: {
                            if (isHoveringAny) {
                                mprisVolCloseTimer.stop();
                                volOpen = true;
                            } else {
                                mprisVolCloseTimer.restart();
                            }
                        }
                        Timer {
                            id: mprisVolCloseTimer
                            interval: 260
                            onTriggered: if (!mprisVolWrap.isHoveringAny) mprisVolWrap.volOpen = false
                        }

                        Rectangle {
                            implicitWidth: Theme.scaled(30)
                            implicitHeight: Theme.scaled(30)
                            radius: width / 2
                            opacity: mprisVolWrap.canVol ? 1.0 : 0.4
                            color: mprisVolWrap.volOpen ? Theme.cardBackgroundHover : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: mprisVolWrap.playerMuted ? "󰖁" : (mprisVolWrap.playerVol < 0.5 ? "󰖀" : "󰕾")
                                font.family: Theme.iconFont
                                color: mprisVolWrap.playerMuted ? Theme.subtext0 : (mprisVolWrap.volOpen ? Theme.accentColor : Theme.text)
                                font.pixelSize: Theme.scaled(16)
                            }
                            MouseArea {
                                id: mprisVolM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: mprisVolWrap.canVol ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (!mprisVolWrap.canVol) return;
                                    if (player.volume > 0.01) {
                                        mprisVolWrap.savedVol = player.volume;
                                        player.volume = 0;
                                    } else {
                                        player.volume = mprisVolWrap.savedVol > 0.05 ? mprisVolWrap.savedVol : 1.0;
                                    }
                                }
                            }
                        }

                        // Inline Horizontal Slider
                        Rectangle {
                            visible: implicitWidth > 1
                            implicitWidth: mprisVolWrap.volOpen ? Theme.scaled(78) : 0
                            implicitHeight: Theme.scaled(24)
                            radius: height / 2
                            clip: true
                            color: Qt.rgba(255, 255, 255, 0.10)
                            border.color: Theme.glassBorder
                            border.width: 1
                            Behavior on implicitWidth { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.max(Theme.scaled(8), parent.width * mprisVolWrap.playerVol)
                                radius: parent.radius
                                color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.55)
                            }

                            MouseArea {
                                id: mprisVolDragM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                function applyX(mx) {
                                    if (!mprisVolWrap.canVol) return;
                                    let ratio = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                                    player.volume = ratio;
                                }
                                onPressed: (mouse) => applyX(mouse.x)
                                onPositionChanged: (mouse) => { if (pressed) applyX(mouse.x); }
                            }
                        }
                    }
                }
                
                Item { Layout.fillWidth: true }
                
                RowLayout {
                    spacing: Theme.scaled(8)
                    Repeater {
                        model: Mpris.players.values
                        delegate: MouseArea {
                            id: switchDelegate
                            width: Theme.scaled(22); height: Theme.scaled(22)
                            Layout.preferredWidth: Theme.scaled(22)
                            Layout.preferredHeight: Theme.scaled(22)
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            scale: pressed ? 0.90 : 1.0
                            Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                            onContainsMouseChanged: mprisPlayer.switcherHovered = containsMouse
                            onClicked: MediaPlayerService.updateTrackedPlayer(modelData)
                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: switchDelegate.pressed
                                    ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.35)
                                    : (switchDelegate.containsMouse ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.18) : "transparent")
                                border.color: switchDelegate.containsMouse ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.40) : "transparent"
                                border.width: 1
                                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                            }
                            Text {
                                anchors.centerIn: parent
                                font.pixelSize: Theme.scaled(13)
                                color: (mprisPlayer.player === modelData) ? Theme.accentColor : ((modelData && modelData.playbackState === MprisPlaybackState.Playing) ? Theme.green : Theme.subtext0)
                                opacity: switchDelegate.containsMouse ? 0.70 : 1.0
                                Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                                text: {
                                    let id = ((modelData && modelData.identity) || "").toLowerCase();
                                    if (id.includes("firefox")) return "󰈹";
                                    if (id.includes("chrom") || id.includes("zen")) return "󰊯";
                                    if (id.includes("spotify")) return "󰓇";
                                    if (id.includes("vlc")) return "󰕼";
                                    return "󰝚";
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
