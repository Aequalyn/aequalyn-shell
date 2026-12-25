// What moves over a painted look: put over the Canvas that paints it, as large, with the same
// `params`; or over a `subject`, something already drawn, whose words move (liveInk). It costs nothing while nothing in the look is live: no picture, no shader, and the
// clock (LiveClock) stands still.
import QtQuick
import "root:/settings"
import "Live.js" as Moves
import "../Paint.js" as Paint
import "../parts/Surfaces.js" as Surfaces

Item {
    id: root
    property var look: ({})
    property var pal: ({ bg: "#161616", fg: "#e0e0e0", ac: "#ffffff", spectrum: [] })
    property var params: null           // what Paint.paint() was given
    // who paints it, when it is not style/Paint.js: { paint(ctx, params), box(params), clear(params) }
    property var painter: null
    property Item subject: null
    property bool playing: true         // off while its owner is out of sight in its own way

    // as text, so a look that changes in some other way does not make them again
    readonly property string plan: !LiveClock.on ? "[]" : root.subject ? JSON.stringify(Moves.inkMoving(root.look)) : !root.params ? "[]"
        : JSON.stringify(Moves.moving(root.look, root.params, root.painter ? root.painter.clear(root.params) : (Surfaces.byKey[root.params.surface] || {}).noFill === true))
    readonly property var moving: JSON.parse(root.plan)
    readonly property bool seen: root.moving.length > 0 && root.playing && root.visible && root.width > 0
                                 && !!root.Window.window && root.Window.window.visible
    property bool counted: false
    onSeenChanged: root.count(root.seen)
    Component.onCompleted: root.count(root.seen)
    Component.onDestruction: root.count(false)
    function count(v) {
        if (v === root.counted) return
        root.counted = v
        LiveClock.users += v ? 1 : -1
    }
    readonly property var box: root.subject ? ({ x: 0, y: 0, w: Math.max(1, root.width), h: Math.max(1, root.height) })
        : root.params ? (root.painter ? root.painter.box(root.params) : Moves.boxOf(root.params)) : ({ x: 0, y: 0, w: 1, h: 1 })
    readonly property var colours: Moves.coloursOf(root.pal)
    readonly property real speed: Moves.speedOf(root.look)

    Repeater {
        model: root.moving
        delegate: Item {
            id: layer
            required property var modelData
            readonly property var pace: Moves.pace(modelData.kind, root.box)
            anchors.fill: parent

            Canvas {
                id: part
                visible: root.subject === null
                anchors.fill: parent
                renderStrategy: Canvas.Immediate
                property bool drawn: false
                readonly property var params: root.subject || !root.params ? null : Moves.maskOf(root.params, layer.modelData.part)
                onParamsChanged: requestPaint()
                onPaint: {
                    if (!part.params) return
                    if (root.painter) root.painter.paint(getContext("2d"), part.params)
                    else Paint.paint(getContext("2d"), part.params)
                }
                onPainted: part.drawn = true
            }
            ShaderEffectSource {
                id: picture
                sourceItem: root.subject || part
                hideSource: root.subject === null
                visible: false
            }
            ShaderEffect {
                anchors.fill: parent
                visible: (root.subject !== null || part.drawn) && root.counted
                fragmentShader: "live.frag.qsb"
                property var mask: picture
                property real kind: Moves.kinds[layer.modelData.kind].code
                property real time: (LiveClock.time * root.speed) % 4096
                property real travel: (LiveClock.time * root.speed * layer.pace.speed) % layer.pace.period
                property real period: layer.pace.period
                property real strength: Moves.strengthOf(root.look, layer.modelData.part)
                property size size: Qt.size(width, height)
                property rect box: Qt.rect(root.box.x, root.box.y, root.box.w, root.box.h)
                property color light: root.subject ? root.pal.ac : Moves.lightOf(root.pal)
                property color ground: root.subject ? root.pal.bg : "transparent"
                property color c0: root.colours[0]
                property color c1: root.colours[1]
                property color c2: root.colours[2]
                property color c3: root.colours[3]
            }
        }
    }
}
