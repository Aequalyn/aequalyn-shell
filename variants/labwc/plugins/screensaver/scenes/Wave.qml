// The name's letters bobbing one after another, a wave running through the word.
import QtQuick
import ".."
import "root:/i18n"
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Row {
        anchors.centerIn: parent
        Repeater {
            model: 8
            Text {
                required property int index
                text: Tr.maybe("aequalyn"[index])
                font.family: "Aequalyn"; font.pixelSize: s.side * 0.14
                color: s.col(index % 3, index / 8)
                transform: Translate { y: -s.side * 0.05 * s.wave(2, -index / 8) }
            }
        }
    }
}
