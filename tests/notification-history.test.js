// node tests/notification-history.test.js -- notifications are archived in a
// persistent log before they expire, and can be re-read with Super + Ctrl + N.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
const load = require("./jsload.js");

let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const root = path.join(__dirname, "..");
const read = f => fs.readFileSync(path.join(root, "variants/hyprland", f), "utf8");

// -- pure model -------------------------------------------------------------
const H = load(path.join(root, "variants/hyprland/plugins/notifications/js/History.js"));
const e = H.entry({ id: 7, summary: "Build failed", body: "unit tests", appName: "kitty",
                    appIcon: "", image: "", urgency: 2 }, 3, false);
ok(e.summary === "Build failed" && e.body === "unit tests" && e.appName === "kitty", "entry snapshots the fields");
ok(e.text === "Build failed\nunit tests", "plain text to copy is title + body");
ok(/^\d+-\d+$/.test(e.id), "entry has a stable local id");
const dnd = H.entry({ summary: "Quiet", body: "during DND" }, 4, true);
ok(dnd.suppressed === true, "DND notifications are marked when archived");

const list = H.add([], e);
ok(list.length === 1 && list[0].id === e.id, "add appends a new entry");
ok(H.add(list, dnd).length === 2, "nothing is dropped automatically");
ok(H.remove(H.add(list, dnd), e.id).length === 1, "one entry can be deleted");
ok(H.find(list, e.id) === e, "entries can be found by id");
ok(H.search(H.add(list, dnd), "quiet").length === 1, "search matches title/body/app");
ok(H.search(list, "kitty").length === 1, "search matches the sending app");
const round = H.parseStore(H.serialize(H.add(list, dnd)));
ok(round.length === 2 && round[0].suppressed === true && round[0].text === "Quiet\nduring DND",
    "the JSON file round-trips without losing fields");
ok(H.parseStore("not json").length === 0, "a bad file is treated as empty");
ok(H.parseStore(JSON.stringify([{ body: "legacy array" }])).length === 1, "a bare array is accepted too");
ok(/^\d\d:\d\d$/.test(H.timeLabel(Date.now())), "times are shown as HH:MM");

// -- the bar's bell: what came since it was last looked at ------------------
const old = [{ summary: "a", at: 1000 }, { summary: "b", at: 2000 }];
ok(H.unread(old, 1500) === 1 && H.unread(old, 0) === 2 && H.unread([], 0) === 0, "unread counts what came after seenAt");
ok(H.parseSeen(H.serialize(old, 1500)) === 1500, "seenAt round-trips through the file");
ok(H.parseSeen(JSON.stringify({ version: 1, entries: old })) === 2000, "a log from before the bell starts as seen");
ok(H.parseSeen("not json") === 0, "a bad file has nothing seen");
ok(!("seenAt" in JSON.parse(H.serialize(old))), "no seenAt is written until there is one");

// -- capture before dismissal, including DND -------------------------------
const svc = read("plugins/notifications/NotificationService.qml");
for (const marker of [
    '"js/History.js" as History',
    "notification-history.json",
    "atomicWrites: true",
    'root._record(notification, what === "quiet", from);',
    'if (what === "quiet") return;',
    "function clearHistory()",
    "function removeHistoryEntry(id)",
    "function copyHistoryEntry(id)",
    "function toggleHistory()"
]) ok(svc.includes(marker), "service archives: " + marker);
ok(svc.indexOf('root._record(notification, what === "quiet", from);')
   < svc.indexOf('if (what === "quiet") return;'),
   "archive happens before the DND early return");

// -- the reader panel and its controls --------------------------------------
const panel = read("plugins/notifications/NotificationHistory.qml");
for (const marker of [
    'import "root:/plugins/kit"',
    "KitPanel {",
    'key: "copy", label: "Copy"',
    'key: "delete", label: "Delete"',
    'key: "clear", label: "Clear all"',
    "event.key === Qt.Key_Delete",
    "History.search(list, panel.query)"
]) ok(panel.includes(marker), "history panel is a central KitPanel over the blurred desktop: " + marker);

