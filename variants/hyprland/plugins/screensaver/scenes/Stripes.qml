// Stripes sliding past at a slant, the mark standing still in the middle of them.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Item {
        anchors.centerIn: parent; width: s.width * 2; height: s.height * 2; rotation: -30
        readonly property real gap: s.side * 0.08
        Repeater {
            model: Math.ceil(s.width * 2 / (s.side * 0.08)) + 2
            Rectangle {
                required property int index
                x: (index - 1) * s.side * 0.08 + s.side * 0.08 * s.wrap(0, 4)
                width: s.side * 0.03; height: parent.height
                color: s.col(index % 3); opacity: 0.22
            }
        }
    }
    Rectangle { anchors.centerIn: parent; width: s.side * 0.56; height: s.side * 0.4; radius: 20; color: s.pal.bg }
    Mark { anchors.centerIn: parent; width: s.side * 0.4; color: s.ink }
}
