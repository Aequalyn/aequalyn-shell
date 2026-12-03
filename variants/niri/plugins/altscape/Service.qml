import QtQuick
import Quickshell
import Quickshell.Io
import "js/Schema.js" as Schema
import "js/Theme.js" as Theme
import "core"
import "root:/plugins/compositor"
import "root:/settings"

// the always-loaded part, on niri. The same service as Hyprland's: it owns the
// settings, keeps the window list fresh from niri's event stream (NiriService) and
// `niri msg -j` (so alt+tab opens instantly), icons, focus/close, the keybind and ipc.
// The switcher (Switcher.qml), the control center's Window switcher page and the bar
// button all read from here.
//
// niri has no release binds, so letting go of Alt is seen by the switcher itself and,
// for a tap quicker than the keybind reaches the shell, by bin/altscape-held.
// Quickshell captures single windows only through Hyprland's protocol: on niri every
// window shows its icon instead of a preview.
//
// IPC:  qs ipc call altscape <open|next|prev|settings|panel|mode <name>|binds|status>
Item {
    id: root

    visible: false

    property var theme: null         // the shell's palette (ts.theme)
    property var overlay: null       // the switcher, set by Altscape.qml
    readonly property var manifest: ({ version: "1.2.0" })

    // opening a link (the About tab's): only plain https addresses, through xdg-open
    function openUrl(url) {
        const u = String(url || "")
        if (!/^https:\/\/[A-Za-z0-9.-]+(\/[A-Za-z0-9._~%!$&'()*+,;=:@\/?#-]*)?$/.test(u) || u.length > 300) return
        opener.command = ["xdg-open", u]
        opener.running = true
    }
    Process { id: opener }

    readonly property string pluginId: "io.github.qempexe.altscape"

    // settings
    SettingsStore { id: settingsStore }
    property alias store: settingsStore
    readonly property var cfg: Schema.resolve(settingsStore.values)

    function setValue(key, value) { settingsStore.set(key, Schema.clean(key, value)) }
    function setMode(name) { if (Schema.modeKeys.indexOf(String(name)) >= 0) setValue("mode", String(name)) }
    function stepMode(d) {
        const keys = Schema.modeKeys
        const i = keys.indexOf(cfg.mode)
        setMode(keys[(Math.max(0, i) + d + keys.length) % keys.length])
    }

    UiState {
        id: ux
        store: settingsStore
        cfg: root.cfg
        barFg: root.theme ? root.theme.textPrimary : "white"
        barBg: root.theme ? root.theme.bgBase : "#121217"
        themeAccent: root.theme ? root.theme.accentPrimary : "transparent"
        themeUrgent: root.theme ? root.theme.accentRed : "#e06c75"
        fontName: AequalynSettings.monoFont
        borderColors: root.borderColors
        borderAngle: root.borderAngle
        onOpenSwitcherRequested: root.openSwitcher("open")
    }
    property alias ui: ux


    // ---- the theme's window border ----------------------------------------------------
    // For the window outline: the active border's colours and angle, from the colours
    // Aequalyn writes for niri (~/.config/niri/aequalyn/colors.kdl). Only #rrggbb values
    // and an angle are taken from it.
    property var kdlBorder: ({ colors: [], angle: 0 })
    readonly property var borderColors: kdlBorder.colors
    readonly property real borderAngle: kdlBorder.angle
    function readText(fv) {
        try { return String(typeof fv.text === "function" ? fv.text() : fv.text) } catch (e) { return "" }
    }
    // border { active-color "#rrggbb" } or active-gradient from="#.." to="#.." angle=N;
    // the border block wins over the focus ring's
    function parseKdlBorder(text) {
        const out = { colors: [], angle: 0 }
        if (typeof text !== "string" || text.length > 65536) return out
        const blocks = []
        const b = /\bborder\s*\{([^}]*)\}/.exec(text)
        if (b) blocks.push(b[1])
        const f = /\bfocus-ring\s*\{([^}]*)\}/.exec(text)
        if (f) blocks.push(f[1])
        for (let i = 0; i < blocks.length && out.colors.length === 0; i++) {
            const g = /active-gradient\s+([^\n]*)/.exec(blocks[i])
            if (g) {
                const from = /from\s*=\s*"#([0-9a-fA-F]{6})/.exec(g[1])
                const to = /to\s*=\s*"#([0-9a-fA-F]{6})/.exec(g[1])
                const ang = /angle\s*=\s*(-?[0-9]{1,3})/.exec(g[1])
                if (from) out.colors.push("#" + from[1].toLowerCase())
                if (to) out.colors.push("#" + to[1].toLowerCase())
                if (ang) out.angle = parseFloat(ang[1])
                if (out.colors.length > 0) break
            }
            const c = /active-color\s+"#([0-9a-fA-F]{6})/.exec(blocks[i])
            if (c) out.colors.push("#" + c[1].toLowerCase())
        }
        return out
    }
    FileView {
        id: borderKdl
        printErrors: false                  // rewritten whole on every theme switch
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/niri/aequalyn/colors.kdl"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.kdlBorder = root.parseKdlBorder(root.readText(borderKdl))
        onLoadFailed: root.kdlBorder = ({ colors: [], angle: 0 })
    }

    // window list
    property var info: ({ windows: [], workspaces: [], focusedMonitor: "", activeWorkspace: 1, activeByMonitor: ({}) })
    property bool ready: false
    readonly property int windowCount: info.windows.length

    signal windowsUpdated()

    function refresh() {
        if (snapshot.running) { refreshAgain = true; return }
        snapshot.running = true
    }
    property bool refreshAgain: false

    Process {
        id: snapshot
        command: ["sh", "-c",
            "printf '{\"windows\":'; niri msg -j windows 2>/dev/null || printf '[]';"
            + " printf ',\"workspaces\":'; niri msg -j workspaces 2>/dev/null || printf '[]';"
            + " printf ',\"outputs\":'; niri msg -j outputs 2>/dev/null || printf '{}';"
            + " printf ',\"focused\":'; niri msg -j focused-output 2>/dev/null || printf 'null'; printf '}'"]
        stdout: StdioCollector {
            onStreamFinished: root.absorbSnapshot(text)
        }
        onExited: {
            if (root.refreshAgain) { root.refreshAgain = false; Qt.callLater(root.refresh) }
        }
    }

    function num(v, d) { const n = Number(v); return Number.isFinite(n) ? n : d }
    function pair(v) { return Array.isArray(v) && v.length >= 2 ? [root.num(v[0], 0), root.num(v[1], 0)] : null }

    // niri msg -j {windows, workspaces, outputs, focused-output} -> the shape Model.js
    // builds from (the same as Hyprland's). Workspaces get a number that sorts by
    // screen (left to right) and then by their place on it, since niri's ids only
    // say in which order they were made.
    function parseSnapshot(snap) {
        const outs = snap.outputs && typeof snap.outputs === "object" ? snap.outputs : {}
        const boxes = {}
        const names = []
        for (const k in outs) {
            const o = outs[k]
            const l = o ? o.logical : null
            if (!l) continue
            const name = String(o.name || k)
            boxes[name] = { x: root.num(l.x, 0), y: root.num(l.y, 0),
                            w: Math.max(1, root.num(l.width, 1920)), h: Math.max(1, root.num(l.height, 1080)) }
            names.push(name)
        }
        names.sort((a, b) => boxes[a].x - boxes[b].x || boxes[a].y - boxes[b].y || (a < b ? -1 : 1))

        const wsList = Array.isArray(snap.workspaces) ? snap.workspaces : []
        let focusedName = snap.focused && snap.focused.name ? String(snap.focused.name) : ""
        if (focusedName === "") {
            const fw = wsList.find(w => w && w.is_focused)
            if (fw && fw.output) focusedName = String(fw.output)
        }
        if (focusedName === "" && names.length > 0) focusedName = names[0]
        const fallbackBox = boxes[focusedName] || (names.length > 0 ? boxes[names[0]] : { x: 0, y: 0, w: 1920, h: 1080 })

        const wsById = {}
        const workspaces = []
        const activeByMonitor = {}
        let activeWorkspace = 1
        for (let i = 0; i < wsList.length; i++) {
            const w = wsList[i]
            if (!w || w.id === undefined) continue
            const out = String(w.output || "")
            const oi = Math.max(0, names.indexOf(out))
            const idx = Math.max(1, Math.round(root.num(w.idx, 1)))
            const n = (oi + 1) * 100 + idx
            const nm = String(w.name || "")
            const label = nm !== "" ? nm : "Workspace " + idx
            const b = boxes[out] || fallbackBox
            wsById[w.id] = { n: n, name: nm, label: label, monitor: out, box: b, activeWin: w.active_window_id }
            workspaces.push({ id: n, name: nm, label: label, monitor: out, special: false, aspect: b.w / b.h })
            if (w.is_active) activeByMonitor[out] = n
            if (w.is_focused) activeWorkspace = n
        }
        if (activeByMonitor[focusedName] !== undefined && !wsList.some(w => w && w.is_focused))
            activeWorkspace = activeByMonitor[focusedName]

        const src = (Array.isArray(snap.windows) ? snap.windows : []).filter(w => w && w.id !== undefined && wsById[w.workspace_id])

        // most recently focused first: the focused one, then by niri's focus timestamps
        const stamp = w => {
            const t = w.focus_timestamp
            return t ? root.num(t.secs, 0) * 1e9 + root.num(t.nanos, 0) : -1
        }
        const ranked = src.slice().sort((a, b) => {
            if (!!a.is_focused !== !!b.is_focused) return a.is_focused ? -1 : 1
            return stamp(b) - stamp(a)
        })
        const rank = {}
        for (let r = 0; r < ranked.length; r++) rank[ranked[r].id] = r

        // where each tiled window sits: its column's left edge (columns as wide as
        // their widest tile), its place down the column, scrolled so the
        // workspace's active window is on screen
        const colX = {}
        const perWs = {}
        for (const w of src) (perWs[w.workspace_id] = perWs[w.workspace_id] || []).push(w)
        for (const wsId in perWs) {
            const widths = {}
            const tops = {}
            for (const w of perWs[wsId]) {
                const L = w.layout || {}
                const pos = root.pair(L.pos_in_scrolling_layout)
                const size = root.pair(L.tile_size) || root.pair(L.window_size) || [0, 0]
                if (!pos) continue
                widths[pos[0]] = Math.max(widths[pos[0]] || 0, size[0])
            }
            const cols = Object.keys(widths).map(Number).sort((a, b) => a - b)
            const left = {}
            let x = 0
            for (const c of cols) { left[c] = x; x += widths[c] }
            for (const w of perWs[wsId]) {
                const L = w.layout || {}
                const pos = root.pair(L.pos_in_scrolling_layout)
                if (!pos) continue
                const size = root.pair(L.tile_size) || root.pair(L.window_size) || [0, 0]
                let y = 0
                for (const o of perWs[wsId]) {
                    const op = root.pair((o.layout || {}).pos_in_scrolling_layout)
                    if (op && op[0] === pos[0] && op[1] < pos[1])
                        y += (root.pair((o.layout || {}).tile_size) || [0, 0])[1]
                }
                colX[w.id] = { x: left[pos[0]] || 0, y: y, w: size[0], h: size[1] }
            }
            const wsInfo = wsById[wsId]
            const act = perWs[wsId].find(w => w.id === wsInfo.activeWin)
            if (act && colX[act.id]) {
                const a = colX[act.id]
                const shift = Math.max(0, a.x + a.w - wsInfo.box.w)
                if (shift > 0) for (const w of perWs[wsId]) if (colX[w.id]) colX[w.id].x -= shift
            }
        }

        const windows = []
        for (const w of src) {
            const ws = wsById[w.workspace_id]
            const box = ws.box
            const L = w.layout || {}
            const size = root.pair(L.window_size) || root.pair(L.tile_size) || [box.w, box.h]
            let at = root.pair(L.tile_pos_in_workspace_view)
            let wh = size
            if (!at && colX[w.id]) { at = [colX[w.id].x, colX[w.id].y]; wh = [colX[w.id].w || size[0], colX[w.id].h || size[1]] }
            if (!at) at = [0, 0]
            const cls = String(w.app_id || "")
            const id = String(w.id)
            windows.push({
                address: id,
                key: id,
                title: String(w.title || cls || "Window"),
                cls: cls,
                ws: ws.n,
                wsName: ws.name,
                wsLabel: ws.label,
                special: false,
                monitor: ws.monitor,
                focusId: rank[w.id] !== undefined ? rank[w.id] : 999,
                floating: w.is_floating === true,
                fullscreen: false,
                rx: Math.max(0, Math.min(1, at[0] / box.w)),
                ry: Math.max(0, Math.min(1, at[1] / box.h)),
                rw: Math.max(0.02, Math.min(1, wh[0] / box.w)),
                rh: Math.max(0.02, Math.min(1, wh[1] / box.h)),
                aspect: box.w / box.h,
                icon: root.iconFor(cls),
                urgent: w.is_urgent === true,
                toplevel: null
            })
        }

        return { windows: windows, workspaces: workspaces, focusedMonitor: focusedName,
                 activeWorkspace: activeWorkspace, activeByMonitor: activeByMonitor }
    }

    function absorbSnapshot(text) {
        let snap
        try { snap = JSON.parse(String(text || "")) } catch (e) { return }
        if (!snap || typeof snap !== "object") return
        let next
        try { next = root.parseSnapshot(snap) } catch (e2) { console.warn("altscape: niri snapshot:", e2); return }
        info = next
        ready = true
        windowsUpdated()
    }

    // debounce: switching workspace fires a bunch of events at once
    Timer { id: refreshTimer; interval: 60; onTriggered: root.refresh() }

    Connections {
        target: NiriService
        function onWindowsChanged() { refreshTimer.restart() }
        function onWorkspacesChanged() { refreshTimer.restart() }
        function onFocusedWindowChanged() { refreshTimer.restart() }
        function onFocusedMonitorChanged() { refreshTimer.restart() }
    }

    // icons. hits are cached, misses aren't, so apps installed later still get theirs
    property var iconCache: ({})

    // icon name or absolute path -> path
    function resolveIcon(icon) {
        const i = String(icon || "")
        if (i === "") return ""
        if (i.charAt(0) === "/") return i
        return String(Quickshell.iconPath(i, true) || "")
    }

    // web apps: class looks like "chrome-github.com__-Default" (made from the url).
    // match it back to the .desktop that opens that url -> its icon.
    // exact host+path first, then just the host
    property var webIcons: null
    function webKey(url) {
        const m = String(url).match(/^[a-z]+:\/\/([^\/?#"' ]+)([^?#"' ]*)/i)
        if (!m) return null
        const host = m[1].toLowerCase()
        const path = m[2] || "/"
        return { full: host + "_" + path.replace(/\//g, "_"), host: host.replace(/^www\./, "") }
    }
    function buildWebIcons() {
        const full = {}, host = {}
        let list = []
        try { list = DesktopEntries.applications.values } catch (e) { list = [] }
        for (let i = 0; i < list.length; i++) {
            const e = list[i]
            if (!e || !e.icon) continue
            let ex = ""
            try { ex = String(e.execString || e.command || "") } catch (e2) { ex = "" }
            const u = ex.match(/(https?:\/\/[^\s"']+)/)
            if (!u) continue
            const k = webKey(u[1])
            if (!k) continue
            const p = resolveIcon(e.icon)
            if (p === "") continue
            if (full[k.full] === undefined) full[k.full] = p
            if (host[k.host] === undefined) host[k.host] = p
        }
        webIcons = { full: full, host: host }
    }
    function webIconFor(cls) {
        const m = String(cls).match(/^(?:chrome|chromium|brave|msedge|vivaldi|helium|thorium)-(.+?)-(?:Default|Profile_?\d+|Person_?\d+)$/i)
        if (!m) return ""
        if (webIcons === null) buildWebIcons()
        const key = m[1].toLowerCase()
        const own = Object.prototype.hasOwnProperty
        if (own.call(webIcons.full, key)) return webIcons.full[key]
        let h = key.split("__")[0].split("_")[0].replace(/^www\./, "")
        while (h.indexOf(".") > 0) {             // also try the parent domain
            if (own.call(webIcons.host, h)) return webIcons.host[h]
            h = h.substring(h.indexOf(".") + 1)
        }
        return ""
    }
    // new web apps can get installed while the shell runs
    Timer { interval: 120000; repeat: true; running: true; onTriggered: { root.webIcons = null; root.iconCache = ({}) } }

    // icon theme names only, no paths
    function plainIconName(s) { return /^[A-Za-z0-9][A-Za-z0-9._+-]{0,127}$/.test(s) }

    function iconFor(cls) {
        const name = String(cls || "")
        if (name === "" || name.length > 256) return ""
        if (Object.prototype.hasOwnProperty.call(iconCache, name)) return iconCache[name]
        let web = ""
        try { web = webIconFor(name) } catch (ew) { web = "" }
        if (web !== "") {
            const cw = {}
            for (const kw in iconCache) cw[kw] = iconCache[kw]
            cw[name] = web
            iconCache = cw
            return web
        }
        const lower = name.toLowerCase()
        const cands = [name, lower, lower.replace(/ /g, "-"), lower.split(".").pop()].filter(plainIconName)
        let p = ""
        try {
            for (let i = 0; i < cands.length && p === ""; i++) {
                const e = DesktopEntries.byId(cands[i])
                if (e && e.icon) p = resolveIcon(e.icon)
            }
            if (p === "" && typeof DesktopEntries.heuristicLookup === "function") {
                const h = DesktopEntries.heuristicLookup(name)
                if (h && h.icon) p = resolveIcon(h.icon)
            }
            for (let j = 0; j < cands.length && p === ""; j++)
                p = String(Quickshell.iconPath(cands[j], true) || "")
        } catch (err) {
            p = ""
        }
        if (p !== "") {
            const c = {}
            for (const k in iconCache) c[k] = iconCache[k]
            c[name] = p
            iconCache = c
        }
        return p
    }


    // actions. niri window ids are plain numbers.
    function validAddress(a) { return /^[0-9]{1,12}$/.test(String(a)) }

    function focusWindow(address) {
        if (!validAddress(address)) return false
        focusRequest.request(String(address))
        return true
    }

    function cancelFocus() { focusRequest.cancel() }

    // The overlay gives the keyboard back on its next frame, while the focus request
    // goes straight to niri: retry until niri reports the window focused.
    FocusRequest {
        id: focusRequest
        activeAddress: NiriService.focusedWindow ? String(NiriService.focusedWindow.id) : ""
        onRequested: function(address) { NiriService.focusWindow(Number(address)) }
    }

    function closeWindow(address) {
        if (!validAddress(address)) return false
        NiriService.closeWindow(Number(address))
        refreshTimer.restart()
        return true
    }

    function openSwitcher(payload) {
        if (!root.overlay) return false
        root.overlay.open(String(payload || "open"))
        root.watchHold()
        return true
    }

    // ---- letting go of the modifier --------------------------------------------------
    // While the switcher is held open by the shortcut, bin/altscape-held waits for the
    // modifier to be let go (read from the keyboards, nothing is grabbed). It covers a
    // tap quicker than the keybind's trip to the shell, which the overlay never sees.
    readonly property string heldHelper: decodeURIComponent(String(Qt.resolvedUrl("bin/altscape-held")).replace(/^file:\/\//, ""))
    function watchHold() {
        if (!root.overlay || !root.overlay.opened || !root.overlay.holdMode) return
        if (!root.cfg || root.cfg.pickOnRelease !== true || holdProc.running) return
        holdProc.command = ["python3", root.heldHelper, root.bindApplied === "super" ? "super" : "alt"]
        holdProc.running = true
    }
    Process {
        id: holdProc
        stdout: SplitParser {
            onRead: function(data) {
                if (String(data).trim() === "released" && root.overlay) root.overlay.open("release")
            }
        }
    }
    Connections {
        target: root.overlay
        ignoreUnknownSignals: true
        function onOpenedChanged() { if (root.overlay && !root.overlay.opened && holdProc.running) holdProc.running = false }
        function onHoldModeChanged() { if (root.overlay && !root.overlay.holdMode && holdProc.running) holdProc.running = false }
    }

    // keybind
    readonly property string bindHelper: decodeURIComponent(String(Qt.resolvedUrl("bin/altscape-binds")).replace(/^file:\/\//, ""))
    property var bindStatus: ({ format: "", file: "", shortcut: "", ok: false, error: "" })
    property string bindApplied: ""

    function syncBinds() {
        if (!settingsStore.loaded) return
        if (bindProc.running) { bindAgain = true; return }
        bindProc.command = ["bash", root.bindHelper, "sync", root.cfg.shortcut]
        bindProc.running = true
    }
    property bool bindAgain: false

    Process {
        id: bindProc
        stdout: StdioCollector {
            onStreamFinished: {
                let st
                try { st = JSON.parse(String(text || "")) } catch (e) { st = null }
                if (!st || typeof st !== "object") st = { ok: false, error: "the keybind helper gave no answer" }
                root.bindStatus = st
                root.bindApplied = String(st.shortcut || "")
            }
        }
        onExited: if (root.bindAgain) { root.bindAgain = false; Qt.callLater(root.syncBinds) }
    }

    readonly property string wantedShortcut: cfg.shortcut
    onWantedShortcutChanged: syncBinds()

    Connections {
        target: settingsStore
        function onLoadedChanged() { if (settingsStore.loaded) root.syncBinds() }
    }

    Component.onCompleted: {
        refresh()
        if (settingsStore.loaded) syncBinds()
    }

    // ipc: qs ipc call altscape <function>
    IpcHandler {
        target: "altscape"

        function open(): string { return root.openSwitcher("open") ? "ok" : "unavailable" }
        function next(): string { return root.openSwitcher("next") ? "ok" : "unavailable" }
        function prev(): string { return root.openSwitcher("prev") ? "ok" : "unavailable" }
        function release(): string { return root.openSwitcher("release") ? "ok" : "unavailable" }
        // older keybinds and scripts
        function toggle(): string {
            if (!root.overlay) return "unavailable"
            root.overlay.toggle()
            return root.overlay.opened ? "on" : "off"
        }

        // the control center's Window switcher page, on a tab (super + alt + shift + s
        // runs settings)
        function settings(): string { AltscapeHost.openSettings("settings"); return "ok" }
        function panel(): string { AltscapeHost.openSettings("visualisers"); return "ok" }

        function mode(name: string): string {
            if (Schema.modeKeys.indexOf(name) < 0) return "unknown mode; use one of " + Schema.modeKeys.join(", ")
            root.setMode(name)
            return name
        }

        function binds(): string {
            root.syncBinds()
            return JSON.stringify(root.bindStatus)
        }

        function status(): string {
            return JSON.stringify({
                compositor: "niri",
                windows: root.windowCount,
                mode: root.cfg.mode,
                scope: root.cfg.scope,
                shortcut: root.cfg.shortcut,
                binds: root.bindStatus
            })
        }
    }
}
