// The sandbox host: one QuickShell instance per plugin, started and watched
// by aequalyn-watchdog. The plugin named in AEQUALYN_PLUGIN_ID loads from
// AEQUALYN_PLUGIN_SOURCE and runs with its own process, its own memory and
// its own IPC, so a crash, a hang or a leak in it takes down only this
// process -- never the main shell. The watchdog restarts it (and turns the
// plugin off, with a message in the corner, if it keeps failing).
//
// This file is reached through a per-plugin config directory the watchdog
// generates under ~/.local/state/aequalyn/watchdog/hosts/<id>/, with
// symlinks to the real config folders so `root:/` imports resolve exactly as
// they do in the main shell, and a quickshell.json that turns auto-reload
// off (only the main shell reloads when files change).
//
// AEQUALYN_SANDBOX_TEST is for exercising the watchdog itself:
//   leak  grow the heap until the memory budget trips
//   hang  block the engine so the heartbeat goes unanswered
//   crash kill -9 itself after a few seconds
//   esc   reach for root without the gate, so the tripwire stops it
//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
// what plugin widgets and panels build on, made known here so a plugin loaded from its own
// folder finds them as it does in the shell (Quickshell maps only what its config imports)
import "root:/plugins/bar" as AqBar
import "root:/plugins/bar/quick" as AqQuick
import "root:/plugins/kit" as AqKit
import "root:/settings/center" as AqCenter

