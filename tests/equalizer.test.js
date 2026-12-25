// The equaliser (plugins/sound/js/Equalizer.js): what choosing a preset and moving a band change,
// and the curve. That aequalyn-sound's bands are the same is checked when it is next to this
// repository. And that every session has the same Sound page.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const eq = (a, b, msg) => { assert.deepStrictEqual(a, b, msg); n++; };
const root = path.join(__dirname, "..");
const read = (v, f) => fs.readFileSync(path.join(root, "variants", v, f), "utf8");
const names = ["freqs", "most", "q", "presets", "preset", "label", "clamp", "choose", "move", "x", "frequency", "response", "hertz", "decibel"];
const E = new Function(read("hyprland", "plugins/sound/js/Equalizer.js").replace(".pragma library", "") + "; return {" + names.join(",") + "};")();

for (const p of E.presets) ok(p.bands.length === E.freqs.length && p.bands.every(b => b === E.clamp(b)), p.key + ": a number for each band, within reach");
eq(new Set(E.presets.map(p => p.key)).size, E.presets.length, "no preset twice");

let s = { on: true, preset: "flat", bands: E.preset("flat").bands.slice(), own: E.preset("flat").bands.slice() };
s = Object.assign(s, E.choose(s, "bass"));
eq(s.bands, E.preset("bass").bands);
s = Object.assign(s, E.move(s, 9, 3.4));
eq([s.preset, s.bands[9], s.bands[0]], ["own", 3, 6], "a preset that is changed becomes your own");
eq(E.preset("bass").bands[9], 0, "and the preset stays as it was");
const mine = s.bands.slice();
s = Object.assign(s, E.choose(s, "voice"));
s = Object.assign(s, E.choose(s, "own"));
eq(s.bands, mine, "your own comes back after a preset");
eq(E.move(s, 0, 40).bands[0], 12); eq(E.move(s, 0, -40).bands[0], -12);
eq([E.label("bass"), E.label("own"), E.label("gone")], ["More bass", "Your own", "Your own"]);

// the curve
const only = i => E.freqs.map((f, k) => k === i ? 6 : 0);
E.freqs.forEach((f, i) => ok(Math.abs(E.response(only(i), f) - 6) < 0.01, f + " Hz alone is what it says"));
eq(E.response(E.preset("flat").bands, 440), 0);
ok(Math.abs(E.response(only(5), 40)) < 0.1, "far from it, nothing changes");
ok(E.freqs.every(f => E.x(f) > 0.04 && E.x(f) < 0.96), "every band is inside the graph");
ok(Math.abs(E.frequency(E.x(1000)) - 1000) < 1e-6);
eq([E.hertz(500), E.hertz(16000), E.decibel(3), E.decibel(-3), E.decibel(0)], ["500", "16k", "+3", "−3", "0"]);

// the command's bands are these
const command = path.join(root, "../aequalyn/bin/aequalyn-sound");
if (fs.existsSync(command)) {
    const t = fs.readFileSync(command, "utf8");
    eq(t.match(/^FREQS = \((.*)\)/m)[1].split(",").map(Number), E.freqs, "the same bands");
    eq([Number(t.match(/^Q = ([\d.]+)/m)[1]), Number(t.match(/^MOST = ([\d.]+)/m)[1])], [E.q, E.most], "as wide, and as far");
}

for (const v of ["niri", "labwc"])
    for (const f of ["plugins/sound/js/Equalizer.js", "plugins/sound/SoundTune.qml", "plugins/sound/qmldir", "settings/center/EqGraph.qml", "settings/center/pages/Sound.qml", "plugins/bar/widgets/SoundQuick.qml"])
        eq(read(v, f), read("hyprland", f), v + ": " + f);
// Aequalyn's own filters are never offered as speakers or a microphone
for (const f of ["settings/center/pages/Sound.qml", "plugins/bar/widgets/SoundQuick.qml"]) ok(read("hyprland", f).includes("!SoundTune.ours(n)"), f);
console.log("equalizer: " + n + " ok");
