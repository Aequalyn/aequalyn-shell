// Screenshots: `aequalyn-screenshot` takes the picture, and this is the rest of it. The screen
// stands still while a part is chosen, and the picture then opens in the editor (Editor.qml),
// where it is drawn on, blurred and cropped, and copied or saved.
//
// The script asks for the freeze with a folder of two pipes: `ready` is written once every
// screen stands still, and `hold` is read until the script closes it, so the screens move
// again the moment it is done, or gone.
// Its settings (Control Center -> Desktop -> Screenshots) are its own (KitStore).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "."
import "root:/plugins/kit"

Scope {
    id: root
    property var theme: null

    KitStore {
        id: store
        pluginId: "screenshot"
        defaults: ({ after: "edit", freeze: true, tool: "arrow", color: "#ff3b30", size: 1 })
    }
    readonly property var settingsStore: store

    // ---- the still screen ----
    // a picture of every screen is taken into the script's folder (in memory, gone with it) and
    // laid over that screen
    property string pipes: ""
    property bool shot: false                // the pictures are there
    property int still: 0                    // the screens that show theirs
    readonly property bool freezing: root.pipes !== ""
    onStillChanged: if (root.shot && root.still >= Quickshell.screens.length) settle.restart()
    Timer { id: settle; interval: 50; onTriggered: if (root.shot) holder.running = true }
    Timer { interval: 1800; running: root.freezing && !holder.running; onTriggered: root.thaw() }
    function thaw() { root.shot = false; root.pipes = "" }
    Process {
        id: shooter
        onExited: code => { if (code === 0 && root.freezing) root.shot = true; else root.thaw() }
    }
    Process {
        id: holder
        command: ["timeout", "120", "sh", "-c", 'exec 3< "$1/hold"; echo ok > "$1/ready"; cat <&3', "sh", root.pipes]
        onExited: root.thaw()
    }
    Variants {
        model: root.shot ? Quickshell.screens : []
        PanelWindow {
            id: ice
            required property var modelData
            screen: ice.modelData
            color: "transparent"
            WlrLayershell.namespace: "aequalyn_panel_still"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            mask: Region {}                  // never in the way of a click
            Image {
                anchors.fill: parent
                cache: false
                Component.onCompleted: {
                    source = "file://" + root.pipes + "/" + encodeURIComponent(ice.modelData.name) + ".ppm"
                    if (status === Image.Ready) root.still++
                }
            }
        }
    }

    // ---- the editor ----
    property string path: ""
    property bool copies: false              // closed as it came, the picture is still copied
    LazyLoader {
        active: root.path !== ""
        Editor {
            theme: root.theme
            store: root.settingsStore
            path: root.path
            onLeft: (how, edited) => {
                const original = root.path
                root.path = ""
                if (how !== "") Quickshell.execDetached(["aequalyn-screenshot", "finish", how, edited || original, original])
                else if (root.copies) Quickshell.execDetached(["aequalyn-screenshot", "finish", "copy", original, original])
            }
        }
    }

    IpcHandler {
        target: "screenshot"
        // "ok" when the screens will stand still, "no" when they are not to
        function freeze(pipes: string): string {
            if (store.get("freeze") === false || root.freezing || Quickshell.screens.length === 0) return "no"
            root.still = 0
            root.pipes = pipes
            shooter.command = ["sh", "-c", 'd=$1; shift; p=; for o; do grim -o "$o" -t ppm "$d/$o.ppm" & p="$p $!"; done; for i in $p; do wait "$i" || exit 1; done',
                               "sh", pipes].concat(Quickshell.screens.map(s => s.name))
            shooter.running = true
            return "ok"
        }
        // a picture was taken: "edit" when the editor has it from here, else what to do with it
        // ("message": say so, with a way to edit it; "quiet": only say so)
        function taken(path: string, copies: bool): string {
            const after = String(store.get("after"))
            if (after !== "edit") return after
            return open(path, copies)
        }
        function open(path: string, copies: bool): string {
            if (root.path !== "") return "message"
            root.copies = copies
            root.path = path
            return "edit"
        }
    }
    Component.onCompleted: KitHost.register("screenshot", root)
    Component.onDestruction: KitHost.unregister("screenshot", root)
}
