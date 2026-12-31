pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Services.Notifications
import "../services"

NotificationServer {
    id: server
    actionsSupported: true
    bodySupported: true
    imageSupported: true
    Component.onCompleted: N.live = Qt.binding(() => server.trackedNotifications.values)
    onNotification: item => {
        if (N.p.blocked.includes(item.appName))
            return;
        item.tracked = true;
        if (N.p.history)
            N.run("archive", JSON.stringify({
                appName: item.appName,
                summary: item.summary,
                body: item.body.slice(0, 1200),
                stamp: Date.now()
            }));
        if (!N.p.dnd || item.urgency === NotificationUrgency.Critical)
            N.toast = item;
        if (item.expireTimeout !== 0)
            expiry.createObject(server, {
                notice: item,
                interval: item.expireTimeout > 0 ? item.expireTimeout : 8000
            });
    }
    property Component expiry: Component {
        Timer {
            required property var notice
            running: true
            onTriggered: {
                if (notice?.tracked)
                    notice.expire();
                destroy();
            }
        }
    }
}
