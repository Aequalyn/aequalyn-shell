// Updates: whether GitHub has a newer Aequalyn, the system packages, and the update itself.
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
    Component.onCompleted: { if (u) u.refresh(); if (u) u.openedPage() }

    function setSource(key, on) {
        AequalynSettings.apply("updateSources", AequalynSettings.updateSourceKeys
            .filter(k => k === key ? on : page.u.sources.indexOf(k) >= 0))
    }
    // what a source's row says under its name
    function subOf(key) {
        if (!u || !u.capsKnown) return u && u.pkgState === "failed" ? "Couldn't check packages" : "Checking…"
        if (!u.installed(key)) return key === "appimage" ? "None in your Applications folder" : "Not installed"
        if (u.running(key)) return "Updating…"
        if (u.sources.indexOf(key) < 0) return "Left out"
        if (u.pkgState === "checking" || !u.pkg[key]) return "Checking…"
        const said = []
        if (u.countOf(key) > 0) said.push(u.counted(u.countOf(key)))
        if (u.errorOf(key) !== "") said.push(Tr.t("Couldn't check: %1", [Tr.maybe(u.errorOf(key))]))
        const silent = Number(u.pkg[key].unchecked) || 0
        if (silent > 0) said.push(Tr.t("%1 can't be checked", [silent]))
        return said.length ? said.join("  ·  ") : "Up to date"
    }
    property string listed: ""              // the source whose updates are listed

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
    readonly property var pkgRun: page.u ? page.u.pkgRun : null
    readonly property bool showing: (page.run !== null || page.pkgRun !== null) && page.visible && page.Window.window !== null && page.Window.window.visible
    onShowingChanged: LiveRuns.inPage += page.showing ? 1 : -1
    Component.onDestruction: { if (page.showing) LiveRuns.inPage--; FirmwareService.watched = false }
    CcSection {
        visible: page.run !== null
        title: "The update"
        hint: LiveRuns.stateText(page.run)
        Terminal { run: page.run }
    }
    // ---- the version that works is always kept
    CcSection {
        id: safety
        readonly property var s: page.u ? page.u.safe : ({})
        visible: s.kept !== undefined && s.kept !== ""
        title: "If an update goes wrong"
        hint: "Before every update, the version that works is kept. An update that stops half way, or that the desktop doesn't come up on, goes back to it by itself."
        property bool sure: false
        CcNote {
            visible: safety.s.phase === "back" && safety.s.why !== "" && safety.s.why !== "you went back"
            color: Cc.theme.textPrimary
            text: Tr.t("The last update didn't work on this computer, so it was taken back on %1.", [Tr.date(safety.s.returned * 1000, "d MMMM, HH:mm")])
        }
        CcRow {
            icon: "\u{F0565}"
            title: Tr.t("Aequalyn %1 is kept", [safety.s.kept || ""])
            sub: safety.sure ? "Your settings and files stay as they are. The next update brings the newer one again."
                : Tr.t("From %1", [Tr.date((safety.s.at || 0) * 1000, "d MMMM, HH:mm")])
            action: !safety.s.can || page.run && page.run.phase !== "done" ? "" : safety.sure ? "Yes, go back" : "Go back to it"
            action2: safety.sure ? "Cancel" : ""
            onActivated: { if (safety.sure) page.u.goBack(); safety.sure = !safety.sure }
            onActivated2: safety.sure = false
        }
    }
    component Terminal: Rectangle {
        id: terminal
        property var run: null
        Layout.fillWidth: true
        implicitHeight: 340
        radius: 10
        color: Cc.theme.bgSurface
        LiveView {
            anchors.fill: parent
            anchors.margins: 10
            theme: Cc.theme
            run: terminal.run
        }
    }

    // ---- system packages: Arch + AUR, Flatpak, Snap and AppImages
    CcSection {
        visible: page.pkgRun !== null
        title: page.pkgRun ? page.pkgRun.title : ""
        hint: LiveRuns.stateText(page.pkgRun)
        Terminal { run: page.pkgRun }
    }
    CcSection {
        title: "Packages"
        hint: "The system and its apps, from Arch and the AUR, Flatpak, Snap and AppImages. One you turn off is not checked and not updated."
        CcRow {
            readonly property bool some: page.u && page.u.pkgTotal > 0 && page.u.pkgState !== "checking"
            icon: some ? "\u{F06B0}" : page.u && page.u.pkgState === "done" && !page.u.pkgFailed && page.u.chosen.length > 0 ? "\u{F012C}" : "\u{F0450}"
            highlight: some
            title: page.u ? page.u.pkgStatus : ""
            sub: page.u && page.u.checkedAt > 0 ? Tr.t("Checked %1", [Tr.date(page.u.checkedAt, "ddd HH:mm")]) : ""
            busy: page.u && (page.u.pkgState === "checking" || page.u.pkgAvailable.some(k => page.u.running(k)))
            action: some ? "Update all" : "Check now"
            primary: some
            action2: some ? "Check again" : ""
            onActivated: some ? page.u.updateSelected() : page.u.checkPackages()
            onActivated2: page.u.checkPackages()
        }
        CcNote {
            visible: page.u && page.u.caps.restart === true
            color: Cc.theme.textPrimary
            text: "The kernel was updated: restart the computer to finish."
        }
        // one source each: what waits, its own update, and whether it is looked at
        Repeater {
            model: [{ key: "arch", icon: "\u{F08C7}" }, { key: "flatpak", icon: "\u{F03D3}" },
                { key: "snap", icon: "\u{F03D6}" }, { key: "appimage", icon: "\u{F0614}" }]
            ColumnLayout {
                id: source
                required property var modelData
                readonly property string key: modelData.key
                readonly property bool here: page.u && page.u.installed(key)
                readonly property bool some: here && page.u.pkgAvailable.indexOf(key) >= 0
                readonly property bool open: some && page.listed === key
                readonly property var items: page.u && page.u.pkg[key] ? page.u.pkg[key].items || [] : []
                Layout.fillWidth: true
                spacing: 12
                CcRow {
                    icon: source.modelData.icon
                    title: page.u ? page.u.labelOf(source.key) : ""
                    sub: page.subOf(source.key)
                    enabled: source.here || !page.u || !page.u.capsKnown
                    busy: source.here && page.u.running(source.key)
                    action: source.some ? "Update" : ""
                    action2: source.some ? (source.open ? "See less" : "See more") : ""
                    onActivated: page.u.updatePackage(source.key)
                    onActivated2: page.listed = source.open ? "" : source.key
                    CcSwitch {
                        visible: source.here
                        checked: page.u && page.u.sources.indexOf(source.key) >= 0
                        onToggled: v => page.setSource(source.key, v)
                        Accessible.name: page.u ? page.u.labelOf(source.key) : ""
                    }
                }
                // by name and version
                CcNote {
                    visible: source.open
                    translated: false
                    text: source.items.slice(0, 60).map(s => s.replace(" -> ", " → ")).join("\n")
                        + (source.items.length > 60 ? "\n" + Tr.t("and %1 more", [source.items.length - 60]) : "")
                }
            }
        }
    }
    // ---- a look in the background, and how often
    CcSection {
        title: "Notifications"
        hint: "Looks for updates in the background and tells you when there are some. Nothing is installed by itself."
        CcToggle {
            setting: "updateNotify"
            title: "Notify about updates"
        }
        CcChoice {
            visible: AequalynSettings.updateNotify
            setting: "updateCheckMinutes"
            options: [
                { key: 15, label: "15 min" }, { key: 30, label: "30 min" },
                { key: 60, label: "1 hr" }, { key: 120, label: "2 hrs" },
                { key: 240, label: "4 hrs" }, { key: 360, label: "6 hrs" },
                { key: 720, label: "12 hrs" }, { key: 1440, label: "24 hrs" }
            ]
        }
    }
    Connections {
        target: AequalynSettings
        function onUpdateChannelChanged() { if (page.u) page.u.check() }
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