ShellRoot {
    id: host

    readonly property string pluginId: Quickshell.env("AEQUALYN_PLUGIN_ID") || ""
    readonly property string pluginSource: Quickshell.env("AEQUALYN_PLUGIN_SOURCE") || ""
    readonly property string testMode: Quickshell.env("AEQUALYN_SANDBOX_TEST") || ""
    readonly property real startedAt: Date.now()

    // ---- the plugin itself ------------------------------------------------
    Loader {
        id: loader
        active: host.pluginSource !== ""
        source: host.pluginSource
        onStatusChanged: if (status === Loader.Error) {
            console.error("sandbox: plugin failed to load:", host.pluginId, "-", host.pluginSource)
            // a plugin that cannot even load counts as a failed start: quit,
            // and the watchdog decides (restart now, turn off if repeated)
            Qt.quit()
        }
        onLoaded: {
            console.info("sandbox: plugin loaded:", host.pluginId)
            // the theme, as the shell's plugin manager gives it (the bar's colours, from slots.json)
            if (item && item.theme !== undefined && host.widgetSource !== "")
                item.theme = Qt.binding(() => host.themeColors)
        }
    }

    // ---- a boxed widget: drawn here, over the slot the bar keeps for it -----
    // The bar writes where its slots are, and the colours, to this plugin's own folder
    // (slots.json). One surface per slot: top layer, no keyboard, reserving nothing,
    // held there by the plugin's Wayland gatekeeper whatever the widget's code asks.
    readonly property string widgetSource: Quickshell.env("AEQUALYN_PLUGIN_WIDGET") || ""
    // a function of the plugin's main file, by name: what a keybind (aequalyn-watchdog
    // plugin-call) and the plugin's own widget use to open its panel or act
    function callEntry(name) {
        const it = loader.item
        if (!/^[A-Za-z][A-Za-z0-9_]{0,40}$/.test(String(name))) return "not a function name"
        if (!it || typeof it[name] !== "function") return "no function " + name
        try { it[name](); return "ok" } catch (e) { return "failed: " + e }
    }
    property var box: ({ slots: [] })
    // a drag of the widget, for the bar: the newest position, written at most every 40 ms,
    // the end at once
    property var dragNext: null
    function dragTo(slot, at, phase) {
        host.dragNext = { phase: phase, screen: slot.screen, x: Math.round(at.x), y: Math.round(at.y) }
        if (phase === "end") dragWrite.flush()
        else if (!dragWrite.running) dragWrite.start()
    }
    Timer {
        id: dragWrite
        interval: 40
        function flush() { dragWrite.stop(); if (host.dragNext) dragFile.setText(JSON.stringify(host.dragNext)); host.dragNext = null }
        onTriggered: flush()
    }
    FileView {
        id: dragFile
        path: host.widgetSource !== "" && host.pluginId !== ""
              ? (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aequalyn/" + host.pluginId + "/drag.json"
              : ""
        atomicWrites: true
        printErrors: false
    }
    // the widget's size, as it says it is
    property string sizeSent: ""
    function reportSize(w, h) {
        const t = JSON.stringify({ w: w, h: h })
        if (w <= 0 || t === host.sizeSent) return
        host.sizeSent = t
        sizeFile.setText(t)
    }
    FileView {
        id: sizeFile
        path: host.widgetSource !== "" && host.pluginId !== ""
              ? (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aequalyn/" + host.pluginId + "/size.json"
              : ""
        atomicWrites: true
        printErrors: false
    }
    // the bar's palette as colours (slots.json carries them as text)
    readonly property var themeColors: {
        const t = host.box.theme || {}, out = {}
        for (const k in t) out[k] = Qt.lighter(t[k], 1.0)
        // until the bar has said, the bar's own defaults (never a colour that is not there)
        return Object.keys(out).length ? out : fallbackTheme
    }
    AqBar.DefaultTheme { id: fallbackTheme }
    FileView {
        path: host.widgetSource !== "" && host.pluginId !== ""
              ? (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aequalyn/" + host.pluginId + "/slots.json"
              : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text())
                if (d && Array.isArray(d.slots)) host.box = d
            } catch (e) {}
        }
    }
    // the screens it has a slot on: one window each, kept and moved (never made anew when its
    // slot moves, which would flash and replay the compositor's opening animation)
    readonly property var boxScreens: host.widgetSource !== "" ? (host.box.slots || []).map(s => s.screen).filter((n, i, a) => a.indexOf(n) === i) : []
    Variants {
        model: host.boxScreens
        PanelWindow {
            id: boxWin
            required property string modelData          // the screen's name
            property real dragD: 0                       // how far it has been dragged along the bar
            readonly property var rect: (host.box.slots || []).find(s => s.screen === boxWin.modelData) || ({ x: 0, y: 0, w: 1, h: 1, screen: boxWin.modelData })
            readonly property string edge: host.box.position || "top"
            readonly property int thick: host.box.window || 0
            screen: Quickshell.screens.find(s => s.name === boxWin.modelData) || null
            // not aequalyn-*: the compositor's rules for the shell's own surfaces (blur) are not a plugin's
            WlrLayershell.namespace: "plugin-" + host.pluginId
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            anchors {
                top: boxWin.edge !== "bottom"
                bottom: boxWin.edge === "bottom"
                left: boxWin.edge !== "right"
                right: boxWin.edge === "right"
            }
            margins {
                top: boxWin.edge !== "bottom" ? boxWin.rect.y + (host.box.vertical ? boxWin.dragD : 0) : 0
                bottom: boxWin.edge === "bottom" ? Math.max(0, boxWin.thick - boxWin.rect.y - boxWin.rect.h) : 0
                left: boxWin.edge !== "right" ? Math.max(0, boxWin.rect.x + (host.box.vertical ? 0 : boxWin.dragD)) : 0
                right: boxWin.edge === "right" ? Math.max(0, boxWin.thick - boxWin.rect.x - boxWin.rect.w) : 0
            }
            implicitWidth: Math.max(1, boxWin.rect.w)
            implicitHeight: Math.max(1, boxWin.rect.h)
            // what a bar widget gets in the shell, so a widget made for the bar runs boxed as it is
            QtObject {
                id: boxBar
                readonly property bool boxed: true
                readonly property var theme: host.themeColors
                readonly property bool vertical: !!host.box.vertical
                readonly property string position: boxWin.edge
                readonly property int thickness: host.box.thickness || 0
                readonly property int barSize: host.box.barSize || 32
                readonly property int chipAcross: host.box.chipAcross || 22
                readonly property string iconFont: host.box.iconFont || "monospace"
                readonly property color chipColor: host.box.chipColor || "transparent"
                readonly property color textColor: host.box.textColor || (boxBar.theme.textPrimary || "white")
                property string widgetPopup: ""
                property var popupScreen: null
                function toggleWidgetPopup(id, scr, byKey) {
                    // opened by a key, not a click: no keyboard grab (the compositor gives one only after a click)
                    AqQuick.Quick.byKey = byKey === true
                    const open = !(boxBar.widgetPopup === id && boxBar.popupScreen === scr)
                    boxBar.popupScreen = scr
                    boxBar.widgetPopup = open ? id : ""
                }
                function inked(ink, own) { return ink && ink.a > 0 ? ink : own }
                function call(name) { return host.callEntry(name) }
            }
            // dragged like any bar widget: past the drag threshold this takes the pointer
            // from the widget (a click stays the widget's) and writes where it is, in the
            // bar's coordinates, for the bar to move its slot (drag.json, this plugin's folder)
            // above the widget, it only watches the pointer: the press goes on to the widget (its
            // clicks are its own) and nothing takes the pointer from anything. Held and moved past
            // 10 px, it is a drag, told to the bar until the button is let go
            Item {
                anchors.fill: parent
                z: 1
                PointHandler {
                    id: boxPoint
                    acceptedButtons: Qt.LeftButton
                    property bool dragging: false
                    // the compositor stops telling a surface about the pointer once it leaves it, so
                    // while dragged the widget's window travels with the pointer (it never leaves)
                    onPointChanged: {
                        if (!boxPoint.active) return
                        const p = boxPoint.point.position, q = boxPoint.point.pressPosition
                        const along = host.box.vertical ? p.y - q.y : p.x - q.x
                        if (!boxPoint.dragging && Math.abs(along) < 10) return
                        boxPoint.dragging = true
                        if (host.box.vertical) boxWin.dragD += p.y - q.y
                        else boxWin.dragD += p.x - q.x
                        // where the pointer is, in the bar's coordinates
                        const at = host.box.vertical ? Qt.point(boxWin.rect.x + p.x, boxWin.rect.y + boxWin.dragD + q.y)
                                                     : Qt.point(boxWin.rect.x + boxWin.dragD + q.x, boxWin.rect.y + p.y)
                        host.dragTo(boxWin.rect, at, "move")
                    }
                    onActiveChanged: if (!boxPoint.active && boxPoint.dragging) {
                        boxPoint.dragging = false
                        const q = boxPoint.point.pressPosition
                        const at = host.box.vertical ? Qt.point(boxWin.rect.x + q.x, boxWin.rect.y + boxWin.dragD + q.y)
                                                     : Qt.point(boxWin.rect.x + boxWin.dragD + q.x, boxWin.rect.y + q.y)
                        boxWin.dragD = 0
                        host.dragTo(boxWin.rect, at, "end")
                    }
                }
            }
            Loader {
                id: boxLoader
                anchors.centerIn: parent
                // its own size, for the bar to size its slot to it (size.json)
                readonly property int itemW: item ? Math.ceil(item.implicitWidth > 0 ? item.implicitWidth : item.width) : 0
                readonly property int itemH: item ? Math.ceil(item.implicitHeight > 0 ? item.implicitHeight : item.height) : 0
                onItemWChanged: host.reportSize(itemW, itemH)
                onItemHChanged: host.reportSize(itemW, itemH)
                Component.onCompleted: setSource(host.widgetSource, { bar: boxBar })
                // the colour the bar's pattern gives this place, as a widget in the shell gets it
                Binding {
                    target: boxLoader.item
                    property: "ink"
                    value: boxWin.rect.ink ? Qt.lighter(boxWin.rect.ink, 1.0) : "transparent"
                    when: !!boxLoader.item && boxLoader.item.ink !== undefined
                }
                onStatusChanged: if (status === Loader.Error) console.error("sandbox: boxed widget failed to load:", host.pluginId)
            }
        }
    }

    // ---- what the watchdog can call ---------------------------------------
    // Selected by process: `qs ipc --pid <this pid> call sandbox ping`.
    IpcHandler {
        target: "sandbox"

        // heartbeat: answered only while this engine turns. A hung plugin
        // blocks it, the call times out, and the watchdog acts.
        function ping(): string { return "ok" }

        // what the host knows about itself
        function info(): string {
            return JSON.stringify({ id: host.pluginId, source: host.pluginSource, test: host.testMode,
                                   pid: Quickshell.processId, uptime: Math.round((Date.now() - host.startedAt) / 1000) })
        }

        // The plugin's own settings live here, in its process. The main shell's
        // KitHost.get() cannot see them, so Settings and quick panels read and
        // write them through these two calls instead.
        function settings(pluginId: string): string {
            if (pluginId !== host.pluginId) return "wrong plugin"
            const p = loader.item
            const store = p ? p.settingsStore : null
            return store ? JSON.stringify(store.values) : "{}"
        }

        function set(pluginId: string, key: string, value: string): string {
            if (pluginId !== host.pluginId) return "wrong plugin"
            const p = loader.item
            const store = p ? p.settingsStore : null
            if (!store) return "no store"
            let v = value
            try { v = JSON.parse(value) } catch (e) {}
            store.set(key, v)
            return "ok"
        }

        // a keybind's call (aequalyn-watchdog plugin-call <id> <function>)
        function call(name: string): string { return host.callEntry(name) }

        // a clean stop, when the plugin is being turned off
        function stop(): string { Qt.quit(); return "ok" }
    }

    // ---- self-tests for the watchdog --------------------------------------
    // AEQUALYN_SANDBOX_TEST=leak: ~12 MiB/s of live JS, so the RAM budget is
    // breached and the watchdog's restart-then-disable path can be watched.
    Timer {
        running: host.testMode === "leak"
        repeat: true
        interval: 1000
        property var ballast: []
        onTriggered: {
            const chunk = []
            for (let i = 0; i < 200000; i++) chunk.push({ i, s: "ballast " + i + " " + Math.random() })
            ballast.push(chunk)
        }
    }

    // AEQUALYN_SANDBOX_TEST=hang: block this engine forever -- the heartbeat
    // goes unanswered and the watchdog restarts the process.
    Timer {
        running: host.testMode === "hang"
        interval: 2000
        onTriggered: { while (true) {} }
    }

    // AEQUALYN_SANDBOX_TEST=crash: an uncatchable death (SIGKILL on self),
    // the way a broken C++ path would kill a plugin.
    Process {
        running: host.testMode === "crash"
        command: ["sh", "-c", 'sleep 4 && kill -9 $PPID']
    }

    // AEQUALYN_SANDBOX_TEST=esc: reach for root WITHOUT the gate, the way
    // a rogue plugin would -- `sudo` straight from the process tree. The
    // watchdog's tripwire is watching: it kills the attempt, says so with
    // the exact command in a notification, and counts it like any other
    // fault (three in ten minutes turn the plugin off). The command
    // lingers: a run that finishes between the tripwire's samples would
    // slip past it (the documented limit), and a demo must not.
    Process {
        running: host.testMode === "esc"
        command: ["sudo", "sleep", "30"]
    }
}
