// Dust drifting through a beam of light, the name in the beam.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Rectangle {
        anchors.centerIn: parent; width: s.width * 0.5; height: s.height * 1.4; rotation: 20
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: s.fade(s.col(1), 0.12) }
            GradientStop { position: 1; color: "transparent" } }
    }
    Repeater {
        model: 90
        Rectangle {
            required property int index
            readonly property real hx: (index * 0.6180339) % 1
            x: s.width * s.wrap(hx, (index % 3) + 1) + 20 * s.wave(2, hx)
            y: s.height * ((index * 0.7548776) % 1) + 30 * s.wave(1, hx)
            width: 2 + index % 3; height: width; radius: width / 2
            color: s.ink; opacity: 0.15 + 0.4 * Math.abs(s.wave(2, hx))
        }
    }
    Word { anchors.centerIn: parent; size: s.side * 0.1; color: s.ink; opacity: 0.85 }
}
