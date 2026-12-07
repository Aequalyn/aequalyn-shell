// Night light for labwc: wlsunset drives the wlr-gamma-control protocol on every
// output (Arch extra: sudo pacman -S wlsunset). Kept sandboxed like the shared
// plugin; mode/on/off and the temperature/location settings live in the same
// KitStore file (~/.local/state/aequalyn/nightLight/settings.json), so the
// Store's plugin section and brightness quick panel keep working.
// No Hyprland shader, no Hyprland imports.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/plugins/kit"

Scope {
    id: root
    property var theme: null
    KitStore {
        id: store
        pluginId: "nightLight"
        // nightK: 0 means "derive the night temperature from warmth" (the
        // control-center slider). Set nightK > 0 for an exact Kelvin value.
        defaults: ({ from: 20, to: 7, warmth: 50, mode: "schedule",
                     dayK: 6500, nightK: 0, lat: 0, lon: 0 })
    }
    readonly property var settingsStore: store      // for its settings in the Store's plugin section
    property bool applied: false
    property string activeKey: ""
    // schedule | on | off
    readonly property string mode: String(store.get("mode"))

    function inWindow() {
        const h = new Date().getHours(), from = Number(store.get("from")), to = Number(store.get("to"))
        return from === to ? false : (from < to ? h >= from && h < to : h >= from || h < to)
    }

    function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }
    function dayTemp() { return Math.round(clamp(Number(store.get("dayK")) || 6500, 3000, 9000)) }
    function nightTemp() {
        const explicit = Number(store.get("nightK"))
        if (explicit > 0) return Math.round(clamp(explicit, 2500, root.dayTemp() - 100))
        const w = clamp(Number(store.get("warmth")) || 0, 0, 100)
        return Math.round(clamp(6500 - w * 25, 2500, root.dayTemp() - 100))
    }
    function latitude() {
        const v = Number(store.get("lat"))
        return clamp(isFinite(v) ? v : 0, -90, 90)
    }
    function longitude() {
        const v = Number(store.get("lon"))
        return clamp(isFinite(v) ? v : 0, -180, 180)
    }

    // wlsunset's -t is the LOW (night) temperature and -T the HIGH (day)
    // temperature; high must be greater than low. "On now" pins the high end
    // just above the night temperature so the warm tint is immediate, while
    // "schedule" lets wlsunset follow sunrise/sunset at the configured lat/lon.
    function command() {
        const low = root.nightTemp()
        const high = root.mode === "on" ? Math.min(9000, low + 1) : root.dayTemp()
        return ["wlsunset", "-t", String(low), "-T", String(high),
                "-l", String(root.latitude()), "-L", String(root.longitude())]
    }
    function commandKey() { return root.command().join(" ") }

    Process {
        id: sun
        command: []
        running: false
        onExited: function (code) {
            if (!root.applied) return
            // Gamma control can be unavailable (compositor/version) or an output
            // can disappear. Try again on the next tick while the mode wants it.
            root.applied = false
            root.activeKey = ""
            retry.restart()
        }
    }

    Timer {
        id: starter
        interval: 300
        onTriggered: {
            sun.command = root.command()
            sun.running = true
            root.applied = true
            root.activeKey = root.commandKey()
        }
    }
    Timer { id: retry; interval: 60000; onTriggered: root.update() }
    Timer { interval: 60000; repeat: true; running: true; onTriggered: root.update() }

    function update() {
        if (!store.loaded) return
        const want = root.mode === "on" || (root.mode === "schedule" && root.inWindow())
        const key = root.commandKey()
        if (!want) {
            if (sun.running || root.applied) {
                root.applied = false
                root.activeKey = ""
                sun.running = false      // SIGTERM: labwc restores the default gamma
            }
            return
        }
        if (sun.running && root.activeKey === key) return
        if (sun.running) {
            root.applied = false
            root.activeKey = ""
            sun.running = false
        }
        starter.restart()                // also debounces rapid settings changes
    }

    Connections { target: store; function onValuesChanged() { root.update() } function onLoadedChanged() { root.update() } }

    IpcHandler {
        target: "nightLight"
        function on(): void { store.set("mode", "on") }
        function off(): void { store.set("mode", "off") }
        function schedule(): void { store.set("mode", "schedule") }
        function toggle(): void { store.set("mode", root.applied ? "off" : "on") }
        // Optional: set the location wlsunset uses for sunrise/sunset.
        function location(lat: string, lon: string): string {
            store.set("lat", Number(lat) || 0)
            store.set("lon", Number(lon) || 0)
            return "ok"
        }
    }

    Component.onCompleted: KitHost.register("nightLight", root)
    Component.onDestruction: {
        if (sun.running) sun.running = false
        KitHost.unregister("nightLight", root)
    }
}
