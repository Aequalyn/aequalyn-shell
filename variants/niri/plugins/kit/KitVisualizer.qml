// One of Now Playing's visuals, drawn from KitSound's levels, any size. `zoom` draws it that
// many times bigger than on the bar, lines, dots and gaps with it.
//
//   KitVisualizer { levels: sound.levels; theme: root.theme; vizStyle: "wave"; colorMode: "palette"; count: 48 }
//
// KitVisuals has the styles and colour modes, and what Now Playing is set to.
import QtQuick
import "root:/plugins/media/qml/bar" as MediaBar

MediaBar.Visualizer {
    id: v
    property var theme: null       // the shell's palette, or one with the same names
    function hexOf(c) {
        const q = Qt.color(c), h = x => ("0" + Math.round(x * 255).toString(16)).slice(-2);
        return "#" + h(q.r) + h(q.g) + h(q.b);
    }
    foreground: v.theme ? v.theme.textPrimary : "white"
    accent: v.theme ? v.theme.accentPrimary : v.foreground
    themeColors: v.theme ? [v.theme.accentPrimary, v.theme.accentCyan, v.theme.accentGreen, v.theme.accentOrange,
                            v.theme.accentRed, v.theme.textPrimary].filter(c => c !== undefined).map(c => v.hexOf(c)) : []
    borderColors: v.theme && (v.theme.borderColors || []).length > 0 ? v.theme.borderColors.map(c => v.hexOf(c))
                : KitVisuals.borderColors.length > 0 ? KitVisuals.borderColors : v.themeColors.slice(0, 2)
    coverColors: KitVisuals.coverColors
}
