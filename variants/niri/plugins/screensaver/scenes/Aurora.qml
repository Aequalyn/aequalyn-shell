// Bands of light drifting across the sky above the name.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 5
        Rectangle {
            required property int index
            width: s.width * 1.6; height: s.height * 0.28
            x: -s.width * 0.3 + s.width * 0.15 * s.wave(1, index / 5)
            y: s.height * (0.08 + 0.1 * index) + s.height * 0.04 * s.wave(2, index / 7)
            rotation: -8 + 6 * s.wave(1, index / 3)
            opacity: 0.6
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: s.fade(s.col(index, index / 10), 0.8) }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }
    Word {
        anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.75
        size: s.side * 0.09; color: s.ink; opacity: 0.85
    }
}
