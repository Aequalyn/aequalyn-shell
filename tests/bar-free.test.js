// The free bar's places and sizes (style/BarFree.js).
const fs = require("fs"), path = require("path"), assert = require("assert"), vm = require("vm");
const file = v => fs.readFileSync(path.join(__dirname, "..", "variants", v, "style/BarFree.js"), "utf8");
for (const v of ["niri", "labwc"]) assert.strictEqual(file(v), file("hyprland"), v + " has the same");
const F = {}; vm.createContext(F); vm.runInContext(file("hyprland").replace(/^\.pragma.*/m, ""), F);
const eq = (a, b) => assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b);
const D = F.clean(null);
assert.strictEqual(D.on, false, "fixed until asked"); assert.strictEqual(D.clear, true);
eq(D.parts.center, { x: 0.5, y: 0, size: 100, vertical: false });
eq(F.clean({ on: true, parts: { left: { x: 7, y: "a", size: 1 } } }).parts.left, { x: 1, y: 0, size: 60, vertical: false });
// a place holds when the widgets grow, and comes back from pixels
assert.strictEqual(F.at(1, 1920, 300) + 300, 1920); assert.strictEqual(F.at(1, 1920, 400) + 400, 1920);
assert.strictEqual(F.at(F.share(500, 1920, 300), 1920, 300), 500);
assert.strictEqual(F.share(10, 100, 200), 0);
// the edges
const c = F.clean({ parts: { left: { x: 0, y: 0, size: 150 }, center: { x: 0.5, y: 0.5 }, right: { x: 1, y: 1 } } });
eq([F.sizeAt(c, "top"), F.sizeAt(c, "bottom")], [1.5, 1]);
eq(F.sizeAt(F.clean({ parts: { left: { y: 0.5 }, center: { y: 0.5 }, right: { y: 0.5 } } }), "top"), 0);
// a vertical part lies along a side, never the top it reaches
const t = F.clean({ parts: { left: { x: 0, y: 0, vertical: true, size: 120 }, center: { y: 0.5 }, right: { x: 1, y: 0, vertical: true } } });
eq(["top", "bottom", "left", "right"].map(e => F.sizeAt(t, e)), [0, 0, 1.2, 1]);
// snapping: the middle, an edge, another part, or nothing near
eq(F.snap(806, F.linesFor(1920, 300, []), 10), { pos: 810, line: 960 });
eq(F.snap(1615, F.linesFor(1920, 300, []), 10), { pos: 1620, line: 1920 });
eq(F.snap(404, F.linesFor(1920, 300, [{ a: 400, len: 90 }]), 10), { pos: 400, line: 400 });
eq(F.snap(600, F.linesFor(1920, 300, []), 10), { pos: 600, line: -1 });
const l = F.lookFor({ shape: "full", attach: true, floatGap: 8, surface: "glass" });
eq([l.shape, l.pillFit, l.attach, l.floatGap, l.surface], ["pill", true, false, 0, "glass"]);
assert.strictEqual(F.lookFor({ shape: "widgets" }).shape, "widgets");
console.log("bar-free: ok");
