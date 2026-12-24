// The visuals and colour modes of Media (Now Playing on the bar), for a Store plugin with a
// visualizer of its own (KitVisualizer), and what Now Playing is set to, to look the same.
pragma Singleton

import QtQuick
import Quickshell
import "root:/plugins/media"
import "root:/plugins/media/qml/js/Visuals.js" as Visuals
import "root:/plugins/media/qml/js/Colors.js" as Colors
import "root:/plugins/media/qml/js/Schema.js" as Schema

Singleton {
    id: root
    // [{ key, label, about }], in the order Media shows them
    readonly property var styles: Visuals.list.map(v => ({ key: v.key, label: v.label, about: v.about }))
    readonly property var colorModes: Colors.list.map(c => ({ key: c.key, label: c.label, about: c.about }))
    function isWave(style) { return Visuals.isScope(style) }       // needs KitSound's `wave`
    function isSquare(style) { return Visuals.isSquare(style) }    // round ones: as wide as high

    // what Now Playing draws now: Media's settings, and the defaults while it is off
    readonly property var media: MediaHost.svc
    readonly property var nowPlaying: {
        const c = Schema.resolve(null, root.media ? root.media.local : null);
        return { vizStyle: root.media && root.media.styleOverride !== "" ? root.media.styleOverride : c.vizStyle,
                 colorMode: c.colorMode, customColor: c.customColor, customColor2: c.customColor2, glow: c.vizGlow,
                 bars: c.barCount, gain: c.sensitivity, smooth: c.smoothing, fps: c.fps, engine: c.engine };
    }
    // the main colours of the cover that is playing, for the Cover colour mode
    readonly property var coverColors: root.media ? root.media.coverColors : []
    readonly property var borderColors: root.media ? root.media.borderColors : []
}
