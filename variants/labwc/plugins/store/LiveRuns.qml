pragma Singleton
// Every install, removal, build and update the desktop runs for you, wherever it is shown: the
// live panel at the bottom of the screen (LiveTask.qml) or a page of the Control Center
// (LiveView.qml in Updates).
//
// Each runs apart from the shell (tools/live/aequalyn-live-run): it has a terminal and a memory
// limit of its own (Control Center -> Updates), and goes on when the shell restarts, which
// then finds it again. Those that share a package manager (pacman and the AUR, Flatpak, Snap)
// take turns: one waits until the one before it is through, as two pacman runs would fight
// over its lock.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/settings"
import "LiveText.js" as LiveText
import "root:/i18n"

Singleton {
    id: live
    property var tasks: []           // every run, oldest first
    property int current: 0          // the one in front
    property bool wanted: false      // the panel is on screen
    property string size: "normal"   // the panel: small | normal | large
    property int inPage: 0           // how many pages show the runs themselves now
    readonly property bool running: live.tasks.some(t => t.phase !== "done")
    readonly property var front: live.tasks[Math.min(live.current, live.tasks.length - 1)] || null
    signal finished(string command, int code)
    readonly property string runner: Quickshell.shellDir + "/tools/live/aequalyn-live-run"

    // which package manager a command uses: runs of the same one take turns
    function laneOf(cmd) {
        const c = String(cmd)
        // the system packages: one command per source, which takes its turn by that source
        if (/\baequalyn-pkg-updates\b/.test(c)) {
            if (/\bflatpak\b/.test(c)) return "flatpak"
            if (/\bsnap\b/.test(c)) return "snap"
            if (/\bappimage\b/.test(c)) return "appimage"
            return "pacman"
        }
        if (/\b(pacman|yay|paru|makepkg|exec-root|aequalyn-ai-tool|aequalyn-update|install-market)\b/.test(c)) return "pacman"
        if (/\bflatpak\b/.test(c)) return "flatpak"
        if (/\bsnap\b/.test(c)) return "snap"
        return ""
    }
    function stateText(t) {
        return !t ? "" : t.phase === "waiting" ? Tr.t("Waiting for %1 to be free", [t.lane]) : t.phase === "running" ? "Running…"
             : t.code === 0 ? Tr.t("Done") : t.outOfMemory ? Tr.t("Stopped: it used all the memory it may")
             : Tr.t("Failed (%1)", [t.code])
    }
    // run a shell command; `done(code, lines)` is called when it ends. The same command
    // already running or waiting is brought to the front instead of asked twice.
    function run(label, cmd, done) {
        const same = live.tasks.findIndex(t => t.command === cmd && t.phase !== "done")
        if (same >= 0) { live.show(same); return false }
        live.add({ key: Date.now().toString(36) + "-" + live.tasks.length, title: label || cmd, command: cmd,
                   lane: live.laneOf(cmd), done: done || null })
        live.pump()
        return true
    }
    function add(props) {
        const t = taskRun.createObject(holder, props)
        live.tasks = live.tasks.concat([t])
        live.show(live.tasks.length - 1)
        return t
    }
    function show(i) {
        live.current = i
        live.wanted = true
        if (live.size === "small") live.size = "normal"
    }
    // start every run whose package manager is free
    function pump() {
        const busy = {}
        live.tasks.forEach(t => { if (t.phase === "running" && t.lane !== "") busy[t.lane] = true })
        live.tasks.forEach(t => {
            if (t.phase !== "waiting" || (t.lane !== "" && busy[t.lane])) return
            if (t.lane !== "") busy[t.lane] = true
            t.start()
        })
    }
    function closeTab(t) {
        if (!t || t.phase === "running") return
        const i = live.tasks.indexOf(t)
        if (i < 0) return
        const rest = live.tasks.slice()
        rest.splice(i, 1)
        live.tasks = rest
        if (live.current >= i && live.current > 0) live.current--
        t.destroy()
        if (rest.length === 0) live.wanted = false
        live.pump()
    }
    function inTerminal(t) {
        if (!t) return
        Quickshell.execDetached(["sh", "-c",
            'cmd="$1; echo; read -rp \\"Done. Press Enter to close \\" _"; '
            + 'if command -v xdg-terminal-exec >/dev/null 2>&1; then exec xdg-terminal-exec sh -c "$cmd"; '
            + 'elif command -v kitty >/dev/null 2>&1; then exec kitty sh -c "$cmd"; '
            + 'elif command -v foot >/dev/null 2>&1; then exec foot sh -c "$cmd"; fi', "sh", t.command])
    }
    function copyLog(t) {
        if (!t) return
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\n" "$1" | wl-copy', "sh",
            "$ " + t.command + "\n" + t.lines().join("\n")])
    }

    // runs a shell before this one started (it was restarted meanwhile)
    Process {
        running: !AequalynSettings.walled
        command: ["bash", live.runner, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n")) {
                    const p = line.split("\t")
                    if (p.length < 3 || live.tasks.some(t => t.key === p[0])) continue
                    live.add({ key: p[0], title: p[1], command: p[2], lane: live.laneOf(p[2]) }).attach()
                }
            }
        }
    }

    Item { id: holder }
    // one run and its log
    Component {
        id: taskRun
        Item {
            id: tr
            property string key: ""
            property string title: ""
            property string command: ""
            property string lane: ""
            property var done: null
            property string phase: "waiting"     // waiting | running | done
            property int code: -1
            property bool secret: false
            property bool outOfMemory: false
            property bool held: false            // being read: it doesn't close by itself
            property var _text: LiveText.create()
            property string _in: ""
            // what the log shows, a row a line: only what is new is added, so a build that
            // prints for an hour costs no more per line than one that prints ten
            property alias rows: rows
            signal flushed()                     // something new is in `rows`
            property int _shown: 0               // finished lines in `rows`, ever
            property bool _open: false           // the last row is a line still being written
            ListModel { id: rows }
            function lines() { return LiveText.all(tr._text) }

            // the update starts the new desktop itself, which would then live under its limit;
            // and the system's own upgrade, stopped half way, could leave it unable to start
            function start() {
                const share = /\baequalyn-pkg-updates update arch\b|\baequalyn-update\b/.test(tr.command) ? "none" : AequalynSettings.taskMemory
                tr.launch(["run", tr.key, share, tr.title, tr.command])
            }
            function attach() { tr.launch(["attach", tr.key]) }
            function launch(args) {
                tr.phase = "running"
                proc.command = ["bash", live.runner].concat(args)
                proc.running = true
            }
            function send(text) { if (proc.running) proc.write(text + "\n") }
            function stop() {
                if (tr.phase === "running") Quickshell.execDetached(["bash", live.runner, "stop", tr.key])
                else if (tr.phase === "waiting") { tr.phase = "done"; tr.code = 130; rows.append({ line: "Taken back before it started." }) }
            }
            function again() {
                if (tr.phase !== "done") return
                tr._text = LiveText.create()
                rows.clear()
                tr._shown = 0; tr._open = false; tr._in = ""
                tr.code = -1
                tr.outOfMemory = false
                tr.phase = "waiting"
                live.pump()
            }
            function flush() {
                if (tr._in === "") return
                const s = LiveText.feed(tr._text, tr._in)
                tr._in = ""
                const fresh = LiveText.fresh(s, tr._shown)
                if (tr._open) rows.remove(rows.count - 1)
                if (fresh.length >= LiveText.SHOWN) rows.clear()
                for (const line of fresh.slice(-LiveText.SHOWN)) rows.append({ line: line })
                tr._shown = s.total
                tr._open = s.cur.length > 0
                if (tr._open) rows.append({ line: s.cur })
                if (rows.count > LiveText.SHOWN) rows.remove(0, rows.count - LiveText.SHOWN)
                tr.secret = LiveText.asksSecret(s)
                tr.flushed()
            }

            Process {
                id: proc
                stdinEnabled: true
                environment: ({ TERM: "xterm-256color", COLUMNS: "110", LINES: "40", PAGER: "cat", SYSTEMD_PAGER: "" })
                stdout: SplitParser {
                    splitMarker: ""   // every chunk as it comes: progress bars redraw within a line
                    // shown a few times a second at most, however fast it prints
                    onRead: data => { tr._in = LiveText.latest(tr._in + data); if (!pace.running) pace.start() }
                }
                onExited: code => {
                    tr.flush()
                    tr.code = code
                    tr.secret = false
                    tr.outOfMemory = code === 137 && tr.lines().some(l => l === "aequalyn-live-run: out of memory")
                    tr.phase = "done"
                    if (tr.done) tr.done(code, tr.lines())
                    live.finished(tr.command, code)
                    live.pump()
                    if (code === 0) closeLater.restart()
                }
            }
            Timer { id: pace; interval: 90; onTriggered: tr.flush() }
            // a success stays long enough to read its last lines, then its tab goes
            Timer {
                id: closeLater
                interval: 8000
                onTriggered: if (tr.phase === "done" && tr.code === 0) { if (tr.held) closeLater.restart(); else live.closeTab(tr) }
            }
        }
    }
}
