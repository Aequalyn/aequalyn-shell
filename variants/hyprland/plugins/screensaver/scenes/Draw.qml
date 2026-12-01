// The mark drawn stroke by stroke, held, and taken back the same way.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    readonly property real p: Math.min(1, Math.max(0, 1.6 * (0.5 - 0.5 * Math.cos(s.tau * s.t)) - 0.3))
    Mark { anchors.centerIn: parent; width: s.side * 0.5; color: s.fade(s.col(1), 0.18) }
    Mark { anchors.centerIn: parent; width: s.side * 0.5; color: s.col(0); draw: s.p }
    Word {
        anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.72
        size: s.side * 0.06; color: s.ink; opacity: Math.max(0, s.p - 0.8) * 5
    }
}
