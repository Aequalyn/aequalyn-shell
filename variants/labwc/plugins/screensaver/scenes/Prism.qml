// Three bands of light turning through each other: where they cross, they add up.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 3
        Rectangle {
            required property int index
            anchors.centerIn: parent
            width: s.side * 1.2; height: s.side * 0.22
            rotation: index * 60 + 360 * s.t * (index % 2 ? -1 : 1)
            color: s.fade(s.col(index), 0.55)
        }
    }
    Mark { anchors.centerIn: parent; width: s.side * 0.3; color: s.ink }
}
