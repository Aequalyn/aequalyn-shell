// Altscape for labwc: a small window switcher over LabwcService's live window list.
//
// This replaces the niri variant's plugins/altscape/Altscape.qml. labwc exposes
// windows through Quickshell's ToplevelManager (foreign-toplevel protocol);
// focus requests and geometry come from LabwcService. The service this entry
// registers with AltscapeHost is itself, with the small surface shared UI uses.
//
// IPC (qs ipc call altscape ...):
//   list()            JSON array of { id, title, app_id }
//   focus(id)         focus a window by id
//   openSwitcher(op) / open(op)   show the switcher ("next"/"prev" preselect)
//   toggle()          show/hide
//   next() / prev(), status()
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/altscape"
import "root:/plugins/altscape/core"
import "root:/plugins/altscape/js/Schema.js" as Schema
import "root:/plugins/compositor"
import "root:/settings"

Item {
    id: root
    property var theme: null

    property bool open: false
    property int selection: 0

    readonly property var manifest: ({ version: "1.2.0-labwc" })
    readonly property string pluginId: "io.github.qempexe.altscape"
    readonly property var windows: LabwcService.windows || []
    readonly property int windowCount: root.windows.length

    SettingsStore { id: settingsStore }
    property alias store: settingsStore

    // labwc's Alt+Tab is managed in rc.xml keybinds.
    readonly property var cfg: {
        const c = Schema.resolve(settingsStore.values)
        c.shortcut = "off"
        return c
    }
    readonly property var bindStatus: ({ ok: false, active: "true", shortcut: "off",
                                          format: "labwc", error: "Shortcuts live in rc.xml" })
    // Shape used by the shared Window switcher settings page's visualisers.
    readonly property var info: ({
        windows: [], workspaces: [],
        focusedMonitor: LabwcService.focusedMonitor || "",
        activeWorkspace: LabwcService.focusedWorkspace ? LabwcService.focusedWorkspace.id : 0,
        activeByMonitor: ({})
    })
    readonly property var borderColors: []
    readonly property real borderAngle: 0

    function setValue(key, value) { settingsStore.set(key, Schema.clean(key, value)) }
    function setMode(name) { if (Schema.modeKeys.indexOf(String(name)) >= 0) setValue("mode", String(name)) }
    function stepMode(d) {
        const keys = Schema.modeKeys
        const i = keys.indexOf(root.cfg.mode)
        root.setMode(keys[((Math.max(0, i) + d) % keys.length + keys.length) % keys.length])
    }
    function refresh() { return true }

    // ---- the window list ----------------------------------------------------
    function list() {
        const out = []
        for (const w of root.windows)
            out.push({ id: w.id, title: String(w.title || ""), app_id: String(w.app_id || "") })
        return JSON.stringify(out)
    }

    function indexOfFocused() {
        const fw = LabwcService.focusedWindow
        if (fw) {
            for (let i = 0; i < root.windows.length; i++)
                if (root.windows[i].id === fw.id) return i
        }
        return 0
    }

    function select(i) {
        const n = root.windows.length
        if (n === 0) { root.selection = 0; return }
        root.selection = ((i % n) + n) % n
    }
    function step(d) {
        if (!root.open) root.openSwitcher("open")
        root.select(root.selection + d)
    }

    // "focus" is a final property of Item, so the root helper has another name.
    function activateWindow(id) {
        const n = Number(id)
        if (!Number.isFinite(n)) return false
        LabwcService.focusWindow(n)
        root.hide()
        return true
    }
    function focusWindow(address) {
        const s = String(address || "")
        if (!/^[0-9]+$/.test(s)) return false
        return root.activateWindow(Number(s))
    }
    function closeWindow(id) {
        const n = Number(id)
        if (!Number.isFinite(n)) return false
        LabwcService.closeWindow(n)
        return true
    }
    function focusSelected() {
        const w = root.windows[root.selection]
        return w ? root.activateWindow(w.id) : false
    }

    function hide() { root.open = false }
    function openSwitcher(op) {
        const o = String(op || "open")
        if (o === "close") { root.hide(); return true }
        if (o === "next") root.select(root.selection + 1)
        else if (o === "prev") root.select(root.selection - 1)
        else root.select(root.indexOfFocused())
        root.open = true
        focusSoon.restart()
        return true
    }
    function toggle() {
        if (root.open) { root.hide(); return "off" }
        root.openSwitcher("open")
        return "on"
    }

    Component.onCompleted: AltscapeHost.svc = root
    Component.onDestruction: if (AltscapeHost.svc === root) AltscapeHost.svc = null

    IpcHandler {
        target: "altscape"
        function list(): string { return root.list() }
        function focus(id: string): string { return root.activateWindow(id) ? "ok" : "no such window" }
        function openSwitcher(op: string): string { return root.openSwitcher(op) ? "ok" : "unavailable" }
        function open(op: string): string { return root.openSwitcher(op) ? "ok" : "unavailable" }
        function toggle(): string { return root.toggle() }
        function next(): string { root.step(1); return "ok" }
        function prev(): string { root.step(-1); return "ok" }
        function status(): string {
            return JSON.stringify({ compositor: "labwc", windows: root.windowCount,
                                    mode: root.cfg.mode, shortcut: root.cfg.shortcut,
                                    open: root.open, selection: root.selection })
        }
    }

    readonly property color c_bg: theme ? theme.bgBase : "#17171b"
    readonly property color c_surface: theme ? theme.bgSurface : "#24242b"
    readonly property color c_border: theme ? theme.bgBorder : "#3a3a44"
    readonly property color c_text: theme ? theme.textPrimary : "#f2f2f5"
    readonly property color c_muted: theme ? theme.textSecondary : "#b8b8c0"
    readonly property color c_accent: theme ? theme.accentPrimary : "#7aa2f7"
    readonly property string font: AequalynSettings.monoFont

    Timer { id: focusSoon; interval: 0; onTriggered: card.forceActiveFocus() }
    onOpenChanged: if (root.open) focusSoon.restart()

    PanelWindow {
        id: win
        visible: root.open
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "aequalyn_labwc_altscape"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea {
            anchors.fill: parent
            z: -1
            onClicked: root.hide()
        }

        Rectangle {
            id: card
            width: Math.min(600, win.width - 40)
            height: Math.min(420, win.height - 40)
            anchors.centerIn: parent
            radius: 14
            color: root.c_bg
            border.width: 1
            border.color: root.c_border
            focus: true

            Keys.onEscapePressed: root.hide()
            Keys.onUpPressed: root.select(root.selection - 1)
            Keys.onDownPressed: root.select(root.selection + 1)
            Keys.onTabPressed: root.step(1)
            Keys.onReturnPressed: root.focusSelected()
            Keys.onEnterPressed: root.focusSelected()

            Column {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                Text {
                    width: parent.width
                    text: "Windows · " + root.windowCount
                    color: root.c_accent
                    font.family: root.font
                    font.pixelSize: 12
                    font.bold: true
                }

                ListView {
                    width: parent.width
                    height: parent.height - 46
                    clip: true
                    model: root.windows
                    currentIndex: root.selection

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: 40
                        radius: 6
                        color: index === root.selection ? root.c_accent : (ma.containsMouse ? root.c_surface : "transparent")

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            width: parent.width - 20
                            text: String(modelData.app_id || "window") + "  ·  " + String(modelData.title || "")
                            color: index === root.selection ? root.c_bg : root.c_text
                            font.family: root.font
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.selection = index
                                root.activateWindow(modelData.id)
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    text: "↑↓ select · Enter focus · Esc close"
                    color: root.c_muted
                    font.family: root.font
                    font.pixelSize: 10
                }
            }
        }
    }
}
