// Undo (Super + Alt + Z): takes back the last thing you did on the desktop: a setting you
// changed, a window you closed, a file you moved, renamed or binned in Aequalyn FM, a wallpaper.
// Super + Alt + Shift + Z lists the last ones, to take any of them back.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/kit"
import "root:/settings"
import "root:/settings/center/SettingsIndex.js" as Index
import "root:/i18n"
import "js/Diff.js" as Diff

Scope {
    id: root
    property var theme: null
    property var list: []            // newest first: { at, kind, icon, title, sub, undo, alive }
    function add(e) { root.list = [Object.assign({ at: Date.now() }, e)].concat(root.list.filter(x => !x.alive || x.alive())).slice(0, 30) }
    function take(e) {
        root.list = root.list.filter(x => x !== e)
        if (e.alive && !e.alive()) return false
        e.undo()
        KitHost.notify(Tr.t("Taken back"), e.title + (e.sub ? ": " + e.sub : ""))
        return true
    }
    function last() {
        while (root.list.length) if (root.take(root.list[0])) return
        KitHost.notify(Tr.t("Nothing to undo"), "")
    }

    // ---- settings: the file before and after
    property var was: null
    property bool mine: false        // the change is an undo itself
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/aequalyn/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let now = null
            try { now = JSON.parse(text()) } catch (e) { return }   // caught half written: the next one tells
            const diff = root.was ? Diff.changes(root.was, now) : []
            root.was = now
            if (root.mine) { root.mine = false; return }
            if (!diff.length) return
            const top = root.list[0]
            if (top && top.kind === "setting" && Date.now() - top.at < 2500) {
                top.changes = Diff.join(top.changes, diff)
                top.at = Date.now()
                return
            }
            const e = { kind: "setting", icon: "\u{F0493}", title: Tr.t("A setting"), sub: root.nameOf(diff[0].path), changes: diff }
            e.undo = () => root.restore(e.changes)
            root.add(e)
        }
    }
    function restore(changes) {
        let now = null
        try { now = JSON.parse(file.text()) } catch (e) { return }
        root.mine = true
        // written whole beside it, then put in its place: nobody reads half a file
        write.command = ["sh", "-c", 'printf %s "$1" > "$2.undo" && mv -f "$2.undo" "$2"', "sh", JSON.stringify(Diff.back(now, changes), null, 2), file.path]
        write.running = true
    }
    Process { id: write }
    // the setting's own title on its page; else the last words of its key
    function nameOf(path) {
        const key = path[path.length - 1], known = Index.entries.find(x => x.setting === key)
        return known ? Tr.t(known.title) : String(key).replace(/([a-z])([A-Z])/g, "$1 $2").toLowerCase()
    }

    // ---- windows: the app opens again (what was in it, only the app itself can bring back)
    property var open: []
    readonly property var tops: ToplevelManager.toplevels.values.map(w => ({ w: w, app: w.appId, title: w.title }))
    onTopsChanged: {
        const gone = root.open.filter(o => !root.tops.some(t => t.w === o.w))
        root.open = root.tops
        for (const o of gone) {
            const e = o.app ? DesktopEntries.heuristicLookup(o.app) : null
            if (e && !/^(org\.quickshell|xdg-desktop-portal)/.test(o.app)) root.add({ kind: "window", icon: "\u{F05AF}", title: Tr.t("A closed window"), sub: e.name, undo: () => e.execute() })
        }
    }

    // ---- the wallpaper, one you picked: not a slideshow's next one
    property string wall: ""
    FileView {
        path: Quickshell.env("HOME") + "/.cache/aequalyn/current-wallpaper"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const now = text().trim(), old = root.wall
            root.wall = now
            if (old === "" || old === now || root.ownWall === now || ["slideshow", "daytime", "workspace"].indexOf(AequalynSettings.wallpaperCfg.mode) >= 0) { root.ownWall = ""; return }
            root.add({ kind: "wallpaper", icon: "\u{F0E09}", title: Tr.t("A wallpaper"), sub: now.slice(now.lastIndexOf("/") + 1),
                undo: () => { root.ownWall = old; Quickshell.execDetached(["aequalyn-wallpaper", "set", old]) } })
        }
    }
    property string ownWall: ""

    KitPanel {
        id: panel
        theme: root.theme
        name: "undo"
        icon: "\u{F054C}"
        title: "Undo"
        input: false
        panelHeight: 440
        countText: ""
        emptyText: "Nothing to undo"
        items: root.list.map(e => ({ icon: e.icon, title: e.title, sub: e.sub, hint: Tr.date(new Date(e.at), "HH:mm"), entry: e }))
        hints: [["Enter", "take it back"], ["Esc", "close"]]
        onActivated: item => { if (item) { panel.open = false; root.take(item.entry) } }
    }
    function toggle() { panel.toggle() }
    IpcHandler {
        target: "undo"
        function last(): void { root.last() }
        function toggle(): void { panel.toggle() }
        function list(): string { return JSON.stringify(root.list.map(e => [e.kind, e.sub])) }
    }
    Component.onCompleted: KitHost.register("undo", root)
    Component.onDestruction: KitHost.unregister("undo", root)
}
