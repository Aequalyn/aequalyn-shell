// Persistent settings singleton (shared shell state/config).
// Central source of truth for Aequalyn shell and Hyprland-related UI settings.
// Loads/saves ~/.config/aequalyn/settings.json, exposes typed properties for all
// modules (appearance/bar/plugins, dock, power, hyprland options, etc.),
// handles migrations/defaults, and provides helpers like apply/save/retheme
// so UI and external tools share one consistent configuration contract.

// AequalynSettings.qml -- persistent shell + Hyprland configuration.
//
// Everything the Settings UI changes lives in one JSON file:
//   ~/.config/aequalyn/settings.json
// That file is the contract between the UI, the `aequalyn-hypr-apply` script and
// (later) the agentic installer: edit it by hand, import a profile, or let the
// agent propose a diff -- the result is always applied the same way.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../style/BarLooks.js" as BarLooks
import "../style/BarFree.js" as BarFree
import "../style/Style.js" as Style
import "../style/ConsoleLook.js" as ConsoleLook
import "../style/FilesLook.js" as FilesLook
import "TerminalCursor.js" as TerminalCursor
import "../plugins/notifications/js/Rules.js" as NotificationRules
import "../style/parts/Community.js" as Community
import "center/LockDesigns.js" as LockDesigns
import "../plugins/bar/widgets/Widgets.js" as Widgets

