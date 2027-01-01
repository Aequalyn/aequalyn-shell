// The events of your calendars, for the calendar on the bar and its reminders. What reads the
// calendars is aequalyn-calendar; which ones there are is set on the Clock page.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "root:/plugins/kit"
import "root:/i18n"

Singleton {
    id: root
    property var calendars: []           // [{ id, name, colour, where, error, at }]
    property var events: []              // [{ title, start, end: Date, allDay, place, call, colour }], in order
    property string said: ""             // what came of the last change, for the Clock page
    property bool busy: lister.running || adder.running || syncer.running
    KitStore { id: store; pluginId: "calendar"; defaults: ({ remind: 10, told: [] }) }
    readonly property int remind: { const n = Number(store.get("remind")); return [-1, 0, 5, 10, 30].indexOf(n) >= 0 ? n : 10 }     // minutes before; -1: never
    function setRemind(n) { store.set("remind", n) }

    // ---- reading them: what is kept at once, the calendars themselves every quarter of an hour
    function day(d) { return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0") }
    property date from: new Date()
    // the months around the one being looked at
    function around(d) {
        const a = new Date(d.getFullYear(), d.getMonth() - 1, 20), now = new Date()
        root.from = a < now || d > now ? a : now
        root.look()
    }
    function look() {
        if (!root.calendars.length) { root.events = []; return }
        const now = new Date(), a = new Date(Math.min(root.from, now)), b = new Date(Math.max(root.from, now))
        b.setDate(b.getDate() + 75)
        reader.start(["aequalyn-calendar", "events", root.day(a), root.day(b)])
    }
    KitRun {
        id: reader
        maxOut: 8000000
        onDone: (code, out) => {
            if (code !== 0) return
            try { root.events = JSON.parse(out).map(e => Object.assign({}, e, { start: new Date(e.start), end: new Date(e.end) })) } catch (e) {}
            root.tick()
        }
    }
    KitRun { id: lister; maxOut: 200000; onDone: (code, out) => { try { root.calendars = JSON.parse(out) } catch (e) { root.calendars = [] } root.look() } }
    KitRun { id: syncer; seconds: 180; onDone: lister.start(["aequalyn-calendar", "list"]) }
    function sync() { syncer.start(["aequalyn-calendar", "sync"]) }
    Component.onCompleted: lister.start(["aequalyn-calendar", "list"])
    Timer { interval: 25000; running: true; onTriggered: if (root.calendars.length) root.sync() }
    Timer { interval: 900000; repeat: true; running: root.calendars.length > 0; onTriggered: root.sync() }

    // ---- adding one: the link goes through a pipe, as a command line is there for every app to read
    function add(name, link, colour) {
        if (adder.running || link.trim() === "") return
        root.said = ""
        adder.link = link.trim()
        adder.command = ["aequalyn-calendar", "add", name.trim()].concat(colour ? [colour] : [])
        adder.running = true
    }
    signal added()
    Process {
        id: adder
        property string link: ""
        stdinEnabled: true
        onStarted: { write(link + "\n"); link = ""; stdinEnabled = false }
        stderr: StdioCollector { id: wrong }
        onExited: code => {
            stdinEnabled = true
            const w = wrong.text.trim().replace(/^aequalyn-calendar: /, "")
            root.said = code === 0 ? "" : w !== "" ? w.charAt(0).toUpperCase() + w.slice(1) + "." : "It could not be added."
            if (code === 0) { root.added(); lister.start(["aequalyn-calendar", "list"]) }
        }
    }
    function remove(id) { remover.start(["aequalyn-calendar", "remove", id]) }
    KitRun { id: remover; onDone: lister.start(["aequalyn-calendar", "list"]) }

    // ---- what is on a day, and the call of one
    function on(d) {
        const a = new Date(d.getFullYear(), d.getMonth(), d.getDate()), b = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1)
        return root.events.filter(e => e.start < b && (e.end > a || (+e.end === +e.start && e.start >= a)))
    }
    function join(e) { if (/^https:\/\//.test(e.call || "")) Quickshell.execDetached(["xdg-open", e.call]) }
    // worth offering: from a quarter of an hour before until it is over
    function joinable(e, now) { return !!e.call && !e.allDay && now >= new Date(e.start.getTime() - 900000) && now < new Date(Math.max(e.end.getTime(), e.start.getTime() + 1800000)) }

    // ---- reminders
    Timer { interval: 20000; repeat: true; running: root.events.length > 0; onTriggered: root.tick() }
    property string today: ""
    function tick() {
        const now = new Date()
        if (root.today !== "" && root.today !== root.day(now)) root.look()     // a new day: read further on
        root.today = root.day(now)
        if (!store.loaded || root.remind < 0) return
        const told = Array.isArray(store.get("told")) ? store.get("told") : []
        for (const e of root.events) {
            const left = e.start - now, key = e.start.getTime() + " " + e.title
            // on time, or up to five minutes late (the computer was asleep); never twice
            if (e.allDay || left > root.remind * 60000 || left < -300000 || told.indexOf(key) >= 0) continue
            store.set("told", told.concat([key]).slice(-60))
            root.tell(e, left)
            return                  // another one that is due: the next time round
        }
    }
    function tell(e, left) {
        const m = Math.round(left / 60000)
        const c = Qt.createQmlObject('import Quickshell.Io; Process { property var event; stdout: StdioCollector {} }', root)
        c.event = e
        c.command = ["notify-send", "-a", "Aequalyn", "-i", "office-calendar", "-u", "normal", "-t", "60000"].concat(e.call ? ["-A", "join=" + Tr.t("Join")] : [])
            .concat(["--", e.title || Tr.t("An event"), (m > 0 ? Tr.t("In %1 min, at %2", [m, Tr.date(e.start, "HH:mm")]) : Tr.t("Now, at %1", [Tr.date(e.start, "HH:mm")])) + (e.place ? "\n" + e.place : "")])
        c.stdout.streamFinished.connect(() => { if (c.stdout.text.trim() === "join") root.join(c.event) })
        c.exited.connect(() => c.destroy(1000))
        c.running = true
    }
}
