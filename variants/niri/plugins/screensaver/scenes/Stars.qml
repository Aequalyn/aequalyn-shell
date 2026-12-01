// A sky of stars twinkling, the name faint beneath it.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 160
        Rectangle {
            required property int index
            readonly property real hx: ((index * 0.6180339) % 1)
            readonly property real hy: ((index * 0.7548776) % 1)
            x: hx * s.width; y: hy * s.height
            width: 1.5 + (index % 3); height: width; radius: width / 2
            color: index % 7 === 0 ? s.col(index % 3) : s.ink
            opacity: 0.25 + 0.75 * Math.abs(s.wave(1 + index % 4, hx))
        }
    }
    Word { anchors.centerIn: parent; size: s.side * 0.12; color: s.ink; opacity: 0.12 + 0.06 * s.wave(1) }
}
