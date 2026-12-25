// node tests/kit-visuals.test.js -- what a split plugin's visualizer is given (KitSound,
// KitVisuals, KitVisualizer, KitLook): the same in every session, asking Media's helper only
// what it takes, with a name for every option of a look.
const assert = require("assert");
const fs = require("fs"), path = require("path");
const { spawnSync } = require("child_process");
const load = require("./jsload.js");
const at = (v, f) => path.join(__dirname, "../variants", v, f);
const read = (v, f) => fs.readFileSync(at(v, f), "utf8");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };

const files = ["KitSound", "KitVisuals", "KitVisualizer", "KitLook"].map(f => `plugins/kit/${f}.qml`)
    .concat("plugins/kit/qmldir", "plugins/media/qml/bar/Visualizer.qml", "plugins/media/helper/viz.py", "style/PanelBody.qml");
for (const v of ["niri", "labwc"]) for (const f of files) ok(read(v, f) === read("hyprland", f), `${v}: ${f} is the same`);
for (const f of ["KitSound", "KitVisuals", "KitVisualizer", "KitLook"]) ok(new RegExp(`\\b${f} 1\\.0 ${f}\\.qml`).test(read("hyprland", "plugins/kit/qmldir")), `${f} is listed`);

// the helper takes what KitSound asks at both ends of every range (127, 4, 5: no program to
// listen with here; 2 is an argument it does not know)
const sound = read("hyprland", "plugins/kit/KitSound.qml");
const range = k => sound.match(new RegExp(`"--${k}", String\\(sound\\.whole\\(sound\\.\\w+, (\\d+), (\\d+)`)).slice(1, 3);
const asked = [...sound.matchAll(/"--([a-z]+)"/g)].map(m => m[1]);
ok(asked.join() === "mode,engine,bars,fps,gain,smooth", "it asks these: " + asked);
for (const i of [0, 1]) {
    const args = ["--mode", ["spectrum", "scope"][i], "--engine", "cava"];
    for (const k of ["bars", "fps", "gain", "smooth"]) args.push("--" + k, range(k)[i]);
    const r = spawnSync("python3", ["-I", "-S", at("hyprland", "plugins/media/helper/viz.py"), ...args],
                        { env: { PATH: "/nowhere", HOME: "/nonexistent" }, timeout: 5000, encoding: "utf8" });
    ok(r.status !== 2 && !/usage|unrecognized|Traceback/.test(r.stderr), `it takes ${args.join(" ")}: ${r.status} ${r.stderr}`);
}
ok(!/onRead: line => \w+\.publish|setText|FileView/.test(sound), "the levels are kept in the shell");

// a name for every option, and every setting of a look has a kind the plugin can show
const Style = load(at("hyprland", "style/Style.js"));
const Live = load(at("hyprland", "style/live/Live.js"));   // names what moves
const look = read("hyprland", "plugins/kit/KitLook.qml");
const words = vmObject(look.match(/readonly property var words: \((\{[\s\S]*?\})\)/)[1]);
function vmObject(src) { return require("vm").runInNewContext("(" + src + ")"); }
const lists = ["ends", "surface", "lines", "ornaments"];
for (const k of Style.keys) {
    const s = Style.settings[k];
    ok(s.options || s.range || s.color || s.bool !== undefined || typeof s.fallback === "boolean", `${k}: a choice, an amount, a colour or a switch`);
    if (s.options && !lists.includes(k)) for (const o of s.options) ok(Live.kinds[o] ? Live.label(o) : words[o], `${k}: "${o}" has a name`);
}
console.log(`kit-visuals: ${n} ok`);
