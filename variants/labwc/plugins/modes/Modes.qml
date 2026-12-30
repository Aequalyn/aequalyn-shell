// Modes (Super + Alt + M): what the computer is for right now. One key sets do not disturb,
// keep awake, the power profile and a wallpaper together, for an hour, for two or until you end
// it, and ending it puts everything back as it was.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "root:/plugins/kit"
import "root:/plugins/notifications"
import "root:/plugins/idleInhibitor"
import "root:/i18n"
import "Modes.js" as ModeList

Scope {
    id: root
    property var theme: null
    readonly property var list: ModeList.list
    KitStore { id: store; pluginId: "modes" }
    readonly property var settingsStore: store
    // a mode as you set it: its own choices over what it starts with
    function of(id) { return ModeList.of(id, store.values[id]) }
    function change(id, patch) { store.set(id, Object.assign({}, store.values[id] || {}, patch)) }

    // the running one, and how things were before it: kept in the file, so a restart loses neither
    readonly property var run: store.values.run && root.of(store.values.run.id) ? store.values.run : null
    readonly property var current: run ? root.of(run.id) : null
    property int left: 0
    readonly property var profiles: ({ performance: PowerProfile.Performance, balanced: PowerProfile.Balanced, saver: PowerProfile.PowerSaver })

    function begin(id, minutes) {
        const m = root.of(id)
        if (!m || !store.loaded) return
        const until = minutes > 0 ? Date.now() + minutes * 60000 : 0
        if (root.run && root.run.id === id) { store.set("run", Object.assign({}, root.run, { until: until })); root.tick(); return }
        // from one mode to another: how it was before the first
        const was = root.run ? root.run.was : { dnd: NotificationService.doNotDisturb, awake: CaffeineService.active, power: PowerProfiles.profile, wallpaper: "" }
        store.set("run", { id: id, until: until, was: was })
        NotificationService.doNotDisturb = m.dnd === true || (m.id === "personal" ? false : was.dnd)
        CaffeineService.active = m.awake === true || was.awake
        PowerProfiles.profile = m.power !== "" && root.profiles[m.power] !== undefined ? root.profiles[m.power] : was.power
        if (m.wallpaper !== "") { if (was.wallpaper === "") keepWall.start(["aequalyn-wallpaper", "status"]); else root.wall(m.wallpaper) }
        else if (was.wallpaper !== "") root.wall(was.wallpaper)
        root.tick()
    }
    function end(timeUp) {
        const r = root.run
        if (!r) return
        store.set("run", null)
        NotificationService.doNotDisturb = r.was.dnd === true
        CaffeineService.active = r.was.awake === true
        if (r.was.power !== undefined) PowerProfiles.profile = r.was.power
        if (r.was.wallpaper) root.wall(r.was.wallpaper)
        if (timeUp) KitHost.notify(Tr.t("%1 is over", [Tr.t(root.of(r.id).name)]), Tr.t("Everything is back as it was."))
    }
    function wall(file) { Quickshell.execDetached(["aequalyn-wallpaper", "set", file]) }
    // the wallpaper before the mode, then the mode's own
    KitRun {
        id: keepWall
        onDone: (code, out) => {
            if (!root.run) return
            let file = ""
            try { file = String(JSON.parse(out).current || "") } catch (e) {}
            if (file !== "") store.set("run", Object.assign({}, root.run, { was: Object.assign({}, root.run.was, { wallpaper: file }) }))
            if (root.current.wallpaper !== "") root.wall(root.current.wallpaper)
        }
    }
    // the wallpaper showing now becomes a mode's
    property string wallFor: ""
    function takeWallpaper(id) { root.wallFor = id; takeWall.start(["aequalyn-wallpaper", "status"]) }
    KitRun {
        id: takeWall
        onDone: (code, out) => { try { const f = String(JSON.parse(out).current || ""); if (f !== "") root.change(root.wallFor, { wallpaper: f }) } catch (e) {} }
    }
    function tick() {
        if (!root.run || !root.run.until) { root.left = 0; return }
        root.left = Math.max(0, Math.ceil((root.run.until - Date.now()) / 60000))
        if (Date.now() >= root.run.until) root.end(true)
    }
    Timer { interval: 15000; repeat: true; triggeredOnStart: true; running: !!root.run; onTriggered: root.tick() }

    KitPanel {
        id: panel
        theme: root.theme
        name: "modes"
        icon: root.current ? root.current.icon : "\u{F062E}"
        title: root.current ? (root.left > 0 ? Tr.t("%1: %2 min left", [Tr.t(root.current.name), root.left]) : Tr.t("%1 is on", [Tr.t(root.current.name)])) : "Modes"
        input: false
        panelHeight: 430
        countText: ""
        items: (root.current ? [{ icon: "\u{F04DB}", title: "End it now", sub: "Everything goes back as it was", act: "end" }] : [])
            .concat(root.list.map(m => { const o = root.of(m.id); return { icon: m.icon, title: m.name, id: m.id,
                sub: [o.dnd ? Tr.t("Do not disturb") : "", o.awake ? Tr.t("Keep awake") : "", o.power === "performance" ? Tr.t("Performance") : o.power === "saver" ? Tr.t("Power saver") : "",
                      o.wallpaper !== "" ? Tr.t("Its own wallpaper") : ""].filter(x => x !== "").join("  ·  ") } }))
        hints: [["Enter", "start"], ["1", "for 1 hour"], ["2", "for 2 hours"], ["Esc", "close"]]
        actions: [{ key: "settings", label: "Settings" }]
        onAction: key => { panel.open = false; KitHost.openSettings("modes") }
        onKeyPressed: event => {
            const it = panel.items[panel.current]
            if (it && it.id && (event.key === Qt.Key_1 || event.key === Qt.Key_2)) { root.begin(it.id, event.key === Qt.Key_1 ? 60 : 120); panel.open = false; event.accepted = true }
        }
        onActivated: item => {
            if (!item) return
            if (item.act === "end") root.end(false); else root.begin(item.id, 0)
            panel.open = false
        }
    }
    function toggle() { panel.toggle() }
    IpcHandler {
        target: "modes"
        function toggle(): void { panel.toggle() }
        function start(id: string, minutes: int): void { root.begin(id, minutes) }
        function end(): void { root.end(false) }
        // the wallpaper showing now becomes that mode's own
        function wallpaper(id: string): void { if (root.of(id)) root.takeWallpaper(id) }
        function now(): string { return root.run ? root.run.id : "" }
    }
    Component.onCompleted: KitHost.register("modes", root)
    Component.onDestruction: KitHost.unregister("modes", root)
}
