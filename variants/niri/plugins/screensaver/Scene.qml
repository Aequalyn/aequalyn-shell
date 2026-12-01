// What every screensaver scene is: `t` runs from 0 to 1 and starts again, and every scene draws
// only periodic functions of it (whole turns, whole waves, positions that wrap), so its last
// frame is its first and the loop never shows a seam. Colours come from `pal` and `mode`:
// theme (the theme's accent, cyan and green), colour (hues that turn with t) or mono (greys).
import QtQuick

Item {
    id: scene
    anchors.fill: parent
    property real t: 0
    property var pal: ({ bg: "#05080a", a: "#4fc1b0", b: "#6fb7d8", c: "#99c14f", ink: "#e0e1e5" })
    property string mode: "theme"
    readonly property real tau: Math.PI * 2
    readonly property real side: Math.min(width, height)

    // a wave with whole periods over the loop: k periods, shifted by `at` (0..1)
    function wave(k, at) { return Math.sin(tau * (k * t + (at || 0))) }
    // a position that slides k times across 0..1 over the loop and wraps
    function wrap(start, k) { const v = (start + k * t) % 1; return v < 0 ? v + 1 : v }
    // colour i (0, 1, 2) of the scene, as its mode wants it; `shift` moves a hue along
    function col(i, shift) {
        if (mode === "mono") return Qt.hsla(0, 0, 0.55 + 0.15 * i, 1)
        if (mode === "color") return Qt.hsla(((i / 3 + (shift || 0) + t) % 1 + 1) % 1, 0.72, 0.62, 1)
        return [pal.a, pal.b, pal.c][((i % 3) + 3) % 3]
    }
    // a colour (a theme's "#rrggbb" or a color) at opacity a
    function fade(c, a) { const q = Qt.lighter(c, 1.0); return Qt.rgba(q.r, q.g, q.b, a) }
    readonly property color ink: mode === "mono" ? "#e8e8e8" : pal.ink
}
