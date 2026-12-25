// Updates: whether GitHub has a newer Aequalyn, and the update itself.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import "root:/settings"
import "root:/plugins/store"
import "root:/plugins/firmware"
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
    Component.onDestruction: { if (page.showing) LiveRuns.inPage--; FirmwareService.watched = false }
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
    // ---- firmware: looked for only when asked, one device at a time
    readonly property bool seen: page.visible && page.Window.window !== null && page.Window.window.visible
    Binding { target: FirmwareService; property: "watched"; value: page.seen }
    property string asking: ""              // the device whose update waits for your yes
    readonly property var last: FirmwareService.last
    readonly property var offers: FirmwareService.devices.filter(d => d.update || d.restart || d.failed)
    readonly property var rest: FirmwareService.devices.filter(d => !d.update && !d.restart && !d.failed)
    function after(kind) {
        return kind === "off" ? Tr.t("Turn the computer off and on again to finish.")
            : kind === "restart" ? Tr.t("Restart the computer to finish. It can take a few minutes, with a black screen: leave it on and plugged in.") : ""
    }
    CcSection {
        visible: FirmwareService.known
        title: "Firmware"
        hint: "The software inside the computer and its devices, signed by their makers. It is looked for only when you ask, and never installed by itself."
        CcRow {
            visible: !FirmwareService.installed
            icon: "\u{F061A}"
            title: "Firmware updates"
            sub: "This adds fwupd, the program that knows how to install them."
            action: "Set up"
            busy: FirmwareService.setting
            onActivated: FirmwareService.setUp()
        }
        CcRow {
            visible: FirmwareService.installed && !FirmwareService.running
            icon: FirmwareService.checked && !page.offers.length ? "\u{F012C}" : "\u{F061A}"
            title: FirmwareService.checking ? "Looking for firmware…" : !FirmwareService.checked ? "Firmware updates"
                : page.offers.some(d => d.update) ? "There is newer firmware" : page.offers.length ? "Something waits for you" : "No newer firmware"
            sub: FirmwareService.checked ? (!page.rest.length ? "" : Tr.t("Nothing newer for %1", [page.rest.map(d => d.version ? d.name + " " + d.version : d.name).join("  ·  ")]))
                : "Sees what can be updated on this computer."
            action: "Check"
            busy: FirmwareService.checking
            onActivated: { page.asking = ""; FirmwareService.check() }
        }
        // the one being installed
        ColumnLayout {
            visible: FirmwareService.running
            Layout.fillWidth: true
            spacing: 10
            CcRow {
                icon: "\u{F061A}"
                highlight: true
                busy: true
                title: page.last ? Tr.t("Installing %1", [page.last.name + " " + page.last.version]) : "Firmware updates"
                sub: "Leave the computer on, plugged in, and the device connected."
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 6
                radius: 3
                color: Cc.alpha(Cc.theme.textPrimary, 0.09)
                Rectangle {
                    width: parent.width * (page.last ? page.last.percent : 0) / 100
                    height: parent.height
                    radius: 3
                    color: Cc.theme.accentPrimary
                    Behavior on width { NumberAnimation { duration: 300 } }
                }
            }
            CcNote { visible: text !== ""; color: Cc.theme.textPrimary; text: page.last ? page.last.asks : "" }
        }
        // how the last one ended
        CcNote {
            readonly property bool shown: !FirmwareService.running && page.last !== null && page.last.done === true
            visible: shown
            color: shown && page.last.error ? Cc.theme.accentRed : Cc.quiet
            text: !shown ? "" : page.last.error ? Tr.t("%1 was not updated: %2", [page.last.name, Tr.maybe(page.last.error)])
                : (Tr.t("%1 has its new firmware.", [page.last.name]) + " " + page.after(page.last.restart)).trim()
        }
        CcNote { visible: text !== ""; color: Cc.theme.accentRed; text: FirmwareService.message }
        Repeater {
            model: FirmwareService.running ? [] : page.offers
            ColumnLayout {
                id: offer
                required property var modelData
                readonly property var up: modelData.update
                readonly property bool open: up !== null && page.asking === modelData.id
                Layout.fillWidth: true
                spacing: 12
                CcRow {
                    icon: "\u{F035B}"
                    highlight: offer.open
                    title: offer.modelData.name
                    sub: offer.up ? offer.modelData.version + " → " + offer.up.version
                            + (offer.up.urgent ? "  ·  " + Tr.t("important") : "")
                            + (offer.modelData.blocked ? "  ·  " + Tr.maybe(offer.modelData.blocked) : "")
                        : offer.modelData.restart ? page.after(offer.modelData.restart)
                        : Tr.t("The last update did not work: %1", [Tr.maybe(offer.modelData.failed)])
                    action: offer.up && !offer.open ? "See more" : ""
                    onActivated: page.asking = offer.modelData.id
                }
                CcNote { visible: offer.open && text !== ""; text: offer.up ? offer.up.text : ""; translated: false }
                CcNote {
                    visible: offer.open
                    color: Cc.theme.textPrimary
                    text: !offer.up ? "" : [
                        Tr.t("Save your work and plug in the charger. Do not turn the computer off or unplug the device while it installs: that can break it."),
                        offer.up.minutes > 1 ? Tr.t("It takes about %1 minutes.", [offer.up.minutes]) : "",
                        offer.up.usable ? "" : Tr.t("The device may stop working until it is done."),
                        offer.up.after === "off" ? Tr.t("It finishes when you turn the computer off and on again.")
                            : offer.up.after === "restart" ? Tr.t("It finishes when you restart the computer.") : ""
                    ].filter(x => x !== "").join(" ")
                }
                CcNote {
                    visible: offer.open && offer.up.keys
                    color: Cc.theme.accentRed
                    text: "A disk of this computer is encrypted (BitLocker, or one the computer unlocks by itself). It may ask for its recovery key after this update: have the key at hand first."
                }
                RowLayout {
                    visible: offer.open
                    spacing: 10
                    CcButton {
                        text: Tr.t("Install")
                        primary: true
                        enabled: !offer.modelData.blocked && !FirmwareService.starting
                        onClicked: { FirmwareService.install(offer.modelData.id, offer.up.version); page.asking = "" }
                    }
                    CcButton { text: Tr.t("Not now"); onClicked: page.asking = "" }
                }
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
