pragma Singleton

// Printers, for the Printers page and "Print" in Aequalyn FM. Everything is done by
// aequalyn-printing, through CUPS. Nothing is asked while nobody looks: `watched` is on
// only while the page is open.
import Quickshell
import Quickshell.Io
import QtQuick
import "root:/i18n"

Singleton {
    id: root
    property bool known: false              // asked at least once
    property bool installed: false
    property bool on: false
    property var printers: []
    property var jobs: []
    property var around: []                 // what looking found
    readonly property var found: root.around.filter(f => !root.printers.some(p => p.uri === f.uri))     // not added yet
    property bool looked: false
    property bool blocked: false            // the firewall keeps their answers out
    readonly property bool looking: look.running
    property bool watched: false

    property string message: ""
    property bool failed: false
    readonly property bool busy: act.running
    property string doing: ""               // what `busy` is about: a printer's name, "setup" or a found one's address
    // one that needs a driver: what `add` answered { uri, title, make, packages, drivers }
    property var asking: null
    property var options: ({})              // a printer's choices, by its name

    function refresh() { if (list.running) list.again = true; else list.running = true }
    onWatchedChanged: if (watched) refresh()
    Timer { interval: 3000; repeat: true; running: root.watched && !act.running; onTriggered: root.refresh() }

    Process {
        id: list
        property bool again: false
        command: ["aequalyn-printing", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    if (!d.ok) return
                    root.installed = d.installed
                    root.on = d.on
                    // the same answer changes nothing, so what is open on the page stays open
                    if (JSON.stringify(d.printers) !== JSON.stringify(root.printers)) root.printers = d.printers
                    if (JSON.stringify(d.jobs) !== JSON.stringify(root.jobs)) root.jobs = d.jobs
                    root.known = true
                } catch (e) {}
            }
        }
        onExited: if (again) { again = false; Qt.callLater(root.refresh) }
    }

    function find() { if (!look.running && root.on) look.running = true }
    Process {
        id: look
        command: ["aequalyn-printing", "find"]
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null
                try { d = JSON.parse(text) } catch (e) {}
                root.looked = true
                if (d && d.ok) { root.around = d.found; root.blocked = d.blocked === true }
                else root.say(Tr.t("That did not work: %1", [Tr.maybe(d && d.error || "")]), true)
            }
        }
    }

    function say(text, bad) { root.message = text; root.failed = bad === true }
    function run(args, about, input, done) {
        if (act.running) return false
        root.say("", false)
        root.doing = about || ""
        act.input = input || ""
        act.done = done || null
        act.command = ["aequalyn-printing"].concat(args)
        act.running = true
        return true
    }
    Process {
        id: act
        property string input: ""
        property var done: null
        stdinEnabled: true
        onStarted: { if (input !== "") write(input); input = ""; stdinEnabled = false }
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null
                try { d = JSON.parse(text.trim().split("\n").pop()) } catch (e) {}
                d = d || { ok: false, error: "it did not work" }
                if (!d.ok && !d.need) root.say(Tr.t("That did not work: %1", [Tr.maybe(d.error || "")]), true)
                if (act.done) act.done(d)
            }
        }
        onExited: { stdinEnabled = true; root.doing = ""; root.refresh() }
    }

    function setOn(on) {
        root.run(["setup", on ? "on" : "off"], "setup", "", d => {
            if (!d.ok) return
            root.on = on
            root.asking = null
            root.around = []
            root.looked = false
            if (on) Qt.callLater(root.find)
        })
    }
    // one that was found, or { uri, title } typed by hand; `driver` when one was chosen
    function add(p, driver) {
        root.run(["add"], p.uri, JSON.stringify(Object.assign({}, p, { driver: driver || "" })), d => {
            if (d.need === "driver") { root.asking = Object.assign({ id: p.id || "", location: p.location || "" }, d); return }
            if (!d.ok) return
            root.asking = null
            root.say(Tr.t("%1 is ready to print.", [p.title || d.name]), false)
        })
    }
    function load(name) {
        ask.queue = ask.queue.filter(n => n !== name).concat([name])
        ask.next()
    }
    Process {
        id: ask
        property var queue: []
        function next() {
            if (running || queue.length === 0) return
            const n = queue[0]
            queue = queue.slice(1)
            command = ["aequalyn-printing", "options", n]
            running = true
        }
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(text); if (d.ok) root.keep(d.name, d.options) } catch (e) {} } }
        onExited: Qt.callLater(ask.next)
    }
    function keep(name, options) { const o = Object.assign({}, root.options); o[name] = options; root.options = o }
    function choose(name, key, value) { root.run(["set", name, key, value], "", "", d => { if (d.ok) root.keep(name, d.options) }) }
    function makeDefault(name) { root.run(["default", name], name) }
    function pause(name, on) { root.run([on ? "pause" : "resume", name], name) }
    function remove(name) { root.run(["remove", name], name) }
    function cancel(what) { root.run(["cancel", String(what)], String(what)) }
    function test(name) {
        root.run(["test", name], name, "", d => { if (d.ok) root.say(Tr.t("A test page is on its way to %1.", [d.printer]), false) })
    }
    // print files; `done(d)` gets { ok, printer, count } or { ok: false, error, need }. Its own
    // process each time, so several can be on their way.
    function send(paths, done) {
        const p = sender.createObject(root, { command: ["aequalyn-printing", "print"].concat(paths), done: done || null })
        p.running = true
    }
    Component {
        id: sender
        Process {
            id: one
            property var done: null
            stdout: StdioCollector {
                onStreamFinished: {
                    let d = null
                    try { d = JSON.parse(text.trim().split("\n").pop()) } catch (e) {}
                    if (one.done) one.done(d || { ok: false, error: "it did not work" })
                }
            }
            onExited: one.destroy()
        }
    }
}
