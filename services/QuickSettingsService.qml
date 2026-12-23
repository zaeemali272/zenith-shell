// services/QuickSettingsService.qml
import QtQuick
import Quickshell
import "./"

pragma Singleton

Item {
    id: service

    property bool qsVisible: false
    property string activeTab: "main"
    property rect lastRect: Qt.rect(0, 0, 0, 0)
    property bool openedByHover: false
    property bool barTriggerHovered: false
    property bool menuHovered: false

    Timer {
        id: hoverCloseTimer
        interval: 320
        repeat: false
        onTriggered: {
            if (service.openedByHover && !service.barTriggerHovered && !service.menuHovered) {
                service.close();
            }
        }
    }

    onQsVisibleChanged: Variables.quickSettingsOpen = qsVisible

    function scheduleHoverCheck() {
        if (!openedByHover) return;
        if (barTriggerHovered || menuHovered) {
            hoverCloseTimer.stop();
        } else {
            hoverCloseTimer.restart();
        }
    }

    function hoverOpen(tab) {
        if (qsVisible) return;
        openedByHover = true;
        hoverCloseTimer.stop();
        CenterState.close();
        DynamicIslandService.close();
        activeTab = (tab && tab !== "") ? tab : "main";
        qsVisible = true;
    }

    function open(tab, rect) {
        openedByHover = false;
        hoverCloseTimer.stop();
        CenterState.close();
        DynamicIslandService.close();

        if (tab && tab !== "") {
            activeTab = tab;
        } else {
            activeTab = "main";
        }

        if (rect && rect.width > 0) {
            lastRect = rect;
        }

        qsVisible = true;
    }

    function toggle(tab, rect) {
        let targetTab = (tab && tab !== "") ? tab : "main";
        if (qsVisible) {
            if (activeTab === targetTab) {
                close();
            } else if (targetTab === "main") {
                activeTab = "main";
            } else {
                open(targetTab, rect);
            }
        } else {
            open(targetTab, rect);
        }
    }

    function goBack() {
        activeTab = "main";
    }

    // The menu binds MenuWindow.shown to this flag and owns its own
    // visibility (so the exit animation can finish). Setting the flag is the
    // whole job.
    function close() {
        openedByHover = false;
        hoverCloseTimer.stop();
        qsVisible = false;
    }
}
