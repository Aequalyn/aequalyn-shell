pragma Singleton

// niri monitor state: outputs come from the compositor connector; position and
// scale are persisted to an included outputs.kdl file (niri has no live
// configuration API for outputs, unlike Hyprland's hl.monitor()).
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
        command: ["aequalyn-niri-monitors", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.monitors = JSON.parse(String(text || "[]")); } catch (e) { root.monitors = []; }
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
        applier.command = ["aequalyn-niri-monitors", "apply", json]
        applier.running = true
        return "ok"
    }
    function verifyApply() { return "ok" }
    Component.onCompleted: root.refresh()
}
