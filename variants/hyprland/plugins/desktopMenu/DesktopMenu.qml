// The desktop's right-click menu on Hyprland, drawn by the shell in the panel look (Atelier ->
// Panels -> Context menu) and the theme, as on labwc. It is off until Control Center ->
// Context menu turns it on (settings.json desktopMenu.enabled); its items are that page's
// (desktopMenu.items, none: the defaults below).
//
// Hyprland has no desktop of its own to click: while the menu is on, a transparent layer under
// the windows on every screen (WlrLayer.Bottom, over the wallpaper) takes the desktop's right
// click and opens the menu there. It takes no other click to act on. From a key or a script:
// `aequalyn-qs-ipc call contextmenu open`, at the pointer (hyprctl cursorpos).
// Up / Down choose, Enter runs, Esc or a click elsewhere closes; a right click elsewhere
// opens it again there.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "root:/settings"
import "root:/style"
import "root:/i18n"
import "root:/plugins/bar/quick"
import Quickshell.Hyprland

Scope {
    id: root
    property var theme: AequalynDefaultTheme {}

    // what Control Center -> Context menu starts from (ContextMenu.qml)
    readonly property var defaults: [
        { label: "Terminal", command: "kitty" },
        { label: "Files", command: "nautilus --new-window" },
        { label: "Browser", command: "aequalyn-browser" },
        { separator: true },
        { label: "App launcher", command: "aequalyn-qs-ipc call launcher toggle" },
        { label: "Control center", command: "aequalyn-qs-ipc call aequalyn settings" },
        { label: "Themes", command: "aequalyn-qs-ipc call atelier toggle themes" },
        { label: "Wallpapers", command: "aequalyn-qs-ipc call atelier toggle wallpapers" },
        { label: "Screenshot region", command: "aequalyn-screenshot region-clip" },
        { separator: true },
        { label: "Arrange screens", command: "aequalyn-qs-ipc call monitors toggle" },
        { label: "Keyboard shortcuts", command: "aequalyn-qs-ipc call aequalyn page keybinds" },
        { separator: true },
        { label: "Reload Hyprland", command: "hyprctl reload" },
        { label: "Log out", command: "aequalyn-logout" }
    ]
    readonly property bool on: (AequalynSettings.desktopMenuCfg || {}).enabled === true
    readonly property var items: {
        const own = (AequalynSettings.desktopMenuCfg || {}).items
        return Array.isArray(own) && own.length ? own : root.defaults
    }
    onOnChanged: if (!root.on) root.shown = false
    readonly property var look: AequalynSettings.panelStyle("contextmenu")
    // as wide as its widest label, in the language shown
    FontMetrics {
        id: metrics
        font.family: AequalynSettings.monoFont
        font.pixelSize: 13
    }
    readonly property int widest: {
        let w = 0
        for (const it of root.items)
            if (!it.separator) w = Math.max(w, metrics.advanceWidth(Tr.maybe(String(it.label || ""))))
        return Math.ceil(w)
    }

    property bool shown: false
    property var scr: null                       // the screen it opens on
    property real atX: 0                         // where, on that screen
    property real atY: 0
    property int hover: -1

    IpcHandler {
        target: "contextmenu"
        function open(): void { if (root.on) root.ask() }
        function close(): void { root.shown = false }
        function toggle(): void { if (root.shown) root.shown = false; else if (root.on) root.ask() }
    }

    // ---- where the pointer is ------------------------------------------------------------
    function ask() {
        root.shown = false
        pointer.running = true
        noPointer.restart()
    }
    Process {
        id: pointer
        command: ["hyprctl", "cursorpos", "-j"]
        // {"x": .., "y": ..}, in the layout's coordinates (over one line or several)
        stdout: StdioCollector {
            onStreamFinished: {
                let p = null
                try { p = JSON.parse(String(text)) } catch (e) { return }
                if (!p || !isFinite(p.x) || !isFinite(p.y) || !noPointer.running) return
                noPointer.stop()
                root.showAt(Number(p.x), Number(p.y))
            }
        }
    }
    // no answer: the middle of the focused screen
    Timer {
        id: noPointer
        interval: 400
        onTriggered: { pointer.running = false; root.showAt(NaN, NaN) }
    }
    function showAt(x, y) {
        const all = Quickshell.screens
        let s = null
        if (isFinite(x) && isFinite(y))
            s = all.find(q => x >= q.x && x < q.x + q.width && y >= q.y && y < q.y + q.height) || null
        if (!s) {
            s = all.find(q => q.name === (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "")) || all[0] || null
            if (!s) return
            x = s.x + s.width / 2
            y = s.y + s.height / 2
        }
        root.scr = s
        root.atX = x - s.x
        root.atY = y - s.y
        root.hover = -1
        root.shown = true
    }

    function run(i) {
        const it = root.items[i]
        if (!it || it.separator || !it.command) return
        root.shown = false
        Quickshell.execDetached(["sh", "-c", String(it.command)])
    }
    // the next item that can be run, from i, going d (+1 / -1)
    function step(i, d) {
        const n = root.items.length
        for (let k = 1; k <= n; k++) {
            const j = ((i < 0 && d < 0 ? 0 : i) + d * k + n * 4) % n
            if (!root.items[j].separator && root.items[j].command) return j
        }
        return -1
    }

    // the desktop's right click, while the menu is on: one transparent layer per screen, under
    // the windows (and over the wallpaper, which is another program's)
    Variants {
        model: root.on ? Quickshell.screens : []
        PanelWindow {
            id: desk
            required property var modelData
            screen: desk.modelData
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Bottom
            // no "aequalyn-" / "quickshell-": Hyprland's blur rules for those would blur the whole
            // wallpaper under this clear layer, and updates leave window-rules.lua as it is
            WlrLayershell.namespace: "desktop-click-catcher"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            MouseArea {
                anchors.fill: parent
                // any click here is a click on the desktop: it closes the bar's quick panels,
                // which the compositor does not do for a layer of the shell's own
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onPressed: mouse => {
                    Quick.closeAll()
                    if (mouse.button === Qt.RightButton)
                        root.showAt(desk.modelData.x + mouse.x, desk.modelData.y + mouse.y)
                }
            }
        }
    }

    PanelWindow {
        id: win
        visible: root.shown && root.scr !== null
        screen: root.scr
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: win.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        // quickshell-*: blurred only behind the card (window-rules.lua ignore_alpha), never full-screen
        WlrLayershell.namespace: "quickshell-context-menu"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }

        // a click elsewhere closes it; a right click elsewhere opens it there
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onPressed: mouse => {
                if (mouse.button === Qt.RightButton && root.scr)
                    root.showAt(root.scr.x + mouse.x, root.scr.y + mouse.y)
                else
                    root.shown = false
            }
        }

        Item {
            anchors.fill: parent
            focus: win.visible
            Keys.onEscapePressed: root.shown = false
            Keys.onUpPressed: root.hover = root.step(root.hover, -1)
            Keys.onDownPressed: root.hover = root.step(root.hover, 1)
            Keys.onReturnPressed: root.run(root.hover)
            Keys.onEnterPressed: root.run(root.hover)
        }

        // its body, painted as the bar and the docks are (Atelier -> Panels -> Context menu)
        PanelBody {
            id: body
            anchors.fill: card
            anchors.topMargin: -glow
            anchors.bottomMargin: -glow
            anchors.leftMargin: -glow - reach
            anchors.rightMargin: -glow - reach
            look: root.look
            theme: root.theme
        }
        Item {
            id: card
            readonly property int padX: body.reach + body.glow
            readonly property int padY: body.glow
            width: Math.max(200, Math.min(win.width / 2, root.widest + 28 + 12))
            height: list.implicitHeight + 12
            // at the pointer, to its right and below; turned back where a screen edge is near
            x: {
                const room = win.width - card.padX
                const want = root.atX + card.padX
                return Math.max(card.padX, want + card.width > room ? root.atX - card.width - card.padX : want)
            }
            y: {
                const room = win.height - card.padY
                const want = root.atY + card.padY
                return Math.max(card.padY, want + card.height > room ? Math.min(room - card.height, root.atY - card.height - card.padY) : want)
            }
            // a click on its padding is not a click elsewhere
            MouseArea { anchors.fill: parent }

            Column {
                id: list
                x: 6
                y: 6
                width: card.width - 12
                Repeater {
                    model: root.items
                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool line: row.modelData.separator === true
                        width: list.width
                        height: row.line ? 9 : 30
                        Rectangle {
                            visible: row.line
                            anchors.verticalCenter: parent.verticalCenter
                            x: 8
                            width: parent.width - 16
                            height: 1
                            color: root.theme.bgBorder
                        }
                        Rectangle {
                            visible: !row.line
                            anchors.fill: parent
                            radius: Math.min(8, Math.max(0, root.look.radius - 6))
                            color: root.hover === row.index ? root.theme.bgSelected : "transparent"
                        }
                        Text {
                            id: label
                            visible: !row.line
                            anchors.verticalCenter: parent.verticalCenter
                            x: 14
                            width: parent.width - 28
                            text: Tr.maybe(String(row.modelData.label || ""))
                            color: root.hover === row.index ? root.theme.accentPrimary : root.theme.textPrimary
                            font.family: AequalynSettings.monoFont
                            font.pixelSize: 13
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            enabled: !row.line
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.hover = row.index
                            onClicked: root.run(row.index)
                        }
                    }
                }
            }
        }
    }
}
