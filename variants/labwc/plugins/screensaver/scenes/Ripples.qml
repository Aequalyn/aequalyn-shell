// Rings spreading out from the mark and fading as they go.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 8
        Rectangle {
            required property int index
            readonly property real p: s.wrap(index / 8, 2)
            anchors.centerIn: parent
            width: s.side * (0.2 + 1.4 * p); height: width; radius: width / 2
            color: "transparent"; border.width: 2 + 4 * (1 - p); border.color: s.col(index % 3)
            opacity: (1 - p) * 0.8
        }
    }
    Mark { anchors.centerIn: parent; width: s.side * 0.28; color: s.ink }
}
