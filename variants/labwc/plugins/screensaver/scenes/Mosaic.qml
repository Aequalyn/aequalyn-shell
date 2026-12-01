// Tiles turning colour in waves, the name set into them.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    readonly property int cols: 24
    readonly property int rows: Math.ceil(cols * height / width)
    Repeater {
        model: s.cols * s.rows
        Rectangle {
            required property int index
            readonly property int cx: index % s.cols
            readonly property int cy: Math.floor(index / s.cols)
            readonly property real cell: s.width / s.cols
            x: cx * cell + 1; y: cy * cell + 1; width: cell - 2; height: cell - 2; radius: 3
            color: s.col((cx + cy) % 3, (cx - cy) / 48)
            opacity: 0.12 + 0.28 * (0.5 + 0.5 * s.wave(1, (cx + cy * 0.6) / 24))
        }
    }
    Word { anchors.centerIn: parent; size: s.side * 0.13; color: s.ink }
}
