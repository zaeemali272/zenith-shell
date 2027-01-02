import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Notifications
import "../../../services"
import "../../../windows" as Win
import "../../../"

Rectangle {
    id: root

    property var notification: null
    property bool enableAutoDismiss: true
    property bool animateHeight: true
    property int itemIndex: 0
    property bool animateOut: true

    // Stability: Debounced hovered state
    property bool realHovered: false
    property bool isReplying: false

    readonly property var normalizedActions: {
        const out = [];
        if (!notification || !notification.actions) return out;
        const raw = notification.actions;
        const count = raw.count !== undefined ? raw.count : (raw.length || 0);
        for (let i = 0; i < count; i++) {
            const a = typeof raw.get === "function" ? raw.get(i) : raw[i];
            if (!a) continue;
            const id = String(a.identifier || "");
            const txt = String(a.text || "").trim();
            if (!id || id === "default") continue;
            if (Boolean(notification.hasInlineReply) && (id === "inline-reply" || txt.toLowerCase() === "reply")) continue;
            out.push({ identifier: id, text: txt || id });
        }
        return out;
    }

    readonly property int actionsCount: normalizedActions.length

    function actionAt(idx) {
        return (idx >= 0 && idx < normalizedActions.length) ? normalizedActions[idx] : null;
    }

    function isAcceptAction(act) {
        if (!act) return false;
        const s = ((act.identifier || "") + " " + (act.text || "")).toLowerCase();
        return /\b(accept|answer|join|pick\s*up)\b/.test(s);
    }

    function isDeclineAction(act) {
        if (!act) return false;
        const s = ((act.identifier || "") + " " + (act.text || "")).toLowerCase();
        return /\b(decline|reject|hang\s*up|ignore|end\s*call)\b/.test(s);
    }

    readonly property bool isCallNotification: {
        if (!notification) return false;
        const app = (notification.appName || "").toLowerCase();
        const text = ((notification.summary || "") + " " + (notification.body || "")).toLowerCase();
        if (/\b(missed|ended|declined|cancelled|canceled|busy|no\s+answer|finished)\b/.test(text)) return false;
        const isChatApp = /(discord|vesktop|equibop|telegram|whatsapp|signal|slack|element|teams|zoom|skype|viber|messenger)/.test(app);
        const callText = /(incoming\s*(voice|video)?\s*call|is\s+calling|voice\s*call|video\s*call|started\s+a\s+call|ringing)/.test(text);
        if (callText) return true;
        if (isChatApp && /\bcall\b/.test(text)) return true;
        for (let i = 0; i < actionsCount; i++) {
            const a = actionAt(i);
            if (isAcceptAction(a) || isDeclineAction(a)) return true;
        }
        return false;
    }

    readonly property bool hasExplicitCallActions: {
        for (let i = 0; i < actionsCount; i++) {
            const a = actionAt(i);
            if (isAcceptAction(a) || isDeclineAction(a)) return true;
        }
        return false;
    }

    Timer {
        id: unhoverTimer
        interval: 250
        onTriggered: {
            if (!mainMouseArea.containsMouse && !dismissMouse.containsMouse && !isReplying) {
                root.realHovered = false;
                autoDismissTimer.restart();
            }
        }
    }

    // --- ZENITH THEMEING ---
    color: enableAutoDismiss 
        ? Theme.glassBackground 
        : (mainMouseArea.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground)
    radius: Theme.scaled(14)
    border.color: isReplying 
        ? Theme.accentColor 
        : (enableAutoDismiss 
            ? Theme.glassBorder 
            : (mainMouseArea.containsMouse ? Theme.glassBorder : Theme.cardBorder))
    border.width: 1
    antialiasing: true
    clip: true

    implicitHeight: layout.implicitHeight + Theme.scaled(24)
    Layout.fillWidth: true

    Behavior on implicitHeight {
        enabled: root.animateHeight
        NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    // --- ANIMATIONS ---
    opacity: 0
    scale: 0.92
    transform: Translate { id: trans; x: 50 }

    Component.onCompleted: {
        appearAnim.start();
        updateCandidates();
    }

    ParallelAnimation {
        id: appearAnim
        NumberAnimation { target: root; property: "opacity"; to: 1; duration: Theme.animNormal; easing.type: Theme.animEasing }
        NumberAnimation { target: root; property: "scale"; to: 1.0; duration: Theme.animNormal; easing.type: Theme.elasticEasing }
        NumberAnimation { target: trans; property: "x"; to: 0; duration: Theme.animSlow; easing.type: Theme.elasticEasing }
    }

    property bool _leaving: false
    signal leaveFinished()

    function leave() {
        if (_leaving) return;
        _leaving = true;
        appearAnim.stop();
        leaveAnim.start();
    }

    SequentialAnimation {
        id: leaveAnim
        ParallelAnimation {
            NumberAnimation { target: root; property: "opacity"; to: 0; duration: Theme.animFast; easing.type: Easing.InCubic }
            NumberAnimation { target: root; property: "scale"; to: 0.94; duration: Theme.animFast; easing.type: Easing.InCubic }
            NumberAnimation { target: trans; property: "x"; to: 60; duration: Theme.animFast; easing.type: Easing.InCubic }
        }
        ScriptAction { script: root.leaveFinished() }
    }

    property bool _dismissQueued: false

    function dismiss(removeFromHistory) {
        if (!notification || _dismissQueued) return;
        _dismissQueued = true;
        root.isReplying = false;
        const id = notification.id;
        const finish = () => {
            if (removeFromHistory) NotificationService.removeNotification(id);
            else NotificationService.dismissNotification(id);
        };
        if (!animateOut) { finish(); return; }
        leaveFinished.connect(finish);
        leave();
    }

    onIsReplyingChanged: {
        if (isReplying) {
            autoDismissTimer.stop();
            replyFocusTimer.restart();
        }
    }

    Timer {
        id: replyFocusTimer
        interval: 45
        repeat: false
        onTriggered: {
            if (root.isReplying) replyInput.forceActiveFocus();
        }
    }

    function submitReply() {
        if (!replyInput.text || replyInput.text.trim() === "") return;
        NotificationService.sendReply(notification.id, replyInput.text.trim());
        root.isReplying = false;
        root.dismiss(false);
    }

    // --- AUTO DISMISS LOGIC ---
    Timer {
        id: autoDismissTimer
        interval: 4000
        running: !!notification && enableAutoDismiss && !root.realHovered && !root.isReplying
        repeat: false
        onTriggered: {
            if (!root.realHovered && !root.isReplying) root.dismiss(false);
        }
    }

    // --- DYNAMIC ICON RESOLUTION & WATERFALL ---
    property var iconCandidates: []
    property int currentCandidateIndex: -1
    property bool showFallbackLetter: false

    function getFallbackGlyph(appName, summary, body) {
        let text = ((appName || "") + " " + (summary || "") + " " + (body || "")).toLowerCase();
        if (text.includes("screenshot") || text.includes("snip") || text.includes("photo") || text.includes("camera") || text.includes("capture")) return "󰄄";
        if (text.includes("record") || text.includes("video") || text.includes("screencast")) return "󰕧";
        if (text.includes("terminal") || text.includes("shell") || text.includes("bash") || text.includes("zsh") || text.includes("cmd") || text.includes("console")) return "󰆍";
        if (text.includes("audio") || text.includes("volume") || text.includes("sound") || text.includes("music") || text.includes("speaker") || text.includes("song")) return "󰕾";
        if (text.includes("battery") || text.includes("power") || text.includes("charge")) return "󰁹";
        if (text.includes("bluetooth")) return "󰂯";
        if (text.includes("wifi") || text.includes("network") || text.includes("ethernet") || text.includes("internet")) return "󰤨";
        if (text.includes("bright") || text.includes("display")) return "󰃠";
        if (text.includes("color") || text.includes("pipette") || text.includes("picker")) return "󰈊";
        if (text.includes("mail") || text.includes("email") || text.includes("message") || text.includes("chat") || text.includes("discord") || text.includes("telegram")) return "󰭹";
        if (text.includes("system") || text.includes("setting") || text.includes("update") || text.includes("config")) return "󰒓";
        if (text.includes("download") || text.includes("save")) return "󰇚";
        return "󰂚";
    }

    function tryNextIcon() {
        currentCandidateIndex++;
        if (currentCandidateIndex < iconCandidates.length) {
            let nextSource = iconCandidates[currentCandidateIndex];
            if (nextSource && nextSource !== "") {
                iconImg.source = nextSource;
            } else {
                Qt.callLater(tryNextIcon);
            }
        } else {
            showFallbackLetter = true;
        }
    }

    function updateCandidates() {
        if (!notification) return;
        showFallbackLetter = false;

        let candidates = [];
        if (notification.iconCandidates && Array.isArray(notification.iconCandidates) && notification.iconCandidates.length > 0) {
            candidates = notification.iconCandidates;
        } else {
            candidates = Win.IconsFetcher.getIconCandidates(notification.appName || "", notification.desktopEntry || "", notification.rawIcon || notification.appIcon || "");
        }

        iconCandidates = candidates.filter((v, i, a) => v && v !== "" && a.indexOf(v) === i);
        currentCandidateIndex = -1;
        tryNextIcon();
    }

    onNotificationChanged: updateCandidates()

    // --- Main layout ---
    RowLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: Theme.scaled(12)
        spacing: Theme.scaled(10)
        z: 2
        
        Layout.alignment: Qt.AlignVCenter 

        // Icon Container
        Rectangle {
            id: iconContainer
            Layout.preferredWidth: Theme.scaled(44)
            Layout.preferredHeight: Theme.scaled(44)
            Layout.alignment: Qt.AlignTop
            
            color: "transparent"
            radius: Theme.scaled(10)
            border.width: 0

            Image {
                id: iconImg
                anchors.centerIn: parent
                width: Theme.scaled(38)
                height: Theme.scaled(38)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                visible: false
                
                onStatusChanged: {
                    if (status === Image.Ready) {
                        if (iconImg.source.toString().startsWith("image://icon/") &&
                            iconImg.implicitWidth === 100 && iconImg.implicitHeight === 100) {
                            let iconName = iconImg.source.toString().replace("image://icon/", "");
                            if (!Quickshell.hasThemeIcon(iconName)) {
                                Qt.callLater(tryNextIcon);
                            }
                        }
                    } else if (status === Image.Error) {
                        Qt.callLater(tryNextIcon);
                    }
                }
            }

            Rectangle {
                id: iconImgMask
                anchors.fill: iconImg
                radius: Theme.scaled(9)
                color: "white"
                layer.enabled: true
                antialiasing: true
                visible: false
            }

            MultiEffect {
                anchors.fill: iconImg
                source: iconImg
                maskEnabled: true
                maskSource: iconImgMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                visible: !root.showFallbackLetter && iconImg.status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                visible: root.showFallbackLetter
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(26)
                color: Theme.accentColor
                text: root.getFallbackGlyph(
                    notification ? notification.appName : "",
                    notification ? notification.summary : "",
                    notification ? notification.body : ""
                )
            }
        }

        // Text & Content Section
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Theme.scaled(4)

            // Header line: App Name + Timestamp (reserved right margin for dismiss button)
            RowLayout {
                Layout.fillWidth: true
                Layout.rightMargin: Theme.scaled(24)
                spacing: Theme.scaled(6)

                Label {
                    text: notification ? ((notification.displayAppName || notification.appName || "SYSTEM").toUpperCase()) : ""
                    color: Theme.accentColor
                    font.pixelSize: Theme.scaled(10)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                }

                Text {
                    text: "•"
                    color: Theme.subtext0
                    font.pixelSize: Theme.scaled(10)
                }

                Text {
                    text: notification ? (notification.timeStr || "now") : "now"
                    color: Theme.subtext0
                    font.pixelSize: Theme.scaled(10)
                }

                Item { Layout.fillWidth: true }
            }

            // Summary / Title
            Label {
                text: notification ? (notification.summary || "Notification") : ""
                color: Theme.text
                font.weight: Font.DemiBold
                font.pixelSize: Theme.scaled(13)
                elide: root.realHovered ? Text.ElideNone : Text.ElideRight
                wrapMode: root.realHovered ? Text.Wrap : Text.NoWrap
                Layout.fillWidth: true
            }

            // Body (styled links use theme accent color instead of browser blue)
            Label {
                text: notification ? (notification.body || "") : ""
                textFormat: Text.StyledText
                linkColor: Theme.accentColor
                onLinkActivated: (link) => Qt.openUrlExternally(link)
                color: Theme.subtext0
                font.pixelSize: Theme.scaled(11)
                wrapMode: Text.Wrap
                elide: root.realHovered ? Text.ElideNone : Text.ElideRight
                maximumLineCount: root.realHovered ? 20 : 3
                Layout.fillWidth: true
                visible: text !== ""
            }

            // Inline Reply Field
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.scaled(6)
                visible: root.isReplying

                Rectangle {
                    Layout.fillWidth: true
                    height: Theme.scaled(28)
                    radius: Theme.scaled(6)
                    color: Theme.cardBackground
                    border.color: replyInput.activeFocus ? Theme.accentColor : Theme.glassBorder
                    border.width: 1

                    TextInput {
                        id: replyInput
                        anchors.fill: parent
                        anchors.leftMargin: Theme.scaled(8)
                        anchors.rightMargin: Theme.scaled(8)
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text
                        font.pixelSize: Theme.scaled(11)
                        focus: root.isReplying
                        selectByMouse: true
                        clip: true
                        onAccepted: root.submitReply()
                        Keys.onEscapePressed: root.isReplying = false

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: notification ? (notification.inlineReplyPlaceholder || "Type a reply...") : "Type a reply..."
                            color: Theme.subtext0
                            font.pixelSize: Theme.scaled(11)
                            visible: replyInput.text === ""
                        }
                    }
                }

                // Send Button
                Rectangle {
                    width: Theme.scaled(28)
                    height: Theme.scaled(28)
                    radius: Theme.scaled(6)
                    color: sendMouse.containsMouse ? Qt.lighter(Theme.accentColor, 1.1) : Theme.accentColor

                    Text {
                        anchors.centerIn: parent
                        text: "󰒭"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(12)
                        color: Colors.on_primary
                    }

                    MouseArea {
                        id: sendMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.submitReply()
                    }
                }
            }

            // Action Buttons (wraps cleanly so every button is always visible)
            Flow {
                Layout.fillWidth: true
                Layout.topMargin: Theme.scaled(2)
                spacing: Theme.scaled(6)
                visible: !root.isReplying && (root.actionsCount > 0 || root.isCallNotification || Boolean(notification && notification.hasInlineReply))

                // Reply Action Button
                Rectangle {
                    visible: Boolean(notification && notification.hasInlineReply)
                    height: Theme.scaled(26)
                    width: replyBtnText.implicitWidth + Theme.scaled(18)
                    radius: Theme.scaled(8)
                    color: replyBtnMouse.containsMouse ? Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.24) : Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.14)
                    border.color: Qt.rgba(Theme.accentColor.r, Theme.accentColor.g, Theme.accentColor.b, 0.40)
                    border.width: 1

                    Text {
                        id: replyBtnText
                        anchors.centerIn: parent
                        text: "Reply"
                        font.pixelSize: Theme.scaled(10.5)
                        font.weight: Font.DemiBold
                        color: Theme.accentColor
                    }

                    MouseArea {
                        id: replyBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.isReplying = true;
                            replyFocusTimer.restart();
                        }
                    }
                }

                // Fallback Call Accept / Decline buttons when chat app doesn't expose D-Bus call actions
                Rectangle {
                    visible: root.isCallNotification && !root.hasExplicitCallActions
                    height: Theme.scaled(26)
                    width: acceptFallbackRow.implicitWidth + Theme.scaled(16)
                    radius: Theme.scaled(8)
                    color: acceptFallbackMouse.containsMouse ? Qt.rgba(0.30, 0.69, 0.31, 0.34) : Qt.rgba(0.30, 0.69, 0.31, 0.22)
                    border.color: Qt.rgba(0.40, 0.73, 0.42, 0.55)
                    border.width: 1

                    RowLayout {
                        id: acceptFallbackRow
                        anchors.centerIn: parent
                        spacing: Theme.scaled(4)
                        Text { text: "󰏲"; font.family: Theme.iconFont; font.pixelSize: Theme.scaled(11); color: "#66bb6a" }
                        Text { text: "Accept"; font.pixelSize: Theme.scaled(10.5); font.weight: Font.DemiBold; color: "#81c784" }
                    }

                    MouseArea {
                        id: acceptFallbackMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            NotificationService.invokeDefault(notification ? notification.id : 0, notification);
                            if (typeof root.dismiss === "function") root.dismiss(false);
                        }
                    }
                }

                Rectangle {
                    visible: root.isCallNotification && !root.hasExplicitCallActions
                    height: Theme.scaled(26)
                    width: declineFallbackRow.implicitWidth + Theme.scaled(16)
                    radius: Theme.scaled(8)
                    color: declineFallbackMouse.containsMouse ? Qt.rgba(0.96, 0.26, 0.21, 0.34) : Qt.rgba(0.96, 0.26, 0.21, 0.22)
                    border.color: Qt.rgba(0.96, 0.26, 0.21, 0.55)
                    border.width: 1

                    RowLayout {
                        id: declineFallbackRow
                        anchors.centerIn: parent
                        spacing: Theme.scaled(4)
                        Text { text: "󰏳"; font.family: Theme.iconFont; font.pixelSize: Theme.scaled(11); color: Theme.powerRed }
                        Text { text: "Decline"; font.pixelSize: Theme.scaled(10.5); font.weight: Font.DemiBold; color: Theme.powerRed }
                    }

                    MouseArea {
                        id: declineFallbackMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (notification) NotificationService.dismissNotification(notification.id);
                            if (typeof root.dismiss === "function") root.dismiss(true);
                        }
                    }
                }

                // Dynamic Action Buttons (normalized array avoids QML ListModel role stripping)
                Repeater {
                    model: root.normalizedActions
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isAccept: root.isAcceptAction(modelData)
                        readonly property bool isDecline: root.isDeclineAction(modelData)
                        height: Theme.scaled(26)
                        width: actBtnRow.implicitWidth + Theme.scaled(16)
                        radius: Theme.scaled(8)
                        color: isAccept
                            ? (actBtnMouse.containsMouse ? Qt.rgba(0.30, 0.69, 0.31, 0.34) : Qt.rgba(0.30, 0.69, 0.31, 0.22))
                            : (isDecline
                                ? (actBtnMouse.containsMouse ? Qt.rgba(0.96, 0.26, 0.21, 0.34) : Qt.rgba(0.96, 0.26, 0.21, 0.22))
                                : (actBtnMouse.containsMouse ? Theme.cardBackgroundHover : Theme.cardBackground))
                        border.color: isAccept
                            ? Qt.rgba(0.40, 0.73, 0.42, 0.55)
                            : (isDecline ? Qt.rgba(0.96, 0.26, 0.21, 0.55) : Theme.glassBorder)
                        border.width: 1

                        RowLayout {
                            id: actBtnRow
                            anchors.centerIn: parent
                            spacing: Theme.scaled(4)

                            Text {
                                visible: isAccept || isDecline
                                text: isAccept ? "󰏲" : "󰏳"
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(11)
                                color: isAccept ? "#66bb6a" : Theme.powerRed
                            }

                            Text {
                                id: actBtnText
                                text: modelData.text || modelData.identifier || "Open"
                                font.pixelSize: Theme.scaled(10.5)
                                font.weight: Font.DemiBold
                                color: isAccept ? "#81c784" : (isDecline ? Theme.powerRed : Theme.text)
                            }
                        }

                        MouseArea {
                            id: actBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!modelData) return;
                                const low = (modelData.text || "").toLowerCase();
                                if (modelData.identifier === "inline-reply" || low.includes("reply")) {
                                    root.isReplying = true;
                                    replyFocusTimer.restart();
                                } else {
                                    NotificationService.invokeAction(notification ? notification.id : 0, modelData.identifier, notification);
                                    if (typeof root.dismiss === "function") root.dismiss(false);
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Main Hover & Click-to-Action Area (below layout so action buttons receive clicks)
    MouseArea {
        id: mainMouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        z: -1
        
        onEntered: {
            unhoverTimer.stop();
            root.realHovered = true;
            autoDismissTimer.stop();
        }
        
        onExited: unhoverTimer.restart();

        onClicked: {
            if (!root.isReplying) {
                let nid = notification ? notification.id : 0;
                let notifRef = notification;
                NotificationService.invokeDefault(nid, notifRef);
                if (typeof root.dismiss === "function") root.dismiss(false);
            }
        }
    }

    // Dismiss Button (Top-Right, always accessible with zero hover reflow)
    Item {
        id: dismissButton
        width: Theme.scaled(26); height: Theme.scaled(26)
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.scaled(8)
        z: 100
        opacity: root.realHovered ? 1.0 : 0.45
        Behavior on opacity { NumberAnimation { duration: Theme.animInstant } }

        Rectangle {
            anchors.fill: parent
            radius: Theme.scaled(6)
            color: dismissMouse.containsMouse ? Theme.menuDarkHover : "transparent"
            border.width: 0
            scale: dismissMouse.pressed ? 0.92 : 1.0
            Behavior on scale { NumberAnimation { duration: Theme.animInstant; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.animInstant } }
            
            Text {
                anchors.centerIn: parent
                text: "󰅖"
                font.family: Theme.iconFont
                color: dismissMouse.containsMouse ? Theme.powerRed : Theme.subtext0
                font.pixelSize: Theme.scaled(16)
            }
        }

        MouseArea {
            id: dismissMouse
            anchors.fill: parent
            hoverEnabled: true
            onEntered: {
                unhoverTimer.stop();
                root.realHovered = true;
            }
            onExited: unhoverTimer.restart();
            onClicked: {
                root.dismiss(true);
            }
        }
    }
}
