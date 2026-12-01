// Soft blobs rising and melting into each other around the mark.
// (Each blob is a radial glow, so they blend where they meet: no effects module needed.)
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    Repeater {
        model: 9
        Rectangle {
            required property int index
            width: s.side * (0.34 + 0.08 * (index % 3)); height: width; radius: width / 2
            x: s.width * (0.15 + 0.7 * ((index * 0.6180339) % 1)) + s.width * 0.08 * s.wave(1, index / 9) - width / 2
            y: s.height * (0.5 + 0.38 * s.wave(1, index / 9 + 0.25)) - height / 2
            color: "transparent"
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: s.fade(s.col(index % 3, index / 9), 0.85) }
                GradientStop { position: 1; color: "transparent" }
            }
            Rectangle {
                anchors.fill: parent; radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: s.fade(s.pal.bg, 0.0) }
                    GradientStop { position: 0.5; color: s.fade(s.col(index % 3, index / 9), 0.5) }
                    GradientStop { position: 1; color: s.fade(s.pal.bg, 0.0) }
                }
            }
        }
    }
    Mark { anchors.centerIn: parent; width: s.side * 0.28; color: s.ink }
}
