// How loud the sound playing on the computer is, low notes to high, for a visualizer in the
// display half of a split Store plugin that declares "needs": {"sound": true}. Only levels:
// at most 64 numbers a frame, never the sound itself. Media's own helper (cava, else a
// built-in analyzer) listens, and only while `active` and something plays.
//
//   KitSound { id: sound; active: root.shown; bars: 48 }
//   KitVisualizer { levels: sound.levels; vizStyle: "bars"; theme: root.theme }
//
// One KitSound serves any number of visuals, on any number of screens.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Scope {
    id: sound
    property bool active: true
    // listen all the time, also to what no media player tells of (a game, a call). It costs a
    // little even in silence; otherwise it listens only while a player says it plays
    property bool always: false
    property int bars: 32               // 6..64
    property int fps: 30                // 15..60
    property int gain: 100              // 25..400, percent
    property int smooth: 60             // 0..100
    property string engine: "auto"      // auto | cava | builtin
    property bool wave: false           // the shape of the sound (-1..1) for styles that draw it
    // the numbers: 0..1 per band, or -1..1 per point with `wave`; empty in silence
    property var levels: []
    readonly property bool playing: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool running: helper.running
    readonly property bool failed: sound.failures >= 6

    property int failures: 0
    property bool gone: false
    readonly property bool wanted: sound.active && !sound.gone && !sound.failed && (sound.always || sound.playing)
    function whole(v, lo, hi, d) { const n = Math.round(Number(v)); return isFinite(n) ? Math.max(lo, Math.min(hi, n)) : d }
    readonly property var args: ["--mode", sound.wave ? "scope" : "spectrum",
        "--engine", ["cava", "builtin"].indexOf(sound.engine) >= 0 ? sound.engine : "auto",
        "--bars", String(sound.whole(sound.bars, 6, 64, 32)), "--fps", String(sound.whole(sound.fps, 15, 60, 30)),
        "--gain", String(sound.whole(sound.gain, 25, 400, 100)), "--smooth", String(sound.whole(sound.smooth, 0, 100, 60))]
    readonly property string key: sound.args.join(" ")

    onWantedChanged: sound.wanted ? start.restart() : sound.stop()
    onActiveChanged: if (sound.active) sound.failures = 0
    onKeyChanged: { sound.failures = 0; if (helper.running) helper.running = false; if (sound.wanted) start.restart() }
    onWaveChanged: sound.levels = []
    Component.onCompleted: if (sound.wanted) start.restart()
    Component.onDestruction: { sound.gone = true; helper.running = false }

    function stop() { start.stop(); helper.running = false; fall.start() }
    function take(line) {
        const parts = String(line).trim().split(" ");
        if (parts.length < 2 || parts.length > 64) return;
        const out = [];
        let peak = 0;
        for (const p of parts) {
            const v = parseInt(p, 10) / 100;
            if (isNaN(v)) return;
            out.push(Math.max(sound.wave ? -1 : 0, Math.min(1, v)));
            peak = Math.max(peak, Math.abs(v));
        }
        sound.failures = 0;
        fall.stop();
        // silence draws nothing, so nothing is painted for it
        if (peak > 0) sound.levels = out;
        else if (sound.levels.length > 0) sound.levels = [];
    }

    // (also gathers the changes of a slider into one start)
    Timer {
        id: start
        interval: 200
        onTriggered: {
            if (!sound.wanted) return;
            if (helper.running) { start.restart(); return; }     // the one before is still ending
            helper.command = ["/usr/bin/python3", "-I", "-S", helper.path].concat(sound.args);
            helper.running = true;
        }
    }
    // the bars sink when the music stops
    Timer {
        id: fall
        interval: 33
        repeat: true
        onTriggered: {
            const next = sound.levels.map(v => v * 0.78);
            if (next.some(v => Math.abs(v) > 0.01)) sound.levels = next;
            else { sound.levels = []; fall.stop(); }
        }
    }
    Process {
        id: helper
        readonly property string path: decodeURIComponent(String(Qt.resolvedUrl("../media/helper/viz.py")).replace(/^file:\/\//, ""))
        clearEnvironment: true
        environment: ({ LANG: "C.UTF-8", LC_ALL: "C.UTF-8", PATH: "/usr/bin", HOME: Quickshell.env("HOME") || "",
                        XDG_RUNTIME_DIR: Quickshell.env("XDG_RUNTIME_DIR") || "", PYTHONDONTWRITEBYTECODE: "1" })
        stdout: SplitParser { onRead: line => { if (sound.wanted) sound.take(line) } }
        onExited: {
            if (!sound.wanted) return;
            if (!start.running) { sound.failures++; fall.start(); again.restart(); }
        }
    }
    Timer { id: again; interval: 1500; onTriggered: if (sound.wanted && !helper.running) start.restart() }
}
