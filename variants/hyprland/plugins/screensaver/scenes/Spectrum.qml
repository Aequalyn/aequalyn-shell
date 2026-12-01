// The whole wheel of colours turning slowly behind a white mark.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.hsla(s.t % 1, 0.6, 0.18, 1) }
            GradientStop { position: 1; color: Qt.hsla((s.t + 0.33) % 1, 0.6, 0.12, 1) }
        }
        opacity: s.mode === "mono" ? 0 : 1
    }
    Rectangle { anchors.fill: parent; color: s.pal.bg; opacity: s.mode === "mono" ? 1 : 0 }
    Mark { anchors.centerIn: parent; width: s.side * 0.42; color: "white"; opacity: 0.92 }
    Word {
        anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.7
        size: s.side * 0.06; color: "white"; opacity: 0.6
    }
}
