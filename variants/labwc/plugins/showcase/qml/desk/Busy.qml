import QtQuick
import "root:/plugins/compositor"

// Is the screen busy enough to hide the widgets? On niri the state comes from
// the compositor connector's window/workspace lists instead of Hyprland events.
//   mode: "always" (never hide) | "empty" (hide while windows are open) | "nofull" (hide under fullscreen)
Item {
    id: root
    visible: false
    property var screen: null
    property string mode: "always"

    readonly property string outputName: root.screen && root.screen.name ? root.screen.name : ""
    readonly property var workspace: {
        if (root.mode === "always" || !root.outputName) return null
        return (LabwcService.workspaces || []).find(w => w.output === root.outputName) || null
    }
    readonly property bool hide: {
        const ws = root.workspace
        if (!ws) return false
        if (root.mode === "empty")
            return (LabwcService.windows || []).some(w => w.workspace_id === ws.id)
        // niri does not report fullscreen in the window list yet; treat it as
        // not busy so the widgets stay visible rather than disappearing wrongly.
        return false
    }
}
