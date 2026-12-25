// The screenshot editor's sums (plugins/screenshot/js/Edit.js): steps back and forward, what a
// drag becomes, what a click hits, and how large the picture is shown. And that every session
// has the same editor, on for those who already use Aequalyn, with its page.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const eq = (a, b, msg) => { assert.deepStrictEqual(a, b, msg); n++; };
const root = path.join(__dirname, "..");
const read = (v, f) => fs.readFileSync(path.join(root, "variants", v, f), "utf8");
const names = ["tools", "toolFor", "tool", "start", "step", "undo", "redo", "changed", "add", "swap", "drop", "nextNumber",
               "thick", "letter", "rect", "crop", "straight", "arrow", "path", "meant", "moved", "bounds", "hit", "zoom", "onColor"];
const E = new Function(read("hyprland", "plugins/screenshot/js/Edit.js").replace(".pragma library", "") + "; return {" + names.join(",") + "};")();

const p = (x, y) => ({ x, y });
const mark = (kind, more) => Object.assign({ kind, color: "#ff3b30", size: 1 }, more);

// the tools: one letter each, none twice
eq(new Set(E.tools.map(t => t.keys)).size, E.tools.length, "a letter each");
eq(E.toolFor("b"), "blur"); eq(E.toolFor("?"), ""); eq(E.toolFor(""), "");
eq(E.tool("nothing").key, "arrow", "an unknown tool is the arrow");

// steps
let h = E.start();
ok(!E.changed(h), "nothing drawn yet");
eq(E.undo(h), h, "nothing to undo"); eq(E.redo(h), h, "nothing to redo");
const one = mark("number", { a: p(5, 5), n: E.nextNumber(h.now) });
h = E.step(h, E.add(h.now, one));
h = E.step(h, E.add(h.now, mark("number", { a: p(50, 5), n: E.nextNumber(h.now) })));
eq(h.now.marks.map(m => m.n), [1, 2], "numbers count up");
h = E.undo(h); eq(h.now.marks.length, 1); h = E.redo(h); eq(h.now.marks.length, 2, "back and forward");
h = E.step(E.undo(h), { marks: [], crop: p(0, 0) }); eq(h.next, [], "a new step ends the way forward");
for (let i = 0; i < 300; i++) h = E.step(h, h.now);
ok(h.past.length <= 100, "the past is not kept for ever");
eq(E.nextNumber(E.drop({ marks: [one, mark("number", { a: p(1, 1), n: 7 })], crop: null }, 0)), 8);

// crops: whole pixels, inside the picture, either way round
eq(E.crop(p(100.4, 80.2), p(10.6, 20.4), 200, 100), { x: 11, y: 20, w: 89, h: 60 });
eq(E.crop(p(-50, -50), p(120, 70), 200, 100), { x: 0, y: 0, w: 120, h: 70 }, "never outside");
eq(E.crop(p(10, 10), p(13, 60), 200, 100), null, "too thin to be meant");
eq(E.crop(p(-5, -5), p(300, 300), 200, 100), null, "all of it is no crop");

// Shift
let s = E.straight("line", p(0, 0), p(100, 8)); ok(Math.abs(s.y) < 1e-9 && s.x > 100, "a level line");
eq(E.straight("box", p(10, 10), p(40, -10)), p(40, -20), "a square, whichever way it is dragged");

// an arrow ends where it points, and a short one is no longer than its drag
for (const len of [5, 30, 400]) {
    const a = E.arrow(p(10, 10), p(10 + len, 10), 5);
    eq(a[3], p(10 + len, 10), "its tip"); ok(a.every(q => q.x >= 10 - 1e-9 && q.x <= 10 + len + 1e-9), "within its drag");
}
eq(E.path([]), ""); ok(/^M 1.0 2.0 Q .* L 9.0 2.0$/.test(E.path([p(1, 2), p(5, 9), p(9, 2)])));

// a click that was no drag draws nothing
ok(!E.meant(mark("arrow", { a: p(5, 5), b: p(6, 5) }), 1)); ok(E.meant(mark("arrow", { a: p(5, 5), b: p(60, 5) }), 1));
ok(!E.meant(mark("blur", { a: p(0, 0), b: p(100, 2) }), 1)); ok(!E.meant(mark("text", { a: p(0, 0), text: "  \n" }), 1));

// what a point hits: the last drawn first, a blur after everything on it
const marks = [mark("box", { a: p(0, 0), b: p(100, 100) }), mark("blur", { a: p(40, 40), b: p(90, 90) }), mark("line", { a: p(0, 200), b: p(200, 200) }),
               mark("pen", { points: [p(300, 0), p(300, 50), p(350, 50)] }), mark("text", { a: p(400, 0), text: "x" })];
eq(E.hit(marks, p(50, 50), 1), 0, "the box over the blur"); eq(E.hit(marks.slice(1), p(50, 50), 1), 0, "the blur alone");
eq(E.hit(marks, p(100, 203), 1), 2); eq(E.hit(marks, p(100, 240), 1), -1); eq(E.hit(marks, p(325, 52), 1), 3);
eq(E.hit(marks, p(480, 10), 1, { 4: { w: 90, h: 30 } }), 4, "a text as wide as it was drawn");
eq(E.moved(marks[0], 5, -5).b, p(105, 95)); eq(E.moved(marks[3], 1, 1).points[2], p(351, 51)); eq(marks[0].b, p(100, 100), "the old one stays");

// the view
eq(E.zoom(3840, 2160, 1920, 1080, 1), 0.5, "a large picture fits"); eq(E.zoom(900, 450, 1200, 800, 1.5), 1 / 1.5, "its own size on a scaled screen");
eq(E.zoom(100, 40, 1200, 800, 1), 2, "a tiny one is shown larger");
eq(E.onColor(1, 1, 1), "#101010"); eq(E.onColor(0.04, 0.52, 1), "#ffffff");

// the same in every session
const files = fs.readdirSync(path.join(root, "variants/hyprland/plugins/screenshot"), { recursive: true }).filter(f => /\.(qml|js)$|qmldir$/.test(f));
for (const v of ["hyprland", "niri", "labwc"]) {
    for (const f of files) eq(read(v, "plugins/screenshot/" + f), read("hyprland", "plugins/screenshot/" + f), v + ": " + f);
    eq(read(v, "settings/center/pages/Screenshots.qml"), read("hyprland", "settings/center/pages/Screenshots.qml"), v + ": the page");
    ok(/id: "screenshot",.*plugins\/screenshot\/Screenshot\.qml/.test(read(v, "Plugins.js")), v + ": listed");
    ok(/newPlugins: \[[^\]]*"screenshot"/.test(read(v, "settings/AequalynSettings.qml")), v + ": on for those who already use Aequalyn");
    ok(/pages: \[[^\]]*"screenshots"/.test(read(v, "settings/center/Pages.js")), v + ": its page is in the list");
    ok(read(v, "plugins/bar/widgets/CaptureQuick.qml").includes('"aequalyn-screenshot", "edit"'), v + ": in the capture panel");
}
console.log("screenshot editor: " + n + " ok");
