// The on-screen keyboard of the gaming session: Y on the controller opens it, and so does A
// pressed on an app's text field; B closes it (aequalyn-pad, which also moves on it and types). It
// never takes the keyboard, so what it types goes to what has it (a Wi-Fi password, the Store's
// search, a browser's address bar). It shows at the foot of the screen that has the keyboard:
// the app's, where the apps are on a screen of their own. A click on a key types it too.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "root:/settings"

Scope {
    id: root
    property var theme: null
    readonly property string runDir: (Quickshell.env("XDG_RUNTIME_DIR") || ("/run/user/" + Quickshell.env("UID"))) + "/aequalyn"
    property var board: ({ open: false, rows: [] })
    property bool pad: true
    property bool ready: false        // the files exist, so they can be watched

    function send(line) {
        // read-write open: it never waits for the pad, and a pad that is not running loses nothing
        Quickshell.execDetached(["sh", "-c", '[ -p "$1" ] && exec 3<>"$1" && printf "%s\\n" "$2" >&3', "sh",
                                 root.runDir + "/pad", line])
    }

    Process {
        running: true
        command: ["sh", "-c", 'mkdir -p "$1" && { [ -e "$1/osk.json" ] || echo "{}" > "$1/osk.json"; } && { [ -e "$1/input" ] || : > "$1/input"; }', "sh", root.runDir]
        onExited: root.ready = true
    }
    FileView {
        path: root.ready ? root.runDir + "/osk.json" : ""
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { const s = JSON.parse(text()); root.board = s && s.rows ? s : { open: false, rows: [] } } catch (e) {} }
    }
    // the controller was used within the last minute and after the mouse: its buttons are shown
    FileView {
        path: root.ready ? root.runDir + "/input" : ""
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.pad = /^pad /.test(text())
    }

    IpcHandler {
        target: "osk"
        function toggle(): void { root.send("osk toggle") }
        function close(): void { root.send("osk close") }
    }

    PanelWindow {
        visible: !!root.board.open
        // the screen with the keyboard (what it types into is there), else the first
        screen: {
            const all = Quickshell.screens
            const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
            for (let i = 0; i < all.length; i++) if (all[i].name === name) return all[i]
            return all.length ? all[0] : null
        }
        anchors.bottom: true
        margins.bottom: 24
        implicitWidth: Math.min(1100, (screen ? screen.width : 1280) - 48)
        implicitHeight: view.implicitHeight
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "aequalyn-osk"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        OskView {
            id: view
            anchors.fill: parent
            board: root.board
            pad: root.pad
            c_bg: root.theme ? root.theme.bgSurface : "#141f22"
            c_key: root.theme ? Qt.lighter(root.theme.bgSurface, 1.35) : "#1c2a2d"
            c_text: root.theme ? root.theme.textPrimary : "#e0e1e5"
            c_muted: root.theme ? root.theme.textMuted : "#6c7274"
            c_accent: root.theme ? root.theme.accentPrimary : "#4fc1b0"
            font: AequalynSettings.uiFont || "Inter"
            onPressed: (row, col) => root.send("osk press " + row + " " + col)
        }
    }
}
