// Tidy files: puts files away by the rules you made, every ten minutes and a minute after you log
// in. Which folder, which files, how old and where to are in the plugin's settings (the Store);
// aequalyn-tidy does it, and can put everything back.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/plugins/kit"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    KitStore { id: store; pluginId: "tidy"; defaults: ({ rules: [], tell: true, asked: 0 }) }
    readonly property var settingsStore: store
    readonly property var rules: Array.isArray(store.get("rules")) ? store.get("rules").filter(r => r && r.on === true) : []
    Timer { interval: 60000; running: store.loaded; onTriggered: root.go() }
    Timer { interval: 600000; repeat: true; running: root.rules.length > 0; onTriggered: root.go() }

    function go() {
        if (root.rules.some(r => r.ask !== true)) doing.start(["aequalyn-tidy", "run"])
        // the ones that ask: once a day at most
        if (root.rules.some(r => r.ask === true) && Date.now() - Number(store.get("asked")) > 20 * 3600000) looking.start(["aequalyn-tidy", "look"])
    }
    KitRun { id: doing; seconds: 600; maxOut: 4000000; onDone: (code, out) => { if (code === 0) root.did(out) } }
    KitRun { id: looking; seconds: 120; maxOut: 4000000; onDone: (code, out) => {
        let l = []
        try { l = JSON.parse(out) } catch (e) { return }
        const ask = root.rules.filter(r => r.ask === true).map(r => r.id)
        l = l.filter(x => ask.indexOf(x.rule) >= 0)
        if (!l.length || question.running) return
        store.set("asked", Date.now())
        question.command = ["notify-send", "-a", "Aequalyn", "-i", "system-file-manager", "-t", "0", "-A", "yes=" + Tr.t("Put them away"), "-A", "no=" + Tr.t("Not now"), "--",
            Tr.t(l.length === 1 ? "1 file to put away" : "%1 files to put away", [l.length]), root.say(l)]
        question.running = true
    } }
    function say(l) {
        const n = l.slice(0, 3).map(x => x.from.slice(x.from.lastIndexOf("/") + 1) + (x.to ? "" : " → " + Tr.t("the bin")))
        return n.join("\n") + (l.length > 3 ? "\n" + Tr.t("and %1 more", [l.length - 3]) : "")
    }
    Process { id: question; stdout: StdioCollector { onStreamFinished: if (text.trim() === "yes") doing.start(["aequalyn-tidy", "run", "--asked"]) } }
    function did(out) {
        let d = null
        try { d = JSON.parse(out) } catch (e) { return }
        if (!d.done || !d.done.length) return
        const back = () => Quickshell.execDetached(["aequalyn-tidy", "undo", d.id]), title = Tr.t(d.done.length === 1 ? "1 file put away" : "%1 files put away", [d.done.length])
        const undo = KitHost.get("undo")
        if (undo && undo.add) undo.add({ kind: "file", icon: "\u{F00E2}", title: title, sub: d.done[0].from.slice(d.done[0].from.lastIndexOf("/") + 1), undo: back })
        if (store.get("tell") !== true || told.running) return
        told.back = back
        told.command = ["notify-send", "-a", "Aequalyn", "-i", "system-file-manager", "-A", "undo=" + Tr.t("Undo"), "--", title, root.say(d.done)]
        told.running = true
    }
    Process { id: told; property var back: null; stdout: StdioCollector { onStreamFinished: if (text.trim() === "undo" && told.back) told.back() } }

    IpcHandler {
        target: "tidy"
        function run(): void { doing.start(["aequalyn-tidy", "run", "--asked"]) }
        function undo(): void { Quickshell.execDetached(["aequalyn-tidy", "undo"]) }
    }
    Component.onCompleted: KitHost.register("tidy", root)
    Component.onDestruction: KitHost.unregister("tidy", root)
}
