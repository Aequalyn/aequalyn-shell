// The desktop's workspaces and windows, for a Store plugin that declares
// "needs": {"compositor": "read"} (to see them) or {"compositor": "manage"} (to focus and move
// them too), and "titles": true to see window titles. It never touches the compositor: the
// watchdog does, and hands this plugin what its needs allow through its own folder
// (~/.local/state/aequalyn/<id>/compositor/). Works in either half of a split plugin.
//
//   KitCompositor { id: desk; pluginId: "minimap" }
//   Repeater { model: desk.workspaces; ... }          // { id, name, output, index, active, windows }
//   desk.windowsOn(ws.id)                             // { id, app, workspace, focused, urgent, floating, x, y, w, h[, title] }
//   desk.focus(win.id)  desk.move(win.id, ws.id)  desk.showWorkspace(ws.id)  desk.launch("firefox", ws.id)
//   desk.close(win.id)  desk.openLauncher(ws.id)  desk.orderWorkspace(ws.id, 2)  desk.place(win.id, 1)
//   desk.can("order")                                 // what this desktop does: order and place are niri's
//
// The actions are carried out only for "manage", only within three seconds of a command
// from the plugin's display half (someone using it), at most five a second, and only on
// windows, workspaces, places and installed apps that are there: anything else is refused.
// openLauncher shows the workspace and opens Aequalyn's own app launcher: the user picks.
import QtQuick
import Quickshell
import Quickshell.Io

// A Scope, not an Item: an Item's own `focus` property would hide focus() below.
Scope {
    id: desk
    property string pluginId: ""
    // what the watchdog wrote: false on a desktop it cannot read (labwc), or before the first look
    readonly property bool available: !!state.available
    readonly property string compositor: String(state.compositor || "")
    readonly property string level: String(state.level || "")        // "read" | "manage"
    readonly property var workspaces: Array.isArray(state.workspaces) ? state.workspaces : []
    readonly property var windows: Array.isArray(state.windows) ? state.windows : []
    readonly property var focusedWindow: windows.find(w => w.focused) || null
    readonly property var activeWorkspaces: workspaces.filter(w => w.active)
    function windowsOn(workspaceId) { return windows.filter(w => w.workspace === workspaceId) }
    function can(action) { return Array.isArray(state.can) && state.can.indexOf(action) >= 0 }

    function focus(windowId) { ask({ action: "focus", window: String(windowId) }) }
    function move(windowId, workspaceId) { ask({ action: "move", window: String(windowId), workspace: workspaceId }) }
    function showWorkspace(workspaceId) { ask({ action: "workspace", workspace: workspaceId }) }
    function launch(appId, workspaceId) { ask({ action: "launch", app: String(appId), workspace: workspaceId }) }
    function close(windowId) { ask({ action: "close", window: String(windowId) }) }
    function openLauncher(workspaceId) { ask({ action: "launcher", workspace: workspaceId }) }
    // places count from 1: a workspace's place on its output, a window's column on its workspace
    function orderWorkspace(workspaceId, index) { ask({ action: "order", workspace: workspaceId, index: Math.round(index) }) }
    function place(windowId, index) { ask({ action: "place", window: String(windowId), index: Math.round(index) }) }

    property var state: ({})
    // The display half's requests go where the worker's wall cannot reach (the session's runtime
    // folder), with a stamp that someone used the plugin; the worker's, to its own folder, count
    // only soon after such a stamp. A worker cannot write either: it cannot pretend to be used.
    readonly property bool worker: Quickshell.env("AEQUALYN_PLUGIN_WALLED") === "1"
    readonly property string runDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/run/user/" + Quickshell.env("UID")) + "/aequalyn"
    readonly property bool valid: /^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/.test(desk.pluginId)
    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
                                  + "/aequalyn/" + pluginId + "/compositor"
    property bool dirMade: false
    property var asked: []

    function ask(req) {
        if (!desk.valid || !desk.dirMade || desk.level !== "manage") return
        // seq grows across restarts (time-based), as KitChannel's do
        req.seq = Date.now() * 1000 + (desk.asked.length % 1000)
        desk.asked = desk.asked.concat([req]).slice(-32)
        requestsFile.setText(JSON.stringify({ requests: desk.asked }) + "\n")
        if (!desk.worker) actedFile.setText(String(Date.now()) + "\n")
    }

    Process {
        id: mkdir
        command: desk.worker ? ["mkdir", "-p", desk.dir]
                             : ["mkdir", "-p", desk.dir, desk.runDir + "/compositor", desk.runDir + "/acted"]
        onExited: desk.dirMade = true
    }
    Component.onCompleted: if (desk.valid) mkdir.running = true

    FileView {
        path: desk.dirMade ? desk.dir + "/state.json" : ""
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text())
                desk.state = d && typeof d === "object" ? d : {}
            } catch (e) {}
        }
    }
    FileView {
        id: requestsFile
        path: !desk.dirMade ? "" : desk.worker ? desk.dir + "/requests.json"
                                               : desk.runDir + "/compositor/" + desk.pluginId + ".json"
        atomicWrites: true
        printErrors: false
    }
    FileView {
        id: actedFile
        path: desk.dirMade && !desk.worker ? desk.runDir + "/acted/" + desk.pluginId : ""
        atomicWrites: true
        printErrors: false
    }
}
