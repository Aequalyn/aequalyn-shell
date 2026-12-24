// node tests/terminal-cursor.test.js -- the Terminal cursor page's settings (settings/TerminalCursor.js): what a hand-edited file may
// hold, a terminal turned off and on, and the mouse cursor's look in a terminal's sizes.
const load = require("./jsload.js");
const path = require("path"), fs = require("fs");
let bad = 0, n = 0;
const ok = (c, what) => { n++; if (!c) { bad++; console.error("FAIL " + what); } };
const same = (a, b, what) => ok(JSON.stringify(a) === JSON.stringify(b), what + ": " + JSON.stringify(a));
const at = v => path.join(__dirname, "..", "variants", v, "settings", "TerminalCursor.js");
const T = load(at("hyprland"));
for (const v of ["niri", "labwc"]) ok(fs.readFileSync(at(v), "utf8") === fs.readFileSync(at("hyprland"), "utf8"), v + " has the same file");

for (const raw of [null, undefined, 3, [], "x", {}]) same(T.clean(raw), T.defaults, "nothing usable gives the defaults");
const odd = T.clean({ on: "yes", trail: "rockets", trailLife: 9999, haloSize: "big", customColor: "red\ninclude x", customColor2: "#ABCDEF", without: ["kitty", 4], extra: 1 });
same([odd.on, odd.trail, odd.trailLife, odd.haloSize, odd.customColor, odd.customColor2, odd.without, "extra" in odd],
     [false, "comet", 150, 300, "#7aa2f7", "#abcdef", ["kitty"], false], "odd values are put right");
let c = T.use(T.edit(null, "on", true), "foot", false);
same([c.on, c.without], [true, ["foot"]], "a terminal turned off");
same(T.use(T.use(c, "foot", false), "foot", true).without, [], "and on again");

const worn = { trail: "sparks", trailLife: 60, trailSize: 8, trailStrength: 70, halo: "ring", haloSize: 64, haloStrength: 40,
               colorMode: "gradient", customColor: "#112233", customColor2: "#445566", pointerSize: 24 };
c = T.fromMouse({ on: true, lanternReach: 12 }, worn);
same([c.on, c.lanternReach, c.trail, c.trailSize, c.halo, c.haloSize, c.colorMode, c.customColor], [true, 12, "sparks", 40, "ring", 320, "gradient", "#112233"], "the mouse cursor's look");
same(T.fromMouse({ on: true }, null).trail, "comet", "no mouse cursor to follow");
const file = JSON.parse(T.toFile(worn, { accent: [79, 193.4, 176], palette: [[0, 0, 0], [300, -4, 255]] }));
same([file.accent, file.palette, file.border, file.trailSize, "pointerSize" in file], ["#4fc1b0", ["#000000", "#ff00ff"], [], 8, false], "the file for the helper");
console.log(`terminal cursor: ${n} checks, ${bad} failures`);
process.exit(bad ? 1 : 0);