QtObject {
    id: root

    // ---- Appearance -------------------------------------------------------
    property string themeMode: "wallpaper"   // "wallpaper" | "theme" | "light"
    // the desktop's language: "auto" (the system's LANG) or en, ro, nl, fr, es (i18n/Tr.qml)
    property string language: "auto"
    // where aequalyn-update gets Aequalyn: "stable" (the newest published version) or
    // "edge" (main, as it is pushed); aequalyn-update reads it from this file
    property string updateChannel: "stable"
    // whether to show a notification when updates are available, and how often
    // to check in the background: 15 minutes to 24 hours (in minutes)
    property bool updateNotify: false
    property int updateCheckMinutes: 60
    // which system sources are included in a check and an update: arch (Arch + AUR
    // together whenever an AUR helper is installed), flatpak, snap, appimage
    property var updateSources: ["arch", "flatpak", "snap", "appimage"]
    readonly property var updateCheckIntervals: [15, 30, 60, 120, 240, 360, 720, 1440]
    readonly property var updateSourceKeys: ["arch", "flatpak", "snap", "appimage"]
    property bool themeApps: true
    // apps (ids of aequalyn-app-themes --list) that keep their own colours
    property var themeAppsOff: []
    // aequalyn-reopen: apps that read their colours only as they start are opened again
    property bool themeReopen: true
    // Publish the active accent to Chromium-based browsers via a managed policy.
    property bool themeBrowser: true
    property int barHeight: 32
    // the screen edge the bar sits on: "top", "bottom", "left" or "right"
    property string barPosition: "top"
    // or free: its three parts anywhere on the screen, each at its own size (style/BarFree.js)
    property var barFree: BarFree.clean(null)
    property bool barArranging: false   // they are being dragged and sized now
    function setBarFree(patch) {
        root.barFree = BarFree.clean(Object.assign({}, root.barFree, patch))
        if (!root.barFree.on) root.barArranging = false
        root.save()
    }
    function setBarPart(part, patch) {
        const parts = Object.assign({}, root.barFree.parts)
        parts[part] = Object.assign({}, parts[part], patch)
        root.setBarFree({ parts: parts })
    }
    // where notifications pop up (Control Center -> Notifications), always clear of the bar and docks
    readonly property var notificationPlaces: ["top-left", "top-center", "top-right", "middle-left", "middle-right",
                                               "bottom-left", "bottom-center", "bottom-right"]
    property string notificationPosition: "top-right"
    // how they look, how long they stay, who may pop up and when (plugins/notifications/js/Rules.js)
    property var notificationsCfg: NotificationRules.clean(null)
    function setNotifications(patch) {
        root.notificationsCfg = NotificationRules.clean(Object.assign({}, root.notificationsCfg, patch))
        root.save()
    }
    property int barOpacity: 100
    // widest the bar's regions get before they scroll, in % of the bar's width, so it's the
    // same on every screen (never into the next region); 33 = equal thirds, 0 = as wide as fits
    property int barSidePercent: 33
    // which click opens a bar widget's quick panel, by widget: "left" | "right" | "middle"
    // | "none"; one not here keeps its own (bar/widgets/Widgets.js: quick)
    property var barClicks: ({})
    function quickClick(id, fallback) {
        const v = root.barClicks[id]
        return ["left", "right", "middle", "none"].indexOf(v) >= 0 ? v : (fallback || "none")
    }
    function setQuickClick(id, v) {
        const n = Object.assign({}, root.barClicks)
        n[id] = v
        root.barClicks = n
        root.save()
    }
    property int barCenterPercent: 33
    // the bar's widgets: their own colours ("own"), or the theme's ("theme") in a pattern
    // along the bar (style/Colors.js: patterns), which the shapes' Palette colours follow too
    property string barInk: "own"
    property string barInkPattern: "all"
    property bool showClock: true
    property bool showCalendar: true
    property bool showWorkspaces: true
    property int workspaceCount: 5
    property string workspaceLabelStyle: "numbers"
    property bool workspaceShowEmpty: true
    property bool showMedia: true
    property bool showVolume: true
    property bool showBrightness: true
    property bool showCpu: true
    property bool showNetwork: true
    property bool showBattery: true
    property bool showTemperature: false
    property bool showTray: true
    property bool showBluetooth: true
    property bool showSettingsButton: true
    property bool showClipscape: true
    property int glanceRefreshIntervalSec: 30
    property string glancectlPath: ""
    property bool showAppsMenu: true
    property bool showPower: true
    property bool showScreenRecorder: true
    property bool showScreenshot: true
    property bool showTitle: true
    property bool showCaffeine: true
    property bool showNotifications: true
    property bool showAtelier: true
    property bool showLayouts: true
    property bool clockSeconds: false
    property bool use24h: true
    property bool showBarDate: true
    property string clockDateFormat: "ddd MMM d"
    property string clockLeftClick: "calendar"
    property string clockRightClick: "clock-settings"
    property string wallpaperPath: ""

    // ---- Restricted Wi-Fi (captive portals, enterprise networks) ----------
    // Off by default: opening a portal login page or handing credentials to
    // NetworkManager is an explicit choice, not something done for every open
    // hotspot the machine happens to see.
    property bool wifiAllowRestricted: false
    // how much memory an install, a build or an update of the live panel may use:
    // low | auto | high (a quarter, a half, three quarters) | none
    property string taskMemory: "auto"

    // ---- Wallpaper rotation, palette and the Atelier picker ---------------
    // Kept as plain objects: aequalyn-wallpaper / aequalyn-theme read the same
    // keys straight from settings.json with jq.
    readonly property var wallpaperDefaults: ({
        mode: "static", folder: "~/Pictures/Wallpapers", interval: 30,
        order: "shuffle", outputs: "same", transition: "fade",
        transitionDuration: 1, transitionFps: 60,
        daytime: { dawn: 6, day: 9, dusk: 18, night: 21 },
        workspaces: ({}), workspacePalette: false,
        liveOptions: "no-audio loop panscan=1.0 hwdec=auto"
    })
    readonly property var paletteDefaults: ({
        locked: false, mode: "dark", lightFrom: 7, darkFrom: 19,
        scheme: "scheme-tonal-spot", contrast: 0
    })
    readonly property var atelierDefaults: ({
        // the type of picker for themes and for wallpapers ("slices" by default); themes
        // recolour the whole desktop while you move through them
        layouts: { themes: "slices", wallpapers: "slices" }, livePreview: true,
        // picking a theme also puts on its first wallpaper (off: only its colours)
        themeWallpapers: true,
        // the Slices type: the cards' shape ("original" = the plain slant, "bar" or an end
        // shape), where it sits and how large
        slices: { shape: "original", position: "center", size: 100 },
        // the Showcase type: where, how large, the cards' shape ("bar" = the bar's own
        // ends) and which parts it shows
        showcase: { position: "center", size: 100, shape: "bar",
                    parts: { palette: true, backgrounds: true, three: true, live: true,
                             tabs: true, badges: true, actions: true } },
        // Card based pickers (Carousel, Grid, Filmstrip, Radial, List and Spotlight)
        // share a shape choice, separately for themes and wallpapers.
        cards: { shape: "original" },
        favorites: {}, recent: {},
        // the bar's Themes and Layouts buttons: the name beside the icon, and what a
        // right or middle click does
        atelierShowName: true, atelierRightClick: "next-wallpaper", atelierMiddleClick: "random-wallpaper",
        layoutsShowName: true, layoutsRightClick: "next-layout", layoutsMiddleClick: "prev-layout"
    })
    // behind the full-screen panels (control center, pickers, clipboard, power menu,
    // launcher, screens): the style (style/backdrop/Styles.js), how strong the blur is
    // and how dark, 0..100 (50 = each panel's own shade); its colour "theme" (the theme's
    // background and a little of its accent) or "neutral" (black)
    readonly property var backdropDefaults: ({ style: "smooth", strength: 60, dim: 50, colour: "theme" })
    // the bar's quick panel (the gear): which tiles, in order, and which rows it shows
    readonly property var quickPanelDefaults: ({
        tiles: ["wifi", "bluetooth", "notifications", "caffeine", "nightLight", "power", "mic", "airplane"],
        mic: true, media: true, actions: true
    })
    property var quickPanelCfg: quickPanelDefaults
    // the desktop's right-click menu (plugins/desktopMenu), off until it is turned on in
    // Control Center -> Context menu; no items: the menu's own defaults
    readonly property var desktopMenuDefaults: ({ enabled: false, items: [] })
    property var desktopMenuCfg: desktopMenuDefaults
    // ---- the look of panels (Atelier -> Panels) ------------------------------
    // One style for every panel ("all"), and, by choice, one of its own per family that
    // changes only those keys: the central quick panel, the bar widgets' panels, the Control
    // Center, the Store, the keybinds, the welcome page and the installer.
    readonly property var panelFamilies: ["quick", "widgets", "launchers", "notifications", "osd", "power", "dialogs", "cc", "store", "keybinds", "welcome", "installer", "live", "console", "files"]
    // what a panel is made of, as the bar and the docks are (style/Style.js): its ends,
    // surface, fill, lines, border, ornaments, shadow... and its corners and opacity. The
    // defaults are the panels as they always were: solid, a subtle border, a soft shadow.
    readonly property var panelLookDefaults: ({ ends: "rounded", surface: "filled", fill: "solid", lines: "solid",
                                                border: "subtle", borderWidth: 1, ornaments: "none", shadow: "none",
                                                pattern: "none", depth: "flat", gradientTo: "accent",
                                                outlineGradient: false, radius: 16, opacity: 100 })
    property var panelLookCfg: ({ all: {} })
    // the leading look, while the panels join one look everywhere (KitFollow; never saved)
    property var panelLookOver: null
    // the style family `f` wears: the defaults, then "all", then one look everywhere, then its own
    function panelStyle(f) {
        const c = root.panelLookCfg || {};
        void root.partsRev;   // looked at again when community parts come or go
        return root.cleanPanelLook(Object.assign({}, root.panelLookDefaults, c.all || {}, root.panelLookOver || {}, (f && c[f]) || {}));
    }
    function cleanPanelLook(l) {
        const n = (v, lo, hi, d) => { const x = Number(v); return isFinite(x) ? Math.max(lo, Math.min(hi, Math.round(x))) : d; };
        const raw = Object.assign({}, l);
        // the first panel looks (border: none | subtle | accent) read on
        if (raw.border === "none") { raw.lines = "none"; raw.border = "subtle"; }
        const out = Style.clean(raw);
        out.radius = n(raw.radius, 0, 32, 16);
        out.opacity = n(raw.opacity, 40, 100, 100);
        out.surfaceOpacity = n(raw.surfaceOpacity, 0, 100, 100);
        out.linesOpacity = n(raw.linesOpacity, 0, 100, 100);
        out.ornamentOpacity = n(raw.ornamentOpacity, 0, 100, 100);
        return out;
    }
    // a look's panels piece (a community look, `aequalyn-store look-apply <id> panels`): either
    // one flat set of parts for every panel, or { "all": {...}, "<family>": {...} }. It
    // replaces the panel look whole, so nothing of the last one lingers. false: not a piece
    function wearPanelLook(v) {
        if (!v || typeof v !== "object" || Array.isArray(v)) return false;
        const known = ["all"].concat(root.panelFamilies);
        const keys = Object.keys(v);
        const flat = o => o && typeof o === "object" && !Array.isArray(o)
                          && Object.keys(o).every(k => ["string", "number", "boolean"].indexOf(typeof o[k]) >= 0);
        let next;
        if (keys.length > 0 && keys.every(k => known.indexOf(k) >= 0)) {
            if (!keys.every(k => flat(v[k]))) return false;
            next = {};
            for (const k of keys) next[k] = Object.assign({}, v[k]);
            if (!next.all) next.all = {};
        } else if (flat(v)) next = { all: Object.assign({}, v) };
        else return false;
        root.panelLookCfg = next;
        root.save();
        return true;
    }
    // a change for every panel (family "all") or for one family; key null takes that key back
    function setPanelLook(f, key, value) {
        const c = Object.assign({ all: {} }, root.panelLookCfg || {});
        const mine = Object.assign({}, c[f] || {});
        if (value === null || value === undefined) delete mine[key]; else mine[key] = value;
        c[f] = mine;
        root.panelLookCfg = c;
        root.save();
    }
    // the window an update or an install prints in (plugins/store/LiveTask.qml): in the panels'
    // look ("live", its own family), or the plain frame it always had
    property bool livePanelLook: true
    // looks that move (Every part -> Live; style/live): all of them at once, and what they do
    // on battery: "same", "slow" or "still"
    property bool liveStyles: true
    property string liveBattery: "slow"
    // the focused window's border, moving (settings/WindowBorder.qml): none, flow or run
    property string windowBorder: "none"
    property string windowBorderSpeed: "normal"
    // ---- the gaming session's console (Control Center -> Gaming console) ---------------------
    // what its look and its colors follow (style/ConsoleLook.js). The console runs in the
    // gaming session only; it is set from any desktop, and kept by all of them.
    property var consoleCfg: ConsoleLook.clean(null)
    function setConsole(key, value) {
        const next = Object.assign({}, root.consoleCfg)
        next[key] = value
        root.consoleCfg = ConsoleLook.clean(next)
        root.save()
    }
    // everything back as it came, its own look too
    function resetConsole() {
        const c = Object.assign({}, root.panelLookCfg || {})
        delete c.console
        root.panelLookCfg = c
        root.consoleCfg = ConsoleLook.clean(null)
        root.save()
    }
    // ---- Aequalyn FM (Control Center -> Files) -----------------------------------------------
    // its look, layout and effects (style/FilesLook.js), live in every open window
    property var filesCfg: FilesLook.clean(null)
    function setFiles(key, value) {
        const next = Object.assign({}, root.filesCfg)
        next[key] = value
        root.filesCfg = FilesLook.clean(next)
        root.save()
    }
    // everything back as it came, its own look too; your own actions stay
    function resetFiles() {
        const c = Object.assign({}, root.panelLookCfg || {})
        delete c.files
        root.panelLookCfg = c
        root.filesCfg = FilesLook.clean({ actions: root.filesCfg.actions })
        root.save()
    }
    property var backdropCfg: backdropDefaults
    // the apps that open at login (Control Center > System > Start-up), read by
    // aequalyn-startup: a list per session, the sessions that share one, the main screen
    readonly property var startupDefaults: ({ lists: {}, same: {}, main: {} })
    property var startupCfg: startupDefaults
    // the terminals' text cursor (Control Center > Look > Terminal cursor), given to them by
    // aequalyn-terminal-cursor once the settings are written
    property var terminalCursorCfg: TerminalCursor.clean(null)
    property bool pendingTerminalCursor: false
    function setTerminalCursor(cfg) {
        root.terminalCursorCfg = TerminalCursor.clean(cfg)
        root.pendingTerminalCursor = true
        root.save()
    }
    function applyTerminalCursor() {
        if (root.walled) return
        if (terminalCursorProc.running) { terminalCursorProc.again = true; return }
        terminalCursorProc.running = true
    }
    property Process terminalCursorProc: Process {
        property bool again: false
        command: [Quickshell.env("HOME") + "/.local/bin/aequalyn-terminal-cursor", "apply"]
        onExited: if (again) { again = false; root.applyTerminalCursor() }
    }
    property var wallpaperCfg: wallpaperDefaults
    property var paletteCfg: paletteDefaults
    property var atelierCfg: atelierDefaults

    // ---- the bar's look (Atelier -> Bar) ------------------------------------
    // Every key is checked by BarLooks.clean(); "chips" keeps the widgets' own
    // backgrounds on top of the painted shapes.
    readonly property var barStyleDefaults: Object.assign(BarLooks.defaults(), { chips: true })
    property var barStyleCfg: barStyleDefaults

    // A whole look at once (a ready made look, or an edited copy).
    function setBarStyle(next) {
        const chips = next && next.chips !== undefined ? next.chips : root.barStyleCfg.chips
        const before = root.barStyleCfg
        root.barStyleCfg = Object.assign(BarLooks.clean(next), { chips: chips !== false })
        if (root.matchKeys.some(k => before[k] !== root.barStyleCfg[k])) root.touched("bar")
        root.save()
    }

    // the bar as it is drawn: its own look, with another's on top while it matches that one
    // (plugins/kit/KitFollow.qml sets it)
    property var barStyleOver: null
    // a root approval window is open: the panels holding the keyboard let go of it, so
    // its password field gets it (of two exclusive overlays Hyprland keys the first). Not saved
    property bool askingRoot: false
    readonly property var barStyleWorn: root.barStyleOver ? Object.assign({}, root.barStyleCfg, root.barStyleOver) : root.barStyleCfg

    // ---- one look everywhere (Theme page, Super + Ctrl + M) --------------------
    // on: the bar, docks, Showcase's cards, the cursor and the text match. lead: which of
    // them the others take their look from, or "last", the one changed last (`now`; a dock
    // by its place, `nowDock`). Each of them joins or not, and the colors do or don't.
    // perTheme: each theme "remember"s the look worn with it, or "auto" picks one for a
    // theme that has none yet. font: the UI font from before Showcase's was put on.
    readonly property var matchDefaults: ({
        on: false, lead: "last", now: "bar", nowDock: 0,
        bar: true, dock: true, showcase: true, cursor: true, text: true, colors: true, panels: false,
        perTheme: "off", fontBefore: "", fontSet: ""
    })
    property var matchCfg: matchDefaults
    readonly property var matchLeads: ["bar", "dock", "showcase", "cursor"]
    readonly property var matchKeys: Object.keys(BarLooks.styleOf(BarLooks.defaults())).filter(k => k !== "style").concat(["colorMode", "barTint", "paletteUse", "outlineGradientDir", "shadowDir", "accentCap"])
    function cleanMatch(m) {
        const out = root._merge(root.matchDefaults, m)
        for (const k of ["on", "bar", "dock", "showcase", "cursor", "text", "colors", "panels"]) out[k] = out[k] === true
        if (out.lead !== "last" && root.matchLeads.indexOf(out.lead) < 0) out.lead = "last"
        if (root.matchLeads.indexOf(out.now) < 0) out.now = "bar"
        out.nowDock = Math.max(0, Math.min(15, Math.round(Number(out.nowDock) || 0)))
        if (["off", "remember", "auto"].indexOf(out.perTheme) < 0) out.perTheme = "off"
        for (const k of ["fontBefore", "fontSet"]) out[k] = String(out[k] || "").slice(0, 80)
        return out
    }
    function setMatch(set) {
        root.matchCfg = root.cleanMatch(Object.assign({}, root.matchCfg, set))
        root.save()
    }
    // something got another look by hand: the others take theirs from it
    function touched(what, dock) {
        const m = root.matchCfg
        if (!root.ready || !m[what]) return
        if (m.now === what && (what !== "dock" || m.nowDock === dock)) return
        root.setMatch(what === "dock" ? { now: what, nowDock: dock } : { now: what })
    }

    function _merge(defaults, value) {
        const out = Object.assign({}, defaults)
        if (value && typeof value === "object")
            for (const k in value) out[k] = value[k]
        return out
    }

    // setIn("wallpaper", "interval", 15) -> settings.json .wallpaper.interval
    function setIn(section, key, value) {
        const prop = section + "Cfg"
        const next = Object.assign({}, root[prop])
        next[key] = value
        root[prop] = next
        if (section === "palette" && ["mode", "scheme", "contrast", "lightFrom", "darkFrom"].indexOf(key) >= 0)
            root.pendingRetheme = true
        if (section === "appearance" && ["uiFont", "monoFont", "fontSize"].indexOf(key) >= 0)
            root.pendingFontApply = true
        root.save()
    }

    // A picker type's settings ("slices" or "showcase": shape, position, size, parts) for
    // one picker ("themes" or "wallpapers"): its own, over the ones both share, so the
    // theme picker and the wallpaper picker can each sit, look and size differently.
    function pickerCfg(type, collection) {
        const base = root.atelierCfg[type] || {}
        const own = collection && base[collection] && typeof base[collection] === "object" ? base[collection] : {}
        const out = Object.assign({}, base, own)
        delete out.themes
        delete out.wallpapers
        return out
    }
    function setPicker(type, collection, key, value) {
        const base = Object.assign({}, root.atelierCfg[type] || {})
        const own = Object.assign({}, base[collection] || {})
        own[key] = value
        base[collection] = own
        root.setIn("atelier", type, base)
    }

    // Atelier's Reset all: these sections back to their defaults.
    function resetSections(sections) {
        for (const sec of sections) {
            const d = root[sec + "Defaults"]
            if (d) root[sec + "Cfg"] = Object.assign({}, d)
        }
        if (sections.indexOf("palette") >= 0) root.pendingRetheme = true
        if (sections.indexOf("appearance") >= 0) root.pendingFontApply = true
        root.save()
    }

    // Set after a change that needs new colours; the retheme runs once the
    // settings file is on disk, so aequalyn-theme never reads stale values.
    property bool pendingRetheme: false
    property bool writeAgain: false
    property bool pendingFontApply: false

    // ---- Fonts ------------------------------------------------------------
    property string uiFont: "Inter"
    property string monoFont: "JetBrainsMono Nerd Font"
    property int fontSize: 11
    property bool fontAntialiasing: true
    property string fontHinting: "slight"
    property string fontSubpixel: "rgb"
    // one font for both: picking either one sets the two of them
    property bool fontSame: false
    readonly property string fontKey: JSON.stringify([uiFont, monoFont, fontSize, fontAntialiasing, fontHinting, fontSubpixel])

    // Every font change goes through here: the shell follows the properties at once, and
    // the apps follow as soon as the file is written. Several in a row are one save.
    function setFont(which, name) {
        if (!root.ready) return
        if (!name) return
        if (which !== "mono" || root.fontSame) root.uiFont = name
        if (which === "mono" || root.fontSame) root.monoFont = name
        root.fontsChanged()
    }
    function setFontSame(on) {
        if (!root.ready) return
        root.fontSame = on
        if (on) root.monoFont = root.uiFont
        root.fontsChanged()
    }
    function setFontOption(key, value) {
        if (!root.ready) return
        if (["fontSize", "fontAntialiasing", "fontHinting", "fontSubpixel"].indexOf(key) < 0) return
        root[key] = value
        root.fontsChanged()
    }
    function fontsChanged() {
        root.pendingFontApply = true
        Qt.callLater(root.save)
    }
    // one run at a time; a change made meanwhile runs it once more, with the last values
    property bool fontApplyAgain: false
    function applyFonts() {
        if (root.fontApplyProc.running) { root.fontApplyAgain = true; return }
        root.fontApplyProc.command = [Quickshell.env("HOME") + "/.local/bin/aequalyn-apply-fonts"]
        root.fontApplyProc.running = true
    }


    // ---- Plugins / modules ----------------------------------------------
    // Which shell elements are loaded. Missing entries default to all of them.
    property var enabledPlugins: [
        "bar", "appLauncher", "defaultApps", "notifications", "atelier", "osd",
        "monitorManager", "idleInhibitor", "clipboard", "powerMenu", "snap",
        "screenshot", "docks", "plume", "altscape", "programsMenu", "installMenu", "media", "store", "settings", "lock", "manual", "fonts", "showcase", "quickLooks", "keyHints", "welcome", "whatsNew"
    ]
    // Plugins added after a settings file was first written: turned on once, the first
    // time the shell sees them (after that, Plugins decides). Saved as pluginsKnown.
    // keyHints backs Super + /: without it the binding has no IPC target and does nothing.
    readonly property var newPlugins: ["plume", "altscape", "atelier", "programsMenu", "installMenu", "defaultApps", "media", "fm", "keybinds", "store", "snap", "lock", "manual", "fonts", "showcase", "quickLooks", "keyHints", "welcome", "batteryHistory", "screenshot", "whatsNew"]
    property var pluginsKnown: []
    // Plugins that must never run in the supervisor's sandbox, even when marked for
    // it in Plugins.js or by a Store manifest (watchdog.json's noSandbox list ends up
    // here; the supervisor sets it through the watchdog IPC target). Saved as noSandboxPlugins.
    property var noSandboxPlugins: []
    // Root actions the user answered "Always allow this" to in the escalation
    // window: plugin id -> { action id: true }. The command stays pinned in the
    // plugin's manifest (needsRoot); for a built-in's plain command the watchdog
    // also has sudo run it without the password from then on (aequalyn-gate-rules
    // allow), and taking it back here removes that at the next run. Saved as rootAllowed.
    property var rootAllowed: ({})
    function allowRoot(id, action, on) {
        const n = Object.assign({}, root.rootAllowed)
        const own = Object.assign({}, n[id] || {})
        if (on) own[action] = true
        else delete own[action]
        if (Object.keys(own).length) n[id] = own
        else delete n[id]
        root.rootAllowed = n
        root.save()
    }

    // ---- Dock -------------------------------------------------------------
    // Docks are a plugin now: enabled iff "docks" is in enabledPlugins.
    readonly property bool dockEnabled: (Array.isArray(enabledPlugins) ? enabledPlugins : []).indexOf("docks") >= 0
    property string dockPosition: "bottom"   // top|bottom|left|right
    property bool dockAutohide: false
    property int dockIconSize: 40
    property string dockScreen: "all"
    property var dockPinned: [
        "org.gnome.Nautilus", "firefox", "chromium", "kitty"
    ]
    property bool showWebappsInDock: true
    // Open apps (web apps too) that aren't pinned to a dock: "primary", shown on the
    // primary dock (the first one; deleting it makes the next one primary), or "none".
    property string dockUnpinned: "primary"

    // Bar plugins split into three regions (left / center / right) so the
    // layout doesn't spread icons across the full width. Drag plugins between
    // regions and reorder them in Settings -> Top bar.
    property var barLeft: ["appsmenu", "workspaces", "layouts"]
    property var barCenter: ["clock", "media", "title"]
    property var barRight: ["volume", "brightness", "cpu", "network", "bluetooth", "battery", "temperature", "caffeine", "notifications", "tray", "power", "screenrecorder", "screenshot", "atelier", "plume", "altscape", "clipscape", "showcase", "glance", "barbutton", "settingsbutton"]

    // Back-compat derived order (all regions concatenated).
    readonly property var pluginOrder: (barLeft || []).concat(barCenter || [], barRight || [])

    // Friendly names for the settings list.
    readonly property var pluginLabels: Object.assign({}, root.userWidgetLabels, {
        clock: "Clock & date", calendar: "Calendar", workspaces: "Workspaces", media: "Media",
        title: "Window title", volume: "Audio / volume", brightness: "Brightness",
        cpu: "CPU usage", network: "Network", bluetooth: "Bluetooth",
        battery: "Battery", temperature: "Temperature", tray: "System tray",
        power: "Power menu",
        screenrecorder: "Screen recorder",
        screenshot: "Screenshot",
        appsmenu: "Apps menu (Arch)",
        settingsbutton: "Settings button",
        barbutton: "Bar button",
        clipscape: "Clipscape (clipboard history)",
        showcase: "Showcase (desktop widgets)",
        caffeine: "Caffeine (idle inhibit)",
        notifications: "Notifications",
        plume: "Cursor effects (Plume)",
        timer: "Timer", focus: "Focus", weather: "Weather", netspeed: "Network speed",
        altscape: "Window switcher",
        atelier: "Themes and wallpapers",
        layouts: "Window layout"
    })

    // the Store's plugins that have a widget, by their own name
    readonly property var userWidgetLabels: UserPlugins.list.reduce((o, p) => {
        if (UserPlugins.hasWidget(p.id)) o[p.id] = p.label
        return o
    }, {})

    // Maps a plugin id to its visibility toggle (kept for backwards compat
    // with the showX toggles in Settings).
    readonly property var pluginToggleKey: ({
        clock: "showClock", calendar: "showCalendar", workspaces: "showWorkspaces", media: "showMedia",
        volume: "showVolume", brightness: "showBrightness", cpu: "showCpu",
        network: "showNetwork", bluetooth: "showBluetooth",
        battery: "showBattery", temperature: "showTemperature",
        tray: "showTray", power: "showPower", screenrecorder: "showScreenRecorder", screenshot: "showScreenshot", title: "showTitle",
        appsmenu: "showAppsMenu", settingsbutton: "showSettingsButton",
        clipscape: "showClipscape",
        caffeine: "showCaffeine",
        notifications: "showNotifications",
        atelier: "showAtelier", layouts: "showLayouts"
    })

    function pluginVisible(id) {
        const key = root.pluginToggleKey[id]
        return key ? root[key] !== false : true
    }

    function _cloneRegion(arr) { return Array.isArray(arr) ? arr.slice() : [] }

    function _regionArray(name) {
        if (name === "left") return root._cloneRegion(root.barLeft)
        if (name === "center") return root._cloneRegion(root.barCenter)
        return root._cloneRegion(root.barRight)
    }

    function _setRegion(name, arr) {
        if (name === "left") root.barLeft = arr
        else if (name === "center") root.barCenter = arr
        else root.barRight = arr
    }

    function normalizeBarRegions() {
        const defaults = ["appsmenu", "clock", "workspaces", "media", "title", "volume",
            "brightness", "cpu", "network", "bluetooth", "battery",
            "temperature", "caffeine", "notifications", "tray", "power", "screenrecorder", "screenshot", "layouts", "atelier", "plume", "altscape", "clipscape", "showcase", "glance", "barbutton", "settingsbutton"]
        // Keep every plugin visible in the settings arranger: regions grow to fit
        // instead of silently dropping extras. The bar sections scroll when a
        // region has more plugins than fits on screen.
        let left = root._cloneRegion(root.barLeft)
        let center = root._cloneRegion(root.barCenter)
        let right = root._cloneRegion(root.barRight)
        const withoutCalendarButton = list => list.filter(id => id !== "calendar")
        left = withoutCalendarButton(left)
        center = withoutCalendarButton(center)
        right = withoutCalendarButton(right)
        const seen = {}
        function uniq(list) {
            const out = []
            for (let i = 0; i < list.length; i++) {
                // a widget renamed since: the old id stands for the new one
                const id = list[i] === "omaudix" ? "media" : list[i]
                if (!id || seen[id]) continue
                seen[id] = true
                out.push(id)
            }
            return out
        }
        left = uniq(left); center = uniq(center); right = uniq(right)
        for (let i = 0; i < defaults.length; i++) {
            const id = defaults[i]
            if (!seen[id]) { right.push(id); seen[id] = true }
        }
        root.barLeft = left; root.barCenter = center; root.barRight = right
    }

    function moveBarPlugin(fromRegion, fromIndex, toRegion, toIndex) {
        const src = root._regionArray(fromRegion)
        const dst = fromRegion === toRegion ? src : root._regionArray(toRegion)
        if (fromIndex < 0 || fromIndex >= src.length) return
        const item = src.splice(fromIndex, 1)[0]
        let insertAt = Math.max(0, Math.min(dst.length, toIndex))
        if (fromRegion === toRegion && fromIndex < toIndex) insertAt = Math.max(0, insertAt - 1)
        dst.splice(insertAt, 0, item)
        root._setRegion(fromRegion, src)
        root._setRegion(toRegion, dst)
        root.save()
    }

    function removeBarPlugin(region, index) {
        const src = root._regionArray(region)
        if (index < 0 || index >= src.length) return
        src.splice(index, 1)
        root._setRegion(region, src)
        root.save()
    }

    // Legacy single-list move kept for compatibility; operates on concatenated order.
    function movePlugin(from, to) {
        if (from === to || from < 0 || to < 0) return
        const order = root.pluginOrder.slice()
        if (from >= order.length) return
        const id = order[from]
        // locate region
        function find(id) {
            let i = root.barLeft.indexOf(id); if (i >= 0) return ["left", i]
            i = root.barCenter.indexOf(id); if (i >= 0) return ["center", i]
            i = root.barRight.indexOf(id); if (i >= 0) return ["right", i]
            return null
        }
        // simple fallback: rebuild in right region
        order.splice(from, 1); order.splice(Math.max(0, Math.min(order.length, to)), 0, id)
        root.barLeft = []; root.barCenter = []; root.barRight = order
        root.normalizeBarRegions(); root.save()
    }

    // ---- Hyprland ---------------------------------------------------------
    property int gapsIn: 5
    property int gapsOut: 10
    property int borderSize: 2
    // niri draws a border only while this is on; a Border width above zero
    // turns it back on (see apply()), so the slider is never silently dead.
    property bool borderOn: true
    // Arranging: centering and the empty workspace (niri layout options).
    // centerFocusedColumn "" follows the layout mode (see aequalyn-niri-apply).
    property bool alwaysCenterSingleColumn: false
    property bool emptyWorkspaceAboveFirst: false
    property string centerFocusedColumn: ""
    // Input page: keyboard options, touchpad/mouse behaviour, pointer focus.
    // Written to the niri section and rendered into input.kdl by
    // aequalyn-niri-apply; repeat 0 means niri's own default.
    property string kbOptions: ""
    property string kbTrackLayout: ""
    property bool numlock: false
    property int keyboardRepeatDelay: 0
    property int keyboardRepeatRate: 0
    property bool touchpadDwt: false
    property bool touchpadDwtp: false
    property bool touchpadDisabledExternal: false
    property bool touchpadDrag: true
    property bool touchpadDragLock: false
    property string touchpadAccelProfile: ""
    property real touchpadAccelSpeed: 0
    property string touchpadScrollMethod: ""
    property real touchpadScrollFactor: 1
    property string touchpadTapButtonMap: ""
    property bool touchpadLeftHanded: false
    property bool touchpadMiddleEmulation: false
    property bool mouseNaturalScroll: false
    property string mouseAccelProfile: ""
    property real mouseAccelSpeed: 0
    property string mouseScrollMethod: ""
    property bool mouseScrollButtonLock: false
    property bool mouseLeftHanded: false
    property bool mouseMiddleEmulation: false
    property bool warpMouseToFocus: false
    property bool focusFollowsMouse: false
    property bool workspaceAutoBackAndForth: false
    property bool overviewHotCorner: true
    property int rounding: 12
    property real activeOpacity: 1.0
    property real inactiveOpacity: 0.95
    property bool blurEnabled: true
    // "auto" | "full" | "light". Light leaves out what costs most (blur and shadows behind
    // windows and panels, the pointer's trail and halo): auto is light on a machine with
    // little memory or at most two cores
    property string performance: "auto"
    // the painted shadows and glows of the bar and docks
    readonly property bool softened: root.blurEnabled && !root.light
    property bool weak: false
    readonly property bool light: root.performance === "light" || (root.performance === "auto" && root.weak)
    property FileView memFile: FileView { path: "/proc/meminfo"; printErrors: false; onLoaded: root.weigh() }
    property FileView cpuFile: FileView { path: "/proc/cpuinfo"; printErrors: false; onLoaded: root.weigh() }
    function weigh() {
        const m = /^MemTotal:\s+(\d+)/m.exec(root.memFile.text() || "")
        const cores = ((root.cpuFile.text() || "").match(/^processor\s*:/gm) || []).length
        root.weak = (!!m && Number(m[1]) < 4300000) || (cores > 0 && cores <= 2)
    }
    property int blurSize: 6
    property bool animationsEnabled: true
    property string layout: "dwindle"
    property bool naturalScroll: true
    property bool tapToClick: true
    property bool clickfingerBehavior: false
    property string kbLayout: "us"
    property int followMouse: 1
    property int sensitivity: 0

    // ---- Power / idle -----------------------------------------------------
    // Applied by aequalyn-idle-niri, which writes the swayidle config and restarts
    // swayidle. Each action can be turned off independently; a
    // timeout of 0 is treated as "never" too.
    property bool lockEnabled: true
    property int lockMinutes: 5
    property bool screenOffEnabled: true
    property int screenOffMinutes: 6
    property bool suspendEnabled: true
    property int suspendMinutes: 15
    // how the screen looks while locked: "classic" (made from the wallpaper) or one of
    // the designs in ~/.config/hypr/lockscreens, applied by bin/aequalyn-lockscreen
    property string lockStyle: "classic"
    property string lockWallpaperSource: "wallpaper" // wallpaper | theme | solid
    property string lockFieldPosition: "center" // center | bottom | left
    property bool lockShowUser: true
    // who to call when this computer is found, on the lock screen (Lock and sleep)
    property var lockOwner: ({ on: false, name: "", contact: "" })
    function cleanOwner(o) {
        const d = o && typeof o === "object" ? o : {}, line = s => String(s || "").replace(/[\u0000-\u001f]/g, " ").slice(0, 120)
        return { on: d.on === true, name: line(d.name), contact: line(d.contact) }
    }
    function setLockOwner(patch) { root.lockOwner = root.cleanOwner(Object.assign({}, root.lockOwner, patch)); root.save() }
    property bool lockShowClock: true
    property bool lockShowDate: true
    property bool lockShowMedia: true
    property bool lockShowBattery: false
    property real lockClockX: -1
    property real lockClockY: -1
    property real lockFieldX: -1
    property real lockFieldY: -1
    property string lockCustomLayout: ""

    // one of the designs (String(undefined) passes a name pattern, and was saved so)
    function knownLockStyle(name) { return LockDesigns.list.some(d => d.key === String(name)) }

    function setLockStyle(name) {
        if (!root.knownLockStyle(name)) return
        root.lockStyle = name
        root.save()
        // hyprlock designs do not exist on niri; the shell lock plugin is used.
    }
    property Process lockStyleProc: Process { running: false }

    readonly property var powerKeys: [
        "lockEnabled", "lockMinutes",
        "screenOffEnabled", "screenOffMinutes",
        "suspendEnabled", "suspendMinutes"
    ]

    readonly property var dockKeys: [
        "dockEnabled", "dockPosition", "dockAutohide", "dockIconSize", "dockScreen", "dockPinned"
    ]

    property bool ready: false
    property bool _loading: false
    readonly property string configPath: Quickshell.env("HOME") + "/.config/aequalyn/settings.json"
    // Keep the full document that was loaded so saving one section cannot drop
    // settings owned by other tools, such as per-workspace layouts.
    property var rawSettings: ({})

    function _data() {
        const data = Object.assign({}, root.rawSettings || {})
        data.version = 1
        data.language = root.language
        data.updateChannel = root.updateChannel
        data.updateNotify = root.updateNotify
        data.updateCheckMinutes = root.updateCheckMinutes
        data.updateSources = root.updateSources
        Object.assign(data, {
            appearance: {
                themeMode: root.themeMode,
                themeApps: root.themeApps,
                themeAppsOff: root.themeAppsOff,
                themeReopen: root.themeReopen,
                themeBrowser: root.themeBrowser,
                pluginOrder: root.pluginOrder,
                barLeft: root.barLeft,
                barCenter: root.barCenter,
                barRight: root.barRight,
                barHeight: root.barHeight,
                barPosition: root.barPosition,
                barFree: root.barFree,
                notificationPosition: root.notificationPosition,
                barOpacity: root.barOpacity,
                barSidePercent: root.barSidePercent,
                barClicks: root.barClicks,
                barCenterPercent: root.barCenterPercent,
                barInk: root.barInk,
                barInkPattern: root.barInkPattern,
                showClock: root.showClock,
                showCalendar: root.showCalendar,
                showWorkspaces: root.showWorkspaces,
                workspaceCount: root.workspaceCount,
                workspaceLabelStyle: root.workspaceLabelStyle,
                workspaceShowEmpty: root.workspaceShowEmpty,
                showMedia: root.showMedia,
                showVolume: root.showVolume,
                showBrightness: root.showBrightness,
                showCpu: root.showCpu,
                showNetwork: root.showNetwork,
                showBattery: root.showBattery,
                showTemperature: root.showTemperature,
                showTray: root.showTray,
                showBluetooth: root.showBluetooth,
                showSettingsButton: root.showSettingsButton,
                showClipscape: root.showClipscape,
                glanceRefreshIntervalSec: root.glanceRefreshIntervalSec,
                glancectlPath: root.glancectlPath,
                showAppsMenu: root.showAppsMenu,
                showPower: root.showPower,
                showScreenRecorder: root.showScreenRecorder,
                showScreenshot: root.showScreenshot,
                showTitle: root.showTitle,
                showCaffeine: root.showCaffeine,
                showNotifications: root.showNotifications,
                showAtelier: root.showAtelier,
                showLayouts: root.showLayouts,
                clockSeconds: root.clockSeconds,
                use24h: root.use24h,
                showBarDate: root.showBarDate,
                clockDateFormat: root.clockDateFormat,
                clockLeftClick: root.clockLeftClick,
                clockRightClick: root.clockRightClick,
                wallpaperPath: root.wallpaperPath
            },
            wallpaper: root.wallpaperCfg,
            palette: root.paletteCfg,
            atelier: root.atelierCfg,
            backdrop: root.backdropCfg,
            startup: root.startupCfg,
            terminalCursor: root.terminalCursorCfg,
            quickPanel: root.quickPanelCfg,
            desktopMenu: root.desktopMenuCfg,
            notifications: root.notificationsCfg,
            panelLook: root.panelLookCfg,
            console: root.consoleCfg,
            files: root.filesCfg,
            livePanelLook: root.livePanelLook,
            liveStyles: root.liveStyles,
            liveBattery: root.liveBattery,
            windowBorder: root.windowBorder,
            windowBorderSpeed: root.windowBorderSpeed,
            wifi: {
                allowRestricted: root.wifiAllowRestricted
            },
            tasks: {
                memory: root.taskMemory
            },
            uiFont: root.uiFont,
            monoFont: root.monoFont,
            fontSize: root.fontSize,
            fontAntialiasing: root.fontAntialiasing,
            fontHinting: root.fontHinting,
            fontSubpixel: root.fontSubpixel,
            fontSame: root.fontSame,
            plugins: root.enabledPlugins,
            pluginsKnown: root.pluginsKnown,
            userWidgets: root.userWidgets,
            noSandboxPlugins: root.noSandboxPlugins,
            rootAllowed: root.rootAllowed,
            barStyle: root.barStyleCfg,
            match: root.matchCfg,
            dock: {
                enabled: (Array.isArray(root.enabledPlugins) ? root.enabledPlugins : []).indexOf("docks") >= 0,
                position: root.dockPosition,
                autohide: root.dockAutohide,
                iconSize: root.dockIconSize,
                screen: root.dockScreen,
                pinned: root.dockPinned,
                showWebappsInDock: root.showWebappsInDock,
                unpinned: root.dockUnpinned
            },
            // Kept in step with the values here, never left as the stale
            // Hyprland-era ones: a generator reads this section only before
            // a section of its own exists, and then these are the choices.
            hyprland: Object.assign({}, (root.rawSettings && root.rawSettings.hyprland) || {}, {
                gapsIn: root.gapsIn,
                gapsOut: root.gapsOut,
                borderSize: root.borderSize,
                rounding: root.rounding,
                activeOpacity: root.activeOpacity,
                inactiveOpacity: root.inactiveOpacity,
                blurEnabled: root.blurEnabled,
                performance: root.performance,
                blurSize: root.blurSize,
                animationsEnabled: root.animationsEnabled,
                layout: root.layout,
                naturalScroll: root.naturalScroll,
                tapToClick: root.tapToClick,
                clickfingerBehavior: root.clickfingerBehavior,
                kbLayout: root.kbLayout,
                followMouse: root.followMouse,
                sensitivity: root.sensitivity
            }),
            // The section as it is on disk comes first: it also holds what the
            // other niri tools keep there (aequalyn-niri-look's ring, colours,
            // blur and shadows, aequalyn-niri-layout's column width and
            // layout). The keys this file owns come last, so that a change made
            // here is the value saved. (With the disk values last, a moved
            // slider was written back as the old value, and niri never saw it.)
            niri: Object.assign({}, (root.rawSettings && root.rawSettings.niri) || {}, {
                gaps: root.gapsIn,
                borderSize: root.borderSize,
                borderOn: root.borderOn,
                rounding: root.rounding,
                activeOpacity: root.activeOpacity,
                inactiveOpacity: root.inactiveOpacity,
                animationsEnabled: root.animationsEnabled,
                alwaysCenterSingleColumn: root.alwaysCenterSingleColumn,
                emptyWorkspaceAboveFirst: root.emptyWorkspaceAboveFirst,
                centerFocusedColumn: root.centerFocusedColumn,
                kbLayout: root.kbLayout,
                kbOptions: root.kbOptions,
                kbTrackLayout: root.kbTrackLayout,
                numlock: root.numlock,
                keyboardRepeatDelay: root.keyboardRepeatDelay,
                keyboardRepeatRate: root.keyboardRepeatRate,
                naturalScroll: root.naturalScroll,
                tapToClick: root.tapToClick,
                clickfingerBehavior: root.clickfingerBehavior,
                touchpadDwt: root.touchpadDwt,
                touchpadDwtp: root.touchpadDwtp,
                touchpadDisabledExternal: root.touchpadDisabledExternal,
                touchpadDrag: root.touchpadDrag,
                touchpadDragLock: root.touchpadDragLock,
                touchpadAccelProfile: root.touchpadAccelProfile,
                touchpadAccelSpeed: root.touchpadAccelSpeed,
                touchpadScrollMethod: root.touchpadScrollMethod,
                touchpadScrollFactor: root.touchpadScrollFactor,
                touchpadTapButtonMap: root.touchpadTapButtonMap,
                touchpadLeftHanded: root.touchpadLeftHanded,
                touchpadMiddleEmulation: root.touchpadMiddleEmulation,
                mouseNaturalScroll: root.mouseNaturalScroll,
                mouseAccelProfile: root.mouseAccelProfile,
                mouseAccelSpeed: root.mouseAccelSpeed,
                mouseScrollMethod: root.mouseScrollMethod,
                mouseScrollButtonLock: root.mouseScrollButtonLock,
                mouseLeftHanded: root.mouseLeftHanded,
                mouseMiddleEmulation: root.mouseMiddleEmulation,
                warpMouseToFocus: root.warpMouseToFocus,
                focusFollowsMouse: root.focusFollowsMouse,
                workspaceAutoBackAndForth: root.workspaceAutoBackAndForth,
                overviewHotCorner: root.overviewHotCorner
            }),
            power: {
                lockEnabled: root.lockEnabled,
                lockMinutes: root.lockMinutes,
                screenOffEnabled: root.screenOffEnabled,
                screenOffMinutes: root.screenOffMinutes,
                suspendEnabled: root.suspendEnabled,
                suspendMinutes: root.suspendMinutes,
                lockStyle: root.lockStyle,
                lockWallpaperSource: root.lockWallpaperSource,
                lockFieldPosition: root.lockFieldPosition,
                lockShowUser: root.lockShowUser,
                lockOwner: root.lockOwner,
                lockShowClock: root.lockShowClock,
                lockShowDate: root.lockShowDate,
                lockShowMedia: root.lockShowMedia,
                lockShowBattery: root.lockShowBattery,
                lockClockX: root.lockClockX,
                lockClockY: root.lockClockY,
                lockFieldX: root.lockFieldX,
                lockFieldY: root.lockFieldY,
                lockCustomLayout: root.lockCustomLayout
            }
        })
        return data
    }

    // Write the JSON and re-apply the Hyprland half. It's written next to settings.json and
    // moved over it, so the watcher below never reads a half-written file.
    // inside a plugin's wall (its widgets read settings here too) nothing is written or applied
    readonly property bool walled: Quickshell.env("AEQUALYN_PLUGIN_WALLED") === "1"
    function save() {
        if (root.walled) return
        // a write still running would swallow this one: it is made right after
        if (root.writeProc.running) { root.writeAgain = true; return }
        root.writeAgain = false
        const json = JSON.stringify(root._data(), null, 2)
        writeProc.command = [
            "sh", "-c",
            'd="$HOME/.config/aequalyn" && mkdir -p "$d" && printf \'%s\' "$1" > "$d/.settings.json.tmp" '
            + '&& mv -f "$d/.settings.json.tmp" "$d/settings.json"',
            "sh", json
        ]
        writeProc.running = true
    }

    function applyHyprland() {
        if (root.walled) return
        // Name kept for API compatibility; on niri it renders the KDL look.
        hyprProc.command = ["aequalyn-niri-apply"];
        hyprProc.running = true
    }

    // Regenerate the swayidle config from the power settings and restart swayidle
    // (it has no live reload).
    function applyIdle() {
        if (root.walled) return
        // Absolute path: the Settings UI must keep working even when
        // ~/.local/bin is not on PATH (e.g. a shell started outside the
        // session's autostart environment).
        idleProc.command = [Quickshell.env("HOME") + "/.local/bin/aequalyn-idle-niri"]
        idleProc.running = true
    }

    // Re-apply the colours everywhere (after "Apps use these colours too" changes, or on
    // switching to wallpaper colours): made again from the current wallpaper when the
    // colours follow it, else the current theme's. The wallpaper itself never changes.
    function retheme() {
        themeProc.command = ["sh", "-c",
            'if [ "$(cat "$AEQUALYN_QS_CONFIG/theme.conf" 2>/dev/null)" = wallpaper ]; then '
            + 'exec aequalyn-theme --colors-only --refresh; fi; '
            + 'qs ipc call theme reapply >/dev/null 2>&1 || true']
        themeProc.running = true
    }

    function togglePlugin(id, on) {
        const cur = Array.isArray(root.enabledPlugins) ? root.enabledPlugins.slice() : []
        const i = cur.indexOf(id)
        if (on && i < 0) cur.push(id)
        if (!on && i >= 0) cur.splice(i, 1)
        root.enabledPlugins = cur
        // turned on: its widget onto the bar (right side, before the gear), unless one of
        // its widgets is there already
        if (on) {
            root.placeWidget(UserPlugins.hasWidget(id) ? [id] : Widgets.widgetsOf(id))
        }
        root.save()
    }
    function placeWidget(ws) {
        const placed = root.barLeft.concat(root.barCenter, root.barRight)
        if (ws.length === 0 || ws.some(w => placed.indexOf(w) >= 0)) return false
        const right = root.barRight.slice()
        const gear = right.indexOf("settingsbutton")
        right.splice(gear >= 0 ? gear : right.length, 0, ws[0])
        root.barRight = right
        return true
    }
    // A plugin the Store just installed is on already: its widget goes onto the bar the
    // first time the shell sees it there, and where you then move it, or that you take it
    // off, is kept. Saved as userWidgets.
    property var userWidgets: []
    function placeUserWidgets() {
        if (!root.ready) return
        const fresh = UserPlugins.list.filter(p => UserPlugins.hasWidget(p.id) && root.userWidgets.indexOf(p.id) < 0
            && (root.enabledPlugins || []).indexOf(p.id) >= 0).map(p => p.id)
        if (fresh.length === 0) return
        root.userWidgets = root.userWidgets.concat(fresh)
        for (const id of fresh) root.placeWidget([id])
        root.save()
    }
    property Connections userWidgetWatch: Connections {
        target: UserPlugins
        function onListChanged() { root.placeUserWidgets() }
    }
    onEnabledPluginsChanged: Qt.callLater(root.placeUserWidgets)
    // the Store's plugins can be read before the settings are: place them once both are
    onReadyChanged: if (root.ready) Qt.callLater(root.placeUserWidgets)

    function apply(key, value) {
        root[key] = value
        // Raising Border width above zero means borders are wanted: turn
        // them on with it, or niri (border off) shows nothing changing.
        if (key === "borderSize" && Number(value) > 0) root.borderOn = true
        root.save()
        if (key === "themeApps" || key === "themeAppsOff" || key === "themeMode")
            root.pendingRetheme = true
        if (key === "themeBrowser") {
            // Publish/withdraw the browser policy as soon as the toggle
            // changes -- through the root gate, whose approval window is
            // the only password prompt the desktop ever shows (the script
            // stages the colour and calls exec-root itself).
            root.browserProc.command = ["sh", "-c",
                'aequalyn-browser-theme ' + (value ? "on" : "off") + ' >/dev/null 2>&1 || true']
            root.browserProc.running = true
        }
        if (root.powerKeys.indexOf(key) >= 0)
            root.applyIdle()
    }

    // ---- community parts (looks' ends, surfaces and ornaments as data) --------------------
    // read before the settings, so a look's part chosen in them is known when they are
    // checked (an unknown one would fall back, and be saved so); read again when it changes
    property int partsRev: 0
    property FileView partsFile: FileView {
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/aequalyn/parts.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: { reload(); root.loadParts() }
        // gone (the last look with parts removed): no community parts at all
        onLoadFailed: { root.partsGone = true; root.loadParts() }
        onLoaded: root.partsGone = false
    }
    property bool partsGone: false
    function loadParts() {
        let doc = null
        if (!root.partsGone)
            try { doc = JSON.parse(root.partsFile.text() || "null") } catch (e) {}
        Community.load(doc)
        root.partsRev++
    }
    // a look about to be worn: its parts, if it was installed a moment ago
    function refreshParts() { root.partsFile.reload(); root.loadParts() }

    function load(raw) {
        if (root.partsRev === 0) root.loadParts()
        const wasReady = root.ready
        root._loading = true
        if (!raw || raw.trim() === "") {
            if (root.ready) return
            root.ready = true
            root.save()
            return
        }
        let d
        try { d = JSON.parse(raw) } catch (e) {
            console.error("Aequalyn: could not parse settings.json:", e)
            return
        }
        root.rawSettings = d
        const a = d.appearance || {}
        const h = d.niri || d.hyprland || {}
        const p = d.power || {}
        const dk = d.dock || {}
        const w = d.wifi || {}
        const pick = (v, fallback) => (v === undefined || v === null) ? fallback : v
        root.language = /^(auto|[a-z][a-z])$/.test(d.language || "") ? d.language : "auto"   // Tr takes the system's for one it does not speak
        root.updateChannel = d.updateChannel === "edge" ? "edge" : "stable"
        root.updateNotify = d.updateNotify === true
        root.updateCheckMinutes = root.updateCheckIntervals.indexOf(Number(d.updateCheckMinutes)) >= 0
            ? Number(d.updateCheckMinutes) : 60
        root.updateSources = Array.isArray(d.updateSources)
            ? d.updateSources.filter(k => root.updateSourceKeys.indexOf(k) >= 0)
            : ["arch", "flatpak", "snap", "appimage"]

        root.wifiAllowRestricted = pick(w.allowRestricted, false) === true
        const tk = d.tasks && typeof d.tasks === "object" ? d.tasks : {}
        root.taskMemory = ["low", "auto", "high", "none"].indexOf(tk.memory) >= 0 ? tk.memory : "auto"

        root.themeMode = pick(a.themeMode, root.themeMode)
        root.themeApps = pick(a.themeApps, root.themeApps)
        root.themeAppsOff = Array.isArray(a.themeAppsOff) ? a.themeAppsOff.filter(x => typeof x === "string") : []
        root.themeReopen = pick(a.themeReopen, root.themeReopen)
        root.themeBrowser = pick(a.themeBrowser, root.themeBrowser)
        root.barHeight = pick(a.barHeight, root.barHeight)
        root.barFree = BarFree.clean(a.barFree)
        root.barPosition = ["bottom", "left", "right"].indexOf(a.barPosition) >= 0 ? a.barPosition : "top"
        root.notificationPosition = root.notificationPlaces.indexOf(a.notificationPosition) >= 0 ? a.notificationPosition : "top-right"
        root.barOpacity = pick(a.barOpacity, root.barOpacity)
        root.barSidePercent = Math.max(0, Math.min(100, Math.round(Number(pick(a.barSidePercent, root.barSidePercent)) || 0)))
        root.barClicks = a.barClicks && typeof a.barClicks === "object" && !Array.isArray(a.barClicks) ? a.barClicks : ({})
        root.barCenterPercent = Math.max(0, Math.min(100, Math.round(Number(pick(a.barCenterPercent, root.barCenterPercent)) || 0)))
        root.barInk = a.barInk === "theme" ? "theme" : "own"
        root.barInkPattern = typeof a.barInkPattern === "string" ? a.barInkPattern : "all"
        root.showClock = pick(a.showClock, root.showClock)
        root.showCalendar = pick(a.showCalendar, root.showCalendar)
        root.showWorkspaces = pick(a.showWorkspaces, root.showWorkspaces)
        root.workspaceCount = Math.max(1, Math.min(10, Math.round(Number(pick(a.workspaceCount, root.workspaceCount)) || 5)))
        root.workspaceLabelStyle = ["numbers", "roman", "japanese", "symbols"].indexOf(pick(a.workspaceLabelStyle, root.workspaceLabelStyle)) >= 0
            ? pick(a.workspaceLabelStyle, root.workspaceLabelStyle) : "numbers"
        root.workspaceShowEmpty = pick(a.workspaceShowEmpty, root.workspaceShowEmpty) !== false
        root.showMedia = pick(a.showMedia, root.showMedia)
        root.showVolume = pick(a.showVolume, root.showVolume)
        root.showBrightness = pick(a.showBrightness, root.showBrightness)
        root.showCpu = pick(a.showCpu, root.showCpu)
        root.showNetwork = pick(a.showNetwork, root.showNetwork)
        root.showBattery = pick(a.showBattery, root.showBattery)
        root.showTemperature = pick(a.showTemperature, root.showTemperature)
        root.showTray = pick(a.showTray, root.showTray)
        root.showBluetooth = pick(a.showBluetooth, root.showBluetooth)
        root.showSettingsButton = pick(a.showSettingsButton, root.showSettingsButton)
        root.showClipscape = pick(a.showClipscape, root.showClipscape)
        root.glanceRefreshIntervalSec = Math.max(5, Math.min(600, Math.round(Number(pick(a.glanceRefreshIntervalSec, root.glanceRefreshIntervalSec)) || 30)))
        root.glancectlPath = String(pick(a.glancectlPath, root.glancectlPath))
        root.showAppsMenu = pick(a.showAppsMenu, root.showAppsMenu)
        root.showPower = pick(a.showPower, root.showPower)
        root.showScreenRecorder = pick(a.showScreenRecorder, root.showScreenRecorder)
        root.showScreenshot = pick(a.showScreenshot, root.showScreenshot)
        root.showTitle = pick(a.showTitle, root.showTitle)
        root.showCaffeine = pick(a.showCaffeine, root.showCaffeine)
        root.showNotifications = pick(a.showNotifications, root.showNotifications)
        root.showAtelier = pick(a.showAtelier, root.showAtelier)
        root.showLayouts = pick(a.showLayouts, root.showLayouts)
        // Bar layout: prefer region arrays; migrate legacy single pluginOrder.
        if (Array.isArray(a.barLeft) || Array.isArray(a.barCenter) || Array.isArray(a.barRight)) {
            root.barLeft = pick(a.barLeft, root.barLeft)
            root.barCenter = pick(a.barCenter, root.barCenter)
            root.barRight = pick(a.barRight, root.barRight)
        } else if (Array.isArray(a.pluginOrder)) {
            const order = a.pluginOrder.slice()
            const leftSet = { workspaces: true, appsmenu: true }
            const centerSet = { clock: true, media: true, title: true }
            const left = [], center = [], right = []
            for (let i = 0; i < order.length; i++) {
                const id = order[i]
                if (leftSet[id]) left.push(id)
                else if (centerSet[id]) center.push(id)
                else right.push(id)
            }
            root.barLeft = left; root.barCenter = center; root.barRight = right
        }
        root.normalizeBarRegions()
        // Ensure fixed controls are present and placed reasonably if missing
        if (root.barLeft.indexOf("appsmenu") < 0 && root.barCenter.indexOf("appsmenu") < 0 && root.barRight.indexOf("appsmenu") < 0)
            root.barLeft = ["appsmenu"].concat(root.barLeft)
        if (root.barLeft.indexOf("settingsbutton") < 0 && root.barCenter.indexOf("settingsbutton") < 0 && root.barRight.indexOf("settingsbutton") < 0)
            root.barRight = root.barRight.concat(["settingsbutton"])
        if (root.barLeft.indexOf("barbutton") < 0 && root.barCenter.indexOf("barbutton") < 0 && root.barRight.indexOf("barbutton") < 0)
            root.barRight = root.barRight.concat(["barbutton"])
        root.clockSeconds = pick(a.clockSeconds, root.clockSeconds)
        root.use24h = pick(a.use24h, root.use24h)
        root.showBarDate = pick(a.showBarDate, root.showBarDate)
        const dateFormats = ["ddd MMM d", "dddd, d MMMM", "dd/MM/yyyy", "MM/dd/yyyy", "yyyy-MM-dd"]
        root.clockDateFormat = dateFormats.indexOf(pick(a.clockDateFormat, root.clockDateFormat)) >= 0
            ? pick(a.clockDateFormat, root.clockDateFormat) : "ddd MMM d"
        const clickActions = ["calendar", "clock-settings", "nothing"]
        root.clockLeftClick = clickActions.indexOf(pick(a.clockLeftClick, root.clockLeftClick)) >= 0
            ? pick(a.clockLeftClick, root.clockLeftClick) : "calendar"
        root.clockRightClick = clickActions.indexOf(pick(a.clockRightClick, root.clockRightClick)) >= 0
            ? pick(a.clockRightClick, root.clockRightClick) : "clock-settings"
        root.wallpaperPath = pick(a.wallpaperPath, root.wallpaperPath)

        root.wallpaperCfg = root._merge(root.wallpaperDefaults, d.wallpaper)
        root.paletteCfg = root._merge(root.paletteDefaults, d.palette)
        root.atelierCfg = root._merge(root.atelierDefaults, d.atelier)
        root.backdropCfg = root._merge(root.backdropDefaults, d.backdrop)
        root.startupCfg = root._merge(root.startupDefaults, d.startup)
        root.terminalCursorCfg = TerminalCursor.clean(d.terminalCursor)
        root.quickPanelCfg = root._merge(root.quickPanelDefaults, d.quickPanel)
        root.notificationsCfg = NotificationRules.clean(d.notifications)
        root.desktopMenuCfg = root._merge(root.desktopMenuDefaults, d.desktopMenu)
        root.consoleCfg = ConsoleLook.clean(d.console)
        root.filesCfg = FilesLook.clean(d.files)
        root.livePanelLook = d.livePanelLook !== false
        root.liveStyles = d.liveStyles !== false
        root.liveBattery = ["same", "slow", "still"].indexOf(d.liveBattery) >= 0 ? d.liveBattery : "slow"
        root.windowBorder = ["none", "flow", "run"].indexOf(d.windowBorder) >= 0 ? d.windowBorder : "none"
        root.windowBorderSpeed = ["slow", "normal", "fast"].indexOf(d.windowBorderSpeed) >= 0 ? d.windowBorderSpeed : "normal"
        root.panelLookCfg = d.panelLook && typeof d.panelLook === "object" && !Array.isArray(d.panelLook) ? d.panelLook : ({ all: {} })
        // the plugins: worked out whole and set once (every change rebuilds them all)
        {
            // plugins renamed since: the old id stands for the new one
            const renamed = { omaudix: "media" }
            const rename = list => list.map(x => renamed[x] || x).filter((x, i, all) => all.indexOf(x) === i)
            let on = rename(Array.isArray(d.plugins) ? d.plugins.slice()
                : (Array.isArray(root.enabledPlugins) ? root.enabledPlugins.slice() : []))
            const known = rename(Array.isArray(d.pluginsKnown) ? d.pluginsKnown.slice() : [])
            const fresh = root.newPlugins.filter(id => known.indexOf(id) < 0)
            for (const id of fresh) if (on.indexOf(id) < 0) on.push(id)
            if (dk.enabled === false) on = on.filter(x => x !== "docks")
            root.pluginsKnown = known.concat(fresh)
            if (JSON.stringify(on) !== JSON.stringify(root.enabledPlugins)) root.enabledPlugins = on
            // the sandbox exceptions the supervisor pushed (watchdog.json's noSandbox)
            if (Array.isArray(d.noSandboxPlugins))
                root.noSandboxPlugins = d.noSandboxPlugins.filter(x => typeof x === "string")
            // remembered root consent, from the escalation window
            if (d.rootAllowed && typeof d.rootAllowed === "object" && !Array.isArray(d.rootAllowed)) {
                const ok = {}
                for (const id in d.rootAllowed) {
                    const acts = d.rootAllowed[id]
                    if (acts && typeof acts === "object" && !Array.isArray(acts)) {
                        const clean = {}
                        for (const a in acts) if (acts[a] === true) clean[a] = true
                        if (Object.keys(clean).length) ok[id] = clean
                    }
                }
                root.rootAllowed = ok
            }
        }
        root.barStyleCfg = Object.assign(BarLooks.clean(d.barStyle || {}),
            { chips: !d.barStyle || d.barStyle.chips !== false })
        root.matchCfg = root.cleanMatch(d.match)
        root.userWidgets = Array.isArray(d.userWidgets) ? d.userWidgets.filter(x => /^[a-z][a-z0-9-]{1,39}$/.test(String(x))) : root.userWidgets
        const fontsBefore = root.fontKey
        root.uiFont = String(d.uiFont || a.uiFont || root.uiFont || "Inter")
        root.monoFont = String(d.monoFont || a.monoFont || root.monoFont || "JetBrainsMono Nerd Font")
        root.fontSize = Math.max(8, Math.min(20, Math.round(Number(d.fontSize || a.fontSize || root.fontSize) || 11)))
        root.fontAntialiasing = d.fontAntialiasing !== false
        root.fontHinting = ["none","slight","medium","full"].indexOf(d.fontHinting) >= 0 ? d.fontHinting : "slight"
        root.fontSubpixel = ["rgb","bgr","vrgb","vbgr","none"].indexOf(d.fontSubpixel) >= 0 ? d.fontSubpixel : "rgb"
        root.fontSame = d.fontSame === undefined ? root.uiFont === root.monoFont : d.fontSame === true
        // fonts changed outside the shell (aequalyn-settings, a restored profile)
        if (wasReady && root.fontKey !== fontsBefore) root.applyFonts()

        root.dockPosition = pick(dk.position, root.dockPosition)
        root.dockAutohide = pick(dk.autohide, root.dockAutohide)
        root.dockIconSize = pick(dk.iconSize, root.dockIconSize)
        root.dockScreen = pick(dk.screen, root.dockScreen)
        root.dockPinned = pick(dk.pinned, root.dockPinned)
        root.showWebappsInDock = pick(dk.showWebappsInDock, root.showWebappsInDock)
        // a settings file from before the primary dock: its web app switch decides
        root.dockUnpinned = ["primary", "none"].indexOf(dk.unpinned) >= 0 ? dk.unpinned
            : (dk.showWebappsInDock === false ? "none" : "primary")

        // niri has one gap, kept as "gaps"; a file from before its section has
        // the Hyprland pair, whose inner gap is the one to show.
        root.gapsIn = pick(h.gaps !== undefined ? h.gaps : h.gapsIn, root.gapsIn)
        root.gapsOut = pick(h.gapsOut, root.gapsOut)
        root.borderSize = pick(h.borderSize, root.borderSize)
        root.borderOn = pick(h.borderOn, root.borderOn)
        root.alwaysCenterSingleColumn = pick(h.alwaysCenterSingleColumn, root.alwaysCenterSingleColumn)
        root.emptyWorkspaceAboveFirst = pick(h.emptyWorkspaceAboveFirst, root.emptyWorkspaceAboveFirst)
        root.centerFocusedColumn = pick(h.centerFocusedColumn, root.centerFocusedColumn)
        root.kbOptions = pick(h.kbOptions, root.kbOptions)
        root.kbTrackLayout = pick(h.kbTrackLayout, root.kbTrackLayout)
        root.numlock = pick(h.numlock, root.numlock)
        root.keyboardRepeatDelay = pick(h.keyboardRepeatDelay, root.keyboardRepeatDelay)
        root.keyboardRepeatRate = pick(h.keyboardRepeatRate, root.keyboardRepeatRate)
        root.touchpadDwt = pick(h.touchpadDwt, root.touchpadDwt)
        root.touchpadDwtp = pick(h.touchpadDwtp, root.touchpadDwtp)
        root.touchpadDisabledExternal = pick(h.touchpadDisabledExternal, root.touchpadDisabledExternal)
        root.touchpadDrag = pick(h.touchpadDrag, root.touchpadDrag)
        root.touchpadDragLock = pick(h.touchpadDragLock, root.touchpadDragLock)
        root.touchpadAccelProfile = pick(h.touchpadAccelProfile, root.touchpadAccelProfile)
        root.touchpadAccelSpeed = pick(h.touchpadAccelSpeed, root.touchpadAccelSpeed)
        root.touchpadScrollMethod = pick(h.touchpadScrollMethod, root.touchpadScrollMethod)
        root.touchpadScrollFactor = pick(h.touchpadScrollFactor, root.touchpadScrollFactor)
        root.touchpadTapButtonMap = pick(h.touchpadTapButtonMap, root.touchpadTapButtonMap)
        root.touchpadLeftHanded = pick(h.touchpadLeftHanded, root.touchpadLeftHanded)
        root.touchpadMiddleEmulation = pick(h.touchpadMiddleEmulation, root.touchpadMiddleEmulation)
        root.mouseNaturalScroll = pick(h.mouseNaturalScroll, root.mouseNaturalScroll)
        root.mouseAccelProfile = pick(h.mouseAccelProfile, root.mouseAccelProfile)
        root.mouseAccelSpeed = pick(h.mouseAccelSpeed, root.mouseAccelSpeed)
        root.mouseScrollMethod = pick(h.mouseScrollMethod, root.mouseScrollMethod)
        root.mouseScrollButtonLock = pick(h.mouseScrollButtonLock, root.mouseScrollButtonLock)
        root.mouseLeftHanded = pick(h.mouseLeftHanded, root.mouseLeftHanded)
        root.mouseMiddleEmulation = pick(h.mouseMiddleEmulation, root.mouseMiddleEmulation)
        root.warpMouseToFocus = pick(h.warpMouseToFocus, root.warpMouseToFocus)
        root.focusFollowsMouse = pick(h.focusFollowsMouse, root.focusFollowsMouse)
        root.workspaceAutoBackAndForth = pick(h.workspaceAutoBackAndForth, root.workspaceAutoBackAndForth)
        root.overviewHotCorner = pick(h.overviewHotCorner, root.overviewHotCorner)
        root.rounding = pick(h.rounding, root.rounding)
        root.activeOpacity = pick(h.activeOpacity, root.activeOpacity)
        root.inactiveOpacity = pick(h.inactiveOpacity, root.inactiveOpacity)
        root.blurEnabled = pick(h.blurEnabled, root.blurEnabled)
        root.performance = ["full", "light"].indexOf(h.performance) >= 0 ? h.performance : "auto"
        root.blurSize = pick(h.blurSize, root.blurSize)
        root.animationsEnabled = pick(h.animationsEnabled, root.animationsEnabled)
        root.layout = pick(h.layout, root.layout)
        root.naturalScroll = pick(h.naturalScroll, root.naturalScroll)
        root.tapToClick = pick(h.tapToClick, root.tapToClick)
        root.clickfingerBehavior = pick(h.clickfingerBehavior, root.clickfingerBehavior)
        root.kbLayout = pick(h.kbLayout, root.kbLayout)
        root.followMouse = pick(h.followMouse, root.followMouse)
        root.sensitivity = pick(h.sensitivity, root.sensitivity)

        root.lockEnabled = pick(p.lockEnabled, root.lockEnabled)
        root.lockMinutes = pick(p.lockMinutes, root.lockMinutes)
        root.lockStyle = root.knownLockStyle(p.lockStyle) ? String(p.lockStyle) : "classic"
        root.lockWallpaperSource = ["wallpaper","theme","solid"].indexOf(p.lockWallpaperSource) >= 0 ? p.lockWallpaperSource : root.lockWallpaperSource
        root.lockFieldPosition = ["center","bottom","left"].indexOf(p.lockFieldPosition) >= 0 ? p.lockFieldPosition : root.lockFieldPosition
        root.lockOwner = root.cleanOwner(p.lockOwner)
        root.lockShowUser = pick(p.lockShowUser, root.lockShowUser)
        root.lockShowClock = pick(p.lockShowClock, root.lockShowClock)
        root.lockShowDate = pick(p.lockShowDate, root.lockShowDate)
        root.lockShowMedia = pick(p.lockShowMedia, root.lockShowMedia)
        root.lockShowBattery = pick(p.lockShowBattery, root.lockShowBattery)
        root.lockClockX = pick(p.lockClockX, root.lockClockX)
        root.lockClockY = pick(p.lockClockY, root.lockClockY)
        root.lockFieldX = pick(p.lockFieldX, root.lockFieldX)
        root.lockFieldY = pick(p.lockFieldY, root.lockFieldY)
        root.lockCustomLayout = typeof p.lockCustomLayout === "string" ? p.lockCustomLayout : root.lockCustomLayout
        root.screenOffEnabled = pick(p.screenOffEnabled, root.screenOffEnabled)
        root.screenOffMinutes = pick(p.screenOffMinutes, root.screenOffMinutes)
        root.suspendEnabled = pick(p.suspendEnabled, root.suspendEnabled)
        root.suspendMinutes = pick(p.suspendMinutes, root.suspendMinutes)

        // An external edit (agent / profile import / dotfiles restore) must
        // re-apply the Hyprland half as well. save() already does this for UI
        // changes, so only do it on a reload of a previously loaded config.
        if (wasReady) {
            root.applyHyprland()
            root.applyIdle()
        }
        root._loading = false
        root.ready = true
    }

    // QtObject has no default property, so helpers are declared as typed
    // properties rather than children (same pattern as Quickshell configs).
    property Process writeProc: Process {
        running: false
        onExited: {
            root.applyHyprland()
            if (root.writeAgain) { root.save(); return }
            if (root.pendingRetheme) {
                root.pendingRetheme = false
                root.retheme()
            }
            if (root.pendingTerminalCursor) {
                root.pendingTerminalCursor = false
                root.applyTerminalCursor()
            }
            if (root.pendingFontApply) {
                root.pendingFontApply = false
                root.applyFonts()
            }
        }
    }
    property Process hyprProc: Process { running: false }
    property Process themeProc: Process { running: false }
    property Process idleProc: Process { running: false }
    property Process browserProc: Process { running: false }
    property Process fontApplyProc: Process {
        running: false
        onExited: if (root.fontApplyAgain) { root.fontApplyAgain = false; root.applyFonts() }
    }

    property Process loadProc: Process {
        running: true
        command: ["sh", "-c", 'cat "$HOME/.config/aequalyn/settings.json" 2>/dev/null || true']
        stdout: StdioCollector {
            onStreamFinished: root.load(text)
        }
    }

    // Live-reload when settings.json is edited outside the UI (agent, profile
    // import, dotfiles restore). Our own save() only changes properties, so
    // this never loops.
    property FileView watcher: FileView {
        path: root.configPath
        watchChanges: true
        // watchChanges only emits fileChanged; re-read explicitly so textChanged
        // actually fires for edits made outside the UI (agent, profile import,
        // dotfiles restore).
        onFileChanged: root.watcher.reload()
        // (a write of our own still under way: the file is older than what is shown)
        onTextChanged: if (!root.writeProc.running && !root.pendingFontApply) root.load(root.watcher.text())
    }
}
