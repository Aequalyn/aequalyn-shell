// A tip a day: one small thing worth knowing, as a message with a button that shows it. For the
// first week, for as many days as you choose, or every day; what you already use is left out.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/plugins/kit"
import "root:/settings"
import "root:/i18n"
import "js/Tips.js" as Tips

Scope {
    id: root
    property var theme: null
    KitStore { id: store; pluginId: "tips"; defaults: ({ period: "week", days: 30, hour: 10, start: 0, last: 0, seen: [], used: [] }) }
    readonly property var settingsStore: store
    function list(k) { const v = store.get(k); return Array.isArray(v) ? v : [] }
    readonly property var cfg: ({ period: String(store.get("period")), days: Math.max(1, Number(store.get("days")) || 30), start: Number(store.get("start")) || 0,
        hour: Number(store.get("hour")) || 0, last: Number(store.get("last")) || 0 })

    Timer { interval: 60000; repeat: true; running: store.loaded; triggeredOnStart: false; onTriggered: root.look() }
    // not the moment you log in: a minute later at the earliest
    function look() {
        const now = new Date()
        if (!root.cfg.start) store.set("start", now.getTime())
        if (Tips.due(root.cfg, now)) root.tell()
    }
    function tell() {
        const tip = Tips.next(root.cfg, root.list("seen"), AequalynSettings.enabledPlugins, root.list("used"))
        store.set("last", Tips.day(new Date()))
        if (!tip || say.running) return
        store.set("seen", root.list("seen").filter(x => x !== tip.id).concat([tip.id]))
        const call = tip.guide && AequalynSettings.enabledPlugins.indexOf("howto") >= 0 ? ["howto", "start", tip.guide] : tip.ipc || null
        say.call = call
        say.command = ["notify-send", "-a", "Aequalyn", "-t", "20000"].concat(call ? ["-A", "show=" + Tr.t("Show me")] : []).concat([Tr.t("Tip of the day"), Tr.t(tip.text)])
        say.running = true
    }
    Process {
        id: say
        property var call: null
        stdout: StdioCollector { onStreamFinished: if (text.trim() === "show" && say.call) Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call"].concat(say.call)) }
    }
    // a part of the shell opened: no tip has to tell about it any more
    Connections {
        target: KitHost
        function onUsed(name) { if (store.loaded && root.list("used").indexOf(name) < 0) store.set("used", root.list("used").concat([name])) }
    }
    // another period begins today
    function begin() { store.set("start", Date.now()); store.set("last", 0) }
    property string period: root.cfg.period + root.cfg.days
    property string before: ""
    onPeriodChanged: { if (store.loaded && root.before !== "" && root.before !== period) root.begin(); root.before = store.loaded ? period : "" }
    Connections { target: store; function onLoadedChanged() { root.before = root.period } }

    IpcHandler {
        target: "tips"
        function now(): void { root.tell() }
        function state(): string { return JSON.stringify([root.cfg, Tips.running(root.cfg, new Date()), root.list("seen"), root.list("used")]) }
    }
    Component.onCompleted: KitHost.register("tips", root)
    Component.onDestruction: KitHost.unregister("tips", root)
}
