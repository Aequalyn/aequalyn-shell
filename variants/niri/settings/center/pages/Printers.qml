// Printers: printing on or off, the printers you have and what waits at them, and adding one
// from the network, USB or by its address. plugins/printing/PrintService.qml does the work.
import QtQuick
import QtQuick.Layouts
import "root:/plugins/printing"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Printers"
    readonly property var best: PrintService.printers.find(p => p.default) || null
    sub: !PrintService.known ? ""
        : !PrintService.on ? "Printing is off."
        : best ? Tr.t("Apps print on %1.", [best.title])
        : "Add your printer, then print from any app."
    actions: [
        CcButton {
            visible: PrintService.on
            text: PrintService.looking ? "Looking for printers…" : "Look for printers"
            icon: "\u{F0450}"
            primary: PrintService.printers.length === 0
            enabled: !PrintService.looking
            onClicked: PrintService.find()
        }
    ]
    Component.onCompleted: PrintService.watched = true
    Component.onDestruction: PrintService.watched = false
    // with no printer yet, looking is what you came for
    readonly property bool fresh: PrintService.known && PrintService.on && PrintService.printers.length === 0
    onFreshChanged: if (fresh && !PrintService.looked) PrintService.find()

    property string removing: ""        // asked once more before it goes
    readonly property var names: ({
        PageSize: "Paper", Duplex: "Both sides", ColorModel: "Colours", cupsPrintQuality: "Quality",
        None: "One side", DuplexNoTumble: "Both sides", DuplexTumble: "Both sides, flipped up",
        Gray: "Black and white", RGB: "Colour", CMYK: "Colour", DeviceGray: "Black and white", DeviceRGB: "Colour",
        FastGray: "Fast grey", Draft: "Draft", Normal: "Normal", High: "Best",
        Letter: "US Letter", Legal: "US Legal", EnvDL: "DL envelope", EnvC5: "C5 envelope", Env10: "US envelope"
    })
    function describe(p) {
        const all = [Tr.t(p.state === "paused" ? "Paused" : p.state === "printing" ? "Printing…" : "Ready")]
        if (p.trouble !== "") all[0] = Tr.t(p.trouble)
        if (p.default) all.push(Tr.t("Used by default"))
        if (p.location !== "") all.push(p.location)
        if (p.model !== "" && p.model !== "Printer" && p.model !== p.title) all.push(p.model)
        return all.join("  ·  ")
    }

    CcToggle {
        title: "Printing"
        sub: PrintService.doing === "setup" ? "Getting it ready. The first time this can take a few minutes."
            : PrintService.known && !PrintService.installed ? "Turning it on installs what printing needs."
            : "It starts by itself when you print something."
        enabled: PrintService.known && !PrintService.busy
        checked: PrintService.on
        onToggled: PrintService.setOn(!PrintService.on)
    }
    CcNote {
        visible: PrintService.message !== ""
        text: PrintService.message
        color: PrintService.failed ? Cc.theme.accentRed : Cc.theme.textSecondary
    }

    CcSection {
        visible: PrintService.on && PrintService.printers.length > 0
        title: "Your printers"
        hint: "Every app's print window has them too."
        Repeater {
            model: PrintService.printers
            delegate: ColumnLayout {
                id: one
                required property var modelData
                readonly property string name: modelData.name
                readonly property bool asked: page.removing === name
                Layout.fillWidth: true
                spacing: 14
                CcRow {
                    icon: "\u{F042A}"
                    translated: false
                    highlight: one.modelData.default
                    title: one.modelData.title
                    sub: page.describe(one.modelData)
                    busy: PrintService.busy
                    action: Tr.t("Print a test page")
                    action2: Tr.t(one.asked ? "Really remove it?" : "Remove")
                    danger2: true
                    onActivated: PrintService.test(one.name)
                    onActivated2: {
                        if (!one.asked) { page.removing = one.name; return }
                        page.removing = ""
                        PrintService.remove(one.name)
                    }
                }
                CcMore {
                    title: "Paper, sides and colours"
                    onOpenChanged: if (open) PrintService.load(one.name)
                    Repeater {
                        model: PrintService.options[one.name] || []
                        delegate: ColumnLayout {
                            id: opt
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 8
                            Text {
                                text: Tr.t(page.names[opt.modelData.key])
                                color: Cc.theme.textPrimary
                                font.family: Cc.sans
                                font.pixelSize: Cc.nameSize
                                font.weight: Font.DemiBold
                            }
                            CcChoice {
                                current: opt.modelData.now
                                enabled: !PrintService.busy
                                options: opt.modelData.values.map(v => ({ key: v, label: Tr.t(page.names[v] || v) }))
                                onChosen: key => PrintService.choose(one.name, opt.modelData.key, key)
                            }
                        }
                    }
                    Text {
                        visible: one.modelData.ink.length > 0
                        text: Tr.t("Ink or toner") + ":  " + one.modelData.ink.map(i => i.name + " " + i.level + "%").join("  ·  ")
                        color: Cc.quiet
                        font.family: Cc.sans
                        font.pixelSize: Cc.hintSize
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        CcButton {
                            visible: !one.modelData.default
                            text: "Use by default"
                            enabled: !PrintService.busy
                            onClicked: PrintService.makeDefault(one.name)
                        }
                        CcButton {
                            text: one.modelData.state === "paused" ? "Go on printing" : "Pause it"
                            enabled: !PrintService.busy
                            onClicked: PrintService.pause(one.name, one.modelData.state !== "paused")
                        }
                        Item { Layout.fillWidth: true }
                    }
                }
            }
        }
    }

    CcSection {
        visible: PrintService.on && PrintService.jobs.length > 0
        title: "Waiting to be printed"
        Repeater {
            model: PrintService.jobs
            delegate: CcRow {
                required property var modelData
                readonly property var at: PrintService.printers.find(p => p.name === modelData.printer)
                icon: "\u{F0219}"
                translated: false
                title: modelData.name || Tr.t("A document")
                sub: Tr.t(modelData.state === "printing" ? "Printing…" : modelData.state === "waiting" ? "Waiting" : "Stopped")
                    + "  ·  " + (at ? at.title : modelData.printer)
                busy: PrintService.busy
                action: Tr.t("Cancel")
                onActivated: PrintService.cancel(modelData.id)
            }
        }
    }

    CcSection {
        visible: PrintService.on && !!PrintService.asking
        title: PrintService.asking ? Tr.t("%1 needs a driver", [PrintService.asking.title]) : ""
        hint: "It is an older printer. Install one of these, then try again."
        Repeater {
            model: PrintService.asking ? PrintService.asking.packages : []
            delegate: CcRow {
                required property var modelData
                icon: "\u{F03D7}"
                translated: false
                title: modelData.name
                sub: modelData.source === "aur" ? "AUR" : "Arch"
                action: Tr.t("Install")
                onActivated: Cc.ipc(["store", "package", modelData.source, modelData.name], true)
            }
        }
        CcNote {
            visible: !!PrintService.asking && PrintService.asking.drivers.length > 0
            text: "Or try a general one, which many printers understand:"
        }
        Repeater {
            model: PrintService.asking ? PrintService.asking.drivers : []
            delegate: CcRow {
                required property var modelData
                icon: "\u{F042A}"
                translated: false
                title: modelData.title
                busy: PrintService.busy
                action: Tr.t("Use this one")
                onActivated: PrintService.add(PrintService.asking, modelData.driver)
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            CcButton { text: "Try again"; primary: true; enabled: !PrintService.busy; onClicked: PrintService.add(PrintService.asking) }
            CcButton { text: "Cancel"; onClicked: PrintService.asking = null }
            Item { Layout.fillWidth: true }
        }
    }

    CcSection {
        visible: PrintService.on && (PrintService.looked || PrintService.looking)
        title: "Printers around you"
        hint: "On your network and on USB."
        CcNote {
            visible: PrintService.found.length === 0
            text: PrintService.looking ? "Looking for printers…"
                : "No new printer answered. Check that it is on and on the same network as this computer, or on its USB cable."
        }
        CcNote {
            visible: PrintService.blocked
            text: "The firewall keeps printers on the network from being found. Let “Printers and screens on your network” in on the Firewall page."
        }
        CcButton { visible: PrintService.blocked; text: "Open Firewall"; onClicked: Cc.go("firewall") }
        Repeater {
            model: PrintService.found
            delegate: CcRow {
                required property var modelData
                icon: modelData.usb ? "\u{F0553}" : "\u{F042A}"
                translated: false
                title: modelData.title
                sub: [Tr.t(modelData.usb ? "On this computer" : "On the network"), modelData.location,
                      modelData.make !== modelData.title ? modelData.make : ""].filter(s => s !== "").join("  ·  ")
                busy: PrintService.busy
                primary: true
                action: Tr.t(PrintService.doing === modelData.uri ? "Adding…" : "Add")
                onActivated: PrintService.add(modelData)
            }
        }
    }

    CcSection {
        visible: PrintService.on
        title: "Add by address"
        hint: "For one that is not found: its number on the network, often on the printer's own screen."
        CcField {
            id: where
            Layout.fillWidth: true
            placeholder: "192.168.1.20"
            onAccepted: page.byAddress()
        }
        CcField {
            id: called
            Layout.fillWidth: true
            placeholder: "Its name (optional)"
            onAccepted: page.byAddress()
        }
        RowLayout {
            Layout.fillWidth: true
            CcButton {
                text: "Add"
                enabled: where.text.trim() !== "" && !PrintService.busy
                onClicked: page.byAddress()
            }
            Item { Layout.fillWidth: true }
        }
    }
    function byAddress() {
        if (where.text.trim() !== "") PrintService.add({ uri: where.text.trim(), title: called.text.trim() })
    }
}
