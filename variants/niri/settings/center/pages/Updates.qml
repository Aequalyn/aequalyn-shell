// Updates: whether GitHub has a newer Aequalyn, and the update itself.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import "root:/settings"
import "root:/plugins/store"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Updates"
    sub: "New Aequalyn arrives here as soon as it is published."
    readonly property var u: Cc.updates
    readonly property bool ready: u && u.state === "behind"
    Component.onCompleted: if (u) u.refresh()

    CcRow {
        icon: page.ready ? "\u{F06B0}" : page.u && page.u.state === "same" ? "\u{F012C}" : "\u{F0450}"
        highlight: page.ready
        title: page.u ? page.u.status : ""
        sub: page.u ? Tr.t("System %1  ·  shell %2", [page.u.systemCommit || "…", page.u.shellCommit || "…"])
            + (page.u.systemDate !== "" ? "  ·  " + Tr.t("from %1", [page.u.systemDate.slice(0, 10)]) : "") : ""
        busy: page.u && (page.u.state === "checking" || page.u.state === "running")
        action: page.ready ? "Update now" : "Check now"
        primary: page.ready
        action2: page.ready ? "Check again" : ""
        onActivated: page.ready ? page.u.update() : page.u.check()
        onActivated2: page.u.check()
    }
    CcButton {
        visible: !page.ready && !page.run
        text: "Update anyway"
        onClicked: page.u.update()
    }
    // the update's own terminal: what it prints, and the field its password goes in
    readonly property var run: page.u ? page.u.run : null
    readonly property bool showing: page.run !== null && page.visible && page.Window.window !== null && page.Window.window.visible
    onShowingChanged: LiveRuns.inPage += page.showing ? 1 : -1
    Component.onDestruction: if (page.showing) LiveRuns.inPage--
    CcSection {
        visible: page.run !== null
        title: "The update"
        hint: LiveRuns.stateText(page.run)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 340
            radius: 10
            color: Cc.theme.bgSurface
            LiveView {
                anchors.fill: parent
                anchors.margins: 10
                theme: Cc.theme
                run: page.run
            }
        }
    }
    CcSection {
        title: "Channel"
        hint: page.u && page.u.latest !== "" ? Tr.t("Stable gets the newest published version, now %1; edge gets every change as soon as it is pushed.", [page.u.latest])
            : "Stable gets the newest published version (until the first one, the same as edge); edge gets every change as soon as it is pushed."
        CcChoice {
            setting: "updateChannel"
            options: [{ key: "stable", label: "Stable" }, { key: "edge", label: "Edge (every change)" }]
        }
    }
    // a new channel compares with something else: check again
    Connections {
        target: AequalynSettings
        function onUpdateChannelChanged() { if (page.u) page.u.check(); }
    }
    CcSection {
        title: "Memory for installs"
        hint: "How much memory an install or a build from the Store may use. One that needs more is stopped, so it can't slow the whole desktop down. The update itself has no limit."
        CcChoice {
            setting: "taskMemory"
            options: [{ key: "low", label: "A quarter" }, { key: "auto", label: "Half (recommended)" },
                { key: "high", label: "Three quarters" }, { key: "none", label: "No limit" }]
        }
    }
    CcNote {
        text: "Updating asks for your password here, gets the newest Aequalyn and its shell, puts your settings back in place and restarts the shell. Your settings, themes and wallpapers stay as they are."
    }
}
