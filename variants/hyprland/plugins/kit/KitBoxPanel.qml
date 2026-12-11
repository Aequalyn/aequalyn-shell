// A boxed plugin's quick panel: opens under (or beside) the slot the bar keeps for its
// widget, on that screen, whichever edge the bar is on. Put it in the plugin's main file
// and open it from a keybind or the widget:
//
//   KitBoxPanel { id: panel; pluginId: "weather"; implicitWidth: 320; implicitHeight: 240
//       Text { text: "21°" } }
//   function toggle() { panel.toggle() }            // aequalyn-watchdog plugin-call weather toggle
//   (in Widget.qml)  MouseArea { anchors.fill: parent; onClicked: bar.call("toggle") }
//
// To wear the look of the bar widgets' panels (Atelier -> Panels: ends, surface, lines,
// ornaments, shadow) instead of a frame of its own, set `followBar: true` and keep what it
// holds `insetX` from the sides and `insetY` from the top and bottom (the look's ends and
// shadow), growing implicitWidth by 2 * insetX and implicitHeight by 2 * insetY.
//
// Whatever it asks, the plugin's Wayland gatekeeper holds it to the top layer, a keyboard
// only while it is clicked into, and no bigger than a panel.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/style"
import "root:/plugins/bar/quick" as AqQuick

PanelWindow {
    id: panel
    property string pluginId: Quickshell.env("AEQUALYN_PLUGIN_ID") || ""
    property bool shown: false
    function toggle() { panel.shown = !panel.shown }
    function open() { panel.shown = true }
    function close() { panel.shown = false }

    // where the bar keeps the plugin's slot (written by the bar to the plugin's own folder)
    property var box: ({ slots: [] })
    readonly property var slot: box.slots && box.slots.length ? box.slots[0] : null
    readonly property string edge: box.position || "top"
    readonly property int thick: box.window || 0
    readonly property int gap: 6
    // the bar widgets' panel look, as the bar said it (slots.json); null from a bar too old to say
    property bool followBar: false
    readonly property var panelLook: box.panelLook && typeof box.panelLook === "object" ? box.panelLook : null
    readonly property bool wearing: panel.followBar && panel.panelLook !== null
    readonly property int insetX: panel.wearing ? body.reach + body.glow : 0
    readonly property int insetY: panel.wearing ? body.glow : 0
    FileView {
        path: /^[a-z][a-z0-9-]{1,39}$/.test(panel.pluginId)
              ? (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aequalyn/" + panel.pluginId + "/slots.json"
              : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { const d = JSON.parse(text()); if (d && Array.isArray(d.slots)) panel.box = d } catch (e) {} }
    }

    visible: panel.shown
    screen: panel.slot ? (Quickshell.screens.find(s => s.name === panel.slot.screen) || null) : null
    color: "transparent"
    WlrLayershell.namespace: "plugin-" + panel.pluginId + "-panel"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: panel.shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: panel.edge !== "bottom"
        bottom: panel.edge === "bottom"
        left: panel.edge !== "right"
        right: panel.edge === "right"
    }
    // next to its slot, beyond the bar; centred on the slot along the bar, and never past
    // either end of the screen
    readonly property int along: {
        if (!panel.slot) return 0
        const side = panel.edge === "left" || panel.edge === "right"
        const size = side ? panel.implicitHeight : panel.implicitWidth
        const room = panel.screen ? (side ? panel.screen.height : panel.screen.width) : 100000
        const want = side ? panel.slot.y + panel.slot.h / 2 - size / 2 : panel.slot.x + panel.slot.w / 2 - size / 2
        return Math.max(0, Math.min(want, room - size))
    }
    margins {
        top: panel.edge === "top" ? panel.thick + panel.gap : (panel.edge === "bottom" ? 0 : panel.along)
        bottom: panel.edge === "bottom" ? panel.thick + panel.gap : 0
        left: panel.edge === "left" ? panel.thick + panel.gap : (panel.edge === "right" ? 0 : panel.along)
        right: panel.edge === "right" ? panel.thick + panel.gap : 0
    }
    PanelBody {
        id: body
        anchors.fill: parent
        z: -1
        visible: panel.wearing
        look: panel.panelLook || ({})
        theme: AqQuick.Quick.theme
    }
    // Escape closes it, once it has the keyboard
    Item {
        anchors.fill: parent
        focus: panel.shown
        Keys.onEscapePressed: panel.close()
    }
}
