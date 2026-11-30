pragma Singleton

// labwc compositor connector for the Aequalyn shell.
// labwc has no compositor-specific IPC or custom layout engine. Window
// enumeration uses the standard wlr foreign-toplevel protocol exposed by
// Quickshell's ToplevelManager; workspaces are the global XDG desktops
// defined in rc.xml and are driven through labwc keybinds (GoToDesktop /
// SendToDesktop) plus shell-side state tracking.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Singleton {
    id: root

    property var workspaces: []
    property var windows: []
    property var outputs: []
    property var focusedWorkspace: null
    property var focusedWindow: null
    property string focusedMonitor: ""

    readonly property bool available: true
    readonly property string socketPath: ""

    property int events: 0

    // Keep the workspace list in sync with the focused output. labwc has one
    // global workspace set, so every output sees the same pills.
    function refreshOutputs() {
        root.outputs = Quickshell.screens.map(s => ({ name: s.name }))
        if (!root.focusedMonitor && Quickshell.screens.length)
            root.focusedMonitor = Quickshell.screens[0].name
    }

    function refreshWindows() {
        try {
            const tops = Array.from(ToplevelManager.toplevels.values || [])
            root.windows = tops.map((t, i) => ({
                id: i + 1,
                toplevel: t,
                title: t.title || "",
                app_id: t.appId || "",
                is_urgent: false,
                workspace_id: 0
            }))
        } catch (e) { root.windows = [] }
        root.refreshFocus()
    }

    function refreshFocus() {
        const active = ToplevelManager.activeToplevel || null
        root.focusedWindow = (root.windows || []).find(w => w.toplevel === active) || null
        if (!root.focusedWorkspace && root.workspaces.length)
            root.focusedWorkspace = root.workspaces[0]
        if (root.focusedWindow && root.focusedWindow.screens && root.focusedWindow.screens.length)
            root.focusedMonitor = root.focusedWindow.screens[0].name
    }

    // Default workspace set: ten global slots, matching labwc's <desktops>.
    function rebuildWorkspaces() {
        const count = 10
        const list = []
        for (let i = 1; i <= count; i++) {
            list.push({ id: i, idx: i, output: "all", is_active: i === 1, is_focused: i === 1,
                        active_window_id: 0, name: "Workspace " + i })
        }
        root.workspaces = list
        root.focusedWorkspace = list[0]
    }

    Component.onCompleted: {
        root.rebuildWorkspaces()
        root.refreshOutputs()
        root.refreshWindows()
    }

    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() { root.refreshWindows() }
    }
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.refreshWindows()
    }
    Connections {
        target: Quickshell
        function onScreensChanged() { root.refreshOutputs() }
    }

    // Workspace activation is performed by labwc itself via a keybind. The
    // shell records the intended slot and asks labwc to switch; labwc's own
    // OSD confirms the result.
    function activateWorkspace(id, output) {
        const target = Number(id)
        // Re-entrancy guard. rawRequestGoTo() synthesizes Super+N (wtype), which
        // would re-trigger whatever W-N keybind is bound. If the target is
        // already active, don't re-request; otherwise scroll/gesture/key could
        // re-enter activateWorkspace forever and the bar's pills "loop".
        const alreadyActive = (root.workspaces || []).some(w => Number(w.id) === target && w.is_active)
        root.workspaces = (root.workspaces || []).map(w => Object.assign({}, w, {
            is_active: Number(w.id) === target,
            is_focused: Number(w.id) === target
        }))
        root.focusedWorkspace = root.workspaces.find(w => Number(w.id) === target) || root.focusedWorkspace
        if (alreadyActive)
            return
        root.rawRequestGoTo(target)
    }
    function rawRequestGoTo(n) {
        const proc = Qt.createQmlObject('import QtQuick; import Quickshell.Io; Process {}', root)
        proc.command = ["wtype", "-M", "logo", "-k", String(n)]
        proc.running = true
        proc.onExited = () => proc.destroy()
    }

    function focusWindow(id) {
        try {
            const w = (root.windows || []).find(x => Number(x.id) === Number(id))
            if (w && w.toplevel && w.toplevel.activate) w.toplevel.activate()
        } catch (e) { }
    }
    function closeWindow(id) {
        try {
            const w = (root.windows || []).find(x => Number(x.id) === Number(id))
            if (w && w.toplevel && w.toplevel.close) w.toplevel.close()
        } catch (e) { }
    }
    function action(name, flags) {
        // labwc actions are invoked through rc.xml keybinds; the shell cannot
        // call them directly. Best effort: simulate the bound key if known.
    }
    function quit() { /* no-op: use session manager */ }
    function power(off) { /* no-op */ }
    function reload() {
        const proc = Qt.createQmlObject('import QtQuick; import Quickshell.Io; Process {}', root)
        proc.command = ["labwc", "--reconfigure"]
        proc.running = true
        proc.onExited = () => proc.destroy()
    }
    function resync() { root.refreshWindows(); return "ok" }

    IpcHandler {
        target: "labwc"
        function state(): string {
            return JSON.stringify({
                available: root.available,
                workspaces: (root.workspaces || []).map(w => ({ id: w.id, idx: w.idx, active: !!w.is_active })),
                windows: (root.windows || []).length,
                focusedMonitor: root.focusedMonitor
            })
        }
        function goto(id: string): string { root.activateWorkspace(Number(id), ""); return "ok" }
        // app_id of the currently focused window ("" if none) -- used by
        // universal clipboard to pick Ctrl vs Ctrl+Shift in terminals.
        function focusedApp(): string { return (root.focusedWindow && root.focusedWindow.app_id) ? String(root.focusedWindow.app_id) : "" }
    }
}
