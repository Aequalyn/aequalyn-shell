// Firewall: what may come in from the network. Off by default on older installs, on by
// default on new ones; the change itself goes through the approval window
// (aequalyn-firewall apply -> the watchdog's gate -> aequalyn-firewall gate-apply).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Firewall"
    sub: page.status === null ? "Reading the firewall…"
        : page.status.foreign ? "nftables is set up on this computer by hand: Aequalyn leaves it as it is."
        : page.status.on ? "On: connections from outside are blocked, but for what you let in below."
        : "Off: any program can be reached from the network it is on."

    property var status: null              // aequalyn-firewall status
    property string result: ""
    property bool failed: false
    readonly property var choice: (AequalynSettings.rawSettings || {}).firewall || ({})
    readonly property bool busy: applyProc.running || saveProc.running

    function refresh() { if (!statusProc.running) statusProc.running = true }
    Component.onCompleted: refresh()

    // what the switches say, saved to settings.json, then put in place through the gate
    function change(patch) {
        // nothing chosen here yet (the installer turned it on): start from how it is
        const next = Object.assign({ on: page.status !== null && page.status.on, allow: {}, ports: [] }, page.choice, patch)
        page.result = ""
        page.failed = false
        saveProc.command = ["aequalyn-settings", "set", ".firewall", JSON.stringify(next)]
        saveProc.running = true
    }
    function allowApp(key, on) {
        const allow = Object.assign({}, page.choice.allow || {})
        allow[key] = on
        page.change({ allow: allow })
    }

    Process {
        id: statusProc
        command: ["aequalyn-firewall", "status"]
        stdout: StdioCollector {
            onStreamFinished: { try { page.status = JSON.parse(text) } catch (e) { page.status = null } }
        }
    }
    Process {
        id: saveProc
        onExited: (code) => {
            if (code !== 0) { page.failed = true; page.result = Tr.maybe("The choice could not be saved."); return }
            applyProc.running = true
        }
    }
    Process {
        id: applyProc
        command: ["aequalyn-firewall", "apply"]
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null
                try { d = JSON.parse(text.trim().split("\n").pop()) } catch (e) {}
                page.failed = !(d && d.ok)
                page.result = d && d.ok ? (d.on ? Tr.maybe("The firewall is on.") : Tr.maybe("The firewall is off."))
                                        : ((d && d.error) || Tr.maybe("The firewall could not be changed."))
                page.refresh()
            }
        }
    }

    CcSection {
        title: "Incoming connections"
        hint: "Outgoing connections are never blocked. Replies to what this computer started always come back."
        CcToggle {
            title: "Block connections from outside"
            sub: "Asks for your password. Virtual machines, containers and Waydroid keep working."
            checked: page.status !== null && page.status.on
            enabled: page.status !== null && !page.status.foreign && !page.busy
            onToggled: v => page.change({ on: v })
        }
    }

    CcSection {
        title: "Let in, from your own network only"
        hint: "Only from private addresses (your home or office network), never from the internet. Apps that are not installed are not shown."
        visible: page.status !== null && !page.status.foreign
        Repeater {
            model: page.status ? page.status.services.filter(s => s.installed) : []
            delegate: CcToggle {
                required property var modelData
                title: modelData.label
                checked: modelData.allowed
                enabled: !page.busy
                onToggled: v => page.allowApp(modelData.key, v)
            }
        }
    }

    CcNote {
        visible: page.result !== ""
        text: page.result
        color: page.failed ? Cc.theme.accentRed : Cc.theme.textMuted
    }
}
