import QtQuick
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/settings/TerminalCursor.js" as TerminalCursor

// What the pointer wears now, in a file: aequalyn-terminal-cursor gives the terminals the
// same trail, halo and colours when they follow the mouse cursor (Terminal cursor page).
Item {
    id: root
    property var svc: null
    readonly property string text: svc && svc.startedLook ? TerminalCursor.toFile(svc.worn, svc.wornColors) + "\n" : ""
    readonly property bool followed: AequalynSettings.terminalCursorCfg.on && AequalynSettings.terminalCursorCfg.follow === "cursor"
    property bool changed: false

    // a slider being dragged is written once
    onTextChanged: if (text !== "") settle.restart()
    Timer {
        id: settle
        interval: 400
        onTriggered: { root.changed = true; file.setText(root.text) }
    }
    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aequalyn-plume/worn.json"
        printErrors: false
        onSaved: if (root.changed) { root.changed = false; if (root.followed) AequalynSettings.applyTerminalCursor() }
    }
}
