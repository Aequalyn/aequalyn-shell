// Report a problem: say what happened, read the report that helps to find it (aequalyn-report
// gathers it, without personal details), and send both yourself. Nothing leaves this
// computer from here: the buttons copy it or save it, and open the page to send it from.
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Report a problem"
    sub: "Say what went wrong and send it to the people who make Aequalyn. Nothing leaves this computer until you send it."

    property var report: null              // aequalyn-report collect
    property string result: ""
    property bool failed: false
    readonly property bool ready: page.report !== null && !gatherProc.running && !sendProc.running

    function gather() { if (!gatherProc.running) gatherProc.running = true }
    function send(where) {
        if (!page.ready) return
        page.result = ""
        page.failed = false
        sendProc.where = where
        sendProc.command = ["aequalyn-report", "send", where, Cc.problem.trim()]
        sendProc.running = true
    }
    Component.onCompleted: gather()

    Process {
        id: gatherProc
        command: ["aequalyn-report", "collect"]
        stdout: StdioCollector {
            onStreamFinished: { try { page.report = JSON.parse(text) } catch (e) { page.report = null } }
        }
    }
    Process {
        id: sendProc
        property string where: ""
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null
                try { d = JSON.parse(text) } catch (e) {}
                page.failed = !(d && d.ok)
                page.result = page.failed ? Tr.maybe((d && d.error) || "It could not be done.")
                    : sendProc.where === "github" && d.copied ? Tr.t("The report is copied. Paste it into the form in your browser, read it once more, then send it.")
                    : sendProc.where === "copy" ? Tr.t("What you wrote and the report are copied.")
                    : sendProc.where === "file" ? Tr.t("Saved as %1", [d.file])
                    : Tr.t("Saved as %1. Attach that file in your browser.", [d.file])
            }
        }
    }

    CcSection {
        title: "What happened"
        hint: "What you did, what you expected, and what happened instead."
        CcText {
            text: Cc.problem
            placeholder: "Write it here"
            onEdited: Cc.problem = text
        }
    }

    CcSection {
        title: "The report"
        hint: "What helps to find the problem: versions, this computer's parts, crashes and warnings. Your name, files, networks and passwords are taken out."
        CcRow {
            title: gatherProc.running ? Tr.t("Gathering the report…")
                : page.report === null ? Tr.t("The report could not be gathered.")
                : page.report.crashes > 0 ? Tr.t("Crashes of the desktop in the last %1 days: %2", [page.report.days, page.report.crashes])
                : Tr.t("The desktop has not crashed in the last %1 days", [page.report.days])
            sub: page.report !== null ? "This is all of it: nothing else is sent." : ""
            busy: gatherProc.running
            action: "Gather it again"
            onActivated: page.gather()
        }
        CcText {
            visible: page.report !== null
            readOnly: true
            code: true
            lines: 14
            text: page.report ? page.report.text : ""
        }
    }

    CcSection {
        title: "Send it"
        CcRow {
            icon: "\u{F02A4}"
            title: "On GitHub"
            sub: "The best place: it is followed until it is solved. You need an account, and everyone can read it."
            enabled: page.ready
            action: "Open GitHub"
            primary: true
            onActivated: page.send("github")
        }
        CcRow {
            icon: "\u{F066F}"
            title: "On Discord"
            sub: "The report is saved in Downloads, to attach to your message."
            enabled: page.ready
            action: "Open Discord"
            onActivated: page.send("discord")
        }
        CcRow {
            icon: "\u{F0193}"
            title: "Keep it for later"
            sub: "As a file in Downloads, or copied to paste anywhere."
            enabled: page.ready
            action: "Save"
            action2: "Copy"
            onActivated: page.send("file")
            onActivated2: page.send("copy")
        }
        CcNote {
            visible: page.result !== ""
            text: page.result
            color: page.failed ? Cc.theme.accentRed : Cc.quiet
        }
    }
}
