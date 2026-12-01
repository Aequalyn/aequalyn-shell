// A day in one loop: dawn, noon, dusk and night over the name on the horizon.
import QtQuick
import ".."
Scene {
    id: s
    readonly property real day: 0.5 - 0.5 * Math.cos(s.tau * s.t)
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: s.mode === "mono" ? Qt.hsla(0, 0, 0.05 + 0.25 * s.day, 1) : Qt.hsla(0.6, 0.5, 0.06 + 0.3 * s.day, 1) }
            GradientStop { position: 0.75; color: s.mode === "mono" ? Qt.hsla(0, 0, 0.1 + 0.3 * s.day, 1) : Qt.hsla(0.05 + 0.5 * s.day * 0.1, 0.6, 0.12 + 0.35 * s.day, 1) }
        }
    }
    Rectangle {
        width: s.side * 0.14; height: width; radius: width / 2
        x: s.width / 2 + s.width * 0.38 * Math.sin(s.tau * s.t - Math.PI / 2) * -1 - width / 2
        y: s.height * 0.72 - s.height * 0.5 * s.day - height / 2
        color: s.mode === "mono" ? "#f0f0f0" : Qt.hsla(0.12 - 0.08 * (1 - s.day), 0.9, 0.6, 1)
    }
    Rectangle { y: s.height * 0.72; width: s.width; height: s.height * 0.28; color: s.pal.bg }
    Word { anchors.horizontalCenter: parent.horizontalCenter; y: s.height * 0.76; size: s.side * 0.09; color: s.ink }
}
