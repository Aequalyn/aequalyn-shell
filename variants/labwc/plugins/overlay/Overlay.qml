// The overlay (Super + Alt + O): small windows over whatever you are doing, a game too: the
// sound of each app, how busy the computer is, what plays, notes, a crosshair. Drag them where
// you want them. A pinned one stays when the overlay closes, and clicks go through it.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import "root:/plugins/kit"
import "root:/settings"
import "root:/style"
import "root:/style/backdrop"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    property bool open: false
    onOpenChanged: {
        if (!open) { leaving.restart(); return }
        root.above = false
        if (shade.backingWindowVisible) lift.restart()
    }
    Timer { id: leaving; interval: 280 }     // its cards fade out first
    // the cards' window shows again just after the backdrop's, so it stays above it
    property bool above: false
    Timer { id: lift; interval: 50; onTriggered: root.above = true }
    readonly property var cards: [
        { id: "mixer", icon: "\u{F057E}", title: "Sound mixer", w: 300, x: 0.03, y: 0.12 },
        { id: "resources", icon: "\u{F0EE0}", title: "Resources", w: 260, x: 0.97, y: 0.12 },
        { id: "media", icon: "\u{F075A}", title: "Media", w: 300, x: 0.5, y: 0.8 },
        { id: "notes", icon: "\u{F0219}", title: "Notes", w: 280, x: 0.97, y: 0.62 },
        { id: "crosshair", icon: "\u{F01A3}", title: "Crosshair", w: 260, x: 0.03, y: 0.62 }
    ]
    KitStore { id: store; pluginId: "overlay"; defaults: ({ shown: ["mixer", "resources", "media", "notes"], pinned: [], places: {}, note: "",
        cross: false, crossStyle: "cross", crossSize: 14, crossColor: "#5cff8d" }) }
    readonly property var settingsStore: store
    function has(key, id) { const l = store.get(key); return Array.isArray(l) && l.indexOf(id) >= 0 }
    function flip(key, id) { const l = (store.get(key) || []).filter(x => x !== id); store.set(key, root.has(key, id) ? l : l.concat([id])) }
    readonly property var pinned: root.cards.filter(c => root.has("shown", c.id) && root.has("pinned", c.id))
    readonly property bool cross: store.loaded && store.get("cross") === true
    readonly property color accent: theme ? theme.accentPrimary : "#7aa2f7"
    readonly property color text: theme ? theme.textPrimary : "white"
    readonly property color muted: theme ? theme.textMuted : "#999"
    readonly property color surface: theme ? theme.bgSurface : "#222"

    component Say: Text { color: root.text; font.family: AequalynSettings.uiFont; font.pixelSize: 12; elide: Text.ElideRight }
    component Chip: Rectangle {
        id: chip
        property string text: ""
        property bool on: false
        signal clicked()
        implicitWidth: word.implicitWidth + 20; implicitHeight: 26; radius: 8
        color: chip.on ? root.accent : area.containsMouse && root.theme ? root.theme.bgBorder : root.surface
        Say { id: word; anchors.centerIn: parent; text: chip.text; color: chip.on && root.theme ? root.theme.bgBase : root.text }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.clicked() }
    }
    component Level: Item {
        id: level
        property real value: 0
        signal moved(real v)
        implicitHeight: 18
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 5; radius: 3; color: root.surface
            Rectangle { width: parent.width * Math.min(1, level.value); height: 5; radius: 3; color: root.accent } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            function go(x) { level.moved(Math.max(0, Math.min(1, x / width))) }
            onPressed: m => go(m.x); onPositionChanged: m => { if (pressed) go(m.x) } }
    }

    component Mixer: ColumnLayout {
        spacing: 8
        readonly property var nodes: [Pipewire.defaultAudioSink].concat(Pipewire.nodes.values.filter(n => n.isStream && n.audio && n.isSink)).filter(n => !!n)
        PwObjectTracker { objects: nodes }
        Repeater {
            model: nodes
            ColumnLayout {
                id: one
                required property var modelData
                readonly property var app: modelData.isStream ? DesktopEntries.heuristicLookup(String(modelData.properties["application.name"] || modelData.name)) : null
                Layout.fillWidth: true
                spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    Say { Layout.fillWidth: true; text: one.modelData.isStream ? (one.app ? one.app.name : one.modelData.properties["application.name"] || one.modelData.name) : one.modelData.description || Tr.t("Speakers") }
                    Say { text: one.modelData.audio ? (one.modelData.audio.muted ? "\u{F0581}" : Math.round(one.modelData.audio.volume * 100) + "%") : ""; color: root.muted; font.family: AequalynSettings.monoFont
                        MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: if (one.modelData.audio) one.modelData.audio.muted = !one.modelData.audio.muted } }
                }
                Level { Layout.fillWidth: true; value: one.modelData.audio ? one.modelData.audio.volume : 0; onMoved: v => { if (one.modelData.audio) one.modelData.audio.volume = v } }
            }
        }
    }
    // the processor and the memory, read only while a card shows them
    component Resources: ColumnLayout {
        id: res
        spacing: 8
        property var last: null
        property var cpu: []
        property real mem: 0
        property string memText: ""
        FileView { id: stat; path: "/proc/stat"; blockLoading: true; printErrors: false }
        FileView { id: meminfo; path: "/proc/meminfo"; blockLoading: true; printErrors: false }
        Timer {
            // the first reading needs two samples: take the second soon, not after 1.5 s at 0%
            interval: res.cpu.length ? 1500 : 300; repeat: true; running: true; triggeredOnStart: true
            onTriggered: {
                stat.reload(); meminfo.reload()
                const f = String(stat.text()).split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number), all = f.reduce((a, b) => a + b, 0), rest = f[3] + f[4]
                if (res.last && all > res.last.all) res.cpu = res.cpu.concat([1 - (rest - res.last.rest) / (all - res.last.all)]).slice(-40)
                res.last = { all: all, rest: rest }
                const g = k => Number((new RegExp(k + ":\\s+(\\d+)").exec(meminfo.text()) || [0, 0])[1]), t = g("MemTotal")
                if (t > 0) { const used = t - g("MemAvailable"); res.mem = used / t; res.memText = (used / 1048576).toFixed(1) + " / " + (t / 1048576).toFixed(0) + " GB" }
                plot.requestPaint()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Say { text: Tr.t("Processor"); Layout.fillWidth: true }
            Say { text: Math.round((res.cpu.length ? res.cpu[res.cpu.length - 1] : 0) * 100) + "%"; font.pixelSize: 18; font.bold: true }
        }
        Canvas {
            id: plot
            Layout.fillWidth: true
            implicitHeight: 54
            onPaint: {
                const c = getContext("2d"), n = res.cpu.length
                c.reset(); if (n < 2) return
                const x = i => width * (i + 40 - n) / 39, y = v => height - 2 - (height - 4) * v
                c.beginPath(); c.moveTo(x(0), height); for (let i = 0; i < n; i++) c.lineTo(x(i), y(res.cpu[i])); c.lineTo(x(n - 1), height); c.closePath()
                c.fillStyle = Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.2); c.fill()
                c.beginPath(); for (let i = 0; i < n; i++) i ? c.lineTo(x(i), y(res.cpu[i])) : c.moveTo(x(i), y(res.cpu[i]))
                c.strokeStyle = String(root.accent); c.lineWidth = 1.6; c.stroke()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Say { text: Tr.t("Memory"); Layout.fillWidth: true }
            Say { text: res.memText; color: root.muted }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 5; radius: 3; color: root.surface; Rectangle { width: parent.width * res.mem; height: 5; radius: 3; color: root.accent } }
    }
    component Playing: RowLayout {
        id: play
        spacing: 12
        readonly property var p: { const l = Mpris.players.values; return l.find(x => x.isPlaying) || l[0] || null }
        Rectangle {
            implicitWidth: 56; implicitHeight: 56; radius: 8; color: root.surface; clip: true
            Text { anchors.centerIn: parent; text: "\u{F075A}"; color: root.muted; font.family: AequalynSettings.monoFont; font.pixelSize: 22 }
            Image { anchors.fill: parent; source: play.p ? play.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; sourceSize.width: 112; sourceSize.height: 112; asynchronous: true }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Say { Layout.fillWidth: true; text: play.p && play.p.trackTitle ? play.p.trackTitle : Tr.t("Nothing is playing"); font.bold: true }
            Say { Layout.fillWidth: true; visible: text !== ""; text: play.p ? play.p.trackArtist || "" : ""; color: root.muted }
            Row {
                visible: !!play.p
                spacing: 18
                Repeater {
                    model: [{ i: "\u{F04AE}", go: () => play.p.previous() }, { i: play.p && play.p.isPlaying ? "\u{F03E4}" : "\u{F040A}", go: () => play.p.togglePlaying() }, { i: "\u{F04AD}", go: () => play.p.next() }]
                    Text { required property var modelData; text: modelData.i; color: root.text; font.family: AequalynSettings.monoFont; font.pixelSize: 20
                        MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.go() } }
                }
            }
        }
    }
    component Notes: Rectangle {
        implicitHeight: 140; radius: 8; color: root.surface; clip: true
        TextEdit {
            id: pad
            anchors.fill: parent; anchors.margins: 10
            wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText
            color: root.text; font.family: AequalynSettings.uiFont; font.pixelSize: 12
            text: String(store.get("note"))
            onTextChanged: if (activeFocus) store.set("note", text)
            Say { visible: pad.text === ""; text: Tr.t("Write something here"); color: root.muted }
        }
    }
    component Aim: ColumnLayout {
        spacing: 8
        Chip { text: root.cross ? Tr.t("Shown") : Tr.t("Hidden"); on: root.cross; onClicked: store.set("cross", !root.cross) }
        Row { spacing: 6; Repeater { model: [{ k: "cross", t: "Cross" }, { k: "dot", t: "Dot" }, { k: "ring", t: "Ring" }]
            Chip { required property var modelData; text: Tr.t(modelData.t); on: store.get("crossStyle") === modelData.k; onClicked: store.set("crossStyle", modelData.k) } } }
        Row { spacing: 6; Repeater { model: [{ k: 8, t: "Small" }, { k: 14, t: "Normal" }, { k: 24, t: "Large" }]
            Chip { required property var modelData; text: Tr.t(modelData.t); on: store.get("crossSize") === modelData.k; onClicked: store.set("crossSize", modelData.k) } } }
        Row { spacing: 8; Repeater { model: ["#5cff8d", "#ff4d5e", "#ffffff", String(root.accent)]
            Rectangle { required property string modelData; width: 22; height: 22; radius: 11; color: modelData
                border.width: store.get("crossColor") === modelData ? 3 : 0; border.color: root.text
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: store.set("crossColor", parent.modelData) } } } }
    }

    // behind it while it is open: the desktop as behind every panel (Control Center -> Windows -> Behind panels)
    PanelWindow {
        id: shade
        visible: veil.shown
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: veil.layerName("overlay")
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        anchors { top: true; bottom: true; left: true; right: true }
        onBackingWindowVisibleChanged: if (backingWindowVisible && root.open) lift.restart()
        Backdrop { id: veil; open: root.open; theme: root.theme; tintAlpha: 0.45 }
    }

    LazyLoader {
        active: root.open || leaving.running || root.pinned.length > 0 || root.cross
        PanelWindow {
            id: over
            visible: !root.open || root.above
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            // not aequalyn-*: the compositor would blur the whole screen behind pinned cards
            WlrLayershell.namespace: "aequalyn_overlay"
            WlrLayershell.keyboardFocus: root.open && !AequalynSettings.askingRoot ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            anchors { top: true; bottom: true; left: true; right: true }
            mask: root.open ? null : nowhere
            Region { id: nowhere }

            MouseArea { anchors.fill: parent; enabled: root.open; onClicked: root.open = false }
            Shortcut { sequence: "Escape"; enabled: root.open; onActivated: root.open = false }

            Item {  // the crosshair, in the very middle
                visible: root.cross
                anchors.centerIn: parent
                readonly property int s: Number(store.get("crossSize")) || 14
                readonly property string kind: String(store.get("crossStyle"))
                readonly property color tone: String(store.get("crossColor"))
                Repeater { model: parent.kind === "cross" ? 4 : 0
                    Rectangle { required property int index; width: 2; height: parent.s; color: parent.tone; x: -1; y: -parent.s - 4
                        transform: Rotation { origin.x: 1; origin.y: parent.s + 4; angle: index * 90 } } }
                Rectangle { visible: parent.kind === "dot"; width: parent.s / 2; height: width; radius: width / 2; x: -width / 2; y: -width / 2; color: parent.tone }
                Rectangle { visible: parent.kind === "ring"; width: parent.s * 1.6; height: width; radius: width / 2; x: -width / 2; y: -width / 2; color: "transparent"; border.width: 2; border.color: parent.tone }
            }

            // which cards show
            Row {
                visible: root.open
                anchors.horizontalCenter: parent.horizontalCenter
                y: 56
                spacing: 8
                Repeater {
                    model: root.cards
                    Rectangle {
                        id: pick
                        required property var modelData
                        readonly property bool on: root.has("shown", modelData.id)
                        width: 38; height: 38; radius: 19
                        color: on ? root.accent : root.surface
                        Text { anchors.centerIn: parent; text: pick.modelData.icon; font.family: AequalynSettings.monoFont; font.pixelSize: 18; color: pick.on && root.theme ? root.theme.bgBase : root.text }
                        Accessible.role: Accessible.Button; Accessible.name: Tr.t(modelData.title)
                        MouseArea { id: over1; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.flip("shown", pick.modelData.id) }
                        Say { visible: over1.containsMouse; anchors.top: parent.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; text: Tr.t(pick.modelData.title) }
                    }
                }
            }

            Repeater {
                model: root.cards
                Item {
                    id: card
                    required property var modelData
                    readonly property bool pin: root.has("pinned", modelData.id)
                    readonly property var place: (store.get("places") || {})[modelData.id] || modelData
                    readonly property bool on: root.has("shown", modelData.id) && (root.open || pin)
                    visible: on || opacity > 0.02
                    opacity: on ? 1 : 0
                    scale: on ? 1 : 0.92
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
                    width: modelData.w + 2 * (body.reach + body.glow)
                    height: inside.implicitHeight + 28 + 2 * body.glow
                    // a share of the room, so it holds on another screen
                    x: Math.round(place.x * (over.width - width))
                    y: Math.round(place.y * (over.height - height))
                    PanelBody { id: body; anchors.fill: parent; look: AequalynSettings.panelStyle("widgets"); theme: root.theme; opacity: root.open ? 1 : 0.85 }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.SizeAllCursor
                        drag.target: card
                        drag.minimumX: 0; drag.minimumY: 0; drag.maximumX: over.width - card.width; drag.maximumY: over.height - card.height
                        onReleased: {
                            if (!drag.active && Math.abs(card.x - Math.round(card.place.x * (over.width - card.width))) < 1) return
                            const at = Object.assign({}, store.get("places") || {})
                            at[card.modelData.id] = { x: Math.max(0, Math.min(1, card.x / Math.max(1, over.width - card.width))), y: Math.max(0, Math.min(1, card.y / Math.max(1, over.height - card.height))) }
                            store.set("places", at)
                            card.x = Qt.binding(() => Math.round(card.place.x * (over.width - card.width)))
                            card.y = Qt.binding(() => Math.round(card.place.y * (over.height - card.height)))
                        }
                    }
                    ColumnLayout {
                        id: inside
                        x: 14 + body.reach + body.glow; y: 14 + body.glow
                        width: card.modelData.w - 28
                        spacing: 10
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Text { text: card.modelData.icon; color: root.accent; font.family: AequalynSettings.monoFont; font.pixelSize: 14 }
                            Say { Layout.fillWidth: true; text: Tr.t(card.modelData.title); font.bold: true }
                            Repeater {
                                model: root.open ? [{ i: card.pin ? "\u{F0403}" : "\u{F0931}", on: card.pin, go: () => root.flip("pinned", card.modelData.id) }, { i: "\u{F0156}", on: false, go: () => root.flip("shown", card.modelData.id) }] : []
                                Text { required property var modelData; text: modelData.i; color: modelData.on ? root.accent : root.muted; font.family: AequalynSettings.monoFont; font.pixelSize: 14
                                    MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.go() } }
                            }
                        }
                        Loader {
                            Layout.fillWidth: true
                            active: card.visible
                            sourceComponent: ({ mixer: mixerC, resources: resC, media: mediaC, notes: notesC, crosshair: aimC })[card.modelData.id]
                        }
                    }
                }
            }
        }
    }
    Component { id: mixerC; Mixer {} }
    Component { id: resC; Resources {} }
    Component { id: mediaC; Playing {} }
    Component { id: notesC; Notes {} }
    Component { id: aimC; Aim {} }
    function toggle() { root.open = !root.open }
    IpcHandler {
        target: "overlay"
        function toggle(): void { root.toggle() }
        function crosshair(): void { store.set("cross", !root.cross) }
    }
    Component.onCompleted: KitHost.register("overlay", root)
    Component.onDestruction: KitHost.unregister("overlay", root)
}
