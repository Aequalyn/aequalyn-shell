// The screensaver: after a while without input, one of the scenes in scenes/ fills every
// screen, fading in; any key or move of the mouse fades it out. Chosen in Control Center ->
// Look -> Screensaver: one scene or a random one (changing every few minutes), the colours,
// how long to wait, a clock. It uses the Wayland idle protocol (ext-idle-notify), which
// Hyprland, niri and labwc all have, and it waits while something inhibits idling (a video).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/kit"
import "Scenes.js" as Scenes
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    KitStore {
        id: store
        pluginId: "screensaver"
        defaults: ({ enabled: true, minutes: 5, scene: "random", change: 3, colors: "scene", clock: false })
    }
    readonly property var settingsStore: store

    property bool showing: false
    property bool manual: false          // started by hand (a preview): any key or click ends it
    property string scene: ""
    readonly property var info: Scenes.byId(root.scene) || Scenes.list[0]
    readonly property string colors: String(store.get("colors"))
    readonly property string mode: colors === "scene" ? info.mode : colors
    readonly property var pal: ({
        bg: theme ? Qt.darker(theme.bgBase, 2.2) : "#05080a",
        a: theme ? theme.accentPrimary : "#4fc1b0",
        b: theme ? theme.accentCyan : "#6fb7d8",
        c: theme ? theme.accentGreen : "#99c14f",
        ink: theme ? theme.textPrimary : "#e0e1e5"
    })

    function chosen() {
        const s = String(store.get("scene"))
        return Scenes.byId(s) ? s : Scenes.pick(root.scene)
    }
    property double startedAt: 0
    function start(id, byHand) {
        root.startedAt = Date.now()
        root.scene = Scenes.byId(id) ? id : root.chosen()
        root.manual = !!byHand
        root.showing = true
        changeTimer.restart()
    }
    function stop() { root.showing = false; root.manual = false }

    IdleMonitor {
        id: idle
        enabled: store.loaded && store.get("enabled") !== false
        respectInhibitors: true
        timeout: Math.max(1, Number(store.get("minutes")) || 5) * 60
        onIsIdleChanged: { if (isIdle) root.start(""); else if (!root.manual) root.stop() }
    }
    // random: a new scene every few minutes, never the one just shown
    Timer {
        id: changeTimer
        interval: Math.max(1, Number(store.get("change")) || 3) * 60000
        repeat: true
        running: root.showing && !Scenes.byId(String(store.get("scene")))
        onTriggered: root.scene = Scenes.pick(root.scene)
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: root.showing || fade.opacity > 0
            color: "black"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "aequalyn-screensaver"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.showing && root.manual ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // one loop of the scene: t from 0 to 1, again and again, only while it shows
            property real t: 0
            NumberAnimation on t {
                from: 0; to: 1; loops: Animation.Infinite
                duration: root.info.period
                running: win.visible
            }

            Item {
                id: fade
                anchors.fill: parent
                opacity: root.showing ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.showing ? 1500 : 500; easing.type: Easing.InOutQuad } }
                focus: true
                Keys.onPressed: event => { if (root.manual) root.stop(); event.accepted = true }

                // the scene; a new one fades in from black
                Repeater {
                    model: [root.scene]
                    Loader {
                        required property string modelData
                        anchors.fill: parent
                        source: modelData ? "scenes/" + Scenes.file(modelData) + ".qml" : ""
                        opacity: 0
                        Component.onCompleted: opacity = 1
                        Behavior on opacity { NumberAnimation { duration: 1200 } }
                        onLoaded: {
                            item.t = Qt.binding(() => win.t)
                            item.pal = Qt.binding(() => root.pal)
                            item.mode = Qt.binding(() => root.mode)
                        }
                    }
                }
                Text {
                    visible: store.get("clock") === true && root.scene !== "clock"
                    anchors { right: parent.right; bottom: parent.bottom; margins: 40 }
                    property date now: new Date()
                    Timer { interval: 10000; running: parent.visible; repeat: true; triggeredOnStart: true; onTriggered: parent.now = new Date() }
                    text: Tr.maybe(Qt.formatTime(now, "hh:mm"))
                    color: root.pal.ink; opacity: 0.6
                    font.family: "Aequalyn"; font.pixelSize: 36
                }
                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.BlankCursor
                    property point first: Qt.point(-1, -1)
                    Connections { target: root; function onShowingChanged() { pointer.first = Qt.point(-1, -1) } }
                    onPositionChanged: mouse => {
                        if (Date.now() - root.startedAt < 1200) return   // the hand that pressed Preview
                        if (first.x < 0) { first = Qt.point(mouse.x, mouse.y); return }
                        if (Math.abs(mouse.x - first.x) + Math.abs(mouse.y - first.y) > 12) root.stop()
                    }
                    onPressed: root.stop()
                }
            }
        }
    }

    IpcHandler {
        target: "screensaver"
        // start it now: a scene's id, or "" for the one chosen in the Control Center
        function start(scene: string): string { root.start(scene, true); return root.scene }
        function stop(): void { root.stop() }
        function list(): string { return JSON.stringify(Scenes.list) }
    }
}
