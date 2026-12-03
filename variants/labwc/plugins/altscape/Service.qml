import QtQuick
import Quickshell
import Quickshell.Io
import "js/Schema.js" as Schema
import "js/Theme.js" as Theme
import "core"
import "root:/plugins/compositor"
import "root:/settings"

// the always-loaded part, on labwc. The same service as Hyprland's: it owns the
// settings, keeps the window list fresh from LabwcService (the foreign-toplevel
// protocol, so alt+tab opens instantly), icons, focus/close, the keybind and ipc.
// The switcher (Switcher.qml), the control center's Window switcher page and the bar
// button all read from here.
//
// What labwc does not tell a client: which workspace a window is on, where it sits
// and when each was last used. Windows are listed under one "All windows" group,
// in the order they were last focused while the shell ran, and drawn on the
// Overview in a cascade. letting go of Alt is seen by the switcher itself and, for a
// tap quicker than the keybind reaches the shell, by bin/altscape-held.
// Quickshell captures single windows only through Hyprland's protocol: on labwc every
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
    // For the window outline: the active border's colour, from the labwc theme Aequalyn
    // writes (~/.config/labwc/themerc-override, else ~/.themes/Aequalyn/openbox-3/themerc).
    // Only a #rrggbb value is taken.
    property var rcBorder: ({ colors: [], angle: 0 })
    property var rcOverride: ({ colors: [], angle: 0 })
    readonly property var borderColors: rcOverride.colors.length > 0 ? rcOverride.colors : rcBorder.colors
    readonly property real borderAngle: 0
    function readText(fv) {
        try { return String(typeof fv.text === "function" ? fv.text() : fv.text) } catch (e) { return "" }
    }
    function parseThemerc(text) {
        if (typeof text !== "string" || text.length > 262144) return { colors: [], angle: 0 }
        const m = /^\s*window\.active\.border\.color:\s*#([0-9a-fA-F]{6})\b/m.exec(text)
        return { colors: m ? ["#" + m[1].toLowerCase()] : [], angle: 0 }
    }
    FileView {
        id: themerc
        printErrors: false                  // rewritten whole on every theme switch
        path: Quickshell.env("HOME") + "/.themes/Aequalyn/openbox-3/themerc"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.rcBorder = root.parseThemerc(root.readText(themerc))
        onLoadFailed: root.rcBorder = ({ colors: [], angle: 0 })
    }
    FileView {
        id: themercOverride
        printErrors: false
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/labwc/themerc-override"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.rcOverride = root.parseThemerc(root.readText(themercOverride))
        onLoadFailed: root.rcOverride = ({ colors: [], angle: 0 })
    }

    // window list
    property var info: ({ windows: [], workspaces: [], focusedMonitor: "", activeWorkspace: 0, activeByMonitor: ({}) })
    property bool ready: false
    readonly property int windowCount: info.windows.length

    signal windowsUpdated()

    // ids, most recently focused first, as seen since the shell started
    property var recent: []
    function noteFocus() {
        const fw = LabwcService.focusedWindow
        if (!fw) return
        const id = Number(fw.id)
        root.recent = [id].concat(root.recent.filter(x => x !== id)).slice(0, 256)
    }

    function refresh() {
        let next
        try { next = root.build() } catch (e) { console.warn("altscape: labwc windows:", e); return }
        info = next
        ready = true
        windowsUpdated()
    }

    // LabwcService.windows -> the shape Model.js builds from (the same as Hyprland's)
    function build() {
        const src = (LabwcService.windows || []).filter(w => w && w.toplevel)
        const focused = String(LabwcService.focusedMonitor || "")
        let screens = []
        try { screens = Quickshell.screens } catch (e) { screens = [] }
        const scr = name => {
            for (let i = 0; i < screens.length; i++) if (screens[i] && screens[i].name === name) return screens[i]
            return screens.length > 0 ? screens[0] : null
        }
        const live = {}
        for (const w of src) live[Number(w.id)] = true
        const order = root.recent.filter(id => live[id])
        const rank = {}
        for (let r = 0; r < order.length; r++) rank[order[r]] = r

        const windows = []
        for (let i = 0; i < src.length; i++) {
            const w = src[i]
            const t = w.toplevel
            let mon = ""
            try { mon = t.screens && t.screens.length > 0 && t.screens[0] ? String(t.screens[0].name) : "" } catch (e) { mon = "" }
            if (mon === "") mon = focused
            const s = scr(mon)
            const aspect = s && s.height > 0 ? s.width / s.height : 16 / 9
            let maxed = false
            try { maxed = t.maximized === true || t.fullscreen === true } catch (e2) { maxed = false }
            let full = false
            try { full = t.fullscreen === true } catch (e3) { full = false }
            const k = i % 6
            const id = String(w.id)
            const cls = String(w.app_id || "")
            windows.push({
                address: id,
                key: id,
                title: String(w.title || cls || "Window"),
                cls: cls,
                ws: 0,
                wsName: "",
                wsLabel: "All windows",
                special: false,
                monitor: mon,
                focusId: rank[Number(w.id)] !== undefined ? rank[Number(w.id)] : 500 + i,
                floating: false,
                fullscreen: full,
                rx: maxed ? 0 : 0.06 + k * 0.05,
                ry: maxed ? 0 : 0.06 + k * 0.05,
                rw: maxed ? 1 : 0.6,
                rh: maxed ? 1 : 0.6,
                aspect: aspect,
                icon: root.iconFor(cls),
                urgent: w.is_urgent === true,
                toplevel: null
            })
        }
        const byMon = {}
        byMon[focused] = 0
        return { windows: windows,
                 workspaces: [{ id: 0, name: "", label: "All windows", monitor: focused, special: false,
                                aspect: windows.length > 0 ? windows[0].aspect : 16 / 9 }],
                 focusedMonitor: focused, activeWorkspace: 0, activeByMonitor: byMon }
    }

    // debounce: a focus change also rebuilds LabwcService's list
    Timer { id: refreshTimer; interval: 60; onTriggered: root.refresh() }

    Connections {
        target: LabwcService
        function onWindowsChanged() { refreshTimer.restart() }
        function onFocusedWindowChanged() { root.noteFocus(); refreshTimer.restart() }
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


    // actions. LabwcService gives every window a number that stays its own.
    function validAddress(a) { return /^[0-9]{1,12}$/.test(String(a)) }

    function focusWindow(address) {
        if (!validAddress(address)) return false
        focusRequest.request(String(address))
        return true
    }

    function cancelFocus() { focusRequest.cancel() }

    // The overlay gives the keyboard back on its next frame, while the focus request
    // goes straight to labwc: retry until labwc reports the window active.
    FocusRequest {
        id: focusRequest
        activeAddress: LabwcService.focusedWindow ? String(LabwcService.focusedWindow.id) : ""
        onRequested: function(address) { LabwcService.focusWindow(Number(address)) }
    }

    function closeWindow(address) {
        if (!validAddress(address)) return false
        LabwcService.closeWindow(Number(address))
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
        noteFocus()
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
                compositor: "labwc",
                windows: root.windowCount,
                mode: root.cfg.mode,
                scope: root.cfg.scope,
                shortcut: root.cfg.shortcut,
                binds: root.bindStatus
            })
        }
    }
}
