// The a's ring passing in front of a light, its corona flaring as it covers it.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    readonly property real d: s.side * 0.36
    Repeater {  // the corona: soft rings, flaring as the light is covered
        model: 6
        Rectangle {
            required property int index
            anchors.centerIn: parent
            width: s.d * (1.1 + (0.12 + 0.08 * (0.5 + 0.5 * Math.cos(s.tau * s.t))) * (6 - index)); height: width; radius: width / 2
            color: s.fade(s.col(0), 0.07)
        }
    }
    Rectangle { anchors.centerIn: parent; width: s.d; height: width; radius: width / 2; color: s.ink }
    Rectangle {
        x: s.width / 2 - width / 2 + s.d * 1.2 * Math.sin(s.tau * s.t); y: s.height / 2 - height / 2
        width: s.d; height: width; radius: width / 2; color: s.pal.bg
        border.width: s.d * 0.09; border.color: s.col(0)
    }
}
