// Rings rushing towards you out of the dark, the mark at the end of the tunnel.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 14
        Rectangle {
            required property int index
            readonly property real depth: s.wrap(index / 14, 2)
            anchors.centerIn: parent
            width: s.side * 0.08 / Math.max(0.04, 1 - depth); height: width; radius: width * 0.18
            rotation: 45 * depth
            color: "transparent"; border.width: 2 + 6 * depth; border.color: s.col(index % 3)
            opacity: depth < 0.06 ? depth / 0.06 : (1 - depth) * 1.2
        }
    }
    Mark { anchors.centerIn: parent; width: s.side * 0.12; color: s.ink }
}