// its views as tabs, on the monitor that asked
for (const marker of [
    'property string view: "all"',
    'root.view === "dnd"',
    '{ key: "all", label: "All" }, { key: "dnd", label: "While in DND" }',
    '({ key: "app:" + name, label: name })',
    "readonly property var appNames:",
    "chips: root.views",
    'readonly property string monitor: NotificationService.historyMonitor',
    "screen: Quickshell.screens.find(s => s.name === root.monitor) || null"
]) ok(panel.includes(marker), "tabs / monitor wiring: " + marker);
const kit = read("plugins/kit/KitPanel.qml");
ok(kit.includes("KitTabs {") && kit.includes("Backdrop { id: veil"), "the KitPanel draws its chips as tabs over the backdrop");
ok(read("plugins/programsMenu/ProgramsMenu.qml").includes("KitTabs {"), "the Applications menu's categories are the same tabs");

const popup = read("plugins/notifications/NotificationPopup.qml");
for (const marker of [
    "NotificationHistory {",
    "open: NotificationService.historyVisible",
    "function history(): void",
    "function history_open(): void",
    "function history_close(): void",
    "function history_clear(): void"
]) ok(popup.includes(marker), "notification IPC exposes " + marker);

// -- shortcut and command palette ------------------------------------------
const binds = read("plugins/keybinds/js/Binds.js");
ok(binds.includes('"SUPER + CTRL + N": ["Notification history", "apps"]'),
    "the key is listed in the shortcut catalogue");
const palette = read("plugins/palette/Palette.qml");
ok(palette.includes('title: "Notification history"')
   && palette.includes('"notifications", "history"'),
    "the command palette can open history");
for (const f of ["config/hypr/keybinds.lua", "../../.config/hypr/keybinds.lua"]) {
    const p = path.resolve(root, f);
    if (fs.existsSync(p))
        ok(fs.readFileSync(p, "utf8").includes('+ CTRL + N') && fs.readFileSync(p, "utf8").includes('notifications history'),
            f + " binds Super + Ctrl + N");
}
ok(read("PluginInfo.js").includes("Super + Ctrl + N: re-read saved notifications"),
    "plugin info documents the shortcut");

const quick = read("plugins/bar/QuickPanel.qml");
ok(quick.includes('glyph: "\\u{F009B}"; title: "Notifications"')
   && quick.includes("hasMore: true")
   && quick.includes("NotificationService.openHistory(name)"),
    "the quick panel's Notifications › opens the history panel");

// -- the bell on the bar, with its own quick panel, in every session --------
for (const v of ["hyprland", "niri", "labwc"]) {
    const vr = f => fs.readFileSync(path.join(root, "variants", v, f), "utf8");
    const W = load(path.join(root, "variants", v, "plugins/bar/widgets/Widgets.js"));
    ok(W.fileFor("notifications") === "Notifications.qml" && W.pluginFor("notifications") === "notifications"
       && W.quickDefault("notifications") === "left", v + ": the bell is a bar widget of the notifications plugin");
    const bell = vr("plugins/bar/widgets/Notifications.qml");
    ok(bell.includes("NotificationService.unread") && bell.includes("NotificationsQuick {")
       && bell.includes('clickRole("notifications"'), v + ": the bell counts and opens its quick panel");
    const bq = vr("plugins/bar/widgets/NotificationsQuick.qml");
    ok(bq.includes("QuickPopup {") && bq.includes("NotificationService.markSeen()")
       && bq.includes("NotificationService.openHistory(q.screenName)"), v + ": the bell's panel marks seen and opens the history");
    ok(vr("plugins/notifications/NotificationService.qml").includes("History.serialize(root.history, root.seenAt)"),
       v + ": seenAt is saved with the log");
    const st = vr("settings/AequalynSettings.qml");
    ok(st.includes('notifications: "showNotifications"') && st.includes('notifications: "Notifications"'),
       v + ": the bell can be named and hidden on the Bar page");
}

console.log("notification-history: " + n + " checks passed");
