// What's new: after an update that brought something worth a look, one card with it, each thing
// with a button that shows it or turns it on. Once for each version, and never on a new computer.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/kit"
import "root:/settings"
import "root:/style"
import "root:/i18n"
import "News.js" as News

Scope {
    id: root
    property var theme: null
    property var items: []
    property string version: ""
    // `seen`: the version whose news were shown. None kept: this plugin is new here itself, so it
    // begins with the version it came in
    KitStore { id: store; pluginId: "whatsNew"; defaults: ({ seen: "" }); onLoadedChanged: root.look() }
    FileView {
        path: Quickshell.env("HOME") + "/.local/share/aequalyn/VERSION"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { root.version = text().trim(); root.look() }
    }
    // a computer whose welcome wasn't closed yet is a new one: everything is new there
    property bool fresh: true
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/aequalyn/welcome"
        printErrors: false
        onLoaded: root.fresh = false
    }
    function look() { if (store.loaded && root.version !== "") soon.restart() }
    // not the moment you log in
    Timer { id: soon; interval: 9000; onTriggered: {
        const seen = String(store.get("seen")), now = root.version
        if (seen === now) return
        const l = root.fresh ? [] : News.since(seen || "0.2.5.0", now)
        if (l.length) root.items = l
        else store.set("seen", now)
    } }
    function close() { root.items = []; if (root.version !== "") store.set("seen", root.version) }
    function on(id) { return AequalynSettings.enabledPlugins.indexOf(id) >= 0 }
    function use(it) {
        if (it.plugin && !root.on(it.plugin)) { AequalynSettings.togglePlugin(it.plugin, true); return }
        if (!it.call) return
        root.close()
        Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call"].concat(it.call))
    }

    LazyLoader {
        active: root.items.length > 0
        PanelWindow {
            id: win
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "aequalyn_panel_news"
            implicitWidth: 560 + 2 * (body.reach + body.glow)
            implicitHeight: col.implicitHeight + 44 + 2 * body.glow
            readonly property color text: root.theme ? root.theme.textPrimary : "white"
            readonly property color muted: root.theme ? root.theme.textMuted : "#999"
            readonly property color accent: root.theme ? root.theme.accentPrimary : "#7aa2f7"
            PanelBody { id: body; anchors.fill: parent; look: AequalynSettings.panelStyle("quick"); theme: root.theme }
            component Key: Rectangle {
                id: key
                property string label: ""
                property bool main: false
                signal clicked()
                implicitWidth: word.implicitWidth + 26; implicitHeight: 32; radius: 9
                color: main ? win.accent : area.containsMouse && root.theme ? root.theme.bgHover : root.theme ? root.theme.bgSurface : "#222"
                Accessible.role: Accessible.Button; Accessible.name: label
                Text { id: word; anchors.centerIn: parent; text: key.label; color: key.main && root.theme ? root.theme.bgBase : win.text; font.family: AequalynSettings.uiFont; font.pixelSize: 12 }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: key.clicked() }
            }
            ColumnLayout {
                id: col
                x: 22 + body.reach + body.glow; y: 22 + body.glow
                width: 516
                spacing: 18
                Column {
                    Layout.fillWidth: true
                    spacing: 3
                    Text { text: Tr.t("New in Aequalyn"); color: win.text; font.family: AequalynSettings.uiFont; font.pixelSize: 20; font.bold: true }
                    Text { text: root.version; color: win.muted; font.family: AequalynSettings.monoFont; font.pixelSize: 12 }
                }
                Repeater {
                    model: root.items
                    RowLayout {
                        id: row
                        required property var modelData
                        readonly property bool off: !!modelData.plugin && !root.on(modelData.plugin)
                        Layout.fillWidth: true
                        spacing: 14
                        Text { Layout.alignment: Qt.AlignTop; Layout.preferredWidth: 28; horizontalAlignment: Text.AlignHCenter; text: row.modelData.icon; color: win.accent; font.family: AequalynSettings.monoFont; font.pixelSize: 24 }
                        Column {
                            Layout.fillWidth: true
                            spacing: 3
                            Text { width: parent.width; wrapMode: Text.Wrap; text: Tr.t(row.modelData.title); color: win.text; font.family: AequalynSettings.uiFont; font.pixelSize: 14; font.bold: true }
                            Text { width: parent.width; wrapMode: Text.Wrap; text: Tr.t(row.modelData.text); color: win.muted; font.family: AequalynSettings.uiFont; font.pixelSize: 12 }
                        }
                        Key { visible: row.off || !!row.modelData.call; main: row.off; label: row.off ? Tr.t("Turn on") : Tr.t("Show me"); onClicked: root.use(row.modelData) }
                        Text { visible: !row.off && !row.modelData.call && !!row.modelData.plugin; text: "\u{F012C}"; color: win.accent; font.family: AequalynSettings.monoFont; font.pixelSize: 18 }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Key { label: Tr.t("Don't show this again"); onClicked: { root.close(); AequalynSettings.togglePlugin("whatsNew", false) } }
                    Item { Layout.fillWidth: true }
                    Key { label: Tr.t("All changes"); onClicked: { root.close(); Quickshell.execDetached(["xdg-open", "https://github.com/Aequalyn/aequalyn/blob/main/CHANGELOG.md"]) } }
                    Key { label: Tr.t("Done"); main: true; onClicked: root.close() }
                }
            }
        }
    }
    IpcHandler {
        target: "whatsNew"
        // the newest news again, whatever was seen
        function show(): void { root.items = News.list[0].items }
        function close(): void { root.close() }
    }
}
