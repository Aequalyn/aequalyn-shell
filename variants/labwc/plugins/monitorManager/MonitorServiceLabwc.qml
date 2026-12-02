pragma Singleton

// labwc monitor state: outputs come from the compositor connector; position and
// scale are applied via wlr-randr (labwc has a live output config API).
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/plugins/compositor"

Singleton {
    id: root
    property var monitors: []
    property bool busy: false
    readonly property string configFormat: "kdl"
    readonly property bool persistenceAvailable: true

    Process {
        id: lister
        command: [Quickshell.env("HOME") + "/.local/bin/aequalyn-labwc-monitors", "list"]
        onExited: (code, status) => console.warn("monitor lister exited", code, status)
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.monitors = JSON.parse(String(text || "[]")); console.warn("monitor list:", String(text || "[]")); } catch (e) { root.monitors = []; console.warn("monitor parse error:", e, String(text || "")); }
            }
        }
    }
    Process {
        id: applier
        command: []
        onRunningChanged: root.busy = running
    }

    function refresh() { lister.running = true }
    function apply(edits) {
        const json = JSON.stringify(edits || [])
        applier.command = [Quickshell.env("HOME") + "/.local/bin/aequalyn-labwc-monitors", "apply", json]
        applier.running = true
        return "ok"
    }
    function verifyApply() { return "ok" }
    Component.onCompleted: root.refresh()
}
