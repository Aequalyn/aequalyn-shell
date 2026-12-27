// A keyboard-first re-reader for the notification log, in the same panel as the other
// central tools (KitPanel: over the blurred desktop, its views as tabs). It does not
// restore a live notification (its actions and timeout are gone); it shows the saved text
// again so a message you could not screenshot can still be read, copied or deleted.
// Opened from the quick panel's Notifications ›, Super + Ctrl + N, the command palette or IPC.
//   type    search          Tab / Shift + Tab   All, While in DND, then each app
//   Enter   copy the text   Delete              delete it            Esc   close
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "root:/plugins/kit"
import "js/History.js" as History

Scope {
    id: root
    property var theme: null
    property bool open: false
    readonly property bool panelOpen: panel.open
    // the screen in use, "" when it isn't known
    readonly property string focused: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""

    // the monitor that asked for the panel: it never follows the focus later.
    // The quick panel passes its own screen; otherwise Hyprland's focus (or the
    // first screen) is used as a fallback.
    readonly property string monitor: NotificationService.historyMonitor !== "" ? NotificationService.historyMonitor
        : (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name
           : (Quickshell.screens.length ? Quickshell.screens[0].name : ""))
    property string view: "all"        // all | dnd | app:<name>

    function close() { NotificationService.closeHistory() }
    function copy(id) { if (id) NotificationService.copyHistoryEntry(id) }
    function remove(id) { if (id) NotificationService.removeHistoryEntry(id) }

    readonly property var appNames: {
        const seen = {}
        NotificationService.history.forEach(e => seen[e.appName || "Other apps"] = true)
        return Object.keys(seen).sort((a, b) => a.localeCompare(b))
    }
    readonly property var views: [{ key: "all", label: "All" }, { key: "dnd", label: "While in DND" }]
        .concat(root.appNames.map(name => ({ key: "app:" + name, label: name })))

    readonly property var rows: {
        let list = NotificationService.history
        if (root.view === "dnd") list = list.filter(e => e.suppressed === true)
        else if (root.view.indexOf("app:") === 0) list = list.filter(e => (e.appName || "Other apps") === root.view.slice(4))
        list = History.search(list, panel.query)
        return list.slice().sort((a, b) => (b.at || 0) - (a.at || 0)).map(e => ({
            entryId: e.id,
            icon: e.suppressed ? "\u{F00D5}" : (e.urgency === 2 ? "\u{F0211}" : "\u{F009A}"),
            title: e.summary || (e.body || "").slice(0, 60) || "Notification",
            sub: (e.appName || "An app")
                 + (e.suppressed ? "  ·  during Do not disturb" : "")
                 + (e.body ? "  ·  " + e.body.replace(/\n/g, " ").slice(0, 90) : ""),
            hint: History.timeLabel(e.at)
        }))
    }

    // the service opens and closes it; Esc or a click outside closes it through the service
    onOpenChanged: {
        if (open) {
            root.view = "all"
            panel.query = ""
            panel.open = true
            const want = NotificationService.selectedId
            Qt.callLater(() => { const i = root.rows.findIndex(r => r.entryId === want); if (i >= 0) panel.current = i })
        } else {
            panel.open = false
        }
    }
    Connections {
        target: panel
        function onOpenChanged() { if (!panel.open && NotificationService.historyVisible) root.close() }
    }
    // a view left empty (its last message deleted) falls back to All
    onViewsChanged: if (!root.views.some(v => v.key === root.view)) root.view = "all"

    KitPanel {
        id: panel
        theme: root.theme
        name: "notificationHistory"
        icon: "\u{F009A}"
        title: "Notification history"
        placeholder: "Search notifications"
        panelWidth: 700
        panelHeight: 580
        screen: Quickshell.screens.find(s => s.name === root.monitor) || null
        chips: root.views
        chip: root.view
        onChipChosen: key => { root.view = key; panel.current = 0 }
        items: root.rows
        emptyText: NotificationService.history.length === 0 ? "No notifications saved" : "No notifications match this view"
        countText: root.rows.length + (root.rows.length === 1 ? " message" : " messages")
                   + "  ·  " + NotificationService.history.length + " saved until you clear them"
        hints: [["↑ ↓", "move"], ["Tab", "view"], ["Enter", "copy"], ["Del", "delete"], ["Esc", "close"]]
        actions: [{ key: "copy", label: "Copy" }, { key: "delete", label: "Delete" }, { key: "clear", label: "Clear all" }]
        onActivated: item => { if (item) root.copy(item.entryId) }
        onAction: key => {
            const it = panel.items[panel.current]
            if (key === "copy" && it) root.copy(it.entryId)
            else if (key === "delete" && it) root.remove(it.entryId)
            else if (key === "clear") NotificationService.clearHistory()
        }
        onKeyPressed: event => {
            if (event.key === Qt.Key_Delete && panel.items[panel.current]) {
                root.remove(panel.items[panel.current].entryId)
                event.accepted = true
            }
        }
    }
}
