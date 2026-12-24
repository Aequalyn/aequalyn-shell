import QtQuick
import Quickshell
import Quickshell.Io
import "core"
import "overlay"
import "js/Schema.js" as Schema
import "js/Theme.js" as Theme
import "js/Motion.js" as Motion
import "js/Pointer.js" as Pointer
import "js/Ink.js" as Ink
import "js/Cursor.js" as Cursor
import "root:/plugins/kit"
import "root:/settings"
import "root:/style/Follow.js" as Follow

// Shared brain of Plume, one for the whole shell (niri and labwc; the same file in both):
//   * the settings and the saved looks
//   * where the pointer is, from aequalyn-pointer: one process for the session that prints
//     each move (labwc reports the cursor itself; on niri it follows the pointer's motion
//     and checks where it truly is when it rests)
//   * the pointer's path, its speed, and shakes
//   * the cursor theme, its size and how it hides, written to the compositor's own config
//     (aequalyn-niri-cursor, aequalyn-labwc-cursor), which reloads it at once
//   * the cursor you design: made into a cursor theme (core/CursorForge.qml), worn as
//     XCursor once tools/xcursor.py has drawn it
//   * the effects layer on every screen (overlay/Overlay.qml)
// Loaded by the shell's PluginManager (Plugins.js); the bar button and the control
// center's Cursor page reach it through PlumeHost.
//
// IPC:  qs ipc call plume <toggle|on|off|find|look <key>|nextLook|undo|save <n>|load <n>|
//                          saveNew|cursor <key>|set <key> <value>|themes|status|
//                          exportLook|importLook <text>|settings>
Item {
    id: root

    property var theme: null                  // the shell's palette (ts.theme)
    readonly property string version: "1.1.1"

    // ---- settings ----------------------------------------------------------------
    // What was changed in the settings panel, kept in memory (instant) and saved to
    // ~/.local/state/aequalyn-plume/settings.json. Saved looks go to looks.json next to
    // it, so Reset all never touches them.
    property SettingsStore store: SettingsStore { }
    property SettingsStore looksStore: SettingsStore { fileName: "looks.json" }
    // what the pointer was before Plume changed it, to put back with "As the system sets it"
    property SettingsStore pointerStore: SettingsStore { fileName: "pointer.json" }
    readonly property var local: store.values

    // the defaults every setting starts from (js/Schema.js)
    readonly property var shellSettings: ({})
    readonly property var cfg: Schema.resolve(root.shellSettings, store.values)

    function setSetting(key, value) {
        const v = Schema.cleanValue(key, value)
        // the bar's look can only be worn by the cursor made here: it is put on with it
        if (key === "followStyle" && v !== "own" && !root.ownCursor) store.setMany({ followStyle: v, pointerTheme: Schema.MINE })
        else store.set(key, v)
        if (Schema.SHAPED.indexOf(key) >= 0) AequalynSettings.touched("cursor")
    }

    // The settings as they are worn: yours, with the theme's, the bar's or a dock's on top
    // where they follow (the Follow tab). Everything drawn is drawn from these.
    readonly property var followPal: KitFollow.colors("cursor", root.cfg.followColors)
    readonly property var followSource: KitFollow.source("cursor", root.cfg.followStyle)
    readonly property var worn: {
        const out = Object.assign({}, root.cfg)
        if (root.followSource) Object.assign(out, Follow.cursor(root.followSource))
        if (root.followPal) {
            Object.assign(out, Follow.cursorColors(root.cfg, root.followSource !== null))
            out.colorMode = Follow.effectColors(root.followPal.mode, root.cfg.colorMode)
        }
        return out
    }

    // ---- looks --------------------------------------------------------------------
    function current() { return Schema.resolve(root.shellSettings, store.values) }

    readonly property var slots: {
        const raw = looksStore.values.slots
        const out = []
        for (let i = 0; i < Schema.SLOTS; i++) out.push(Array.isArray(raw) ? Schema.cleanSettings(raw[i]) : null)
        return out
    }
    readonly property bool canUndo: !!Schema.cleanSettings(looksStore.values.undo)

    // Put on a look (a ready made one by key, or a set of values), or with `all` a whole
    // saved place, every setting in it. Everything as it was before is kept, so it can
    // be undone.
    function wear(look, all) {
        const clean = all ? Schema.cleanSettings(look) : Schema.cleanLook(look)
        if (!clean) return false
        looksStore.set("undo", Schema.settingsOf(current()))
        store.setMany(clean)
        return true
    }
    function applyLook(key) { return wear(Schema.lookSet(key)) }
    // a ready made cursor, put on
    function wearCursor(key) {
        const set = Schema.cursorLookSet(key)
        if (!set) return false
        looksStore.set("undo", Schema.settingsOf(current()))
        // a cursor picked by hand is worn as it is, not in the bar's shape
        store.setMany(Object.assign({ followStyle: "own" }, set))
        AequalynSettings.touched("cursor")
        return true
    }
    function stepLook(d) {
        const keys = Schema.lookOptions
        const i = keys.indexOf(Schema.lookNow(current()))
        const next = keys[((i < 0 ? (d > 0 ? -1 : 0) : i) + d + keys.length) % keys.length]
        return applyLook(next) ? next : ""
    }
    function nextLook() { return stepLook(1) }
    function undoLook() {
        const back = Schema.cleanSettings(looksStore.values.undo)
        if (!back) return false
        looksStore.set("undo", null)
        store.setMany(back)
        return true
    }
    function setSlot(n, look) {
        const list = []
        for (let i = 0; i < Schema.SLOTS; i++) list.push(slots[i])
        list[n] = look
        looksStore.set("slots", list)
    }
    function saveSlot(n) {
        if (!(n >= 0 && n < Schema.SLOTS)) return false
        setSlot(n, Schema.settingsOf(current()))
        return true
    }
    function saveNew() {
        const free = slots.indexOf(null)
        return free >= 0 && saveSlot(free) ? free : -1
    }
    function loadSlot(n) { return n >= 0 && n < Schema.SLOTS && !!slots[n] && wear(slots[n], true) }
    function clearSlot(n) { if (n >= 0 && n < Schema.SLOTS) setSlot(n, null) }
    function exportLook() { return JSON.stringify(Schema.lookOf(current())) }
    function importLook(text) {
        if (typeof text !== "string" || text.length > 8192) return false
        try { return wear(JSON.parse(text)) } catch (e) { return false }
    }

    // a saved place to put on at every login
    property bool startedLook: false
    Connections {
        target: root.store
        function onLoadedChanged() { root.startup() }
    }
    Connections {
        target: root.looksStore
        function onLoadedChanged() { root.startup() }
    }
    Connections {
        target: root.pointerStore
        function onLoadedChanged() { root.startup() }
    }
    function startup() {
        if (startedLook || !store.loaded || !looksStore.loaded || !pointerStore.loaded) return
        startedLook = true
        const n = parseInt(cfg.startLook)
        if (n >= 1 && n <= Schema.SLOTS && slots[n - 1]) wear(slots[n - 1], true)
        applyPointer()
        // not worn, but GTK still points at it (the shell stopped before it was put back)
        if (!ownCursor) { forge.retire(""); restoreGtk() }
    }

    // ---- the theme's colors -------------------------------------------------------
    // For the Theme palette and Window border color modes: the shell theme's own colors,
    // and the active window border from the colours Aequalyn writes for the compositor
    // (niri: ~/.config/niri/aequalyn/colors.kdl, labwc: ~/.config/labwc/themerc-override).
    // Only #rrggbb values and an angle are taken.
    function hexOf(c) {
        if (!c) return ""
        const h = (v) => ("0" + Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16)).slice(-2)
        return "#" + h(c.r) + h(c.g) + h(c.b)
    }
    readonly property color accentColor: root.theme ? root.theme.accentPrimary : "#7aa2f7"
    readonly property color textColor: root.theme ? root.theme.textPrimary : "#e0e0e0"
    readonly property color backColor: root.theme ? root.theme.bgBase : "#141414"
    readonly property var themePalette: root.theme
        ? [root.theme.accentPrimary, root.theme.accentCyan, root.theme.accentGreen, root.theme.accentOrange,
           root.theme.accentRed, root.theme.textPrimary].map(c => root.hexOf(c)).filter(h => h !== "")
        : []
    property var luaBorder: ({ colors: [], angle: 0 })
    readonly property var borderColors: luaBorder.colors.length > 0 ? luaBorder.colors : themePalette.slice(0, 2)
    readonly property real borderAngle: luaBorder.colors.length > 0 ? luaBorder.angle : 45

    function fileText(fv) {
        try { const t = typeof fv.text === "function" ? fv.text() : fv.text; return typeof t === "string" ? t : "" } catch (e) { return "" }
    }
    FileView {
        id: borderLua
        printErrors: false                  // rewritten whole on every theme switch
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config"))
              + (root.onNiri ? "/niri/aequalyn/colors.kdl" : "/labwc/themerc-override")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.luaBorder = root.parseBorder(root.fileText(borderLua))
        onLoadFailed: root.luaBorder = ({ colors: [], angle: 0 })
    }

    // niri: the border { } block's active-gradient (from, to, angle) or active-color, else
    // the focus ring's; labwc: window.active.border.color
    function parseBorder(text) {
        const out = { colors: [], angle: 0 }
        if (typeof text !== "string" || text.length > 65536) return out
        if (!root.onNiri) {
            const m = /window\.active\.border\.color:\s*#([0-9a-fA-F]{6})/.exec(text)
            if (m) out.colors.push("#" + m[1].toLowerCase())
            return out
        }
        for (const name of ["border", "focus-ring"]) {
            const b = new RegExp("(^|[\\s{])" + name + "\\s*\\{([^{}]*)\\}").exec(text)
            if (!b) continue
            const g = /active-gradient\s+([^\n]*)/.exec(b[2])
            if (g) {
                const from = /from="#([0-9a-fA-F]{6})/.exec(g[1]), to = /to="#([0-9a-fA-F]{6})/.exec(g[1])
                const ang = /angle=(-?[0-9]{1,3})/.exec(g[1])
                if (from) out.colors.push("#" + from[1].toLowerCase())
                if (to) out.colors.push("#" + to[1].toLowerCase())
                if (ang) out.angle = parseFloat(ang[1])
            }
            const c = /active-color\s+"#([0-9a-fA-F]{6})/.exec(b[2])
            if (out.colors.length === 0 && c) out.colors.push("#" + c[1].toLowerCase())
            if (out.colors.length > 0) return out
        }
        return out
    }

    // the colors the effects are painted with, as [r, g, b]
    function hexes(list) {
        const out = []
        for (const h of list || []) { const c = Ink.hex(h); if (c) out.push(c) }
        return out
    }
    function rgb(c) { return [c.r * 255, c.g * 255, c.b * 255] }
    readonly property var colorCtx: ({
        accent: rgb(root.accentColor),
        foreground: rgb(root.textColor),
        background: rgb(root.backColor),
        palette: hexes(root.themePalette),
        border: hexes(root.borderColors),
        custom: Ink.hex(root.cfg.customColor),
        custom2: Ink.hex(root.cfg.customColor2),
        borderAngle: root.borderAngle
    })

    // the same, as they are worn
    readonly property var wornColors: {
        const p = root.followPal
        if (!p) return root.colorCtx
        const own = hexes(p.spectrum), bor = hexes(p.borders)
        return Object.assign({}, root.colorCtx, {
            accent: Ink.hex(p.ac), foreground: Ink.hex(p.fg), background: Ink.hex(p.bg),
            palette: own, border: bor.length > 0 ? bor : (own.length > 0 ? own.slice(0, 2) : [Ink.hex(p.ac)])
        })
    }

    // ---- the pointer: where it is -------------------------------------------------------
    // aequalyn-pointer prints "x y" on every move, in the layout coordinates the screens
    // use. It runs while the effects are on; if it stops it is started again, a little
    // later each time, and after five quick failures it is left off (no input access).
    readonly property bool onNiri: (Quickshell.env("NIRI_SOCKET") || "") !== ""
    readonly property string compositor: onNiri ? "niri" : "labwc"
    property var latest: null                       // the last place reported, { x, y }
    property int failures: 0
    property double startedAt: 0
    readonly property bool pointerOk: root.failures < 5

    // on a light desktop the effects are off until you turn them on yourself
    readonly property bool effectsOn: root.cfg.enabled && (!AequalynSettings.light || root.local.enabled === true)
    readonly property bool tracking: root.effectsOn && root.pointerOk
    property var motion: Motion.fresh()

    // a frame: the overlays repaint when this changes
    property int frame: 0
    property double now: Date.now()
    property double lastFrame: Date.now()
    property real dt: 1 / 60
    property real moved: 0
    property bool overlayBusy: false              // an effect is still animating on its own
    property double findAt: -1e9                  // when the last find burst started
    readonly property real life: root.cfg.trailLife / 100

    function take(line) {
        const m = /^(-?\d+(?:\.\d+)?) (-?\d+(?:\.\d+)?)$/.exec(String(line).trim())
        if (!m) return
        root.latest = { x: parseFloat(m[1]), y: parseFloat(m[2]) }
    }
    // every frame, as Hyprland is asked every frame: a pointer at rest is the same place
    // again, which lets its speed settle
    function advance() {
        if (!root.latest) return
        if (Motion.add(root.motion, root.latest.x, root.latest.y, Date.now()) && root.cfg.shake
                && Motion.shaken(root.motion, Date.now(), root.cfg.shakeSensitivity))
            root.find()
    }

    Process {
        id: pointerProc
        command: root.onNiri ? ["aequalyn-niri-cursor", "pointer"] : ["aequalyn-pointer"]
        running: root.tracking && !pointerRetry.running
        onStarted: root.startedAt = Date.now()
        onExited: function(code, status) {
            // ran a good while: a passing hiccup, not a failure
            root.failures = Date.now() - root.startedAt > 30000 ? 1 : root.failures + 1
            if (root.failures >= 5) console.warn("Plume: aequalyn-pointer keeps stopping; the effects are off")
            else pointerRetry.restart()
        }
        stdout: SplitParser { onRead: data => root.take(data) }
        stderr: SplitParser { onRead: data => console.warn("Plume: " + data) }
    }
    Timer { id: pointerRetry; interval: 1000 * root.failures }

    // Each tick asks where the pointer is and advances the effects. While the pointer
    // rests and nothing animates, it only checks a few times a second.
    readonly property bool resting: Motion.stillFor(root.motion, root.now) > root.life + 0.6
                                    && !root.overlayBusy && root.now - root.findAt > 1600
    Timer {
        id: ticker
        // an effect that moves on its own around a resting pointer needs no more than 30
        interval: root.resting ? 125
            : (Motion.stillFor(root.motion, root.now) > root.life + 0.6 ? 33 : Math.round(1000 / (AequalynSettings.light ? 30 : Number(root.cfg.fps))))
        repeat: true
        running: root.tracking
        onTriggered: root.tick()
    }
    function tick() {
        const t = Date.now()
        root.dt = Math.min(0.25, (t - root.lastFrame) / 1000)
        root.lastFrame = t
        root.now = t
        root.advance()
        Motion.prune(root.motion, t, root.life)
        root.moved = root.motion.moved
        root.motion.moved = 0
        root.frame++
    }

    function find() { root.findAt = Date.now() }

    // ---- the pointer: theme, size and hiding ------------------------------------------------
    property var cursorThemes: []
    property string appliedCursor: ""

    function scanThemes() {
        const dirs = Pointer.iconDirs(Quickshell.env("HOME") || "", Quickshell.env("XDG_DATA_HOME") || "")
        themeScan.start(Pointer.scanArgs(dirs))
    }
    Run {
        id: themeScan
        seconds: 20
        maxOut: 262144
        onDone: function(code, out, err) { root.cursorThemes = Pointer.parseThemes(out) }
    }

    // The theme the session started with, to go back to.
    function systemCursor() {
        const env = Quickshell.env("XCURSOR_THEME") || ""
        const t = Pointer.baseTheme(env, pointerStore.values.baseTheme)
        if (t === env && t !== "default" && pointerStore.values.baseTheme !== t) pointerStore.set("baseTheme", t)
        const s = parseInt(Quickshell.env("XCURSOR_SIZE") || "24")
        return { theme: t, size: s >= 8 && s <= 256 ? s : 24 }
    }

    // ---- the cursor made here -----------------------------------------------------------
    // The settings make a design; the design is made into a cursor theme in
    // ~/.local/share/icons/plume-a (or plume-b, the two taking turns so the compositor always
    // loads it fresh), drawn as XCursor (all niri and labwc read), and then worn. Theme
    // colors in it follow the shell's theme.
    readonly property bool ownCursor: root.cfg.pointerTheme === Schema.MINE
    readonly property var cursorDesign: Cursor.design(root.worn, root.wornColors)
    readonly property string cursorKey: Cursor.key(root.cursorDesign)
    readonly property string cursorArrow: Cursor.svgFor("left_ptr", root.cursorDesign)
    readonly property var cursorHot: Cursor.hotspot(Cursor.glyphFor("left_ptr", root.cursorDesign), root.cursorDesign)

    // for the terminals that wear the same
    WornFile { svc: root }

    CursorForge {
        id: forge
        worn: typeof root.pointerStore.values.cursorSlot === "string" ? root.pointerStore.values.cursorSlot : ""
        onBuilt: function(name, key) {
            root.pointerStore.set("cursorSlot", name)
            root.applyPointer()
        }
        onXcursorMade: function(name, size) {
            if (!root.ownCursor || name !== forge.builtName || size !== root.cfg.pointerSize) return
            root.xcursorReady = root.xcursorKey
            root.wearGtk(name, size)
            root.applyPointer()
        }
    }
    readonly property string cursorStatus: forge.error !== "" ? forge.error
        : (forge.busy || (root.ownCursor && root.xcursorKey !== "" && root.xcursorReady !== root.xcursorKey)
           ? "Making your cursor…" : "")
    Timer {
        id: forgeDelay
        interval: 350
        onTriggered: root.applyPointer()
    }
    onCursorKeyChanged: if (startedLook && ownCursor) forgeDelay.restart()

    property string xcursorKey: ""            // the cursor asked to be drawn as XCursor
    property string xcursorReady: ""          // and the one that is

    function applyPointer() {
        if (!store.loaded) return
        let theme = "", size = 0
        if (root.ownCursor) {
            if (forge.builtKey !== root.cursorKey || forge.builtName === "") {
                forge.build(root.cursorDesign, root.cursorKey, systemCursor().theme)
                return                          // worn once it is made (onBuilt)
            }
            // niri and labwc wear XCursor only: worn once it is drawn (onXcursorMade)
            const xk = forge.builtName + "|" + root.cursorKey + "|" + root.cfg.pointerSize
            if (root.xcursorKey !== xk) {
                root.xcursorKey = xk
                forge.xcursor(forge.builtName, root.cfg.pointerSize)
            }
            if (root.xcursorReady !== xk) return
            theme = forge.builtName
            size = root.cfg.pointerSize
        } else if (root.cfg.pointerTheme !== "") {
            theme = root.cfg.pointerTheme
            size = root.cfg.pointerSize
        }
        const argv = Pointer.applyArgs(root.compositor, theme, size, root.cfg.hideTyping, root.cfg.hideAfter)
        if (!argv) return
        const key = argv.join("|")
        if (key === root.appliedCursor) return
        root.appliedCursor = key
        // Nothing of Plume's to wear and nothing worn before: the compositor's config stays
        // untouched. Otherwise the file is written (the helper skips one that is the same).
        const ours = theme !== "" || (root.onNiri && (root.cfg.hideTyping === "on" || root.cfg.hideAfter !== "keep"))
        if (!ours && pointerStore.values.changed !== true) return
        if (cursorRun.running) { root.appliedCursor = ""; applyAgain.restart(); return }
        cursorRun.start(argv)
        pointerStore.set("changed", ours)
    }
    Timer { id: applyAgain; interval: 300; onTriggered: root.applyPointer() }
    readonly property string pointerKey: [cfg.pointerTheme, cfg.pointerSize, cfg.hideAfter, cfg.hideTyping].join("|")
    onPointerKeyChanged: if (startedLook) Qt.callLater(applyPointer)
    // While the cursor made here is not worn, its folders are no themes, so it is never
    // picked by itself
    onOwnCursorChanged: if (startedLook && !ownCursor) { forge.retire(""); root.xcursorKey = ""; root.xcursorReady = ""; restoreGtk() }

    // ---- GTK's cursor ---------------------------------------------------------------
    // GTK 3 programs (WebKitGTK apps among them) draw the cursor themselves from GTK's
    // cursor theme rather than asking the compositor, so the XCursor copy is worn there too.
    // GTK's own theme and size are remembered the first time, and put back when the cursor
    // made here is taken off.
    property var gtkQueue: []                // [{ argv, get }]
    function wearGtk(name, size) {
        const saved = pointerStore.values
        const q = []
        if (typeof saved.gtkTheme !== "string")
            q.push({ argv: Pointer.gtkGetArgs("cursor-theme"), get: "cursor-theme" },
                   { argv: Pointer.gtkGetArgs("cursor-size"), get: "cursor-size" })
        q.push({ argv: Pointer.gtkSetArgs("cursor-theme", name) }, { argv: Pointer.gtkSetArgs("cursor-size", size) })
        queueGtk(q)
    }
    function restoreGtk() {
        const saved = pointerStore.values
        if (typeof saved.gtkTheme !== "string") return
        const q = [{ argv: Pointer.gtkSetArgs("cursor-theme", saved.gtkTheme) }]
        if (typeof saved.gtkSize === "number") q.push({ argv: Pointer.gtkSetArgs("cursor-size", saved.gtkSize) })
        queueGtk(q)
        pointerStore.set("gtkTheme", null)
        pointerStore.set("gtkSize", null)
    }
    function queueGtk(items) {
        root.gtkQueue = root.gtkQueue.concat(items.filter((i) => i.argv))
        if (!gtkRun.running) nextGtk()
    }
    function nextGtk() {
        if (root.gtkQueue.length === 0) return
        gtkRun.start(root.gtkQueue[0].argv)
    }
    Run {
        id: gtkRun
        seconds: 5
        maxOut: 1024
        onDone: function(code, out, err) {
            const item = root.gtkQueue[0]
            root.gtkQueue = root.gtkQueue.slice(1)
            if (item && item.get && code === 0) {
                // only the first reading counts: a later one may already be ours
                const v = Pointer.parseGsetting(item.get, out)
                const k = item.get === "cursor-theme" ? "gtkTheme" : "gtkSize"
                if (v !== null && root.pointerStore.values[k] === undefined) root.pointerStore.set(k, v)
            }
            root.nextGtk()
        }
    }

    Run { id: cursorRun; seconds: 10; maxOut: 4096 }

    Component.onCompleted: {
        scanThemes()
        PlumeHost.svc = root
    }

    Component.onDestruction: {
        if (PlumeHost.svc === root) PlumeHost.svc = null
        putBackGtk()
    }

    // The shell stops (a restart, the plugin turned off or removed): GTK's own cursor goes
    // back right away, so GTK programs never point at a folder that's no theme. The values
    // stay remembered, and the next start wears the copy again once it's made.
    function putBackGtk() {
        const saved = pointerStore.values
        if (!root.ownCursor || typeof saved.gtkTheme !== "string") return
        const theme = Pointer.gtkSetArgs("cursor-theme", saved.gtkTheme)
        const size = typeof saved.gtkSize === "number" ? Pointer.gtkSetArgs("cursor-size", saved.gtkSize) : null
        if (theme) Quickshell.execDetached(theme)
        if (size) Quickshell.execDetached(size)
    }

    // ---- the effects layer ---------------------------------------------------------
    // (a component, not a file path: the shell only knows the types of folders it imports)
    Loader {
        active: root.tracking
        sourceComponent: Component { Overlay { } }
        onLoaded: item.svc = root
        onStatusChanged: if (status === Loader.Error) console.warn("Plume: the effects layer could not load")
    }

    // ---- ipc: qs ipc call plume <function> -----------------------------------------------
    IpcHandler {
        target: "plume"

        function status(): string {
            return JSON.stringify({
                effects: root.cfg.enabled, trail: root.cfg.trail, halo: root.cfg.halo,
                colors: root.cfg.colorMode, look: Schema.lookNow(root.current()),
                pointer: { x: root.motion.x, y: root.motion.y, speed: Math.round(root.motion.speed) },
                pointerSource: root.pointerOk ? (root.onNiri ? "motion" : "capture") : "off", cursorThemes: root.cursorThemes.length,
                cursor: root.ownCursor ? (forge.builtName || "making") : (root.cfg.pointerTheme || "as the system sets it")
            })
        }
        function toggle(): string { root.setSetting("enabled", !root.cfg.enabled); return root.cfg.enabled ? "on" : "off" }
        function on(): string { root.setSetting("enabled", true); return "on" }
        function off(): string { root.setSetting("enabled", false); return "off" }
        function find(): string { root.find(); return "ok" }
        function look(key: string): string { return root.applyLook(key) ? "ok" : "unknown look" }
        function nextLook(): string { return root.nextLook() }
        function undo(): string { return root.undoLook() ? "ok" : "nothing to undo" }
        function save(slot: int): string { return root.saveSlot(slot - 1) ? "ok" : "slots are 1 to " + Schema.SLOTS }
        function saveNew(): string { const n = root.saveNew(); return n >= 0 ? String(n + 1) : "no free slot" }
        function load(slot: int): string { return root.loadSlot(slot - 1) ? "ok" : "empty slot" }
        function exportLook(): string { return root.exportLook() }
        function importLook(json: string): string { return root.importLook(json) ? "ok" : "not a look" }
        function themes(): string { return root.cursorThemes.join("\n") }
        function cursor(key: string): string { return root.wearCursor(key) ? "ok" : "unknown cursor" }
        // the control center's Cursor page
        function settings(): void { PlumeHost.openSettings() }
        function set(key: string, value: string): string {
            if (!Schema.byKey[key]) return "unknown setting"
            root.setSetting(key, value)
            return JSON.stringify(root.cfg[key])
        }
    }
}
