pragma Singleton

// Firmware updates, for the Updates page. Everything is done by aequalyn-firmware, through
// fwupd. No device is asked until you press Check, and an install goes on by itself: this
// only looks at how far it is, so a shell that restarts finds it again.
import Quickshell
import Quickshell.Io
import QtQuick
import "root:/i18n"

Singleton {
    id: root
    property bool known: false              // asked at least once
    property bool installed: false
    property bool running: false            // an install, whoever started it
    property var last: null                 // it, or how it ended: { name, version, percent, asks, done, error, restart }
    property bool checked: false
    property var devices: []
    property string message: ""
    readonly property bool checking: look.running
    readonly property bool setting: installer.running
    readonly property bool starting: begin.running
    property bool watched: false

    onWatchedChanged: if (watched) refresh()
    function refresh() { if (!ask.running) ask.running = true }
    Timer { interval: 1000; repeat: true; running: root.watched && root.running; onTriggered: root.refresh() }

    function take(d) {
        const was = root.running
        root.installed = d.installed
        if (JSON.stringify(d.last) !== JSON.stringify(root.last)) root.last = d.last
        root.running = d.running
        root.known = true
        // it ended: the devices say how they are now
        if (was && !d.running && root.checked && d.last && !d.last.error) root.offerless(d.last)
    }
    // the one that was just installed is not offered again
    function offerless(done) {
        root.devices = root.devices.map(d => d.id !== done.id ? d
            : Object.assign({}, d, { update: null, restart: done.restart, version: done.restart ? d.version : done.version }))
    }
    function wrong(d) { root.message = Tr.t("That did not work: %1", [Tr.maybe(d && d.error || "it did not work")]) }
    function read(text) { try { return JSON.parse(text.trim().split("\n").pop()) } catch (e) { return null } }

    Process {
        id: ask
        command: ["aequalyn-firmware", "state"]
        stdout: StdioCollector { onStreamFinished: { const d = root.read(text); if (d && d.ok) root.take(d) } }
    }

    function check() { if (!look.running && !root.running) { root.message = ""; look.running = true } }
    Process {
        id: look
        command: ["aequalyn-firmware", "check"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = root.read(text)
                if (!d || !d.ok) { root.wrong(d); return }
                root.take(d)
                root.devices = d.devices
                root.checked = true
                if (d.warning) root.message = Tr.maybe(d.warning)
            }
        }
    }

    function install(id, version) {
        if (begin.running || root.running) return
        root.message = ""
        begin.command = ["aequalyn-firmware", "install", id, version]
        begin.running = true
    }
    Process {
        id: begin
        stdout: StdioCollector { onStreamFinished: { const d = root.read(text); if (d && d.ok) root.running = true; else root.wrong(d) } }
        onExited: Qt.callLater(root.refresh)
    }

    // through the root gate, as the Store does it: its approval window decides
    function setUp() { if (!installer.running) { root.message = ""; installer.running = true } }
    Process {
        id: installer
        command: ["sh", "-c", 'd="$HOME/.local/state/aequalyn/gate"; mkdir -p "$d" && printf \'%s\' \'{"op":"install","packages":["fwupd","fwupd-efi"]}\' > "$d/pkg.json"'
                  + ' && aequalyn-watchdog exec-root --as store pkg-install; r=$?; rm -f "$d/pkg.json"; exit $r']
        onExited: code => { root.refresh(); if (code === 0) root.check() }
    }
}
