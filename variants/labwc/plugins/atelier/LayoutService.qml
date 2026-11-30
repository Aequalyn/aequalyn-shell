// Window layouts for Atelier on niri: the same catalogue, but a layout is a
// focused-column width instead of a set of rectangles. aequalyn-niri-layout
// stores the choice per workspace, applies it live with niri IPC, and keeps
// look.kdl's default width in step.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "root:/plugins/compositor"

Singleton {
    id: root

    property var catalogue: []
    property var status: ({})   // aequalyn-layout status
    property string lastWorkspace: ""
    readonly property var groups: ["Focus", "Panes", "Grids", "Flow", "Hyprland"]
    readonly property string focusedWorkspace: LabwcService.focusedWorkspace
        ? String(LabwcService.focusedWorkspace.id) : (status.focused || "1")

    function layoutOf(ws) {
        const w = status.workspaces || {};
        // labwc has no scrollable columns; default to the Floating layout name.
        return w[String(ws)] || status.default || "floating";
    }
    function inCycle(id) {
        const c = status.cycle || [];
        return c.length === 0 || c.indexOf(id) >= 0;
    }
    function find(id) {
        for (let i = 0; i < catalogue.length; i++) if (catalogue[i].id === id) return catalogue[i];
        return null;
    }

    // ---- actions (queued, like AtelierService) --------------------------
    property var _queue: []
    function run(args) { _queue = _queue.concat([args]); _next(); }
    function _next() {
        if (worker.running || _queue.length === 0) return;
        worker.command = _queue[0];
        _queue = _queue.slice(1);
        worker.running = true;
    }
    Process {
        id: worker
        running: false
        onExited: { root.refresh(); root._next(); }
    }

    // niri only has scrolling columns: layout picks are disabled in the UI, so
    // these stay no-ops rather than arranging windows into fake geometry.
    function set(id, ws) { }
    // Hyprland's pane/step/flash options have no niri equivalent: the width of
    // the layout and the gaps/border settings carry the arrangement instead.
    function option(key, value) { }
    function toggleCycle(id) { }
    function refresh() {
        // force a fresh run: setting `true` on an already running process is a no-op,
        // which can leave the UI with an older status after a quick layout click
        statusProc.running = false;
        statusProc.running = true;
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/aequalyn/layouts.json"
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: {
            try { root.catalogue = JSON.parse(text() || "[]"); } catch (e) { console.error("layouts.json:", e); }
        }
    }

    Process {
        id: statusProc
        running: true
        command: ["sh", "-c", "echo '{}'"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.status = JSON.parse(text || "{}"); } catch (e) {} }
        }
    }

    // Only the focused workspace is tracked; there is no layout to apply on niri.
    Timer {
        interval: 1000
        running: LabwcService.available
        repeat: true
        onTriggered: {
            const id = LabwcService.focusedWorkspace ? String(LabwcService.focusedWorkspace.id) : "";
            if (id !== root.lastWorkspace) root.lastWorkspace = id;
        }
    }
}
