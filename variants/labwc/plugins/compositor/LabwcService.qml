pragma Singleton

// labwc compositor connector for the Aequalyn shell.
// labwc has no compositor-specific IPC, but it implements the standard
// ext-workspace-v1 protocol (via wlroots).  aequalyn-labwc-workspaces reads
// that protocol, so the shell sees the *real* active workspace -- including
// switches made by labwc's own W-1..W-9 keybinds -- instead of keeping a
// stale in-process guess.  Window enumeration still uses the standard
// wlr foreign-toplevel protocol exposed by Quickshell's ToplevelManager.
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

    // Path to the ext-workspace-v1 bridge installed by aequalyn.
    readonly property string helper: String(Quickshell.env("HOME") || "")
        + "/.local/bin/aequalyn-labwc-workspaces"

    // Signature of the last state applied, so the 10-pill model is not rebuilt
    // (and the bar does not flicker) on every unchanged watch tick.
    property string workspaceSignature: ""

    property int events: 0

    // Keep the workspace list in sync with the focused output. labwc has one
    // global workspace set, so every output sees the same pills.
    function refreshOutputs() {
        root.outputs = Quickshell.screens.map(s => ({ name: s.name }))
        if (!root.focusedMonitor && Quickshell.screens.length)
            root.focusedMonitor = Quickshell.screens[0].name
    }

    // Every toplevel keeps the id it got when first seen, so an id still means the
    // same window after others close (the window switcher focuses and closes by id).
    property var known: []          // [{ toplevel, id }]
    property int nextId: 1
    property string windowSignature: ""

    function idFor(t) {
        for (const k of root.known) if (k.toplevel === t) return k.id
        const id = root.nextId++
        // labwc tells no one which workspace a window is on: the one in use when it came is
        // the best there is (for window memory)
        const on = root.workspaces.find(w => w.is_active)
        root.known = root.known.concat([{ toplevel: t, id: id, workspace: on ? Number(on.id) || 0 : 0 }])
        return id
    }

    function refreshWindows() {
        let list = []
        try {
            const tops = Array.from(ToplevelManager.toplevels.values || [])
            root.known = root.known.filter(k => tops.indexOf(k.toplevel) >= 0)
            list = tops.map(t => ({
                id: root.idFor(t),
                toplevel: t,
                title: t.title || "",
                app_id: t.appId || "",
                is_urgent: false,
                workspace_id: 0
            }))
        } catch (e) { list = [] }
        // Only hand out a new list when something changed, so the bar, the docks and
        // the window switcher are not rebuilt on every tick.
        const signature = list.map(w => w.id + "\u0001" + w.app_id + "\u0001" + w.title).join("\u0002")
        if (signature !== root.windowSignature) {
            root.windowSignature = signature
            root.windows = list
        }
        root.refreshFocus()
    }

    function refreshFocus() {
        const active = ToplevelManager.activeToplevel || null
        const fw = (root.windows || []).find(w => w.toplevel === active) || null
        if (fw !== root.focusedWindow) root.focusedWindow = fw
        if (!root.focusedWorkspace && root.workspaces.length)
            root.focusedWorkspace = root.workspaces.find(w => w.is_active) || root.workspaces[0]
        try {
            const scr = fw && fw.toplevel ? fw.toplevel.screens : null
            if (scr && scr.length && scr[0] && scr[0].name) root.focusedMonitor = scr[0].name
        } catch (e) { }
    }

    // Fallback workspace set until the ext-workspace watch process reports the
    // real state (or if the helper is unavailable).
    function rebuildWorkspaces() {
        const count = 10
        const list = []
        for (let i = 1; i <= count; i++) {
            list.push({ id: i, idx: i, output: "all", is_active: i === 1, is_focused: i === 1,
                        active_window_id: 0, name: "Workspace " + i })
        }
        root.workspaces = list
        root.focusedWorkspace = list[0]
        root.workspaceSignature = list.map(w => w.id + ":" + (w.is_active ? 1 : 0)).join(",")
    }

    // Parse one JSON line from aequalyn-labwc-workspaces (state or watch).
    function applyWorkspaceState(text) {
        if (!text) return
        let data
        try { data = JSON.parse(String(text).trim()) } catch (e) { return }
        const list = Array.from(data.workspaces || []).map((w, i) => {
            const idx = Number(w.idx) || Number(w.id) || (i + 1)
            return {
                id: idx,
                idx: idx,
                output: "all",
                is_active: !!w.active,
                is_focused: !!w.active,
                is_urgent: !!w.urgent,
                active_window_id: 0,
                name: String(w.name || ("Workspace " + idx))
            }
        })
        if (!list.length) return
        const signature = list.map(w => w.id + ":" + (w.is_active ? 1 : 0)).join(",")
        if (signature === root.workspaceSignature) return
        root.workspaceSignature = signature
        root.workspaces = list
        const active = list.find(w => w.is_active)
        if (active) root.focusedWorkspace = active
    }

    // Record the intended slot immediately for a responsive pill, then let the
    // watch process confirm the real state.
    function setActive(target) {
        const n = Number(target)
        if (!(n > 0)) return
        root.workspaces = (root.workspaces || []).map(w => Object.assign({}, w, {
            is_active: Number(w.id) === n,
            is_focused: Number(w.id) === n
        }))
        root.focusedWorkspace = root.workspaces.find(w => Number(w.id) === n) || root.focusedWorkspace
        root.workspaceSignature = (root.workspaces || [])
            .map(w => w.id + ":" + (w.is_active ? 1 : 0)).join(",")
    }

    // Workspace activation is a real ext-workspace-v1 request, not a synthetic
    // keypress. labwc applies it atomically on commit.
    function activateWorkspace(id, output) {
        const target = Number(id)
        if (!(target > 0)) return
        root.setActive(target)
        if (gotoProc.running) gotoProc.running = false
        gotoProc.command = [root.helper, "goto", String(target)]
        gotoProc.running = true
    }

    // Used by the optional W-N sync actions: update the pill without asking
    // labwc to switch again.
    function sync(id) { root.setActive(Number(id)) }

    function refreshWorkspacesNow() {
        if (stateProc.running) return
        stateProc.command = [root.helper, "state"]
        stateProc.running = true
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
        if (reloadProc.running) return
        reloadProc.command = ["labwc", "--reconfigure"]
        reloadProc.running = true
    }
    function resync() {
        root.refreshWindows()
        root.refreshWorkspacesNow()
        return "ok"
    }

    // Stream real workspace changes from labwc. This keeps the bar correct
    // after keyboard switches (W-1..W-9) as well as shell-driven ones.
    Process {
        id: watchProc
        command: [root.helper, "watch"]
        running: true
        stdout: SplitParser {
            onRead: data => root.applyWorkspaceState(data)
        }
        onExited: watchRestart.restart()
    }
    Timer {
        id: watchRestart
        interval: 2000
        repeat: false
        onTriggered: root.watchProc.running = true
    }
    Process {
        id: gotoProc
        onExited: root.refreshWorkspacesNow()
    }
    Process {
        id: stateProc
        stdout: StdioCollector {
            onStreamFinished: root.applyWorkspaceState(this.text)
        }
    }
    Process { id: reloadProc }

    Component.onCompleted: {
        if (!root.workspaces.length)
            root.rebuildWorkspaces()
        root.refreshOutputs()
        root.refreshWindows()
    }

    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() { root.refreshWindows() }
    }
    // Windows opening and closing show up at once, not on the next tick.
    Connections {
        target: ToplevelManager.toplevels
        ignoreUnknownSignals: true
        function onValuesChanged() { root.refreshWindows() }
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

    IpcHandler {
        target: "labwc"
        function state(): string {
            return JSON.stringify({
                available: root.available,
                workspaces: (root.workspaces || []).map(w => ({ id: w.id, idx: w.idx, active: !!w.is_active })),
                windows: (root.windows || []).length,
                // each window's app id: aequalyn-startup waits for its apps by these
                apps: (root.windows || []).map(w => w.app_id),
                focusedMonitor: root.focusedMonitor
            })
        }
        // aequalyn-reopen asks for a window to close, as its own button does
        function windows(): string {
            return JSON.stringify((root.windows || []).map(w => ({ id: w.id, app_id: w.app_id, title: w.title,
                workspace: (root.known.find(k => k.id === w.id) || {}).workspace || 0 })))
        }
        function close(id: string): string { root.closeWindow(Number(id)); return "ok" }
        function goto(id: string): string { root.activateWorkspace(Number(id), ""); return "ok" }
        // Update the pill after a native keybind switch without switching again.
        function sync(id: string): string { root.sync(Number(id)); return "ok" }
        // app_id of the currently focused window ("" if none) -- used by
        // universal clipboard to pick Ctrl vs Ctrl+Shift in terminals.
        function focusedApp(): string { return (root.focusedWindow && root.focusedWindow.app_id) ? String(root.focusedWindow.app_id) : "" }
    }
}
