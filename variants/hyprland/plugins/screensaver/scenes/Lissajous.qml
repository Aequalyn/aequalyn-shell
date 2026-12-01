// A trail of light tracing a Lissajous figure (whole-number ratios: it closes on itself).
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 120
        Rectangle {
            required property int index
            readonly property real u: s.t - index / 1200
            x: s.width / 2 + s.width * 0.36 * Math.sin(s.tau * 3 * u) - width / 2
            y: s.height / 2 + s.height * 0.34 * Math.sin(s.tau * 2 * u + Math.PI / 4) - height / 2
            width: 10 * (1 - index / 120) + 2; height: width; radius: width / 2
            color: s.col(0, -index / 400); opacity: 1 - index / 120
        }
    }
    Mark { anchors.centerIn: parent; width: s.side * 0.2; color: s.ink; opacity: 0.5 }
}
