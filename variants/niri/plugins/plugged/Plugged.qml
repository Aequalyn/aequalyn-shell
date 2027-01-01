// Something was plugged in: a card with what can be done with it. Open it, bring over the photos
// that were not brought before, or eject it safely. Nothing is mounted until you ask, and
// nothing on it is ever changed (aequalyn-plugged).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/kit"
import "root:/settings"
import "root:/style"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    property var list: []            // what is plugged in: { id, name, kind, size, locked }
    property var hidden: ({})        // ids whose card was put away
    property var state: ({})         // id -> { busy, text, bad, gone }
    readonly property var cards: root.list.filter(d => !root.hidden[d.id]).slice(0, 4)
    readonly property var icons: ({ usb: "\u{F129E}", drive: "\u{F02CA}", card: "\u{F0479}", camera: "\u{F0100}", phone: "\u{F011C}", disc: "\u{F05EE}" })
    readonly property var names: ({ usb: "USB stick", drive: "Drive", card: "Memory card", camera: "Camera", phone: "Phone", disc: "Disc" })
    function put(id, s) { root.state = Object.assign({}, root.state, { [id]: Object.assign({}, root.state[id], s) }) }
    function hide(id) { root.hidden = Object.assign({}, root.hidden, { [id]: true }) }
    function size(n) {
        if (!(n > 0)) return ""
        const u = ["B", "KB", "MB", "GB", "TB"]; let i = 0
        while (n >= 1000 && i < 4) { n /= 1000; i++ }
        return (n < 10 && i > 2 ? n.toFixed(1) : Math.round(n)) + " " + u[i]
    }

    Process {
        id: watch
        running: true
        command: ["aequalyn-plugged", "watch"]
        stdout: SplitParser { onRead: line => { try { root.heard(JSON.parse(line)) } catch (e) {} } }
        // gone wrong: again, ever later, and not for ever
        onExited: if (again.tries < 5) again.start()
    }
    Timer { id: again; property int tries: 0; interval: 5000 * Math.pow(3, tries); onTriggered: { tries++; watch.running = true } }
    function heard(d) {
        if (d.event === "in") {
            const h = Object.assign({}, root.hidden), s = Object.assign({}, root.state)
            delete h[d.id]; delete s[d.id]
            root.hidden = h; root.state = s
            root.list = [d].concat(root.list.filter(x => x.id !== d.id))
        } else if (d.event === "out") root.list = root.list.filter(x => x.id !== d.id || (root.state[d.id] || {}).gone)
    }

    // ---- what its buttons do, one process each, so two devices never wait for each other
    Component {
        id: job
        Process {
            id: p
            property string dev: ""
            property string what: ""
            property string last: ""
            property string heard: ""
            stdout: SplitParser { onRead: line => {
                p.last = line
                if (p.what !== "import") return
                try { const d = JSON.parse(line); if (d.total > 0) root.put(p.dev, { text: Tr.t("Bringing photos: %1 of %2", [Math.min(d.total, d.done + 1), d.total]) }) } catch (e) {}
            } }
            stderr: StdioCollector { onStreamFinished: p.heard = text.trim().replace(/^aequalyn-plugged: /, "") }
            onExited: code => { Qt.callLater(() => { root.came(p.dev, p.what, code, p.last, p.heard); p.destroy() }) }
        }
    }
    function start(dev, what) {
        if ((root.state[dev] || {}).busy) return
        root.put(dev, { busy: true, bad: false, text: Tr.t(what === "open" ? "Opening…" : what === "import" ? "Looking for photos…" : "Writing everything out…") })
        const p = job.createObject(root, { dev: dev, what: what, command: ["aequalyn-plugged", what, dev] })
        p.running = true
    }
    function came(dev, what, code, out, wrong) {
        if (code !== 0) { root.put(dev, { busy: false, bad: true, text: wrong || Tr.t("That didn't work.") }); return }
        if (what === "open") { root.put(dev, { busy: false, text: "" }); root.hide(dev); Quickshell.execDetached(["xdg-open", out.trim()]) }
        else if (what === "eject") { root.put(dev, { busy: false, gone: true, text: Tr.t("You can take it out now.") }); gone.dev = dev; gone.restart() }
        else {
            let d = {}
            try { d = JSON.parse(out) } catch (e) {}
            const n = d.copied || 0
            root.put(dev, { busy: false, bad: d.failed > 0, folder: n > 0 ? d.folder : "", text: d.failed > 0 ? Tr.t("%1 brought over, %2 could not be read.", [n, d.failed])
                : n > 0 ? Tr.t("%1 new, in Pictures › Imported.", [n]) : d.skipped > 0 ? Tr.t("Nothing new: they are all here already.") : Tr.t("There are no photos on it.") })
        }
    }
    Timer { id: gone; property string dev: ""; interval: 4000; onTriggered: { root.list = root.list.filter(x => x.id !== dev); root.put(dev, { gone: false }) } }

    // ---- the cards, in the corner over the dock
    LazyLoader {
        active: root.cards.length > 0
        PanelWindow {
            id: win
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "aequalyn_panel_plugged"
            anchors { bottom: true; right: true }
            margins { bottom: 22; right: 22 }
            implicitWidth: 372 + 2 * (reachOf.reach + reachOf.glow)
            implicitHeight: Math.max(1, cardsCol.implicitHeight)
            PanelBody { id: reachOf; visible: false; width: 372; height: 120; endCap: 24; look: AequalynSettings.panelStyle("quick"); theme: root.theme }
            Column {
                id: cardsCol
                width: parent.width
                spacing: 8
                Repeater {
                    model: root.cards
                    Item {
                        id: card
                        required property var modelData
                        readonly property var now: root.state[modelData.id] || {}
                        readonly property color text: root.theme ? root.theme.textPrimary : "white"
                        readonly property color muted: root.theme ? root.theme.textMuted : "#999"
                        readonly property color accent: root.theme ? root.theme.accentPrimary : "#7aa2f7"
                        width: cardsCol.width
                        height: col.implicitHeight + 32 + 2 * body.glow
                        // it goes by itself when nobody wants it; it stays while it is pointed at or at work
                        Timer { interval: 20000; running: !over.hovered && !card.now.busy; onTriggered: root.hide(card.modelData.id) }
                        HoverHandler { id: over }
                        PanelBody { id: body; anchors.fill: parent; endCap: 24; look: AequalynSettings.panelStyle("quick"); theme: root.theme }
                        component Key: Rectangle {
                            id: key
                            property string label: ""
                            property bool main: false
                            signal clicked()
                            Layout.fillWidth: true
                            implicitWidth: keyWord.implicitWidth + 20; implicitHeight: 34; radius: 9
                            opacity: card.now.busy ? 0.45 : 1
                            color: main ? card.accent : keyArea.containsMouse && root.theme ? root.theme.bgHover : root.theme ? root.theme.bgSurface : "#222"
                            Accessible.role: Accessible.Button; Accessible.name: label
                            Text { id: keyWord; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 8); horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: key.label; color: key.main && root.theme ? root.theme.bgBase : card.text; font.family: AequalynSettings.uiFont; font.pixelSize: 12 }
                            MouseArea { id: keyArea; anchors.fill: parent; hoverEnabled: true; enabled: !card.now.busy; cursorShape: Qt.PointingHandCursor; onClicked: key.clicked() }
                        }
                        ColumnLayout {
                            id: col
                            x: 16 + body.reach + body.glow; y: 16 + body.glow
                            width: parent.width - 2 * x
                            spacing: 12
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12
                                Text { text: root.icons[card.modelData.kind] || root.icons.usb; color: card.accent; font.family: AequalynSettings.monoFont; font.pixelSize: 26 }
                                Column {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: card.modelData.name; color: card.text; font.family: AequalynSettings.uiFont; font.pixelSize: 14; font.bold: true }
                                    Text {
                                        width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText
                                        text: card.now.text || [Tr.t(root.names[card.modelData.kind] || "USB stick"), root.size(card.modelData.size), card.modelData.locked ? Tr.t("locked with a password") : ""].filter(x => x !== "").join("  ·  ")
                                        color: card.now.bad && root.theme ? root.theme.accentRed : card.muted
                                        font.family: AequalynSettings.uiFont; font.pixelSize: 12
                                    }
                                }
                                Text {
                                    Layout.alignment: Qt.AlignTop
                                    text: "\u{F0156}"; color: shut.containsMouse ? card.text : card.muted; font.family: AequalynSettings.monoFont; font.pixelSize: 15
                                    MouseArea { id: shut; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.hide(card.modelData.id) }
                                }
                            }
                            RowLayout {
                                visible: !card.now.gone
                                Layout.fillWidth: true
                                spacing: 8
                                Key { label: Tr.t("Open"); main: true; onClicked: root.start(card.modelData.id, "open") }
                                Key { visible: !card.modelData.locked && card.modelData.kind !== "disc"; label: card.now.folder ? Tr.t("See them") : Tr.t("Import photos"); onClicked: card.now.folder ? Quickshell.execDetached(["xdg-open", card.now.folder]) : root.start(card.modelData.id, "import") }
                                Key { label: Tr.t("Eject"); onClicked: root.start(card.modelData.id, "eject") }
                            }
                        }
                    }
                }
            }
        }
    }
    IpcHandler {
        target: "plugged"
        // the cards of what is plugged in, again
        function show(): string { root.hidden = ({}); return String(root.list.length) }
    }
    Component.onCompleted: KitHost.register("plugged", root)
    Component.onDestruction: KitHost.unregister("plugged", root)
}
