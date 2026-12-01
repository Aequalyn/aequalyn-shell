// Dots on a sunflower spiral, turning and breathing around the mark.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 260
        Rectangle {
            required property int index
            readonly property real r: s.side * 0.03 * Math.sqrt(index) * (1 + 0.06 * s.wave(1, index / 260))
            readonly property real a: index * 2.39996 + s.tau * s.t
            x: s.width / 2 + r * Math.cos(a) - width / 2; y: s.height / 2 + r * Math.sin(a) - height / 2
            width: 3 + index / 60; height: width; radius: width / 2
            color: s.col(index % 3); opacity: 0.25 + 0.6 * (1 - index / 260)
        }
    }
    Mark { anchors.centerIn: parent; width: s.side * 0.18; color: s.ink }
}
