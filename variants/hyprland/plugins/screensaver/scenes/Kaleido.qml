// Eight marks turned about the centre: a rosette that turns while each mark turns back.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Item {
        anchors.centerIn: parent; width: s.side; height: s.side
        rotation: 360 * s.t
        Repeater {
            model: 8
            Item {
                required property int index
                anchors.fill: parent
                rotation: index * 45
                Mark {
                    x: parent.width / 2 - width / 2; y: parent.height * 0.12
                    width: s.side * 0.22; rotation: -720 * s.t
                    color: s.col(index % 3, index / 8); opacity: 0.75
                }
            }
        }
    }
    Mark { anchors.centerIn: parent; width: s.side * 0.16; color: s.ink }
}
