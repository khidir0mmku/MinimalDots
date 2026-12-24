import QtQuick
import Quickshell
import Quickshell.Services.Notifications

QtObject {
    id: root

    property bool active: false
    property string summary: ""
    property string body: ""
    property string appName: ""
    property int urgency: NotificationUrgency.Normal
    property var currentNotif: null

    function _recordHistory(appName, summary, body, urgency) {
        if (appName === "MinimalDots Notifications") {
            return;
        }
        Quickshell.execDetached([
            "bash",
            Quickshell.env("HOME") + "/.config/minimaldots/scripts/notifications.sh",
            "--record",
            appName,
            summary,
            body,
            String(urgency)
        ]);
    }

    function dismiss() {
        root._hideTimer.stop();
        root.active = false;
        if (root.currentNotif) {
            try {
                root.currentNotif.dismiss();
            } catch (e) {}
            root.currentNotif = null;
        }
    }

    property Timer _hideTimer: Timer {
        interval: 4500
        repeat: false
        onTriggered: {
            root.active = false;
            root.currentNotif = null;
        }
    }

    property NotificationServer _server: NotificationServer {
        keepOnReload: false
        actionsSupported: false
        bodyMarkupSupported: false
        bodyHyperlinksSupported: false
        imageSupported: false
        persistenceSupported: false

        onNotification: notification => {
            notification.tracked = true;
            root.currentNotif = notification;
            root.appName = notification.appName || "";
            root.summary = notification.summary || notification.appName || "Notification";
            root.body = (notification.body || "").replace(/\s+/g, " ").trim();
            root.urgency = notification.urgency;
            root.active = true;
            root._recordHistory(root.appName, root.summary, root.body, root.urgency);

            root._hideTimer.interval = (notification.urgency === NotificationUrgency.Critical) ? 7000 : 4500;
            root._hideTimer.restart();

            notification.closed.connect(() => {
                if (root.currentNotif === notification) {
                    root._hideTimer.stop();
                    root.active = false;
                    root.currentNotif = null;
                }
            });
        }
    }
}
