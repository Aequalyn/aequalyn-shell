// Console: the gaming session's screen (aequalyn-session --runner gaming). Full screen over
// the wallpaper, in the theme's colours: the games installed (Steam's, Lutris's, Heroic's,
// Minecraft instances and every app filed as a game), the launchers (Sober, Minecraft's, Lutris,
// the emulators, ...) on a tab of their own, the apps picked for it (up to 30: music, a password
// manager, a browser), the two games that may run at once, and the settings a couch needs. It is made for the
// controller: aequalyn-pad types its buttons as the keys this reads (arrows, Enter, Escape,
// x, Page Up / Down), and its Guide button opens and closes it over a game.
//
// A game starts on a free slot, 1 or 2, a workspace each (aequalyn-game). When it ends, the
// console comes back; when the console is closed, the game shown last comes back.
// X on a game that has not shown yet gives it up: its slot is free at once.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower
import "root:/settings"

Scope {
    id: root
    property var theme: null

    property bool shown: true
    property bool onGame: false       // a game has the screen: the controller is the game's
    property var games: []
    property var slots: ({})
    property string message: ""
    readonly property int playing: Object.keys(root.slots).length
    readonly property string home: Quickshell.env("HOME")
    readonly property string gameBin: home + "/.local/bin/aequalyn-game"
    readonly property string runDir: (Quickshell.env("XDG_RUNTIME_DIR") || ("/run/user/" + Quickshell.env("UID"))) + "/aequalyn"

    readonly property color c_bg: theme ? theme.bgBase : "#0e1718"
    readonly property color c_surface: theme ? theme.bgSurface : "#141f22"
    readonly property color c_text: theme ? theme.textPrimary : "#e0e1e5"
    readonly property color c_muted: theme ? theme.textMuted : "#6c7274"
    readonly property color c_accent: theme ? theme.accentPrimary : "#4fc1b0"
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
    FileView {
        path: Quickshell.env("HOME") + "/.config/aequalyn/gaming.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { const c = JSON.parse(text() || "{}"); root.screenName = String(c.screen || ""); root.mirror = !!c.mirror }
            catch (e) { root.screenName = ""; root.mirror = false }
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
        say("The console and the games: on " + (next === "" ? names[0] : next))
    }
    function toggleMirror() {
        if (Quickshell.screens.length < 2 && !root.mirror) { say("Only one screen is connected"); return }
        root.mirror = !root.mirror
        Quickshell.execDetached(["python3", root.gameBin, "screen", "--mirror", root.mirror ? "on" : "off"])
        say(root.mirror ? "Every screen shows the console" : "Each screen shows its own again")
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
    function openApp(a, wait) {
        if (!a) return
        // a window, under the console's layer: the console steps aside for it, the way it does
        // for the terminal, and comes back when the screen is bare again
        root.shown = false
        root.onGame = true
        root.windowWait = wait || 20
        Quickshell.execDetached(["python3", root.gameBin, "app", a.id])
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
        { icon: "\u{F00AF}", name: "Bluetooth",      about: "Controllers, headsets, speakers",  run: ["qs", "ipc", "call", "aequalyn", "page", "bluetooth"] },
        { icon: "\u{F05A9}", name: "Wi-Fi",          about: "Networks",                         run: ["qs", "ipc", "call", "aequalyn", "page", "wifi"] },
        { icon: "\u{F057E}", name: "Sound",          about: "Output, input, volume",            run: ["qs", "ipc", "call", "aequalyn", "page", "sound"] },
        { icon: "\u{F0379}", name: "Screens",        about: "Resolution, refresh rate, scale",  run: ["qs", "ipc", "call", "aequalyn", "page", "screens"] },
        { icon: "\u{F037A}", name: "Screen for the games", about: "", action: "screen" },
        { icon: "\u{F1483}", name: "Every screen shows the console", about: "", action: "mirror" },
        { icon: "\u{F0110}", name: "Store",          about: "Games, apps, themes",              run: ["qs", "ipc", "call", "store", "open"] },
        { icon: "\u{F0493}", name: "Control center", about: "Every other setting",              run: ["qs", "ipc", "call", "aequalyn", "openSettings"] },
        // a window, not an Overlay layer: the console steps aside for it and comes back when it closes
        { icon: "\u{F018D}", name: "Terminal",       about: "Commands, scripts, anything a terminal is for", window: true,
          run: ["sh", "-c", "if command -v xdg-terminal-exec >/dev/null 2>&1; then exec xdg-terminal-exec; " +
                "elif command -v kitty >/dev/null 2>&1; then exec kitty; elif command -v foot >/dev/null 2>&1; then exec foot; " +
                "elif command -v alacritty >/dev/null 2>&1; then exec alacritty; fi"] },
        { icon: "\u{F030C}", name: "On-screen keyboard", about: "To type without a keyboard (Y on the controller)", run: ["qs", "ipc", "call", "osk", "toggle"] },
        { icon: "\u{F0343}", name: "Log out",        about: "Back to the login screen, to pick the desktop", run: ["sh", "-c", "command -v aequalyn-logout >/dev/null && exec aequalyn-logout; aequalyn-compositor --stop"] },
        { icon: "\u{F0709}", name: "Restart",        about: "",                                 run: ["systemctl", "reboot"] },
        { icon: "\u{F0425}", name: "Shut down",      about: "",                                 run: ["systemctl", "poweroff"] }
    ]

    function show() {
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
    function toggle() { if (root.shown) hide(); else show() }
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
    // what the check saw: the workspace shown, "@@", then the windows (hyprctl -j)
    // hidden for a game (picked here, or one that took the screen): did a window of it show on
    // the workspace on screen, and for how many looks in a row has that workspace been empty.
    // A game that ends must bring the console back even when aequalyn-game's call does not
    // come (Steam can keep saying the game runs): an empty workspace is the bare wallpaper.
    property bool sawGame: false
    property int emptyLooks: 0
    property int windowWait: 0        // looks left to wait for a window opened from the settings
    onShownChanged: { root.sawGame = false; root.emptyLooks = 0 }
    function lookAt(text) {
        const full = []
        const onScreen = []
        let ws = {}
        try {
            const parts = String(text || "").split("\n@@\n")
            ws = JSON.parse(parts[0] || "{}")
            const cs = JSON.parse(parts[1] || "[]")
            for (let i = 0; i < cs.length; i++) {
                const c = cs[i] || {}
                const cls = String(c.class || "").toLowerCase()
                if (!c.workspace || c.workspace.id !== ws.id) continue
                if (c.mapped !== false && c.hidden !== true) onScreen.push(String(c.address))
                // Steam's own windows are on screen (opened from Launchers), but never a game
                if (cls === "steam" || cls === "steamwebhelper") continue
                if (c.fullscreen && c.mapped !== false && c.hidden !== true) full.push(String(c.address))
            }
        } catch (e) { return }
        root.fullNow = full
        if (root.shown && !root.onGame) {
            // a game that came up after the console takes the screen; one it was called
            // over with Guide does not (the console is over it on purpose)
            if (root.underGames === null) root.underGames = full
            else if (full.some(a => root.underGames.indexOf(a) < 0)) root.hideForGame()
            else root.underGames = root.underGames.filter(a => full.indexOf(a) >= 0)
        } else if (root.hidForGame && full.length === 0) root.showForGame()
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
        // the workspace on screen, then the windows: a game takes the screen when one of them is
        // full screen on the workspace shown. Steam's own window is not a game, and a game on
        // another workspace (the other slot) does not cover this one.
        command: ["sh", "-c", 'hyprctl -j activeworkspace; echo; echo "@@"; hyprctl -j clients']
        stdout: StdioCollector {
            onStreamFinished: root.lookAt(text)
        }
    }
    Timer {
        id: gameCheck
        // while the console is up, and while a game it stepped aside for runs: that game's end
        // is what brings it back
        interval: 1000; repeat: true; running: root.shown || root.hidForGame || root.onGame; triggeredOnStart: true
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
        // Steam, from the Launchers tab: its window, the way an app opens (it may update first)
        if (g.id === "desktop:steam.desktop" || g.id === "desktop:com.valvesoftware.Steam.desktop") {
            root.openApp({ id: g.id.slice(8) }, 90)
            return
        }
        if (root.playing >= 2) { say("Two games are running: close one first (Playing, then X)"); return }
        root.shown = false
        root.onGame = true
        Quickshell.execDetached(["python3", root.gameBin, "run", g.id])
        refreshLater.restart()
    }
    function showSlot(slot) {
        root.shown = false
        root.onGame = true
        Quickshell.execDetached(["python3", root.gameBin, "focus", slot])
    }
    function closeSlot(slot) {
        Quickshell.execDetached(["python3", root.gameBin, "close", slot])
        say("Closing " + ((root.slots[slot] || {}).name || "the game"))
        refreshLater.restart()
    }
    function openSetting(s) {
        if (s.action === "screen") { root.nextScreen(); return }
        if (s.action === "mirror") { root.toggleMirror(); return }
        // A window (the terminal) is under the console's layer: the console steps aside for it,
        // the way it does for a game, and comes back when the screen is bare again. It waits a
        // while for the window to come up first.
        if (s.window) {
            root.shown = false
            root.onGame = true
            root.windowWait = 20
            Quickshell.execDetached(s.run)
            return
        }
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
        onTriggered: root.clock = Qt.formatTime(new Date(), AequalynSettings.use24h ? "HH:mm" : "h:mm AP")
    }

    // the controller types keys unless a game has the screen (aequalyn-pad reads this file)
    onOnGameChanged: marker()
    Component.onCompleted: { console.info("gaming console: up"); marker(); refresh() }
    function marker() {
        Quickshell.execDetached(["sh", "-c", root.onGame ? 'rm -f "$1/console-open"' : 'mkdir -p "$1" && : > "$1/console-open"',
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
            onStreamFinished: { try { root.slots = JSON.parse(text).slots || {} } catch (e) { root.slots = {} } }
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
        // aequalyn-game calls this as it starts a game: the console steps aside at once. Its
        // list of slots may not have the new game yet, and hide() would then stay up over it;
        // the game's end (or no game ever showing) brings it back.
        function hide(): void { if (root.shown) { root.shown = false; root.onGame = true } }
        function toggle(): void { root.toggle() }
        function refresh(): void { root.refresh() }
        // a word at the foot of the console (aequalyn-game: a game that did not start)
        function say(text: string): void { root.say(text) }
    }

    PanelWindow {
        id: win
        screen: root.consoleScreen
        visible: root.shown
        color: root.c_bg
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aequalyn-console"
        // Overlay: a full-screen game covers the Top layer, so only here can Guide bring the
        // console up over one. What it opens (control center, Store, themes) is Overlay too and
        // comes up after it, so above it.
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        onVisibleChanged: if (visible) view.forceActiveFocus()

        ConsoleView {
            id: view
            anchors.fill: parent
            games: root.games
            slots: root.slots
            settings: root.settings
            apps: root.apps
            allApps: root.allApps
            appIds: root.appIds
            maxApps: root.maxApps
            screenName: root.consoleScreen ? root.consoleScreen.name : ""
            mirror: root.mirror
            batteryLevel: root.batteryLevel
            batteryCharging: root.batteryCharging
            message: root.message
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
            onPlay: (game) => root.play(game)
            onShowSlot: (slot) => root.showSlot(slot)
            onCloseSlot: (slot) => root.closeSlot(slot)
            onOpenSetting: (setting) => root.openSetting(setting)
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
