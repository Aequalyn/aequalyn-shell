// Marks of many sizes rising past each other, the near ones faster.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 36
        Mark {
            required property int index
            readonly property int depth: index % 3
            readonly property real hx: (index * 0.6180339) % 1
            width: s.side * (0.05 + 0.05 * depth)
            x: s.width * hx - width / 2 + 20 * s.wave(1, hx)
            y: s.height * (1.15 - 1.3 * s.wrap((index * 0.7548776) % 1, depth + 1))
            color: s.col(depth); opacity: 0.25 + 0.3 * depth
        }
    }
}
