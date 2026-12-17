pragma Singleton

// The VPNs this account has, for the VPN page and the network's quick panel. Everything is
// done by tools/vpn/aequalyn-vpn, through NetworkManager; passwords go to it on stdin.
import Quickshell
import Quickshell.Io
import QtQuick
import "root:/i18n"

Singleton {
    id: root
    property var vpns: []
    property bool openvpnReady: false
    property bool known: false              // asked at least once
    readonly property var active: root.vpns.filter(v => v.state === "on")
    readonly property bool on: root.active.length > 0
    readonly property string names: root.active.map(v => v.name).join(", ")
    property string message: ""
    property bool failed: false
    property string busyUuid: ""
    readonly property bool busy: act.running
    // a file that was chosen and not added yet: { file, kind, name, login, need, ignored }
    property var chosen: null
    // the VPN page is open: changes made elsewhere are followed also when there is no VPN yet
    property bool watched: false

    readonly property string tool: 'p="$HOME/.config/quickshell/tools/vpn/aequalyn-vpn"; [ -f "$p" ] || p=$(command -v aequalyn-vpn); '
    function refresh() { if (list.running) list.again = true; else list.running = true }
    Component.onCompleted: root.refresh()

    Process {
        id: list
        property bool again: false
        command: ["sh", "-c", root.tool + 'exec python3 "$p" status']
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    if (d.ok) { root.vpns = d.vpns; root.openvpnReady = d.openvpn === true; root.known = true }
                } catch (e) {}
            }
        }
        onExited: if (again) { again = false; Qt.callLater(root.refresh) }
    }
    // NetworkManager tells when something changes; nothing is asked on a timer
    Process {
        running: root.vpns.length > 0 || root.watched
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: settle.restart() }
    }
    Timer { id: settle; interval: 400; onTriggered: root.refresh() }

    function say(text, bad) { root.message = text; root.failed = bad === true }
    function run(args, input, done) {
        if (act.running) return false
        root.say("", false)
        act.input = input || ""
        act.done = done || null
        act.command = ["sh", "-c", root.tool + 'exec python3 "$p" "$@"', "sh"].concat(args)
        act.running = true
        return true
    }
    Process {
        id: act
        property string input: ""
        property var done: null
        stdinEnabled: true
        onStarted: { if (input !== "") write(input); input = ""; stdinEnabled = false }
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null
                try { d = JSON.parse(text) } catch (e) {}
                d = d || { ok: false, error: "it did not work" }
                if (!d.ok && !d.need) root.say(Tr.t("That did not work: %1", [Tr.maybe(d.error || "")]), true)
                if (act.done) act.done(d)
            }
        }
        onExited: { stdinEnabled = true; root.busyUuid = ""; root.refresh() }
    }

    function toggle(v) {
        if (!v || root.busy) return
        root.busyUuid = v.uuid
        root.run([v.state === "off" ? "up" : "down", v.uuid])
    }
    function setAuto(v, on) { root.run(["auto", v.uuid, on ? "on" : "off"]) }
    function remove(v) { root.run(["remove", v.uuid]) }

    function check(path) {
        root.run(["check", path], "", d => { root.chosen = d.ok ? Object.assign({ file: path }, d) : null })
    }
    function add(name, username, password) {
        if (!root.chosen) return
        root.run(["add"], JSON.stringify({ file: root.chosen.file, name: name, username: username, password: password }), d => {
            if (d.need) { root.chosen = Object.assign({}, root.chosen, { need: d.need }); return }
            if (!d.ok) return
            root.chosen = null
            root.say(Tr.t("%1 was added. Turn it on when you want it.", [d.name]), false)
        })
    }
    // a file window opens under the Control Center, so that closes meanwhile and comes back
    // whether or not a file was chosen
    function choose() { if (!picker.running) { root.say("", false); picker.running = true } }
    Process {
        id: picker
        command: ["sh", "-c", 'zenity --file-selection --title="$1" --file-filter="VPN | *.conf *.ovpn" --file-filter="* | *" 2>/dev/null '
            + '|| { command -v zenity >/dev/null || kdialog --getopenfilename "$HOME" "*.conf *.ovpn" 2>/dev/null; }', "sh", Tr.t("Choose your VPN's file")]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim()
                if (f !== "") root.check(f)
                Quickshell.execDetached(["qs", "ipc", "call", "aequalyn", "page", "vpn"])
            }
        }
    }
}
