// The time, large and quiet, a ring of seconds around the mark.
import QtQuick
import ".."
import "root:/i18n"
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: s.now = new Date() }
    Repeater {
        model: 60
        Item {
            required property int index
            anchors.centerIn: parent; width: 1; height: 1; rotation: index * 6 - 90
            Rectangle {
                x: s.side * 0.3; y: -1.5; width: s.side * (index % 5 ? 0.02 : 0.04); height: 3; radius: 1.5
                color: index <= s.now.getSeconds() ? s.col(0) : s.fade(s.ink, 0.15)
            }
        }
    }
    Mark { anchors.horizontalCenter: parent.horizontalCenter; y: s.height / 2 - s.side * 0.16; width: s.side * 0.16; color: s.col(1) }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter; y: s.height / 2 + s.side * 0.02
        text: Tr.maybe(Qt.formatTime(s.now, "hh:mm")); color: s.ink
        font.family: "Aequalyn"; font.pixelSize: s.side * 0.11
    }
}
