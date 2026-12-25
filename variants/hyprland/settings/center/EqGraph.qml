// The equaliser's graph: ten bands to drag up and down over the curve they make together.
// A band goes back to 0 with a double click. The wheel scrolls the page, so nothing changes by accident.
import QtQuick
import QtQuick.Layouts
import "root:/plugins/sound/js/Equalizer.js" as Equalizer

Item {
    id: g
    property var bands: []
    signal moved(int band, real value)

    Layout.fillWidth: true
    implicitHeight: 250
    readonly property bool ccPart: true
    readonly property real above: 26             // the numbers above
    readonly property real tall: height - above - 26
    function yOf(v) { return g.above + (1 - (v + Equalizer.most) / (2 * Equalizer.most)) * g.tall }
    onBandsChanged: curve.requestPaint()

    Repeater {
        model: [12, 6, 0, -6, -12]
        delegate: Rectangle {
            required property int modelData
            y: Math.round(g.yOf(modelData))
            width: g.width
            height: 1
            color: Cc.alpha(Cc.theme.textPrimary, modelData === 0 ? 0.20 : 0.07)
        }
    }
    Canvas {
        id: curve
        anchors.fill: parent
        readonly property color ink: Cc.theme.accentPrimary
        onInkChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            const c = getContext("2d")
            c.reset()
            if (width < 10 || g.bands.length !== Equalizer.freqs.length) return
            c.beginPath()
            for (let px = 0; px <= width; px += 3) {
                const y = g.yOf(Math.max(-14, Math.min(14, Equalizer.response(g.bands, Equalizer.frequency(px / width)))))
                if (px === 0) c.moveTo(px, y); else c.lineTo(px, y)
            }
            c.lineWidth = 2.5
            c.lineJoin = "round"
            c.strokeStyle = ink
            c.stroke()
            c.lineTo(width, g.yOf(0))
            c.lineTo(0, g.yOf(0))
            c.closePath()
            c.fillStyle = Qt.rgba(ink.r, ink.g, ink.b, 0.13)
            c.fill()
        }
    }
    Repeater {
        model: Equalizer.freqs
        delegate: Item {
            id: band
            required property int index
            required property int modelData
            readonly property real value: g.bands[index] || 0
            readonly property bool lit: area.containsMouse || area.pressed
            width: g.width / 10
            height: g.height
            x: Equalizer.x(modelData) * g.width - width / 2
            Accessible.role: Accessible.Slider
            Accessible.name: Equalizer.hertz(modelData) + " Hz"

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: g.above
                width: 2
                height: g.tall
                color: Cc.alpha(Cc.theme.textPrimary, band.lit ? 0.22 : 0.08)
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: g.yOf(band.value) - height / 2
                width: band.lit ? 20 : 16
                height: width
                radius: width / 2
                color: Cc.theme.accentPrimary
                border.color: Cc.theme.bgSurface
                border.width: 2
                Behavior on width { NumberAnimation { duration: 90 } }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 2
                text: Equalizer.decibel(band.value)
                color: band.value !== 0 || band.lit ? Cc.theme.accentPrimary : Cc.quiet
                font.family: Cc.mono
                font.pixelSize: 12
                font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                text: Equalizer.hertz(band.modelData)
                color: Cc.quiet
                font.family: Cc.mono
                font.pixelSize: 12
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.SizeVerCursor
                property real last: 0
                property bool reset: false
                function follow(y) {
                    const v = Equalizer.clamp((0.5 - (y - g.above) / g.tall) * 2 * Equalizer.most)
                    if (v !== last) { last = v; g.moved(band.index, v) }
                }
                onPressed: m => { reset = false; last = band.value; follow(m.y) }
                onPositionChanged: m => { if (pressed && !reset) follow(m.y) }
                onDoubleClicked: { reset = true; if (band.value !== 0) g.moved(band.index, 0) }
            }
        }
    }
}
