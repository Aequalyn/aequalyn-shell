// The mark as a neon sign: a glow that hums, and its reflection on the floor.
// (The glow is the mark drawn wider and fainter beneath itself: no effects module needed.)
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    readonly property real hum: 0.85 + 0.1 * s.wave(3) + 0.05 * s.wave(11)
    Item {
        id: sign
        anchors.horizontalCenter: parent.horizontalCenter; y: s.height * 0.22
        width: s.side * 0.42; height: width * 200 / 320
        Repeater {
            model: [3.2, 2.4, 1.7]
            Mark { required property real modelData; anchors.fill: parent; weight: modelData; color: s.col(0); opacity: 0.07 * s.hum }
        }
        Mark { anchors.fill: parent; color: Qt.lighter(s.col(0), 1.35); opacity: s.hum }
    }
    Item {
        anchors.horizontalCenter: parent.horizontalCenter; y: sign.y + sign.height * 2.15
        width: sign.width; height: sign.height; opacity: s.hum * 0.16
        transform: Scale { yScale: -0.6; origin.y: 0 }
        Mark { anchors.fill: parent; weight: 1.8; color: s.col(0) }
    }
}
