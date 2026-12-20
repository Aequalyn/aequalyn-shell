// The two halves of a split plugin talking. Its display half runs in the shell and may only
// show things; its worker ("worker": "Worker.qml" in plugin.json) runs behind the wall and
// does the work. Both use this, with the same pluginId:
//
//   the worker:   KitChannel { id: ch; pluginId: "weather"; onCommand: (name, args) => ... }
//                 ch.publish({ temperature: 21, city: "Cluj" })
//   the display:  KitChannel { id: ch; pluginId: "weather" }
//                 Text { text: ch.state.temperature }      ch.send("refresh", {})
//
// Which side it is comes from where it runs (the wall sets AEQUALYN_PLUGIN_WALLED). The
// files are in the plugin's own folder, ~/.local/state/aequalyn/<id>/channel/, the one
// place its worker may write: state.json and seen.json (the worker's), commands.json (the display's).
// What the worker publishes is data the display shows, never code.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: ch
    property string pluginId: ""
    readonly property bool worker: Quickshell.env("AEQUALYN_PLUGIN_WALLED") === "1"
    // the worker's last published state, as the display sees it
    property var state: ({})
    // a plugin id, never a path
    readonly property bool valid: /^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/.test(ch.pluginId)
    readonly property bool ready: ch.valid && dirMade
    // a command from the display, delivered to the worker
    signal command(string name, var args)

    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
                                  + "/aequalyn/" + pluginId + "/channel"
    property bool dirMade: false
    property real lastSeq: -1          // the worker: the newest command it has handled
    property var sent: []              // the display: its newest commands, kept for the worker

    function publish(obj) {
        if (!ch.worker || !ch.ready) return
        stateFile.setText(JSON.stringify({ at: Date.now(), state: obj === undefined ? {} : obj }) + "\n")
    }
    function send(name, args) {
        if (ch.worker || !ch.ready) return
        // seq grows across restarts (time-based), so a worker never mistakes a new command for one it ran
        const seq = Date.now() * 1000 + (ch.sent.length % 1000)
        ch.sent = ch.sent.concat([{ seq: seq, name: String(name), args: args === undefined ? {} : args }]).slice(-32)
        commandsFile.setText(JSON.stringify({ commands: ch.sent }) + "\n")
        // someone used the plugin: stamped where its worker's wall cannot reach (KitCompositor reads it)
        actedFile.setText(String(Date.now()) + "\n")
    }

    readonly property string runDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/run/user/" + Quickshell.env("UID")) + "/aequalyn"
    FileView {
        id: actedFile
        path: ch.ready && !ch.worker ? ch.runDir + "/acted/" + ch.pluginId : ""
        atomicWrites: true
        printErrors: false
    }
    Process {
        id: mkdir
        command: ch.worker ? ["mkdir", "-p", ch.dir] : ["mkdir", "-p", ch.dir, ch.runDir + "/acted"]
        onExited: ch.dirMade = true
    }
    Component.onCompleted: if (ch.valid) mkdir.running = true

    FileView {
        id: stateFile
        path: ch.ready ? ch.dir + "/state.json" : ""
        atomicWrites: true
        printErrors: false
        watchChanges: !ch.worker
        onFileChanged: reload()
        onLoaded: {
            if (ch.worker) return
            try {
                const d = JSON.parse(text())
                ch.state = d && typeof d.state === "object" && d.state !== null ? d.state : {}
            } catch (e) {}
        }
    }
    FileView {
        id: commandsFile
        path: ch.ready ? ch.dir + "/commands.json" : ""
        atomicWrites: true
        printErrors: false
        watchChanges: ch.worker
        onFileChanged: reload()
        onLoaded: {
            let list = []
            try {
                const d = JSON.parse(text())
                list = Array.isArray(d.commands) ? d.commands : []
            } catch (e) {}
            if (!ch.worker) {
                ch.sent = list.slice(-32)
                return
            }
            if (ch.lastSeq < 0) return          // its last handled command is not read yet
            ch.deliver(list)
        }
    }
    // the worker: commands are delivered once, in order. The newest one handled is kept
    // in seen.json, so a worker that restarts neither runs one twice nor loses one sent
    // while it was starting; a first start takes the last ten seconds' commands.
    function deliver(list) {
        let handled = false
        for (const c of list) {
            const seq = Number(c.seq) || 0
            if (seq <= ch.lastSeq) continue
            ch.lastSeq = seq
            handled = true
            ch.command(String(c.name || ""), c.args === undefined ? {} : c.args)
        }
        if (handled) seenFile.setText(JSON.stringify({ seq: ch.lastSeq }) + "\n")
    }
    FileView {
        id: seenFile
        path: ch.ready && ch.worker ? ch.dir + "/seen.json" : ""
        atomicWrites: true
        printErrors: false
        onLoaded: {
            if (ch.lastSeq >= 0) return
            let seq = -1
            try { seq = Number(JSON.parse(text()).seq) } catch (e) {}
            ch.lastSeq = seq >= 0 ? seq : (Date.now() - 10000) * 1000
            commandsFile.reload()
        }
        onLoadFailed: {
            if (ch.lastSeq >= 0) return
            ch.lastSeq = (Date.now() - 10000) * 1000
            commandsFile.reload()
        }
    }
}
