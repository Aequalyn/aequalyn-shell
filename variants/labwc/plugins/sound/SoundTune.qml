pragma Singleton

// The equaliser and the microphone's noise removal, for the Sound page and the bar's Sound
// panel. aequalyn-sound does it and keeps the settings; a change shows at once and is sent
// as soon as the one before it is done, so a drag is heard while it moves.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/i18n"
import "js/Equalizer.js" as Equalizer

Singleton {
    id: root
    property bool known: false              // asked at least once
    property var equalizer: ({ on: false, preset: "flat", bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], own: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] })
    property var microphone: ({ on: false, strength: "normal" })
    property bool cleaner: false            // the noise filter is on this computer
    property string message: ""
    property string listening: ""           // "recording" | "playing" while trying the microphone
    readonly property bool installing: installer.running

    // Aequalyn's own filters: they work between the apps and what was chosen, and are no choice themselves
    function ours(node) { return String(node && node.name || "").indexOf("aequalyn.") === 0 }

    function take(d) {
        root.cleaner = d.cleaner === true
        if (d.equalizer && Array.isArray(d.equalizer.bands)) root.equalizer = d.equalizer
        if (d.microphone) root.microphone = d.microphone
        root.known = true
    }
    function refresh() { if (!ask.running && !send.running) ask.running = true }
    Process {
        id: ask
        command: ["aequalyn-sound", "status"]
        stdout: StdioCollector {
            onStreamFinished: { try { const d = JSON.parse(text); if (d.ok && !send.running && !send.next) root.take(d) } catch (e) {} }
        }
    }

    function change(part, values) {
        root.message = ""
        root[part] = Object.assign({}, root[part], values)
        const next = Object.assign({}, send.next || {})
        next[part] = Object.assign({}, next[part], values)
        send.next = next
        send.go()
    }
    Process {
        id: send
        property var next: null
        function go() {
            if (running || !next) return
            command = ["aequalyn-sound", "set", JSON.stringify(next)]
            next = null
            running = true
        }
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null
                try { d = JSON.parse(text.trim().split("\n").pop()) } catch (e) {}
                if (d && d.ok) { if (!send.next) root.take(d) }
                else root.message = Tr.t("That did not work: %1", [Tr.maybe(d && d.error || "")])
            }
        }
        onExited: code => { if (next) Qt.callLater(go); else if (code !== 0) Qt.callLater(root.refresh) }
    }

    function choose(key) { root.change("equalizer", Equalizer.choose(root.equalizer, key)) }
    function move(i, v) { root.change("equalizer", Equalizer.move(root.equalizer, i, v)) }

    function listen() { if (!hear.running) { root.message = ""; hear.running = true } }
    Process {
        id: hear
        command: ["aequalyn-sound", "listen"]
        stdout: SplitParser {
            onRead: line => {
                if (line === "recording" || line === "playing") { root.listening = line; return }
                try { const d = JSON.parse(line); if (!d.ok) root.message = Tr.t("That did not work: %1", [Tr.maybe(d.error || "")]) } catch (e) {}
            }
        }
        onExited: root.listening = ""
    }

    // through the root gate, as the Store does it: its approval window decides
    function install() { if (!installer.running) { root.message = ""; installer.running = true } }
    Process {
        id: installer
        command: ["sh", "-c", 'd="$HOME/.local/state/aequalyn/gate"; mkdir -p "$d" && printf \'%s\' \'{"op":"install","packages":["noise-suppression-for-voice"]}\' > "$d/pkg.json"'
                  + ' && aequalyn-watchdog exec-root --as store pkg-install; r=$?; rm -f "$d/pkg.json"; exit $r']
        onExited: code => { if (code === 0) root.change("microphone", { on: true }); else root.refresh() }
    }
}
