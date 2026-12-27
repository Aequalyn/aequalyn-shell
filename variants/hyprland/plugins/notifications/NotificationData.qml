// Wrapper around a single Quickshell Notification object.
// Holds a normalized snapshot of notification fields (who sent it and its text come from
// js/Rules.js), tracks live updates, manages auto-dismiss timing (with hover pause and
// critical no-timeout), and exposes dismiss/invoke/reply, which also clean up via
// NotificationService.

import QtQuick
import Quickshell.Services.Notifications
import "js/Rules.js" as Rules

QtObject {
    id: notificationData

    property Notification notification: null
    property bool closed: false

    property string seqId: ""
    property string notifId: ""

    property string key: ""          // the sender, as the rules know it
    property string source: ""       // its name: the site or web app, else the app
    property string site: ""
    property string webapp: ""       // the web app it belongs to
    property string entry: ""        // the app's desktop entry
    property string summary: ""
    property string body: ""
    property string appIcon: ""
    property string appName: ""
    property string image: ""
    property var    actions: []      // its buttons, without the one a click on the card stands for
    property bool   opens: false     // a click on the card does something in the app
    property bool   canReply: false
    property string replyHint: ""
    property int    urgency: NotificationUrgency.Normal
    property real   asked: -1

    property bool hovered: false
    readonly property int stays: Rules.stays(NotificationService.cfg, asked, urgency)
    readonly property bool counting: _timer.running

    function read(): void {
        const n = notification;
        if (!n) return;
        const from = Rules.read(n, NotificationService.webapps);
        key = from.key; source = from.source; site = from.site; entry = from.entry; webapp = from.webapp;
        summary = from.summary; body = from.body;
        appName = n.appName || "";
        appIcon = from.icon || n.appIcon || "";
        image = n.image || "";
        urgency = n.urgency;
        asked = n.expireTimeout;
        canReply = n.hasInlineReply === true;
        replyHint = n.inlineReplyPlaceholder || "";
        opens = n.actions.some(a => a.identifier === "default");
        // a browser adds its own "Settings" to every message; those are here, in the Control Center
        actions = n.actions.filter(a => a.identifier !== "default" && !(from.browser && a.identifier === "settings"))
            .map(a => ({ identifier: a.identifier, text: a.text }));
    }

    readonly property Connections _conn: Connections {
        target: notificationData.notification

        function onClosed(): void {
            if (notificationData.closed) return;
            notificationData.closed = true;
            NotificationService._remove(notificationData);
            notificationData.destroy();
        }
        function onSummaryChanged(): void { notificationData.read() }
        function onBodyChanged(): void { notificationData.read() }
        function onAppIconChanged(): void { notificationData.read() }
        function onAppNameChanged(): void { notificationData.read() }
        function onImageChanged(): void { notificationData.read() }
        function onUrgencyChanged(): void { notificationData.read() }
        function onExpireTimeoutChanged(): void { notificationData.read() }
        function onActionsChanged(): void { notificationData.read() }
    }

    readonly property Timer _timer: Timer {
        running: !notificationData.closed && !notificationData.hovered && notificationData.stays > 0
        interval: Math.max(1, notificationData.stays)
        onTriggered: notificationData.expire()
    }

    Component.onCompleted: {
        if (!notification) return;
        notifId = String(notification.id || "");
        read();
    }

    function _end(how): void {
        if (closed) return;
        closed = true;
        NotificationService._remove(notificationData);
        if (notification) try { how(notification); } catch(e) {}
        destroy();
    }
    function dismiss(): void { _end(n => n.dismiss()) }
    function expire(): void { _end(n => n.expire()) }

    // a click on the card: what the app opens for it, and its window. A browser would open a
    // web app's message in a tab of its own, so that one goes to the web app's window instead
    function open(): void {
        if (webapp !== "" && NotificationService.cfg.ownWindow) {
            NotificationService.openWebapp(webapp, site);
            dismiss();
        } else if (opens) invokeAction("default");
        else { NotificationService.raiseSoon(notificationData); dismiss(); }
    }
    function invokeAction(identifier): void {
        if (!identifier) return;
        if (identifier === "default") NotificationService.raiseSoon(notificationData);
        _end(n => {
            const action = n.actions.find(a => a.identifier === identifier);
            if (action) action.invoke();
            if (!n.resident) return;
            n.dismiss();
        });
    }
    function reply(text): void {
        if (String(text || "").trim() === "") return;
        _end(n => { n.sendInlineReply(String(text)); if (n.resident) n.dismiss(); });
    }
}
