// A field of squares lit by a wave that spreads out from the mark.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    readonly property int cols: 32
    readonly property int rows: Math.ceil(cols * height / width)
    Repeater {
        model: s.cols * s.rows
        Rectangle {
            required property int index
            readonly property real cx: (index % s.cols + 0.5) / s.cols - 0.5
            readonly property real cy: ((Math.floor(index / s.cols) + 0.5) / s.rows - 0.5) * s.height / s.width
            readonly property real d: Math.sqrt(cx * cx + cy * cy)
            readonly property real cell: s.width / s.cols
            x: (index % s.cols) * cell + cell * 0.2; y: Math.floor(index / s.cols) * cell + cell * 0.2
            width: cell * 0.6 * (0.4 + 0.6 * (0.5 + 0.5 * s.wave(2, -d * 2))); height: width; radius: 2
            color: s.col(Math.floor(d * 6) % 3); opacity: 0.15 + 0.5 * (0.5 + 0.5 * s.wave(2, -d * 2))
        }
    }
    Mark { anchors.centerIn: parent; width: s.side * 0.3; color: s.ink }
}
