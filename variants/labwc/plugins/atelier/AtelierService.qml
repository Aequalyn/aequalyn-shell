// Wallpaper side of Atelier: the wallpaper list, rotation status and every
// call into `aequalyn-wallpaper`. The script owns the logic so the same
// behaviour is available from a terminal, a keybind or an agent; this
// service only queues calls, runs the minute tick and follows workspaces.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "root:/plugins/compositor"
import "root:/settings"

Singleton {
    id: root

    property var wallpapers: []          // [{path, name, folder, video, generated, theme, thumb}]
    property var status: ({})            // aequalyn-wallpaper status
    property bool loading: false
    readonly property string mode: AequalynSettings.wallpaperCfg.mode || "static"
    readonly property string current: status.current || ""

    readonly property var modes: [
        { key: "static",    icon: "󰋩", name: "Static",      text: "One wallpaper until you pick another." },
        { key: "theme",     icon: "󰏘", name: "Theme set",   text: "The active theme's backgrounds. Super+Ctrl+Space steps through them." },
        { key: "slideshow", icon: "󰒝", name: "Slideshow",   text: "A new wallpaper from your folder on a timer." },
        { key: "daytime",   icon: "󰖨", name: "Time of day", text: "Dawn, day, dusk and night sets that follow the clock." },
        { key: "workspace", icon: "󰕰", name: "Workspaces",  text: "Every workspace keeps its own wallpaper." },
        { key: "live",      icon: "󰕧", name: "Live",        text: "Looping videos behind your windows (mpvpaper)." }
    ]

    function modeInfo(key) {
        for (let i = 0; i < modes.length; i++) if (modes[i].key === key) return modes[i];
        return modes[0];
    }

    // ---- live wallpapers as pictures ---------------------------------------
    // An Image cannot open a video: still(path) is the picture to show for a wallpaper,
    // for a live one its first frame (aequalyn-wallpaper keeps it), "" until that is there.
    // Only what is on screen is asked for, so many themes cost nothing.
    property var stills: ({})
    property var _asked: ({})
    property var _wanted: []
    function isLive(path) { return /\.(mp4|webm|mkv|mov)$/i.test(path || ""); }
    function still(path) {
        if (!path) return "";
        if (!isLive(path)) return path;
        const found = root.stills[path];
        if (!found && !_asked[path]) {
            _asked[path] = true;
            _wanted.push(path);
            Qt.callLater(_nextStills);
        }
        return found || "";
    }
    function _nextStills() {
        if (stillProc.running || _wanted.length === 0) return;
        stillProc.command = ["sh", "-c", 'for f; do printf "%s\\t%s\\n" "$f" "$(aequalyn-wallpaper thumb "$f")"; done', "sh"].concat(_wanted.splice(0));
        stillProc.running = true;
    }
    Process {
        id: stillProc
        running: false
        stdout: SplitParser {
            onRead: line => {
                const at = line.lastIndexOf("\t");
                if (at <= 0 || at === line.length - 1) return;
                const all = Object.assign({}, root.stills);
                all[line.slice(0, at)] = line.slice(at + 1);
                root.stills = all;
            }
        }
        onExited: Qt.callLater(root._nextStills)
    }

    // ---- command queue ---------------------------------------------------
    // One Process runs at a time; later calls wait their turn instead of
    // being dropped while an earlier one is still running.
    property var _queue: []

    // run(args, relist, then): relist = also re-read the wallpaper list afterwards
    // (for commands that create files, like generate); then = a function to call
    // once the command has finished (a theme applied after its background is set).
    function run(args, relist, then) {
        _queue = _queue.concat([{ args: args, relist: relist === true, then: then || null }]);
        _next();
    }

    function _next() {
        if (worker.running || _queue.length === 0) return;
        const job = _queue[0];
        _queue = _queue.slice(1);
        worker.relist = job.relist;
        worker.then = job.then;
        worker.command = job.args;
        worker.running = true;
    }

    Process {
        id: worker
        property bool relist: false
        property var then: null
        running: false
        onExited: {
            if (relist) root.refresh();
            else statusProc.running = true;
            const after = then;
            then = null;
            if (after) { try { after(); } catch (e) { console.error("atelier:", e); } }
            root._next();
        }
    }

    // ---- actions ---------------------------------------------------------
    function setWallpaper(path) { run(["aequalyn-wallpaper", "set", path]); }
    function next()             { run(["aequalyn-wallpaper", "next"]); }
    function prev()             { run(["aequalyn-wallpaper", "prev"]); }
    function random()           { run(["aequalyn-wallpaper", "random"]); }
    function setMode(m)         { run(["aequalyn-wallpaper", "mode", m]); }
    function generate(style)    { run(["aequalyn-wallpaper", "generate", style], true); }
    function assignWorkspace(ws, path) { run(["aequalyn-wallpaper", "assign", String(ws), path]); }
    function tick()             { run(["aequalyn-wallpaper", "tick"]); }

    function refresh() {
        if (listProc.running) return;
        root.loading = true;
        listProc.running = true;
        statusProc.running = true;
    }

    // After a settings write: give the file a moment to land first.
    function refreshLater() { refreshSoon.restart(); }

    Timer {
        id: refreshSoon
        interval: 1500
        onTriggered: root.refresh()
    }

    Process {
        id: listProc
        running: false
        command: ["aequalyn-wallpaper", "list", "--all", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.wallpapers = JSON.parse(text || "[]"); }
                catch (e) { console.error("aequalyn-wallpaper list:", e); }
                root.loading = false;
            }
        }
    }

    Process {
        id: statusProc
        running: true
        command: ["aequalyn-wallpaper", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.status = JSON.parse(text || "{}"); } catch (e) {}
            }
        }
    }

    // ---- time-driven modes -----------------------------------------------
    // Slideshow, time of day and automatic light/dark need a clock; the
    // script decides whether anything is due, so a tick is cheap.
    Timer {
        interval: 60 * 1000
        repeat: true
        running: root.mode === "slideshow" || root.mode === "daytime"
                 || (AequalynSettings.paletteCfg.mode || "dark") === "auto"
        triggeredOnStart: true
        onTriggered: root.tick()
    }

    // ---- per-workspace wallpapers ----------------------------------------
    // niri has no Hyprland raw-event hook; poll the connector's focused
    // workspace (events arrive over the niri IPC socket).
    property string niriLastWorkspace: ""
    Timer {
        interval: 1000
        running: root.mode === "workspace" && LabwcService.available
        repeat: true
        onTriggered: {
            const ws = LabwcService.focusedWorkspace;
            if (!ws) return;
            const id = String(ws.name || ws.id);
            if (id === root.niriLastWorkspace) return;
            root.niriLastWorkspace = id;
            root.run(["aequalyn-wallpaper", "workspace", id]);
        }
    }

    readonly property string focusedWorkspace: LabwcService.focusedWorkspace
        ? String(LabwcService.focusedWorkspace.name || LabwcService.focusedWorkspace.id) : ""
}
