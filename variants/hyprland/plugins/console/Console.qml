// Console: the gaming session's screen (aequalyn-session --runner gaming). Full screen over
// the wallpaper, in the theme's colours: the games installed (Steam's, Lutris's, Heroic's,
// Minecraft instances and every app filed as a game), the launchers (Sober, Minecraft's, Lutris,
// the emulators, ...) on a tab of their own, the apps picked for it (up to 30: music, a password
// manager, a browser), the five games and five apps that may run at once, and the settings a couch needs. It is made for the
// controller: aequalyn-pad types its buttons as the keys this reads (arrows, Enter, Escape,
// x, Page Up / Down), and its Guide button opens and closes it over a game.
//
// A game starts on a free slot, 1 to 5, a workspace each (aequalyn-game). When it ends, the
// console comes back; when the console is closed, the game shown last comes back. The apps
// open on the console's workspace (6), or on their own (7) on another screen when the
// settings put them there; five at once.
// X on a game that has not shown yet gives it up: its slot is free at once.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower
import "root:/settings"
import "root:/i18n"
import "root:/style/ConsoleLook.js" as ConsoleLook

Scope {
    id: root
    property var theme: null

    property bool shown: true
    property bool onGame: false       // a game has the screen: the controller is the game's
    property var games: []
    property var slots: ({})
    property var openApps: []         // the apps open: { address, class, name, workspace } (aequalyn-game state)
    property string message: ""
    readonly property int playing: Object.keys(root.slots).length
    readonly property int maxPlaying: 5
    readonly property string home: Quickshell.env("HOME")
    readonly property string gameBin: home + "/.local/bin/aequalyn-game"
    readonly property string runDir: (Quickshell.env("XDG_RUNTIME_DIR") || ("/run/user/" + Quickshell.env("UID"))) + "/aequalyn"

    // its look and its colors: the theme's, the panels', the bar's, the dock's or its own
    ConsoleWear { id: wear; theme: root.theme }
    readonly property color c_bg: wear.colors.bg
    readonly property color c_surface: wear.colors.surface
    readonly property color c_text: wear.colors.text
    readonly property color c_muted: wear.colors.muted
    readonly property color c_accent: wear.colors.accent
    readonly property string font: AequalynSettings.uiFont || "Inter"

    // The picture behind the console: the wallpaper the shell's config says is on -- the
    // source of truth, with the cache copy as a fallback -- watched, so a new one shows at
    // once, the way a theme's colours do. (Both files hold the path, not the picture.)
    property string wallpaperPath: ""
    property bool confWallpaper: false   // wallpaper.conf was read and named a picture
    property string videoPath: ""        // a live wallpaper: the console plays it itself
    function takeFrame(p) { const t = String(p || "").trim(); if (t !== "") root.wallpaperPath = t }
    function isVideo(p) {
        const l = p.toLowerCase()
        return l.endsWith(".mp4") || l.endsWith(".webm") || l.endsWith(".mkv") || l.endsWith(".mov")
    }
    function takeWallpaper(t) {
        const p = String(t || "").trim()
        if (p === "") return
        // a live wallpaper (a video): mpvpaper's layer is under the console, so the console
        // plays it itself, over its still frame (shown until it plays, or if it cannot)
        if (isVideo(p)) { root.videoPath = p; frameProc.target = p; frameProc.running = true; return }
        root.videoPath = ""
        frameProc.target = ""
        root.takeFrame(p)
    }
    function readWallpaperConf() {
        const p = String(wallpaperConf.text() || "").trim()
        root.confWallpaper = p !== ""
        if (p !== "") root.takeWallpaper(p)
        else wallpaperCache.reload()
    }
    FileView {
        id: wallpaperConf
        path: Quickshell.shellDir + "/wallpaper.conf"
        watchChanges: true
        onFileChanged: reload()      // watching only reports the change; it does not re-read
        onLoaded: root.readWallpaperConf()
        onTextChanged: root.readWallpaperConf()
        onLoadFailed: { root.confWallpaper = false; wallpaperCache.reload() }
    }
    FileView {
        id: wallpaperCache
        path: root.home + "/.cache/aequalyn/current-wallpaper"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { if (!root.confWallpaper) root.takeWallpaper(text()) }
        onTextChanged: { if (!root.confWallpaper) root.takeWallpaper(text()) }
    }
    Process {
        id: frameProc
        property string target: ""
        running: false
        command: ["aequalyn-wallpaper", "thumb", frameProc.target]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = String(text || "").trim()
                frameProc.running = false
                frameProc.target = ""
                if (f !== "") root.takeFrame(f)
            }
        }
    }

    // the controller in use, as the pad names it (ps5, ps4, xbox, pc: the one pressed last)
    // for the button hints
    property string joystick: "pc"
    FileView {
        id: padNameFile
        path: root.inputReady ? root.runDir + "/padname" : ""
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.readPadName()
        onTextChanged: root.readPadName()
    }
    function readPadName() {
        const k = String(padNameFile.text() || "").split("\t")[0].trim().toLowerCase()
        root.joystick = k.startsWith("ps") ? "ps" : (k === "xbox" ? "xbox" : "pc")
    }

    // the battery, on a laptop: its level and whether it charges, as UPower says when they change
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: !!root.battery && root.battery.ready !== false
                                       && root.battery.isLaptopBattery && root.battery.isPresent
    readonly property int batteryLevel: root.hasBattery ? Math.round((root.battery.percentage || 0) * 100) : -1
    readonly property bool batteryCharging: root.hasBattery
        && (root.battery.state === UPowerDeviceState.Charging || root.battery.state === UPowerDeviceState.FullyCharged)

    // ---- the screen: the one picked in the settings (aequalyn-game screen), or every one
    // showing the same picture (mirrored by Hyprland, so one screen to Quickshell) ----------
    property string screenName: ""
    property bool mirror: false
    property bool split: false            // the apps on another screen than the games
    // they are: asked for, two screens or more, not mirrored
    readonly property bool appsApart: root.split && !root.mirror && Quickshell.screens.length > 1
    FileView {
        path: Quickshell.env("HOME") + "/.config/aequalyn/gaming.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { const c = JSON.parse(text() || "{}"); root.screenName = String(c.screen || ""); root.mirror = !!c.mirror; root.split = !!c.split }
            catch (e) { root.screenName = ""; root.mirror = false; root.split = false }
        }
    }
    readonly property var consoleScreen: {
        const all = Quickshell.screens
        for (let i = 0; i < all.length; i++) if (all[i].name === root.screenName) return all[i]
        return all.length ? all[0] : null
    }
    function nextScreen() {
        const names = Quickshell.screens.map(s => s.name)
        if (names.length < 2) { say("Only one screen is connected"); return }
        const at = names.indexOf(root.screenName)
        // the first (as it comes), then each other screen by its name, then the first again
        const next = root.screenName === "" ? names[1] : (at < 0 || at + 1 >= names.length ? "" : names[at + 1])
        root.screenName = next
        Quickshell.execDetached(["python3", root.gameBin, "screen", next === "" ? "auto" : next])
        say(Tr.t("The console and the games: on %1", [next === "" ? names[0] : next]))
    }
    function toggleMirror() {
        if (Quickshell.screens.length < 2 && !root.mirror) { say("Only one screen is connected"); return }
        root.mirror = !root.mirror
        Quickshell.execDetached(["python3", root.gameBin, "screen", "--mirror", root.mirror ? "on" : "off"])
        say(root.mirror ? "Every screen shows the console" : "Each screen shows its own again")
    }
    function toggleSplit() {
        if (Quickshell.screens.length < 2 && !root.split) { say("Only one screen is connected: the apps show where the games do"); return }
        root.split = !root.split
        Quickshell.execDetached(["python3", root.gameBin, "screen", "--split", root.split ? "on" : "off"])
        say(!root.split ? "The apps show on the games' screen again"
            : root.mirror ? "The apps go to another screen once every screen stops showing the console"
            : "The apps show on the other screen, the games on this one")
    }

    // ---- the apps of the Applications tab: picked from every app, up to 30, kept in
    // ~/.config/aequalyn/gaming-apps.json --------------------------------------------------
    readonly property int maxApps: 30
    property var allApps: []          // { id, name, icon }: every app (aequalyn-game apps)
    property var appIds: []           // the ones picked, in the order they were
    readonly property var apps: {
        const by = {}
        for (let i = 0; i < root.allApps.length; i++) by[root.allApps[i].id] = root.allApps[i]
        return root.appIds.filter(id => !!by[id]).map(id => by[id])
    }
    FileView {
        id: appsFile
        path: Quickshell.env("HOME") + "/.config/aequalyn/gaming-apps.json"
        printErrors: false
        atomicWrites: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const a = JSON.parse(text() || "{}").apps
                root.appIds = Array.isArray(a) ? a.map(String).slice(0, root.maxApps) : []
            } catch (e) { root.appIds = [] }
        }
    }
    function saveApps(ids) {
        root.appIds = ids.slice(0, root.maxApps)
        appsFile.setText(JSON.stringify({ apps: root.appIds }, null, 2) + "\n")
    }
    function toggleApp(id) {
        if (root.appIds.indexOf(id) >= 0) { removeApp(id); return }
        if (root.appIds.length >= root.maxApps) { say("Thirty apps are there: take one away first (X on it)"); return }
        saveApps(root.appIds.concat([id]))
    }
    function removeApp(id) { saveApps(root.appIds.filter(a => a !== id)) }
    // an app (not Steam, which has LB and RB for itself) has the screen: LB and RB go through
    // the apps open (aequalyn-pad reads console-apps)
    property bool appMode: false
    onAppModeChanged: marker()
    function openApp(a, wait) {
        if (!a) return
        root.leaveBeside(true)
        root.appMode = !/steam/i.test(String(a.id))
        // a window, under the console's layer: the console steps aside for it, the way it does
        // for the terminal, and comes back when the screen is bare again
        root.shown = false
        root.onGame = true
        root.windowWait = wait || 20
        Quickshell.execDetached(["python3", root.gameBin, "app", a.id])
        refreshLater.restart()
    }
    // an app open (the Playing tab): its window shown, the way it opened
    function showApp(a) {
        if (!a || !/^0x[0-9a-fA-F]+$/.test(String(a.address))) return
        root.leaveBeside(true)
        root.appMode = true
        root.shown = false
        root.onGame = true
        root.windowWait = 20
        Quickshell.execDetached(["python3", root.gameBin, "window", "focus", String(a.address)])
    }
    function closeApp(a) {
        if (!a || !/^0x[0-9a-fA-F]+$/.test(String(a.address))) return
        Quickshell.execDetached(["python3", root.gameBin, "window", "close", String(a.address)])
        say(a.name ? Tr.t("Closing %1", [a.name]) : Tr.t("Closing the app"))
        refreshLater.restart()
    }
    Process {
        id: appsProc
        command: ["python3", root.gameBin, "apps", "--json"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.allApps = JSON.parse(text) } catch (e) { root.allApps = [] } }
        }
    }

    // the settings, each opening what the desktop has for it
    readonly property var settings: [
        { icon: "\u{F03D8}", name: "Theme",          about: "The colours of everything",       run: ["qs", "ipc", "call", "atelier", "open", "themes"] },
        { icon: "\u{F0E09}", name: "Wallpaper",      about: "The picture behind the console",   run: ["qs", "ipc", "call", "atelier", "open", "wallpapers"] },
        // what the console wears: A goes to the next one, and it shows at once
        { icon: "\u{F05FD}", name: "Console look",   about: "", action: "look" },
        { icon: "\u{F0E0C}", name: "Console colors", about: "", action: "colors" },
        { icon: "\u{F0831}", name: "Shape",     about: "", action: "part", part: "ends" },
        { icon: "\u{F0328}", name: "Surface",   about: "", action: "part", part: "surface" },
        { icon: "\u{F0266}", name: "Fill",      about: "", action: "part", part: "fill" },
        { icon: "\u{F11C3}", name: "Lines",     about: "", action: "part", part: "lines" },
        { icon: "\u{F0E53}", name: "Ornaments", about: "", action: "part", part: "ornaments" },
        { icon: "\u{F0297}", name: "More of the console's look", about: "Covers, text size, wallpaper, a look of its own", run: ["qs", "ipc", "call", "aequalyn", "page", "gaming"] },
        { icon: "\u{F00AF}", name: "Bluetooth",      about: "Controllers, headsets, speakers",  run: ["qs", "ipc", "call", "aequalyn", "page", "bluetooth"] },
        { icon: "\u{F05A9}", name: "Wi-Fi",          about: "Networks",                         run: ["qs", "ipc", "call", "aequalyn", "page", "wifi"] },
        { icon: "\u{F057E}", name: "Sound",          about: "Output, input, volume",            run: ["qs", "ipc", "call", "aequalyn", "page", "sound"] },
        { icon: "\u{F0379}", name: "Screens",        about: "Resolution, refresh rate, scale",  run: ["qs", "ipc", "call", "aequalyn", "page", "screens"] },
        { icon: "\u{F037A}", name: "Screen for the games", about: "", action: "screen" },
        { icon: "\u{F1483}", name: "Every screen shows the console", about: "", action: "mirror" },
        { icon: "\u{F0BCC}", name: "Apps on the other screen", about: "", action: "split" },
        { icon: "\u{F0110}", name: "Store",          about: "Games, apps, themes",              run: ["qs", "ipc", "call", "store", "open"] },
        { icon: "\u{F0493}", name: "Control center", about: "Every other setting",              run: ["qs", "ipc", "call", "aequalyn", "openSettings"] },
        // a window, not an Overlay layer: it floats in the right part of this tab, over the
        // console, which steps down a layer for it (its class is how Hyprland and the console
        // know it: aequalyn-console-terminal)
        { icon: "\u{F018D}", name: "Terminal",       about: "Commands, scripts, anything a terminal is for", window: true,
          run: ["sh", "-c", "if command -v kitty >/dev/null 2>&1; then exec kitty --class aequalyn-console-terminal; " +
                "elif command -v foot >/dev/null 2>&1; then exec foot --app-id=aequalyn-console-terminal; " +
                "elif command -v alacritty >/dev/null 2>&1; then exec alacritty --class aequalyn-console-terminal; " +
                "elif command -v xdg-terminal-exec >/dev/null 2>&1; then exec xdg-terminal-exec; fi"] },
        { icon: "\u{F030C}", name: "On-screen keyboard", about: "To type without a keyboard (Y on the controller)", run: ["qs", "ipc", "call", "osk", "toggle"] },
        { icon: "\u{F0343}", name: "Log out", confirm: "Log out? %1 again within a few seconds to log out",        about: "Back to the login screen, to pick the desktop", run: ["sh", "-c", "command -v aequalyn-logout >/dev/null && exec aequalyn-logout; aequalyn-compositor --stop"] },
        { icon: "\u{F0709}", name: "Restart", confirm: "Restart? %1 again within a few seconds to restart",        about: "",                                 run: ["systemctl", "reboot"] },
        { icon: "\u{F0425}", name: "Shut down", confirm: "Shut down? %1 again within a few seconds to shut down",      about: "",                                 run: ["systemctl", "poweroff"] }
    ]

    function show() {
        root.leaveBeside(true)
        root.appMode = false
        root.windowWait = 0
        root.onGame = false
        root.shown = true
        root.hidForGame = false
        root.underGames = null                    // the next look notes the games it came up over
        refresh()
    }
    // close the console: the game shown last comes back, if one runs
    function hide() {
        if (root.playing === 0) {
            // a game started from Steam (not from here) is under it: back to that game, and the
            // console comes back when it ends; with none, nothing to go back to: it stays
            if (root.fullNow.length > 0) { root.shown = false; root.onGame = true; root.hidForGame = true }
            return
        }
        root.shown = false
        root.onGame = true
        Quickshell.execDetached(["python3", root.gameBin, "resume"])
    }
    // Guide (Super + Tab) while the terminal is up: it closes, and the console has the keys again
    function toggle() { if (root.shown && !root.besideWindow) hide(); else show() }

    // ---- the terminal, in the right part of the Settings tab --------------------------------
    // While it is up the console stays on screen a layer down (Bottom: under windows), gives
    // the keyboard to it, and the controller's Y still brings the on-screen keyboard over it
    // (aequalyn-pad reads $XDG_RUNTIME_DIR/aequalyn/console-window). It is put exactly over
    // the panel the Settings tab draws for it, once it shows; when it closes, or Guide is
    // pressed, the console has the screen and the keys again.
    readonly property string termClass: "aequalyn-console-terminal"
    property bool besideWindow: false
    property string termPlaced: ""
    property bool termSettled: false      // seen in its place: looked at once a second from then
    function openBeside(s) {
        if (root.besideWindow) { say("The terminal is open"); return }
        root.sawGame = false
        root.emptyLooks = 0
        root.windowWait = 40
        root.termPlaced = ""
        root.termSettled = false
        root.besideWindow = true
        root.onGame = true
        Quickshell.execDetached(s.run)
    }
    function leaveBeside(closeIt) {
        if (!root.besideWindow) return
        if (closeIt)
            Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.window.close({ window = "class:^' + root.termClass + '$" })'])
        root.besideWindow = false
        root.termPlaced = ""
        root.onGame = false
    }
    // where the terminal should be, in Hyprland's coordinates
    function termTarget() {
        const a = view.terminalArea()
        if (!a || a.w < 120 || a.h < 80) return null
        const scr = root.consoleScreen
        return { x: Math.round(a.x + (scr ? scr.x : 0)), y: Math.round(a.y + (scr ? scr.y : 0)), w: Math.round(a.w), h: Math.round(a.h) }
    }
    // is it there (as the last look saw it)? Placed again until it is: a move right as it
    // maps can be undone by the rule's own placement
    function termInPlace(box) {
        const t = root.termTarget()
        if (!t || !box || !Array.isArray(box.at) || !Array.isArray(box.size)) return false
        return Math.abs(box.at[0] - t.x) <= 2 && Math.abs(box.at[1] - t.y) <= 2
            && Math.abs(box.size[0] - t.w) <= 2 && Math.abs(box.size[1] - t.h) <= 2
    }
    // resized first (Hyprland keeps a window's centre as it resizes), then moved: exactly the panel
    function placeTerminal(address) {
        const t = root.termTarget()
        if (!t || !/^0x[0-9a-fA-F]+$/.test(address)) return
        const sel = 'window = "address:' + address + '"'
        const focus = root.termPlaced !== address     // focused once, not on every correction
        Quickshell.execDetached(["sh", "-c", 'hyprctl dispatch "$1" >/dev/null; hyprctl dispatch "$2" >/dev/null; [ -z "$3" ] || hyprctl dispatch "$3" >/dev/null', "sh",
            "hl.dsp.window.resize({ " + sel + ", x = " + t.w + ", y = " + t.h + " })",
            "hl.dsp.window.move({ " + sel + ", x = " + t.x + ", y = " + t.y + " })",
            focus ? "hl.dsp.focus({ " + sel + " })" : ""])
        root.termPlaced = address
    }
    onBesideWindowChanged: { marker(); root.remap(); if (!root.besideWindow && root.shown) view.focusTab() }
    // a game that starts while the console is up takes the screen: hide over it, the way a game
    // picked from the list does; the console then comes back when the game ends
    property bool hidForGame: false
    property var fullNow: []          // the full-screen games on the workspace shown, at the last look
    property var underGames: null     // those the console came up over (Guide over a game): not new
    function hideForGame() {
        if (!root.shown) return
        root.shown = false
        root.onGame = true
        root.hidForGame = true
    }
    // a game that was taking the screen is gone: the console comes back over the wallpaper
    function showForGame() {
        if (!root.hidForGame) return
        root.hidForGame = false
        root.show()
    }

    // ---- a game that takes the screen while the console is up ---------------------------
    // what the check saw: the screens, "@@", then the windows (hyprctl -j)
    // hidden for a game (picked here, or one that took the screen): did a window of it show on
    // the workspace on screen, and for how many looks in a row has that workspace been empty.
    // A game that ends must bring the console back even when aequalyn-game's call does not
    // come (Steam can keep saying the game runs): an empty workspace is the bare wallpaper.
    property bool sawGame: false
    property int emptyLooks: 0
    property int windowWait: 0        // looks left to wait for a window opened from the settings
    onShownChanged: { root.sawGame = false; root.emptyLooks = 0; marker() }
    function lookAt(text) {
        const full = []
        const onScreen = []
        let term = ""
        let termBox = null
        let focusedHere = false           // the window focused last is on the console's screen
        let focusedNow = ""
        let bigPicture = false            // Steam's Big Picture on some screen
        let appWins = 0                   // windows on the apps' own workspace (7), on the other screen
        let ws = {}
        try {
            const parts = String(text || "").split("\n@@\n")
            // the workspace shown on the console's own screen (not the focused one: a click on a
            // window on another screen must not make the console look there)
            const mons = JSON.parse(parts[0] || "[]")
            const name = root.consoleScreen ? root.consoleScreen.name : ""
            const mon = mons.find(m => m.name === name) || mons.find(m => m.focused) || mons[0] || {}
            ws = mon.activeWorkspace || {}
            const monId = mon.id
            const shownWs = mons.map(m => (m.activeWorkspace || {}).id)
            const cs = JSON.parse(parts[1] || "[]")
            for (let i = 0; i < cs.length; i++) {
                const c = cs[i] || {}
                const cls = String(c.class || "").toLowerCase()
                if (c.focusHistoryID === 0) { focusedNow = String(c.address); focusedHere = root.mirror || c.monitor === monId }
                if (cls === root.termClass) {
                    if (c.mapped !== false && term === "") { term = String(c.address); termBox = { at: c.at, size: c.size } }
                    continue
                }
                if (c.workspace && String(c.workspace.name) === "7" && c.mapped !== false && c.hidden !== true) appWins++
                const big = cls === "steam" && /big picture/i.test(String(c.title || "")) && c.mapped !== false && c.hidden !== true
                if (big && c.workspace && shownWs.indexOf(c.workspace.id) >= 0) bigPicture = true
                if (!c.workspace || c.workspace.id !== ws.id) continue
                if (c.mapped !== false && c.hidden !== true) onScreen.push(String(c.address))
                // Big Picture on the console's screen: it steps aside, as for a game, until it closes
                if (big) { full.push(String(c.address)); continue }
                // Steam's own windows are on screen (opened from Launchers), but never a game
                if (cls === "steam" || cls === "steamwebhelper") continue
                // full screen (2), or true from an older Hyprland; not maximized (1)
                if ((c.fullscreen === true || Number(c.fullscreen) >= 2) && c.mapped !== false && c.hidden !== true) full.push(String(c.address))
            }
        } catch (e) { return }
        root.fullNow = full
        root.bigPicture = bigPicture
        // the console's terminal outside its place (it came up after Guide closed it): closed
        if (!root.besideWindow && term !== "")
            Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.window.close({ window = "address:' + term + '" })'])
        if (root.besideWindow) {
            // the terminal: placed once it shows; gone (closed, or it never came), the console
            // has the screen and the keys again
            if (term !== "") {
                root.sawGame = true; root.windowWait = 0
                if (term !== "" && !root.termInPlace(termBox)) root.placeTerminal(term)
                else if (term !== "") { root.termPlaced = term; root.termSettled = true }
                return
            }
            if (!root.sawGame && root.windowWait > 0) { root.windowWait--; return }
            root.leaveBeside(false)
            if (root.shown) view.focusTab()
            return
        }
        // A window that came up on the console's screen (Steam starting, a launcher) took the
        // keyboard from under it: the keys go back to the console, or Enter and the arrows would
        // go to a window no one can see. A window on another screen keeps it (a click there).
        // Once, as such a window comes: not while one of the console's own panels (the control
        // center, the Store, themes) has the keyboard.
        if (root.shown && !root.onGame && !root.besideWindow && !root.hasKeys && focusedHere
                && focusedNow !== root.lastFocused) root.takeKeys()
        root.lastFocused = focusedNow
        if (root.shown && !root.onGame) {
            // a game that came up after the console takes the screen; one it was called
            // over with Guide does not (the console is over it on purpose)
            if (root.underGames === null) root.underGames = full
            else if (full.some(a => root.underGames.indexOf(a) < 0)) root.hideForGame()
            else root.underGames = root.underGames.filter(a => full.indexOf(a) >= 0)
        } else if (root.hidForGame && full.length === 0) root.showForGame()
        else if (!root.shown && root.appMode && root.appsApart) {
            // the apps on their own screen: stepped aside while one is open there. When the last
            // closes, the controller goes back to the game on the console's screen, or to the console
            if (appWins > 0) { root.sawGame = true; root.emptyLooks = 0; root.windowWait = 0; return }
            if (!root.sawGame && root.windowWait > 0) { root.windowWait--; return }
            if (++root.emptyLooks < 2) return
            root.appMode = false
            root.emptyLooks = 0
            if (root.playing > 0 && onScreen.length > 0) Quickshell.execDetached(["python3", root.gameBin, "resume"])
            else root.show()
        }
        else if (!root.shown) {
            if (onScreen.length > 0) { root.sawGame = true; root.emptyLooks = 0; root.windowWait = 0; return }
            if (!root.sawGame && root.windowWait > 0) { root.windowWait--; root.emptyLooks = 0; return }
            // a launcher that hands itself over (its loader, then itself, then the game) leaves
            // the screen bare in between: its slot, while it holds it, keeps the console away
            const slot = root.slots[String(ws.id)] || root.slots[String(ws.name)]
            if (slot && slot.handsOver) { root.emptyLooks = 0; return }
            // the game's window came and went; or no game is in a slot any more (a start that
            // failed, or one that never had a window): wait a few looks, then come back
            if (!root.sawGame && root.playing > 0) { root.emptyLooks = 0; return }
            root.emptyLooks++
            if (root.emptyLooks >= (root.sawGame ? 3 : 5)) {
                console.info("gaming console: the screen is empty with no game on it, coming back")
                root.show()
            }
        }
    }
    Process {
        id: screenProc
        running: false
        // the screens (with the workspace each shows), then the windows: a game takes the screen when one of them is
        // full screen on the workspace shown. Steam's own window is not a game, and a game on
        // another workspace (the other slot) does not cover this one.
        command: ["sh", "-c", 'hyprctl -j monitors; echo; echo "@@"; hyprctl -j clients']
        stdout: StdioCollector {
            onStreamFinished: root.lookAt(text)
        }
    }
    Timer {
        id: gameCheck
        // while the console is up, and while a game it stepped aside for runs: that game's end
        // is what brings it back
        // (often while a terminal is coming up, so it is put in place as it shows)
        interval: root.besideWindow && !root.termSettled ? 250 : 1000
        repeat: true; running: root.shown || root.hidForGame || root.onGame; triggeredOnStart: true
        onTriggered: { if (!screenProc.running) screenProc.running = true }
    }

    function refresh() {
        if (!listProc.running) listProc.running = true
        // every app is looked up once (it takes a moment), and again when the picker opens
        if (root.allApps.length === 0 && !appsProc.running) appsProc.running = true
        if (!stateProc.running) stateProc.running = true
    }
    function play(g) {
        if (!g) return
        root.leaveBeside(true)
        root.appMode = false
        // Steam, from the Launchers tab: its window, the way an app opens (it may update first)
        if (g.id === "desktop:steam.desktop" || g.id === "desktop:com.valvesoftware.Steam.desktop") {
            root.openApp({ id: g.id.slice(8) }, 90)
            return
        }
        // in a slot already (a launcher, a game): that slot is shown, not a second copy started
        const have = Object.keys(root.slots).find(k => (root.slots[k] || {}).id === g.id)
        if (have) { root.showSlot(have); return }
        if (root.playing >= root.maxPlaying) { say("Five games are running: close one first (Playing, then X)"); return }
        root.shown = false
        root.onGame = true
        Quickshell.execDetached(["python3", root.gameBin, "run", g.id])
        refreshLater.restart()
    }
    function showSlot(slot) {
        root.leaveBeside(true)
        root.appMode = false
        root.shown = false
        root.onGame = true
        Quickshell.execDetached(["python3", root.gameBin, "focus", slot])
    }
    function closeSlot(slot) {
        Quickshell.execDetached(["python3", root.gameBin, "close", slot])
        const name = (root.slots[slot] || {}).name
        say(name ? Tr.t("Closing %1", [name]) : Tr.t("Closing the game"))
        refreshLater.restart()
    }
    // Log out, Restart and Shut down: asked again first. A press that was not meant for the
    // console (Steam's own Big Picture reading the same controller, a stray Enter) can then
    // never end the session.
    property string confirming: ""
    Timer { id: confirmTimer; interval: 4000; onTriggered: root.confirming = "" }
    // the console's look, one choice on or back; false: not a setting of it
    function stepSetting(s, back) {
        if (!s) return false
        if (s.action === "part") { wear.pick(s.part, back); return true }
        if (s.action !== "look" && s.action !== "colors") return false
        AequalynSettings.setConsole(s.action, ConsoleLook.next(s.action, wear.cfg[s.action], back))
        return true
    }
    function openSetting(s) {
        if (s.confirm && root.confirming !== s.name) {
            root.confirming = s.name
            confirmTimer.restart()
            say(Tr.t(s.confirm, [root.pad ? "A" : "Enter"]))
            return
        }
        root.confirming = ""
        confirmTimer.stop()
        if (s.action === "screen") { root.nextScreen(); return }
        if (s.action === "mirror") { root.toggleMirror(); return }
        if (s.action === "split") { root.toggleSplit(); return }
        if (root.stepSetting(s, false)) return
        // A window (the terminal): in the right part of this tab, over the console
        if (s.window) { root.openBeside(s); return }
        // What it opens comes over the console, which stays mapped underneath: every one of
        // them is an Overlay layer, above the console's Top one, so it takes the keyboard
        // while it is up, and closing it gives the screen and the keyboard back to the
        // console by itself. Hiding the console here left the session on the wallpaper.
        Quickshell.execDetached(s.run)
    }

    // ---- what is in use: the controller, or a keyboard and a mouse --------------------------
    // aequalyn-pad writes "pad <time>" to the runtime dir's input file on every press; a key
    // that arrives here with no such press just before it came from a keyboard, and a mouse
    // that moves is a mouse: "keys" is then written there, for the on-screen keyboard too.
    property bool pad: true
    property real padAt: 0
    property real wroteAt: 0
    function useKeys() {
        if (!root.pad && Date.now() - root.wroteAt < 1000) return
        root.pad = false
        root.wroteAt = Date.now()
        Quickshell.execDetached(["sh", "-c", 'printf "keys %s\n" "$2" > "$1/input.tmp" && mv -f "$1/input.tmp" "$1/input"',
                                 "sh", root.runDir, String(Date.now() / 1000)])
    }
    Timer {   // the pad's word comes through a file: wait a moment for it before calling a key the keyboard's
        id: keyCheck
        interval: 250
        onTriggered: if (Date.now() - root.padAt > 700) root.useKeys()
    }
    FileView {
        path: root.inputReady ? root.runDir + "/input" : ""
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const m = /^(pad|keys) ([0-9.]+)/.exec(text())
            if (!m) return
            if (m[1] === "pad") { root.padAt = Number(m[2]) * 1000; root.pad = true }
            else root.pad = false
        }
    }
    property bool inputReady: false
    Process {
        running: true
        command: ["sh", "-c", 'mkdir -p "$1" && { [ -e "$1/input" ] || : > "$1/input"; } && { [ -e "$1/padname" ] || : > "$1/padname"; }',
                  "sh", root.runDir]
        onExited: root.inputReady = true
    }
    function say(text) { root.message = text; messageTimer.restart() }
    property string clock: ""
    Timer {
        interval: 1000; repeat: true; running: root.shown; triggeredOnStart: true
        onTriggered: root.clock = Tr.date(new Date(), AequalynSettings.use24h ? "HH:mm" : "h:mm AP")
    }

    // the controller types keys unless a game has the screen (aequalyn-pad reads this file)
    onOnGameChanged: marker()
    onHasKeysChanged: marker()

    // ---- the keyboard: the console's as it comes up, and shared ----------------------------
    // On demand, not exclusive: Hyprland gives it the keyboard as it comes up, and a click on a
    // window on another screen (a chat, a video) gives that window the keyboard; a click on the
    // console takes it back. Held exclusive, no other window could ever be typed in while the
    // console was up, keyboard or controller.
    // A mapped layer keeps the layer and keyboard mode it was made with (Quickshell sends no
    // change after that), so a change of either -- the terminal beside it, the controller taking
    // the keyboard back -- maps it again, for a moment: `remapping`.
    readonly property bool hasKeys: root.shown && view.activeFocus
    property bool remapping: false
    property string lastFocused: ""
    // Steam's Big Picture is up (on any screen): it reads the controller itself, so the console
    // takes nothing from it meanwhile (the same press went to both: Steam's Exit could Shut down)
    property bool bigPicture: false
    onBigPictureChanged: marker()       // the window focused last, at the last look
    Timer { id: remapBack; interval: 30; onTriggered: root.remapping = false }
    function remap() {
        if (!root.shown) return
        root.remapping = true
        remapBack.restart()
    }
    function takeKeys() {
        if (!root.shown || root.besideWindow || root.hasKeys) return
        root.remap()
    }
    Component.onCompleted: { console.info("gaming console: up"); marker(); refresh() }
    // only while the console has the keyboard (a window on another screen may have it);
    // console-up while it is on screen without it: the controller's next press takes it back;
    // and console-window while the terminal is up: Y then brings the on-screen keyboard over it
    // (once for changes that come together, so two writes can never land out of order)
    function marker() { Qt.callLater(root.writeMarker) }
    function writeMarker() {
        const open = !root.onGame && root.hasKeys && !root.bigPicture
        const up = root.shown && !root.onGame && !root.besideWindow && !root.hasKeys && !root.bigPicture
        const apps = root.appMode && root.onGame && !root.shown
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && cd "$1" && '
                                 + (open ? ': > console-open' : 'rm -f console-open')
                                 + (up ? ' && : > console-up' : ' && rm -f console-up')
                                 + (root.besideWindow ? ' && : > console-window' : ' && rm -f console-window')
                                 + (apps ? ' && : > console-apps' : ' && rm -f console-apps'),
                                 "sh", root.runDir])
    }

    Process {
        id: listProc
        command: ["python3", root.gameBin, "list", "--json"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.games = JSON.parse(text) } catch (e) { root.games = [] } }
        }
    }
    Process {
        id: stateProc
        command: ["python3", root.gameBin, "state", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const st = JSON.parse(text); root.slots = st.slots || {}; root.openApps = Array.isArray(st.apps) ? st.apps : [] }
                catch (e) { root.slots = {}; root.openApps = [] }
            }
        }
    }
    // the slots, while the console is up (a game may end on its own)
    // (and while it is hidden, so it knows when no game is left to go back to)
    Timer { interval: 2000; repeat: true; running: true; onTriggered: if (!stateProc.running) stateProc.running = true }
    Timer { id: refreshLater; interval: 1500; onTriggered: root.refresh() }
    Timer { id: messageTimer; interval: 4000; onTriggered: root.message = "" }

    IpcHandler {
        target: "console"
        function show(): void { root.show() }
        // the controller, while the console is on screen and another window has the keyboard
        function focus(): void { root.takeKeys() }
        // aequalyn-game calls this as it starts a game: the console steps aside at once. Its
        // list of slots may not have the new game yet, and hide() would then stay up over it;
        // the game's end (or no game ever showing) brings it back.
        function hide(): void { if (root.shown) { root.shown = false; root.onGame = true } }
        function toggle(): void { root.toggle() }
        function refresh(): void { root.refresh() }
        // a word at the foot of the console (aequalyn-game: a game that did not start)
        function say(text: string): void { root.say(text) }
        // the same with a name put in for %1, in the language of the shell (a game that did not start)
        function sayAbout(text: string, name: string): void { root.say(Tr.t(text, [name])) }
    }

    PanelWindow {
        id: win
        screen: root.consoleScreen
        visible: root.shown && !root.remapping
        color: root.c_bg
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aequalyn-console"
        // Overlay: a full-screen game covers the Top layer, so only here can Guide bring the
        // console up over one. What it opens (control center, Store, themes) is Overlay too and
        // comes up after it, so above it.
        // While the terminal is up: Bottom, under windows, so it floats over the console, and
        // without the keyboard. (Both are taken as it maps: see remap.)
        WlrLayershell.layer: root.besideWindow ? WlrLayer.Bottom : WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.besideWindow ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
        onVisibleChanged: if (visible) view.focusTab()

        ConsoleView {
            id: view
            anchors.fill: parent
            games: root.games
            slots: root.slots
            openApps: root.openApps
            settings: root.settings
            apps: root.apps
            allApps: root.allApps
            appIds: root.appIds
            maxApps: root.maxApps
            screenName: root.consoleScreen ? root.consoleScreen.name : ""
            mirror: root.mirror
            split: root.split
            besideWindow: root.besideWindow
            batteryLevel: root.batteryLevel
            batteryCharging: root.batteryCharging
            message: root.bigPicture && root.shown ? "Steam Big Picture has the controller: close it to use the console with it" : root.message
            clock: root.clock
            wallpaper: root.wallpaperPath !== "" ? "file://" + root.wallpaperPath : ""
            video: root.videoPath !== "" ? "file://" + root.videoPath : ""
            live: root.shown
            iconFor: function (name) { return Quickshell.iconPath(name, true) }
            c_bg: root.c_bg
            c_surface: root.c_surface
            c_text: root.c_text
            c_muted: root.c_muted
            c_accent: root.c_accent
            font: root.font
            look: wear.look
            follows: wear.cfg.look
            colorsFrom: wear.cfg.colors
            panelTheme: wear.panelTheme
            wallpaperShown: wear.cfg.wallpaper
            textSize: wear.cfg.textSize
            coverSize: wear.cfg.covers
            framed: wear.cfg.cards === "framed"
            showLogo: wear.cfg.logo
            showBattery: wear.cfg.battery
            showHints: wear.cfg.hints
            onPlay: (game) => root.play(game)
            onShowSlot: (slot) => root.showSlot(slot)
            onCloseSlot: (slot) => root.closeSlot(slot)
            onShowOpenApp: (app) => root.showApp(app)
            onCloseOpenApp: (app) => root.closeApp(app)
            onOpenSetting: (setting) => root.openSetting(setting)
            onStepSetting: (setting, back) => root.stepSetting(setting, back)
            onOpenApp: (app) => root.openApp(app)
            onToggleApp: (id) => root.toggleApp(id)
            onRemoveApp: (id) => root.removeApp(id)
            onWantApps: { if (!appsProc.running) appsProc.running = true }
            onBack: root.hide()
            pad: root.pad
            joystick: root.joystick
            onKeyed: keyCheck.restart()
            onPointed: root.useKeys()
        }
    }
}
