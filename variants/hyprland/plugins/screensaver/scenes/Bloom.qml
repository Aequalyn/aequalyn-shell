// Petals opening and closing around the mark, turning as they do.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Item {
        anchors.centerIn: parent; width: s.side; height: s.side; rotation: 120 * s.wave(1)
        Repeater {
            model: 24
            Rectangle {
                required property int index
                readonly property real open: 0.6 + 0.4 * s.wave(1, index % 2 ? 0.5 : 0)
                x: parent.width / 2 - width / 2; y: parent.height / 2 - height
                width: s.side * 0.09; height: s.side * 0.36 * open; radius: width / 2
                transformOrigin: Item.Bottom; rotation: index * 15
                color: s.fade(s.col(index % 3, index / 24), 0.5)
            }
        }
    }
    Mark { anchors.centerIn: parent; width: s.side * 0.2; color: s.ink }
}
