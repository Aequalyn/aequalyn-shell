// The mark gliding from edge to edge, a new colour at every wall.
import QtQuick
import ".."
Scene {
    id: s
    Rectangle { anchors.fill: parent; color: s.pal.bg }
    function tri(v) { const f = v % 1; return f < 0.5 ? f * 2 : 2 - f * 2 }   // there and back
    Mark {
        id: m
        width: s.side * 0.22
        x: (s.width - width) * s.tri(3 * s.t)
        y: (s.height - height) * s.tri(5 * s.t + 0.25)
        color: s.col(Math.floor(6 * s.t) % 3)   // 6 walls a loop: whole thirds, so it loops clean
    }
}
