// Rows of dots rising and falling as waves, the mark riding them.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 12 * 40
        Rectangle {
            required property int index
            readonly property int row: Math.floor(index / 40)
            readonly property int c: index % 40
            x: s.width * (c + 0.5) / 40 - width / 2
            y: s.height * (0.5 + row * 0.04) + s.height * 0.03 * s.wave(2, c / 40 + row / 12)
            width: 4; height: 4; radius: 2
            color: s.col(row % 3); opacity: 0.25 + 0.06 * row
        }
    }
    Mark {
        anchors.horizontalCenter: parent.horizontalCenter
        y: s.height * 0.28 + s.height * 0.03 * s.wave(2, 0.5)
        rotation: 4 * s.wave(2, 0.25)
        width: s.side * 0.3; color: s.ink
    }
}
