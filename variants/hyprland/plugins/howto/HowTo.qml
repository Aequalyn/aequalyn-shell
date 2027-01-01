// "How do I...?" (Super + Alt + G): pick what you want to do, and it takes you there: a small card
// at the bottom says each step while the real setting opens and lights up. Nothing is done for
// you, so the next time you know where it is.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/kit"
import "root:/settings"
import "root:/style"
import "root:/i18n"
import "Guides.js" as Guides

Scope {
    id: root
    property var theme: null
    KitStore { id: store; pluginId: "howto"; defaults: ({ done: [] }) }
    readonly property var done: Array.isArray(store.get("done")) ? store.get("done") : []
    property var guide: null
    property int step: 0
    readonly property var now: guide ? guide.steps[step] : null

    function start(id) {
        const g = Guides.of(id)
        if (!g) return false
        root.guide = g
        root.go(0)
        return true
    }
    function go(n) {
        if (!root.guide) return
        if (n >= root.guide.steps.length) {
            if (root.done.indexOf(root.guide.id) < 0) store.set("done", root.done.concat([root.guide.id]))
            root.guide = null
            return
        }
        root.step = Math.max(0, n)
        root.show()
    }
    function show() {
        const s = root.now
        if (!s) return
        const call = s.page ? ["aequalyn", "reveal", s.page, s.label] : s.ipc || null
        if (!call) return
        Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call"].concat(call))
        lift.restart()
    }
    // what a step opens comes up over this card: it is put back on top once that is there
    property bool up: true
    Timer { id: lift; interval: 450; onTriggered: { root.up = false; Qt.callLater(() => root.up = true) } }

    KitPanel {
        id: panel
        theme: root.theme
        name: "howto"
        icon: "\u{F02D7}"
        title: "How do I…?"
        placeholder: "What do you want to do?"
        readonly property var found: {
            const q = panel.query.trim().toLowerCase().split(/\s+/).filter(x => x !== "")
            return Guides.list.filter(g => { const all = (Tr.t(g.title) + " " + g.title + " " + g.words).toLowerCase(); return q.every(w => all.indexOf(w) >= 0) })
        }
        items: panel.found.map(g => ({ icon: g.icon, title: g.title, id: g.id, sub: g.steps.length === 1 ? Tr.t("1 step") : Tr.t("%1 steps", [g.steps.length]), hint: root.done.indexOf(g.id) >= 0 ? "\u{F012C}" : "" }))
        emptyText: "No guide for that yet. Ctrl + K in the Control Center searches every setting."
        hints: [["Enter", "show me"], ["↑ ↓", "move"], ["Esc", "close"]]
        onOpenChanged: if (open) panel.query = ""
        onActivated: item => { if (item) { panel.open = false; root.start(item.id) } }
    }

    LazyLoader {
        active: root.guide !== null
        PanelWindow {
            id: win
            visible: root.up
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "aequalyn_panel_guide"
            anchors.bottom: true
            margins.bottom: 28
            implicitWidth: 520 + 2 * (body.reach + body.glow)
            implicitHeight: inside.implicitHeight + 36 + 2 * body.glow
            PanelBody { id: body; anchors.fill: parent; look: AequalynSettings.panelStyle("quick"); theme: root.theme }
            component Key: Rectangle {
                id: key
                property string text: ""
                property bool main: false
                signal clicked()
                implicitWidth: word.implicitWidth + 28; implicitHeight: 32; radius: 9
                color: main ? panel.c_accent : area.containsMouse ? panel.c_hover : panel.c_surface
                Accessible.role: Accessible.Button; Accessible.name: text
                Text { id: word; anchors.centerIn: parent; text: key.text; color: key.main ? panel.c_bg : panel.c_text; font.family: panel.font; font.pixelSize: 13 }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: key.clicked() }
            }
            ColumnLayout {
                id: inside
                x: 18 + body.reach + body.glow; y: 18 + body.glow
                width: 484
                spacing: 12
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: root.guide ? root.guide.icon + "  " + Tr.t(root.guide.title) : ""; color: panel.c_accent; font.family: panel.mono; font.pixelSize: 13; Layout.fillWidth: true; elide: Text.ElideRight }
                    Row {
                        spacing: 5
                        Repeater {
                            model: root.guide ? root.guide.steps.length : 0
                            Rectangle { required property int index; width: index === root.step ? 18 : 7; height: 7; radius: 4; color: index <= root.step ? panel.c_accent : panel.c_border
                                Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } } }
                        }
                    }
                }
                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: root.now ? Tr.t(root.now.text) : ""; color: panel.c_text; font.family: panel.font; font.pixelSize: 15 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Key { text: Tr.t("Stop"); onClicked: root.guide = null }
                    Key { visible: !!root.now && !!(root.now.page || root.now.ipc); text: Tr.t("Show it again"); onClicked: root.show() }
                    Item { Layout.fillWidth: true }
                    Key { visible: root.step > 0; text: Tr.t("Back"); onClicked: root.go(root.step - 1) }
                    Key { main: true; text: root.guide && root.step === root.guide.steps.length - 1 ? Tr.t("Done") : Tr.t("Next"); onClicked: root.go(root.step + 1) }
                }
            }
        }
    }
    function toggle() { panel.toggle() }
    IpcHandler {
        target: "howto"
        function toggle(): void { panel.toggle() }
        function start(id: string): bool { return root.start(id) }
        function next(): void { root.go(root.step + 1) }
        function now(): string { return root.guide ? root.guide.id + " " + (root.step + 1) + "/" + root.guide.steps.length : "" }
    }
    Component.onCompleted: KitHost.register("howto", root)
    Component.onDestruction: KitHost.unregister("howto", root)
}
