// Singleton notification daemon/service for the Aequalyn shell.
// Registers a Quickshell NotificationServer, converts incoming notifications
// into NotificationData instances, maintains the active popup list, enforces a
// max visible count, and provides dismiss/DND helpers (also used by IPC).
//
// Every notification is also appended to a persistent log (Clipscape-style
// atomic JSON in the state dir) before it is suppressed, dismissed or expires,
// so a message you missed can be read again from the history panel.
//
// Who sent it and whether it pops up is decided in js/Rules.js, from Control Center ->
// Notifications: a website's message is that site's (or your web app's), not the browser's.

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "root:/plugins/kit"
import "root:/settings"
import "js/Rules.js" as Rules
import "root:/i18n"
import "js/History.js" as History

Singleton {
    id: root

    property list<var> notifications: []
    property bool doNotDisturb: false
    readonly property int count: notifications.length
    readonly property var cfg: AequalynSettings.notificationsCfg
    // what is on screen: one card a sender, or one a message
    readonly property var groups: Rules.group(root.notifications, root.cfg.group).slice(0, root.cfg.max)
    function setRule(key, rule) {
        const apps = Object.assign({}, root.cfg.apps)
        if (rule) apps[key] = rule; else delete apps[key]
        AequalynSettings.setNotifications({ apps: apps })
    }
    // every sender in the history or with a rule, for the settings: [{ key, label, rule }]
    readonly property var senders: {
        const seen = {}
        for (const e of root.history) if (e.key && !seen[e.key]) seen[e.key] = e.appName
        for (const k in root.cfg.apps) if (!seen[k]) seen[k] = k.slice(k.indexOf(":") + 1)
        return Object.keys(seen).map(k => ({ key: k, label: seen[k] || k.slice(k.indexOf(":") + 1), rule: root.cfg.apps[k] || "" }))
            .sort((a, b) => a.label.localeCompare(b.label))
    }
    property var webapps: []
    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/aequalyn/webapps.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.webapps = JSON.parse(text()).apps || [] } catch (e) { root.webapps = [] } }
    }

    // the browsers that go on receiving with no window open (aequalyn-web-notifications)
    Process {
        id: keeper
        readonly property string wanted: AequalynSettings.walled ? "" : root.cfg.background.join(" ")
        command: ["aequalyn-web-notifications", "keep"].concat(root.cfg.background)
        onWantedChanged: { failed = false; Qt.callLater(keeper.again) }
        function again() {
            if (keeper.running) keeper.running = false
            else if (keeper.wanted !== "") keeper.running = true
        }
        onRunningChanged: if (!running && wanted !== "" && !failed) restart.restart()
        property bool failed: false
        onExited: code => failed = code === 3   // none of them can
    }
    Timer { id: restart; interval: 2000; onTriggered: if (keeper.wanted !== "") keeper.running = true }

    // ---- put off: a message that comes back later, also after a restart ------------------
    KitStore { id: later; pluginId: "notifications"; fileName: "later.json" }
    readonly property var putOff: Array.isArray(later.values.list) ? later.values.list : []
    function remind(d, which) {
        const at = Rules.laterAt(which, new Date())
        if (!at) return
        later.set("list", root.putOff.concat([{ at: at, source: String(d.source), summary: String(d.summary), body: String(d.body).slice(0, 2000) }]).slice(-50))
    }
    Timer {
        interval: 20000; repeat: true; triggeredOnStart: true
        running: later.loaded && root.putOff.length > 0
        onTriggered: {
            const now = Date.now(), due = root.putOff.filter(r => r.at <= now)
            if (!due.length) return
            later.set("list", root.putOff.filter(r => r.at > now))
            for (const r of due) Quickshell.execDetached(["notify-send", "-a", "Aequalyn", "-t", "0", "--", r.summary || r.source || Tr.t("New message"),
                [r.source, r.body].filter(x => x).join("\n").replace(/&/g, "&amp;").replace(/</g, "&lt;")])
        }
    }

    // after a click: the window it came from, when the app didn't bring it up itself
    function bringUp(d) {
        const id = w => String(w.appId || "").toLowerCase()
        for (const x of [d.entry, d.appName].map(x => String(x || "").toLowerCase())) {
            const hit = x === "" ? [] : ToplevelManager.toplevels.values.filter(w => id(w) === x)
            if (!hit.length) continue
            if (!hit.some(w => w.activated)) hit[0].activate()
            return
        }
    }
    // the web app's window, when it is open, else a new one
    function openWebapp(slug, site) {
        const own = ToplevelManager.toplevels.values.find(w => Rules.isWebapp(w.appId, site))
        if (own) own.activate()
        else Quickshell.execDetached(["aequalyn-webapp", "launch", slug])
    }
    property var _toRaise: null
    // a website opens in one of the browser's windows: the one whose title changes, or a new one
    Timer {
        id: raise
        property int tries: 0
        interval: 300
        repeat: true
        onTriggered: {
            const d = root._toRaise
            raise.tries++
            const got = d && d.site !== "" ? ToplevelManager.toplevels.values.find(w => {
                const was = d.before.find(b => b.window === w)
                return (!was || was.title !== w.title) && Rules.isBrowserWindow(w.appId, d.entry, d.site)
            }) : null
            if (d && !got && d.site !== "" && raise.tries < 6) return
            raise.stop()
            root._toRaise = null
            if (got) got.activate()
            else if (d) root.bringUp(d)
        }
    }
    function raiseSoon(d) {
        root._toRaise = { site: d.site, entry: d.entry, appName: d.appName,
            before: ToplevelManager.toplevels.values.map(w => ({ window: w, title: w.title })) }
        raise.tries = 0
        raise.restart()
    }
    property int _seqCounter: 0

    // ---- the persistent log ------------------------------------------------
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME")
        || Quickshell.env("HOME") + "/.local/state") + "/aequalyn"
    readonly property string historyPath: stateDir + "/notification-history.json"
    property bool dirReady: false
    property bool historyReady: false
    property var history: []
    property bool historyVisible: false
    property string historyMonitor: ""
    property string selectedId: ""
    // the bar's bell: what arrived since the history or the bell's panel was last looked at
    property real seenAt: 0
    readonly property int unread: History.unread(root.history, root.seenAt)
    function markSeen() {
        if (root.unread === 0) return
        root.seenAt = Date.now()
        saveTimer.restart()
    }

    function _historyText() {
        try {
            return String(typeof historyFile.text === "function" ? historyFile.text() : historyFile.text)
        } catch (e) { return "" }
    }

    function _loadHistory(raw) {
        root.history = History.parseStore(raw)
        root.seenAt = History.parseSeen(raw)
        root.historyReady = true
    }

    function _record(notification, suppressed, from) {
        if (!root.historyReady) return
        if (!notification || (!notification.summary && !notification.body
                              && !notification.appName && !notification.image)) return
        const e = History.entry({ id: notification.id, summary: from.summary, body: from.body, appName: from.source, key: from.key,
            appIcon: from.icon || notification.appIcon, image: notification.image, urgency: notification.urgency },
            root._seqCounter++, suppressed === true)
        root.history = History.add(root.history, e)
        if (root.historyVisible) root.seenAt = e.at
        saveTimer.restart()
    }

    function historyEntry(id) { return History.find(root.history, id) }
    function clearHistory() {
        root.history = []
        root.selectedId = ""
        root.seenAt = Date.now()
        saveTimer.restart()
    }
    function removeHistoryEntry(id) {
        root.history = History.remove(root.history, id)
        if (root.selectedId === id) root.selectedId = ""
        saveTimer.restart()
    }
    function copyHistoryEntry(id) {
        const e = root.historyEntry(id)
        if (!e) return false
        KitHost.copy(e.text || e.summary || "")
        return true
    }
    function openHistory(monitor) {
        root.historyMonitor = String(monitor || "")
        root.historyVisible = true
        root.markSeen()
    }
    function closeHistory() { root.historyVisible = false; root.selectedId = "" }
    function toggleHistory() { if (root.historyVisible) root.closeHistory(); else root.openHistory() }

    Timer {
        id: saveTimer
        interval: 300
        onTriggered: if (root.historyReady) historyFile.setText(History.serialize(root.history, root.seenAt))
    }
    Process {
        id: mkdir
        command: ["mkdir", "-p", root.stateDir]
        onExited: root.dirReady = true
    }
    Component.onCompleted: mkdir.running = true

    FileView {
        id: historyFile
        path: root.dirReady ? root.historyPath : ""
        atomicWrites: true
        printErrors: false
        onLoaded: root._loadHistory(root._historyText())
        onLoadFailed: root.historyReady = true
        onSaveFailed: console.warn("Aequalyn notifications: could not save history")
    }

    Component {
        id: notifDataComp
        NotificationData {}
    }

    NotificationServer {
        id: server
        actionsSupported:    true
        bodySupported:       true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        inlineReplySupported: true
        imageSupported:      true
        keepOnReload:        false

        onNotification: function(notification) {
            if (!notification.appName && !notification.summary
                && !notification.body && !notification.image) return;

            // Archive before DND hides it or a later dismiss destroys it.
            const from = Rules.read(notification, root.webapps);
            const what = Rules.decide(root.cfg, from.key, notification.urgency, root.doNotDisturb, new Date().getHours());
            if (what === "off") return;
            root._record(notification, what === "quiet", from);
            if (what === "quiet") return;

            notification.tracked = true;

            const idStr = String(notification.id || "");
            if (idStr !== "") {
                const existing = root.notifications.find(function(n) {
                    return n.notifId === idStr;
                });
                if (existing && !existing.closed) {
                    existing.closed = true;
                    root.notifications = root.notifications.filter(function(n) {
                        return n !== existing;
                    });
                    existing.destroy();
                }
            }

            const data = notifDataComp.createObject(root, {
                notification: notification,
                seqId: String(root._seqCounter++)
            });

            root.notifications = [data, ...root.notifications];

            // what no longer fits: whole senders past the last card, then the oldest of a flood
            const shown = Rules.group(root.notifications, root.cfg.group);
            const over = shown.slice(root.cfg.max).reduce((a, g) => a.concat(g.items), [])
                .concat(shown.slice(0, root.cfg.max).reduce((a, g) => a.concat(g.items.slice(30)), []));
            for (const n of over) n.expire();
        }
    }

    function _remove(notifData): void {
        root.notifications = root.notifications.filter(function(n) {
            return n !== notifData;
        });
    }

    function dismiss(notifData): void {
        if (notifData) notifData.dismiss();
    }

    function dismissAll(): void {
        const toRemove = [...root.notifications];
        root.notifications = [];
        for (const n of toRemove) {
            if (!n.closed) {
                n.closed = true;
                if (n.notification) try { n.notification.dismiss(); } catch(e) {}
                n.destroy();
            }
        }
    }
}
