// A ring of segments turning around the mark, lit one after another.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 48
        Item {
            required property int index
            anchors.centerIn: parent; width: 1; height: 1
            rotation: index * 7.5 + 360 * s.t   // a whole turn a loop: no seam
            Rectangle {
                x: s.side * 0.33; y: -2; width: s.side * 0.06; height: 4; radius: 2
                color: s.col(index % 3)
                opacity: 0.15 + 0.85 * Math.max(0, s.wave(2, -index / 48))
            }
        }
    }
    Mark { anchors.centerIn: parent; width: s.side * 0.3; color: s.ink }
}
