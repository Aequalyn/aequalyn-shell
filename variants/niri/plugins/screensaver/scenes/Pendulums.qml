// A row of pendulums of whole-number swings: they drift apart into waves and meet again.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 15
        Item {
            required property int index
            x: s.width * (index + 0.5) / 15; y: s.height * 0.12
            rotation: 28 * Math.sin(s.tau * (10 + index) * s.t)
            Rectangle { x: -1; width: 2; height: s.height * (0.45 + index * 0.012); color: s.fade(s.ink, 0.25) }
            Rectangle {
                x: -width / 2; y: s.height * (0.45 + index * 0.012) - width / 2
                width: s.side * 0.035; height: width; radius: width / 2; color: s.col(index % 3)
            }
        }
    }
    Word { anchors.horizontalCenter: parent.horizontalCenter; y: s.height * 0.82; size: s.side * 0.07; color: s.ink }
}
