// Today (Super + Alt + Y): what you copied, downloaded, captured and opened, in one timeline.
// Nothing is kept for it: it reads your folders, the list of recent files and the clipboard's
// history (aequalyn-today), and a clip that looked like a password is left out.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "root:/plugins/kit"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    property var found: []
    property int days: 1
    property string kind: "all"
    readonly property var icons: ({ copied: "\u{F018F}", download: "\u{F01DA}", picture: "\u{F02E9}", opened: "\u{F0214}" })
    readonly property var names: ({ copied: "Copied", download: "Downloaded", picture: "Captured", opened: "Opened" })
    readonly property var shown: {
        const q = panel.query.trim().toLowerCase()
        return root.found.filter(f => (root.kind === "all" || f.kind === root.kind) && (q === "" || (f.title + " " + (f.text || "")).toLowerCase().indexOf(q) >= 0))
    }
    KitRun { id: run; maxOut: 8000000; onDone: (code, out) => { try { root.found = JSON.parse(out) } catch (e) { root.found = [] } } }
    function look() { run.start(["aequalyn-today", String(root.days)]) }
    onDaysChanged: look()
    function when(at) {
        const d = new Date(at * 1000), now = new Date()
        return d.toDateString() === now.toDateString() ? Tr.date(d, "HH:mm") : Tr.date(d, "ddd HH:mm")
    }
    function url(p) { return "file://" + encodeURI(p).replace(/#/g, "%23").replace(/\?/g, "%3F") }
    function use(f, folder) {
        if (f.text !== undefined) KitHost.copy(f.text)
        else if (f.kind === "copied") Quickshell.execDetached(["sh", "-c", 'wl-copy --type "$2" < "$1"', "sh", f.path, f.mime])
        else Quickshell.execDetached(["xdg-open", folder ? f.path.slice(0, f.path.lastIndexOf("/")) || "/" : f.path])
    }

    KitPanel {
        id: panel
        theme: root.theme
        name: "today"
        icon: "\u{F00F6}"
        title: root.days === 1 ? "Today" : "The last 7 days"
        placeholder: "Search what you copied, downloaded, captured or opened"
        panelWidth: 680
        panelHeight: 600
        items: root.shown
        chips: [{ key: "all", label: "All" }, { key: "copied", label: "Copied" }, { key: "download", label: "Downloaded" }, { key: "picture", label: "Captured" }, { key: "opened", label: "Opened" }]
        chip: root.kind
        onChipChosen: key => root.kind = key
        actions: [{ key: "days", label: root.days === 1 ? "7 days" : "Today" }]
        onAction: root.days = root.days === 1 ? 7 : 1
        hints: [["Enter", "open or copy"], ["Ctrl + Enter", "its folder"], ["Tab", "kind"], ["Esc", "close"]]
        onOpenChanged: if (open) { root.look(); panel.query = "" }
        onKeyPressed: event => {
            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier) && root.shown[panel.current]) {
                root.use(root.shown[panel.current], true); panel.open = false; event.accepted = true
            }
        }
        onActivated: item => { if (item) { root.use(item, false); panel.open = false } }
        body: Component {
            ListView {
                id: view
                clip: true
                spacing: 3
                boundsBehavior: Flickable.StopAtBounds
                model: root.shown
                currentIndex: panel.current
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                Text { visible: view.count === 0; anchors.centerIn: parent; text: Tr.t("Nothing here yet"); color: panel.c_muted; font.family: panel.font; font.pixelSize: 13 }
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool pic: !!modelData.path && /^image\//.test(modelData.mime)
                    width: view.width
                    height: 52
                    radius: 10
                    color: index === panel.current ? panel.c_selected : area.containsMouse ? panel.c_hover : "transparent"
                    ClippingRectangle {
                        id: thumb
                        x: 8; anchors.verticalCenter: parent.verticalCenter
                        width: 56; height: 38; radius: 6; color: panel.c_surface
                        Text { anchors.centerIn: parent; visible: !row.pic || img.status === Image.Error; text: root.icons[row.modelData.kind]; color: panel.c_accent; font.family: panel.mono; font.pixelSize: 18 }
                        Image { id: img; anchors.fill: parent; visible: row.pic; source: row.pic ? root.url(row.modelData.path) : ""; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 112; sourceSize.height: 76 }
                    }
                    Column {
                        anchors.left: thumb.right; anchors.leftMargin: 12; anchors.right: at.left; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text { width: parent.width; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: row.modelData.title; color: panel.c_text; font.family: panel.font; font.pixelSize: 13 }
                        Text { text: Tr.t(root.names[row.modelData.kind]); color: panel.c_muted; font.family: panel.font; font.pixelSize: 11 }
                    }
                    Text { id: at; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: root.when(row.modelData.at); color: panel.c_text2; font.family: panel.mono; font.pixelSize: 11 }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: m => { root.use(row.modelData, (m.modifiers & Qt.ControlModifier) !== 0); panel.open = false } }
                }
            }
        }
    }
    function toggle() { panel.toggle() }
    IpcHandler { target: "today"; function toggle(): void { panel.toggle() } }
    Component.onCompleted: KitHost.register("today", root)
    Component.onDestruction: KitHost.unregister("today", root)
}
