pragma Singleton

// niri compositor connector for the Aequalyn shell.
// One socket subscription to niri's JSON event stream (which sends full state
// up front), plus raw JSON requests for actions. No Hyprland module is used.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var workspaces: []
    property var windows: []
    property var outputs: []
    property var focusedWorkspace: null
    property var focusedWindow: null
    property string focusedMonitor: ""

    readonly property string socketPath: Quickshell.env("NIRI_SOCKET") || ""
    readonly property bool available: root.socketPath !== ""

    // Cheap observability: `qs ipc call niri state` shows what the connector
    // actually received, which is the first thing to check on a new session.
    IpcHandler {
        target: "niri"
        function state(): string {
            return JSON.stringify({
                available: root.available,
                events: root.events,
                workspaces: (root.workspaces || []).map(w => ({ id: w.id, idx: w.idx, output: w.output,
                                                                active: !!w.is_active, focused: !!w.is_focused })),
                windows: (root.windows || []).map(w => ({ id: w.id, app_id: w.app_id, workspace_id: w.workspace_id, focused: !!w.is_focused })),
                focusedWorkspace: root.focusedWorkspace ? root.focusedWorkspace.id : null,
                focusedMonitor: root.focusedMonitor
            });
        }
        function activate(id: string, output: string): string {
            root.activateWorkspace(Number(id), output); return "ok"
        }
    }

    property int events: 0

    // niri's WorkspaceActivated carries only { id, focused }, so cached
    // is_active flags go stale. Ask niri for the authoritative workspace list
    // after any workspace/window/output change and keep the local copy in step.
    Process {
        id: wsRefresh
        command: ["niri", "msg", "-j", "workspaces"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.workspaces = JSON.parse(String(text || "[]"));
                    root.refreshFocus();
                } catch (e) { }
            }
        }
    }
    function refreshWorkspaces() {
        wsRefresh.running = false;
        wsRefresh.running = true;
    }

    Socket {
        id: stream
        path: root.socketPath
        connected: root.available
        parser: SplitParser {
            splitMarker: "\n"
            onRead: data => root.onEvent(data)
        }
        onConnectedChanged: {
            if (connected) {
                write("\"EventStream\"\n")
                flush()
            }
        }
        onError: function(e) { console.warn("niri event stream:", e) }
    }

    function onEvent(line) {
        root.events++
        let msg
        try { msg = JSON.parse(line) } catch (e) { return }
        if (msg.Ok !== undefined || msg.Err !== undefined) return
        const key = Object.keys(msg)[0]
        const value = msg[key]
        switch (key) {
        case "WorkspacesChanged":
            root.workspaces = value.workspaces || []
            root.refreshFocus()
            root.refreshWorkspaces()
            break
        case "WindowsChanged":
            root.windows = value.windows || []
            root.refreshFocus()
            break
        case "OutputsChanged":
            const o = value.outputs || {}
            root.outputs = Object.keys(o).map(k => o[k])
            if (value.focused_output) root.focusedMonitor = value.focused_output
            root.refreshWorkspaces()
            break
        case "WorkspaceActivated":
            if (value && value.id !== undefined) {
                // niri sends only { id, focused } here: no fresh WorkspacesChanged
                // with the new is_active flags. Update the cached workspaces so
                // the bar on every output follows its own active workspace.
                const id = Number(value.id)
                const list = (root.workspaces || []).map(w => Object.assign({}, w, {
                    is_active: w.id === id,
                    is_focused: value.focused ? w.id === id : !!w.is_focused
                }))
                root.workspaces = list
                root.focusedWorkspace = list.find(w => w.id === id) || root.focusedWorkspace
                root.refreshFocus()
                root.refreshWorkspaces()
            }
            break
        // niri sends the full window list once (WindowsChanged) and then only
        // what changed: keep the list and its focus flags current from those.
        case "WindowOpenedOrChanged":
            if (value && value.window && value.window.id !== undefined) {
                const win = value.window
                const list = (root.windows || []).filter(w => w.id !== win.id)
                    .map(w => win.is_focused && w.is_focused ? Object.assign({}, w, { is_focused: false }) : w)
                list.push(win)
                root.windows = list
                root.refreshFocus()
            }
            break
        case "WindowClosed":
            if (value && value.id !== undefined) {
                root.windows = (root.windows || []).filter(w => w.id !== value.id)
                root.refreshFocus()
            }
            break
        case "WindowFocusChanged":
            if (value) {
                const fid = value.id === null || value.id === undefined ? null : value.id
                root.windows = (root.windows || []).map(w => (w.id === fid) !== !!w.is_focused
                    ? Object.assign({}, w, { is_focused: w.id === fid }) : w)
            }
            root.refreshFocus()
            break
        case "WindowFocusTimestampChanged":
            if (value && value.id !== undefined)
                root.windows = (root.windows || []).map(w => w.id === value.id
                    ? Object.assign({}, w, { focus_timestamp: value.focus_timestamp }) : w)
            break
        case "WindowUrgencyChanged":
            if (value && value.id !== undefined)
                root.windows = (root.windows || []).map(w => w.id === value.id
                    ? Object.assign({}, w, { is_urgent: !!value.urgent }) : w)
            break
        case "WindowLayoutsChanged":
            if (value && Array.isArray(value.changes)) {
                const lay = {}
                for (const c of value.changes) if (Array.isArray(c) && c.length >= 2) lay[c[0]] = c[1]
                root.windows = (root.windows || []).map(w => lay[w.id] !== undefined
                    ? Object.assign({}, w, { layout: lay[w.id] }) : w)
            }
            break
        case "WorkspaceActiveWindowChanged":
            if (value && value.workspace_id !== undefined)
                root.workspaces = (root.workspaces || []).map(w => w.id === value.workspace_id
                    ? Object.assign({}, w, { active_window_id: value.active_window_id }) : w)
            break
        case "FocusedWindowChanged":
            root.refreshFocus()
            break
        default:
            break
        }
    }

    function refreshFocus() {
        root.focusedWindow = root.windows.find(w => w.is_focused) || null
        root.focusedWorkspace = root.workspaces.find(w => w.is_focused)
            || root.workspaces.find(w => root.focusedWindow && w.id === root.focusedWindow.workspace_id)
            || null
        if (root.focusedWorkspace && root.focusedWorkspace.output) {
            root.focusedMonitor = root.focusedWorkspace.output
        }
    }

    // Raw JSON requests keep workspace addressing by id stable. This niri
    // build has no `niri msg raw-request` CLI, so write to the socket directly
    // (the same way the event stream is read).
    Socket {
        id: rawSocket
        path: root.socketPath
        connected: root.available
        onError: function(e) { console.warn("niri request socket:", e) }
    }
    function rawRequest(request) {
        if (!root.available) return
        if (!rawSocket.connected) rawSocket.connected = true
        rawSocket.write(JSON.stringify(request) + "\n")
        rawSocket.flush()
    }

    // Activate the workspace on its own output; clicking a number on another
    // monitor's bar must not steal keyboard focus from the current monitor.
    function activateWorkspace(id, output) {
        root.rawRequest({ Action: { FocusWorkspace: { reference: { Id: Number(id) } } } })
        const keep = root.focusedMonitor && output && String(root.focusedMonitor) !== String(output);
        if (keep)
            root.rawRequest({ Action: { FocusMonitor: { output: String(root.focusedMonitor) } } })
    }
    function focusWindow(id) {
        root.rawRequest({ Action: { FocusWindow: { id: Number(id) } } })
    }
    function closeWindow(id) {
        root.rawRequest({ Action: { CloseWindow: { id: Number(id) } } })
    }
    function action(name, flags) {
        if (!root.available) return
        const proc = Qt.createQmlObject('import QtQuick; import Quickshell.Io; Process {}', root)
        proc.command = ["niri", "msg", "action", name].concat(flags || [])
        proc.running = true
        proc.onExited = () => proc.destroy()
    }
    function quit() { root.action("quit", ["--skip-confirmation"]) }
    function power(off) { root.action(off ? "power-off-monitors" : "power-on-monitors", []) }
    function reload() { root.action("reload-config", []) }
    function resync() {
        // Reconnect: niri replays full state on every new event stream.
        stream.connected = false
        stream.connected = true
        return "ok"
    }
}
