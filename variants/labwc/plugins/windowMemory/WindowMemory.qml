// Window memory: what is open is written down a moment after it changes (aequalyn-windows), and
// the next login opens it again, each app on its screen and workspace (aequalyn-startup).
// Turned on in Control Center -> Start-up.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/kit"

Scope {
    id: root
    property var theme: null
    readonly property string open: ToplevelManager.toplevels.values.map(w => w.appId).sort().join("\n")
    // something new is noted almost at once; something gone only after a while, so windows closing
    // one after another as the computer restarts are not taken for it
    property int count: 0
    onOpenChanged: {
        const n = ToplevelManager.toplevels.values.length, more = n > root.count
        root.count = n
        still.interval = more ? 2500 : 12000
        still.restart()
    }
    Timer { id: still; onTriggered: root.save() }
    // and now and then, for a window moved to another workspace
    Timer { interval: 180000; repeat: true; running: true; onTriggered: root.save() }
    function save() { if (!proc.running) proc.running = true }
    Process { id: proc; command: ["aequalyn-windows", "save"] }
    Component.onCompleted: KitHost.register("windowMemory", root)
    Component.onDestruction: KitHost.unregister("windowMemory", root)
}
