// The name typed a letter at a time, read, and taken back.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    readonly property real p: 0.5 - 0.5 * Math.cos(s.tau * s.t)
    readonly property int shown: Math.min(8, Math.floor(Math.min(1, s.p * 1.25) * 9))
    Row {
        anchors.centerIn: parent
        spacing: 0
        Word { size: s.side * 0.12; color: s.ink; text: "aequalyn".slice(0, s.shown) }
        Rectangle {
            width: s.side * 0.01; height: s.side * 0.13; y: s.side * 0.01
            color: s.col(0); opacity: s.wave(8) > 0 ? 1 : 0
        }
    }
}
