// Screen time (Super + Alt + J): how long each app was in front of you, today, this week and
// this month. Counted only while the computer is used, and kept only in this folder on this
// computer: ~/.local/state/aequalyn/screenTime.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/kit"
import "root:/i18n"
import "js/Days.js" as Days

Scope {
    id: root
    property var theme: null
    KitStore { id: store; pluginId: "screenTime"; fileName: "days.json" }
    readonly property int step: 10
    // nobody at it for two minutes (a film keeps the screen awake, and counts)
    IdleMonitor { id: idle; timeout: 120; respectInhibitors: true }
    Timer {
        interval: root.step * 1000
        repeat: true
        running: store.loaded && !idle.isIdle
        onTriggered: {
            const w = ToplevelManager.activeToplevel
            const id = w && w.activated ? String(w.appId || "") : ""
            if (id === "") return
            const now = new Date(), key = Days.name(now)
            root.today = { key: key, day: Days.add(root.today.key === key ? root.today.day : store.values[key], id, now.getHours(), root.step) }
            root.pending++
            if (root.pending >= 6) root.keep()
        }
    }
    property var today: ({ key: "", day: null })
    property int pending: 0
    function keep() {
        if (!root.today.key || !root.pending) return
        root.pending = 0
        store.values = Days.prune(Object.assign({}, store.values, { [root.today.key]: root.today.day }), new Date(), 60)
        store.set(root.today.key, root.today.day)
    }
    function clear() { root.today = { key: "", day: null }; root.pending = 0; store.values = {}; store.set(Days.name(new Date()), {}) }

    property int span: 1
    property double at: 0
    readonly property var names: { void root.at; return Days.last(new Date(), root.span) }
    readonly property var shown: Days.sum(Object.assign({}, store.values, root.today.key ? { [root.today.key]: root.today.day } : {}), root.names)
    function long(secs) {
        const m = Math.round(secs / 60), h = Math.floor(m / 60)
        return h > 0 ? Tr.t("%1 h %2 min", [h, m % 60]) : Tr.t("%1 min", [m])
    }
    function entry(id) { return DesktopEntries.heuristicLookup(id) }

    KitPanel {
        id: panel
        theme: root.theme
        name: "screenTime"
        icon: "\u{F051F}"
        title: Tr.t("Screen time") + "  " + root.long(root.shown.total)
        input: false
        panelWidth: 640
        panelHeight: 560
        countText: ""
        chips: [{ key: "1", label: "Today" }, { key: "7", label: "7 days" }, { key: "30", label: "30 days" }]
        chip: String(root.span)
        onChipChosen: key => root.span = Number(key)
        onOpenChanged: if (open) root.at = Date.now()
        status: "Kept on this computer only"
        actions: [{ key: "clear", label: "Clear" }]
        onAction: root.clear()
        hints: [["Tab", "day, week, month"], ["Esc", "close"]]
        body: Component {
            ColumnLayout {
                spacing: 14
                Row {  // an hour a bar, or a day a bar
                    id: bars
                    Layout.fillWidth: true
                    Layout.preferredHeight: 130
                    spacing: root.span === 7 ? 14 : 5
                    readonly property real most: Math.max(root.span === 1 ? 3600 : 3600, ...root.shown.bars)
                    Repeater {
                        model: root.shown.bars
                        Item {
                            required property var modelData
                            required property int index
                            width: (bars.width - bars.spacing * (root.shown.bars.length - 1)) / root.shown.bars.length
                            height: bars.height
                            Rectangle { anchors.bottom: mark.top; anchors.bottomMargin: 6; width: parent.width; height: parent.height - mark.height - 6; radius: 4; color: panel.c_surface; opacity: 0.6 }
                            Rectangle {
                                anchors.bottom: mark.top; anchors.bottomMargin: 6
                                width: parent.width; radius: 4
                                height: (parent.height - mark.height - 6) * modelData / bars.most
                                Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                                color: panel.c_accent
                            }
                            Text {
                                id: mark
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: root.span === 1 ? (index % 6 === 0 ? index : " ") : root.span === 7 ? Tr.date(new Date(root.names[index] + "T12:00:00"), "ddd") : (index % 5 === 4 ? Number(root.names[index].slice(8)) : " ")
                                color: panel.c_muted; font.family: panel.font; font.pixelSize: 11
                            }
                        }
                    }
                }
                Text {
                    visible: root.shown.apps.length === 0
                    text: Tr.t("Nothing counted yet. It starts with the next app you use.")
                    color: panel.c_muted; font.family: panel.font; font.pixelSize: 13
                }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.shown.apps
                    delegate: Item {
                        required property var modelData
                        readonly property var app: root.entry(modelData.id)
                        width: ListView.view.width
                        height: 36
                        Image {
                            id: pic
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22; height: 22; sourceSize.width: 44; sourceSize.height: 44
                            source: Quickshell.iconPath(app ? app.icon : modelData.id, "application-x-executable")
                        }
                        Text {
                            anchors.left: pic.right; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * 0.42; elide: Text.ElideRight
                            text: app ? app.name : modelData.id
                            color: panel.c_text; font.family: panel.font; font.pixelSize: 13
                        }
                        Rectangle {
                            anchors.right: said.left; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * 0.28; height: 5; radius: 3; color: panel.c_surface
                            Rectangle { width: parent.width * modelData.secs / Math.max(1, root.shown.apps[0].secs); height: 5; radius: 3; color: panel.c_accent }
                        }
                        Text {
                            id: said
                            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            width: 90; horizontalAlignment: Text.AlignRight
                            text: root.long(modelData.secs)
                            color: panel.c_text2; font.family: panel.font; font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }
    function toggle() { panel.toggle() }
    IpcHandler {
        target: "screenTime"
        function toggle(): void { panel.toggle() }
        function today(): string { return JSON.stringify(Days.sum(Object.assign({}, store.values, root.today.key ? { [root.today.key]: root.today.day } : {}), Days.last(new Date(), 1))) }
    }
    Component.onCompleted: KitHost.register("screenTime", root)
    Component.onDestruction: { root.keep(); KitHost.unregister("screenTime", root) }
}
