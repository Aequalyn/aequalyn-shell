// The name's letters falling in columns, like rain.
import QtQuick
import ".."
import "root:/i18n"
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    readonly property string word: "aequalyn"
    Repeater {
        model: 48 * 3
        Text {
            required property int index
            readonly property int column: index % 48
            readonly property real start: ((index * 0.381966) % 1)
            x: s.width * (column + 0.5) / 48
            y: s.height * (s.wrap(start, 1 + (index % 3)) * 1.2 - 0.1)
            text: Tr.maybe(s.word[(index + column) % 8])
            font.family: "Aequalyn"; font.pixelSize: s.side * 0.03
            color: s.col(column % 3); opacity: 0.2 + 0.6 * (1 - s.wrap(start, 1 + (index % 3)))
        }
    }
    Word { anchors.centerIn: parent; size: s.side * 0.1; color: s.ink }
}
