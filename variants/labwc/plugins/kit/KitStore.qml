// A plugin's own settings and data: one JSON file in ~/.local/state/aequalyn/<id>/,
// read once at start and written a moment after each change.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: store
    property string pluginId: ""
    property string fileName: "settings.json"
    property var defaults: ({})
    property var values: ({})
    property bool loaded: false
    // an id and a file name, never a path: anything else gets no file at all
    readonly property bool valid: /^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/.test(pluginId) && /^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$/.test(fileName)
    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aequalyn/" + pluginId
    readonly property string path: dir + "/" + fileName

    function get(key) { return values[key] !== undefined ? values[key] : defaults[key] }
    function set(key, value) {
        const next = Object.assign({}, values)
        next[key] = value
        values = next
        saveTimer.restart()
    }

    Timer { id: saveTimer; interval: 300; onTriggered: if (store.valid) file.setText(JSON.stringify(store.values, null, 2) + "\n") }
    Process {
        id: mkdir
        command: ["mkdir", "-p", store.dir]
        onExited: file.reload()
    }
    Component.onCompleted: if (store.valid) mkdir.running = true
    Component.onDestruction: if (saveTimer.running && store.valid) file.setText(JSON.stringify(store.values, null, 2) + "\n")
    FileView {
        id: file
        path: store.valid ? store.path : ""
        printErrors: false
        // another part of the shell may write it too (the Store's plugin section)
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let v = {}
            try { v = JSON.parse(text()) } catch (e) { v = {} }
            store.values = v && typeof v === "object" && !Array.isArray(v) ? v : {}
            store.loaded = true
        }
        onLoadFailed: store.loaded = true
    }
}
