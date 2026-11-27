import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Native Desktop Notification server (org.freedesktop.Notifications) via Quickshell.
// Keeps a lightweight capped history (max 20) + transient popup queue with 5s auto-hide.
QtObject {
    id: root

    property bool dnd: false
    property int popupCount: 0
    property int unreadCount: 0

    property ListModel historyModel: ListModel {}
    property ListModel popupModel: ListModel {}

    property NotificationServer server: NotificationServer {
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        keepOnReload: true

        onNotification: function(n) {
            if (!n) return;
            n.tracked = true;

            var item = {
                nid: n.id,
                appName: n.appName || "System",
                summary: n.summary || "Thông báo",
                body: n.body || "",
                timeLabel: Qt.formatDateTime(new Date(), "HH:mm"),
                expanded: false
            };

            root.historyModel.insert(0, item);
            while (root.historyModel.count > 20) {
                root.historyModel.remove(root.historyModel.count - 1);
            }
            root.unreadCount = root.historyModel.count;

            if (!root.dnd) {
                root.popupModel.insert(0, item);
                while (root.popupModel.count > 3) {
                    root.popupModel.remove(root.popupModel.count - 1);
                }
                root.popupCount = root.popupModel.count;
                popupAutoHide.restart();
            }
        }
    }

    property Timer popupAutoHide: Timer {
        interval: 5000
        repeat: false
        onTriggered: {
            root.popupModel.clear();
            root.popupCount = 0;
        }
    }

    function dismissPopup(index) {
        if (index >= 0 && index < popupModel.count) {
            popupModel.remove(index);
            popupCount = popupModel.count;
        }
    }

    function dismissHistory(index) {
        if (index >= 0 && index < historyModel.count) {
            historyModel.remove(index);
            unreadCount = historyModel.count;
        }
    }

    function toggleExpandPopup(index) {
        if (index >= 0 && index < popupModel.count) {
            var cur = popupModel.get(index).expanded;
            popupModel.setProperty(index, "expanded", !cur);
            popupAutoHide.restart();
        }
    }

    function toggleExpandHistory(index) {
        if (index >= 0 && index < historyModel.count) {
            var cur = historyModel.get(index).expanded;
            historyModel.setProperty(index, "expanded", !cur);
        }
    }

    function clearAll() {
        historyModel.clear();
        popupModel.clear();
        unreadCount = 0;
        popupCount = 0;
    }
}
