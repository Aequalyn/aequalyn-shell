// The mark breathing in a soft light that breathes with it.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {  // a round glow: soft rings, smaller and brighter towards the middle
        model: 7
        Rectangle {
            required property int index
            anchors.centerIn: parent
            width: s.side * (0.95 - index * 0.1) * (1 + 0.08 * s.wave(1)); height: width; radius: width / 2
            color: s.fade(s.col(index < 4 ? 1 : 0), 0.05 + 0.012 * index)
        }
    }
    Mark {
        anchors.centerIn: parent
        width: s.side * (0.42 + 0.03 * s.wave(1)); color: s.col(0)
        opacity: 0.8 + 0.2 * s.wave(1)
    }
}
