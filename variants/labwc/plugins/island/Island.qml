// The island (Super + Alt + I, or the pointer at the middle of the screen's top edge): what
// plays, the week, quick switches, and a tray that keeps files close while you move between
// apps. Drag files to the top edge and it opens for them; drag them out of it again anywhere.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import "root:/plugins/kit"
import "root:/plugins/notifications"
import "root:/plugins/idleInhibitor"
import "root:/settings"
import "root:/style"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    KitStore { id: store; pluginId: "island"; defaults: ({ files: [], edge: true, wait: 250 }) }
    readonly property var settingsStore: store
    property var openOn: null            // the screen it is open on
    property bool byKey: false
    property string tab: "home"
    property string pointed: ""          // the switch under the pointer
    function show(scr, key) { root.byKey = key === true; root.openOn = scr }
    function hide() { root.openOn = null; root.byKey = false }

    readonly property color accent: theme ? theme.accentPrimary : "#7aa2f7"
    readonly property color text: theme ? theme.textPrimary : "white"
    readonly property color muted: theme ? theme.textMuted : "#999"
    readonly property color surface: theme ? theme.bgSurface : "#222"
    readonly property color base: theme ? theme.bgBase : "#111"

    // ---- the tray: paths, kept across restarts; the files themselves stay where they are
    readonly property var files: (Array.isArray(store.get("files")) ? store.get("files") : []).filter(f => typeof f === "string" && f[0] === "/")
    function keep(urls) {
        const add = []
        for (const u of urls) { const s = String(u); if (s.indexOf("file://") !== 0) continue; try { add.push(decodeURIComponent(s.slice(7))) } catch (e) {} }
        store.set("files", root.files.filter(f => add.indexOf(f) < 0).concat(add).slice(-24))
    }
    function drop(file) { store.set("files", root.files.filter(f => f !== file)) }

    // ---- your phone, through KDE Connect, when it is installed and paired
    property var phones: []
    property string sent: ""
    Process {
        id: askPhones
        command: ["sh", "-c", "command -v kdeconnect-cli >/dev/null && timeout 4 kdeconnect-cli -a --id-name-only"]
        stdout: StdioCollector { onStreamFinished: root.phones = text.trim().split("\n").filter(l => /^[A-Za-z0-9_-]{8,} \S/.test(l)).map(l => ({ id: l.slice(0, l.indexOf(" ")), name: l.slice(l.indexOf(" ") + 1) })) }
    }
    function send(phone, urls) {
        for (const u of urls) if (String(u).indexOf("file://") === 0) Quickshell.execDetached(["kdeconnect-cli", "-d", phone.id, "--share", String(u)])
        root.sent = phone.id; sentOff.restart()
    }
    Timer { id: sentOff; interval: 2500; onTriggered: root.sent = "" }
    onOpenOnChanged: if (openOn) askPhones.running = true

    readonly property var player: { const l = Mpris.players.values; return l.find(p => p.isPlaying) || l[0] || null }
    readonly property var mic: Pipewire.defaultAudioSource
    PwObjectTracker { objects: root.openOn && root.mic ? [root.mic] : [] }
    readonly property var switches: [
        { icon: "\u{F009B}", name: "Do not disturb", on: NotificationService.doNotDisturb, go: () => NotificationService.doNotDisturb = !NotificationService.doNotDisturb },
        { icon: "\u{F0176}", name: "Keep awake", on: CaffeineService.active, go: () => CaffeineService.toggle() },
        { icon: "\u{F036D}", name: "Microphone off", on: !!root.mic && !!root.mic.audio && root.mic.audio.muted, go: () => { if (root.mic && root.mic.audio) root.mic.audio.muted = !root.mic.audio.muted } },
        { icon: "\u{F062E}", name: "Modes", on: !!KitHost.get("modes") && !!KitHost.get("modes").run, needs: "modes", go: () => { root.hide(); KitHost.get("modes").toggle() } },
        { icon: "\u{F0328}", name: "Overlay", on: false, needs: "overlay", go: () => { root.hide(); KitHost.get("overlay").toggle() } },
        { icon: "\u{F051F}", name: "Screen time", on: false, needs: "screenTime", go: () => { root.hide(); KitHost.get("screenTime").toggle() } },
        { icon: "\u{F0493}", name: "Settings", on: false, go: () => { root.hide(); Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call", "aequalyn", "page", "home"]) } }
    ].filter(s => !s.needs || !!KitHost.get(s.needs))

    component Say: Text { color: root.text; font.family: AequalynSettings.uiFont; font.pixelSize: 13; elide: Text.ElideRight }
    component Glyph: Text { color: root.text; font.family: AequalynSettings.monoFont; font.pixelSize: 18 }

    Variants {
        model: store.loaded ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool open: root.openOn === modelData
            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            // not aequalyn-*: the compositor would blur its whole window, a patch at the top while it is closed
            WlrLayershell.namespace: "aequalyn_island"
            WlrLayershell.keyboardFocus: open && root.byKey && !AequalynSettings.askingRoot ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            anchors.top: true
            implicitWidth: 620 + 2 * (body.reach + body.glow)
            implicitHeight: 300
            visible: open || store.get("edge") === true || card.y > -card.height
            // closed, only the edge itself listens: two pixels in the middle of the top
            mask: Region { item: win.open ? card : strip }
            Item { id: strip; anchors.horizontalCenter: parent.horizontalCenter; width: store.get("edge") === true ? 240 : 0; height: store.get("edge") === true ? 2 : 0 }
            Shortcut { sequence: "Escape"; enabled: win.open; onActivated: root.hide() }

            HoverHandler {
                id: over
                onHoveredChanged: if (hovered) { closing.stop(); if (!win.open) opening.restart() } else { opening.stop(); if (win.open && !root.byKey) closing.restart() }
            }
            Timer { id: opening; interval: Math.max(0, Number(store.get("wait")) || 0); onTriggered: if (over.hovered) root.show(win.modelData, false) }
            Timer { id: closing; interval: 350; onTriggered: if (!over.hovered && !filesIn.containsDrag && win.open && !root.byKey) root.hide() }

            DropArea {  // files at the edge: it opens on its tray
                id: filesIn
                anchors.fill: parent
                keys: ["text/uri-list"]
                onEntered: { closing.stop(); root.tab = "tray"; root.show(win.modelData, false) }
                onExited: closing.restart()
                onDropped: d => { root.keep(d.urls); d.accept(Qt.CopyAction); closing.restart() }
            }

            Item {
                id: card
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                height: inside.implicitHeight + 34 + 2 * body.glow
                y: win.open ? 0 : -height - 4
                // it grows out of the edge and settles; it leaves quicker than it came
                transformOrigin: Item.Top
                scale: win.open ? 1 : 0.7
                opacity: win.open ? 1 : 0
                Behavior on y { NumberAnimation { duration: win.open ? 340 : 190; easing.type: win.open ? Easing.OutBack : Easing.InCubic; easing.overshoot: 0.7 } }
                Behavior on scale { NumberAnimation { duration: win.open ? 340 : 190; easing.type: win.open ? Easing.OutBack : Easing.InCubic; easing.overshoot: 0.9 } }
                Behavior on opacity { NumberAnimation { duration: win.open ? 120 : 170 } }
                PanelBody { id: body; anchors.fill: parent; look: AequalynSettings.panelStyle("quick"); theme: root.theme }
                ColumnLayout {
                    id: inside
                    x: 18 + body.reach + body.glow; y: 14 + body.glow
                    width: 584
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [{ k: "home", t: "Now", i: "\u{F02DC}" }, { k: "tray", t: "Tray", i: "\u{F0687}" }]
                            Rectangle {
                                required property var modelData
                                readonly property bool on: root.tab === modelData.k
                                implicitWidth: lab.implicitWidth + 24; implicitHeight: 28; radius: 9
                                color: on ? root.surface : "transparent"
                                Say { id: lab; anchors.centerIn: parent; textFormat: Text.PlainText; font.family: AequalynSettings.monoFont; font.pixelSize: 12
                                    text: parent.modelData.i + "  " + Tr.t(parent.modelData.t) + (parent.modelData.k === "tray" && root.files.length ? "  " + root.files.length : ""); color: parent.on ? root.accent : root.muted }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.tab = parent.modelData.k }
                            }
                        }
                        Item { Layout.fillWidth: true }
                        SystemClock { id: clock; precision: SystemClock.Minutes }
                        Say { text: Tr.date(clock.date, "HH:mm"); font.bold: true }
                    }

                    // ---- now: what plays, the week, the switches
                    RowLayout {
                        visible: root.tab === "home"
                        Layout.fillWidth: true
                        spacing: 16
                        Rectangle {
                            implicitWidth: 86; implicitHeight: 86; radius: 12; color: root.surface; clip: true
                            Glyph { anchors.centerIn: parent; text: "\u{F075A}"; color: root.muted; font.pixelSize: 30 }
                            Image { anchors.fill: parent; source: root.player ? root.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; sourceSize.width: 172; sourceSize.height: 172; asynchronous: true }
                        }
                        ColumnLayout {
                            Layout.preferredWidth: 210
                            spacing: 5
                            Say { Layout.preferredWidth: 210; text: root.player && root.player.trackTitle ? root.player.trackTitle : Tr.t("Nothing is playing"); font.bold: true }
                            Say { Layout.preferredWidth: 210; visible: text !== ""; text: root.player ? root.player.trackArtist || "" : ""; color: root.muted; font.pixelSize: 12 }
                            Rectangle {
                                visible: !!root.player && root.player.length > 0
                                Layout.fillWidth: true
                                implicitHeight: 4; radius: 2; color: root.surface
                                Timer { interval: 1000; repeat: true; running: win.open && !!root.player && root.player.isPlaying; onTriggered: root.player.positionChanged() }
                                Rectangle { width: root.player && root.player.length > 0 ? parent.width * Math.min(1, root.player.position / root.player.length) : 0; height: 4; radius: 2; color: root.accent }
                                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: m => { if (root.player.canSeek) root.player.position = root.player.length * Math.max(0, Math.min(1, (m.x - 6) / parent.width)) } }
                            }
                            Row {
                                visible: !!root.player
                                spacing: 20
                                Repeater {
                                    model: [{ i: "\u{F04AE}", go: () => root.player.previous() }, { i: root.player && root.player.isPlaying ? "\u{F03E4}" : "\u{F040A}", go: () => root.player.togglePlaying() }, { i: "\u{F04AD}", go: () => root.player.next() }]
                                    Glyph { required property var modelData; text: modelData.i; font.pixelSize: 22
                                        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.go() } }
                                }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Say { text: Tr.date(clock.date, "MMMM yyyy"); font.bold: true }
                            Row {
                                id: week
                                spacing: 4
                                Repeater {
                                    model: 7
                                    Rectangle {
                                        required property int index
                                        readonly property var day: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate() + index - 3)
                                        width: 29; height: 46; radius: 9
                                        color: index === 3 ? root.accent : "transparent"
                                        Column {
                                            anchors.centerIn: parent
                                            Say { anchors.horizontalCenter: parent.horizontalCenter; text: Tr.date(day, "ddd").slice(0, 2); font.pixelSize: 10; color: index === 3 ? root.base : root.muted }
                                            Say { anchors.horizontalCenter: parent.horizontalCenter; text: day.getDate(); font.bold: index === 3; color: index === 3 ? root.base : root.text }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Row {
                        visible: root.tab === "home"
                        spacing: 10
                        Repeater {
                            model: root.switches
                            Rectangle {
                                id: sw
                                required property var modelData
                                width: 38; height: 38; radius: 12
                                color: modelData.on ? root.accent : area.containsMouse && root.theme ? root.theme.bgBorder : root.surface
                                Accessible.role: Accessible.Button; Accessible.name: Tr.t(modelData.name)
                                Glyph { anchors.centerIn: parent; text: sw.modelData.icon; color: sw.modelData.on ? root.base : root.text }
                                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sw.modelData.go(); onContainsMouseChanged: root.pointed = containsMouse ? Tr.t(sw.modelData.name) : "" }
                            }
                        }
                        Say { anchors.verticalCenter: parent.verticalCenter; color: root.muted; font.pixelSize: 12; text: root.pointed }
                    }

                    // ---- the tray
                    RowLayout {
                        visible: root.tab === "tray"
                        Layout.fillWidth: true
                        spacing: 12
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 150; radius: 12
                            color: filesIn.containsDrag ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16) : root.surface
                            border.width: filesIn.containsDrag ? 1 : 0; border.color: root.accent
                            Column {
                                visible: root.files.length === 0
                                anchors.centerIn: parent
                                spacing: 8
                                Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{F0687}"; font.pixelSize: 28; color: root.accent }
                                Say { text: Tr.t("Drop files here to keep them close"); color: root.muted }
                            }
                            GridView {
                                anchors.fill: parent; anchors.margins: 10
                                clip: true
                                cellWidth: 86; cellHeight: 66
                                boundsBehavior: Flickable.StopAtBounds
                                interactive: contentHeight > height
                                model: root.files
                                delegate: Item {
                                    id: file
                                    required property string modelData
                                    readonly property string name: modelData.slice(modelData.lastIndexOf("/") + 1)
                                    readonly property bool pic: /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(name)
                                    width: 82; height: 62
                                    Rectangle { anchors.fill: parent; radius: 8; color: hot.containsMouse && root.theme ? root.theme.bgBorder : "transparent" }
                                    Image {
                                        id: thumb
                                        visible: file.pic
                                        anchors.horizontalCenter: parent.horizontalCenter; y: 6
                                        width: 48; height: 32; fillMode: Image.PreserveAspectFit; sourceSize.width: 96; sourceSize.height: 64; asynchronous: true
                                        source: file.pic ? "file://" + encodeURI(file.modelData).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""
                                    }
                                    Glyph { visible: !file.pic; anchors.horizontalCenter: parent.horizontalCenter; y: 6; text: "\u{F0214}"; font.pixelSize: 26; color: root.accent }
                                    Say { anchors.bottom: parent.bottom; anchors.bottomMargin: 4; x: 4; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; font.pixelSize: 10; text: file.name }
                                    // out of it again: a real drag, to any window
                                    Item {
                                        id: carry
                                        width: 1; height: 1
                                        Drag.active: hot.drag.active
                                        Drag.dragType: Drag.Automatic
                                        Drag.supportedActions: Qt.CopyAction
                                        Drag.mimeData: ({ "text/uri-list": "file://" + encodeURI(file.modelData).replace(/#/g, "%23").replace(/\?/g, "%3F") + "\r\n" })
                                    }
                                    MouseArea {
                                        id: hot
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.OpenHandCursor
                                        drag.target: carry
                                        onDoubleClicked: Quickshell.execDetached(["xdg-open", file.modelData])
                                    }
                                    Glyph {
                                        visible: hot.containsMouse || off.containsMouse
                                        anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 3
                                        text: "\u{F0159}"; font.pixelSize: 14; color: off.containsMouse ? root.accent : root.muted
                                        MouseArea { id: off; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.drop(file.modelData) }
                                    }
                                }
                            }
                        }
                        Repeater {
                            model: root.phones.slice(0, 2)
                            Rectangle {
                                id: phone
                                required property var modelData
                                implicitWidth: 130; implicitHeight: 150; radius: 12
                                color: toPhone.containsDrag || root.sent === modelData.id ? root.accent : root.surface
                                Column {
                                    anchors.centerIn: parent; spacing: 8; width: parent.width - 16
                                    Glyph { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 28; text: root.sent === phone.modelData.id ? "\u{F012C}" : "\u{F011C}"; color: toPhone.containsDrag || root.sent === phone.modelData.id ? root.base : root.accent }
                                    Say { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: phone.modelData.name; color: toPhone.containsDrag || root.sent === phone.modelData.id ? root.base : root.text }
                                    Say { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; wrapMode: Text.WordWrap; text: root.sent === phone.modelData.id ? Tr.t("Sent") : Tr.t("Drop here to send"); color: toPhone.containsDrag || root.sent === phone.modelData.id ? root.base : root.muted }
                                }
                                DropArea { id: toPhone; anchors.fill: parent; keys: ["text/uri-list"]; onDropped: d => { root.send(phone.modelData, d.urls); d.accept(Qt.CopyAction) } }
                            }
                        }
                    }
                }
            }
        }
    }
    function toggle() {
        if (root.openOn) { root.hide(); return }
        // where you are: the screen of the window in use
        const w = ToplevelManager.activeToplevel, at = w && w.screens ? w.screens[0] : null
        root.show(Quickshell.screens.find(s => at && s.name === at.name) || Quickshell.screens[0] || null, true)
    }
    IpcHandler {
        target: "island"
        function toggle(): void { root.toggle() }
        function tray(): void { root.tab = "tray"; if (!root.openOn) root.toggle() }
    }
    Component.onCompleted: KitHost.register("island", root)
    Component.onDestruction: KitHost.unregister("island", root)
}
