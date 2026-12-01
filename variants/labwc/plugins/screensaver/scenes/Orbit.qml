// Small marks circling a large one on three rings, each at its own whole number of turns.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Mark { anchors.centerIn: parent; width: s.side * 0.3; color: s.col(0) }
    Repeater {
        model: 18
        Mark {
            required property int index
            readonly property int ring: index % 3
            readonly property real r: s.side * (0.28 + 0.1 * ring)
            readonly property real a: s.tau * ((index / 18) + (ring + 1) * (ring % 2 ? -1 : 1) * s.t)
            width: s.side * (0.05 - 0.01 * ring)
            x: s.width / 2 + r * Math.cos(a) - width / 2
            y: s.height / 2 + r * Math.sin(a) - height / 2
            color: s.col(ring + 1); opacity: 0.85 - 0.2 * ring
        }
    }
}
