// node tests/live-looks.test.js -- what moves over a look (style/live): off unless chosen,
// carried by every look, closing on itself where it starts over, the same in every session
const assert = require("assert"), fs = require("fs"), path = require("path");
const load = require("./jsload.js");
const V = path.join(__dirname, "../variants");
const S = p => path.join(V, "hyprland/style", p);
const Live = load(S("live/Live.js")), Style = load(S("Style.js")), Bar = load(S("BarLooks.js")),
      Looks = load(S("AequalynLooks.js")), Console = load(S("ConsoleLook.js"));
let n = 0;
const eq = (a, b, m) => { assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b, m); n++; };
const ok = (c, m) => { assert.ok(c, m); n++; };

// nothing moves by itself: not in the defaults, not in a ready made look
ok(!Style.isLive(Style.defaults()) && !Style.isLive({}) && !Style.isLive(null), "still by default");
for (const l of Looks.bar) ok(!Style.isLive(Bar.applyLook(Bar.defaults(), l.key)), l.key + " is still");
const mine = { liveLines: "run", liveSurface: "clouds", liveOrnaments: "twinkle", liveSpeed: "fast", liveStrength: "soft" };
for (const k in mine) { eq(Style.clean(mine)[k], mine[k], k); eq(Bar.clean(mine)[k], mine[k], "bar " + k); }
eq(Style.clean({ liveLines: "clouds", liveSpeed: "warp" }).liveLines, "none", "a movement of another part is refused");
eq(Style.clean({ liveSpeed: "warp" }).liveSpeed, "normal");

// only what is there moves
const p = { lines: "solid", ornament: "studs", margin: 10, width: 220, height: 60 };
eq(Live.moving(mine, p, false).map(m => m.part), ["lines", "surface", "ornaments"]);
eq(Live.moving(mine, { lines: "none", ornament: "none" }, true), []);
eq(Live.moving(Style.defaults(), p, false), []);
eq(Console.shape(Object.assign(Style.defaults(), mine)).liveSurface, "none", "the shape that cuts the covers is still");

// the shape's place, attached to an edge and on its side too
eq(Live.boxOf(p), { x: 10, y: 10, w: 200, h: 40 });
eq(Live.boxOf(Object.assign({}, p, { edge: "start" })), { x: 10, y: 0, w: 200, h: 50 });
eq(Live.boxOf({ vertical: true, edge: "end", margin: 10, width: 50, height: 300 }), { x: 10, y: 10, w: 40, h: 280 });

// endless: a whole number of steps fits round any edge
const src = fs.readFileSync(S("live/live.frag"), "utf8");
for (const [w, h] of [[200, 32], [1900, 32], [430, 220], [40, 900], [3, 3]])
    for (const k of ["run", "sparks", "flow"]) {
        const times = 2 * (w + h) / Live.pace(k, { w, h }).period;
        ok(times >= 1 && Math.abs(times - Math.round(times)) < 1e-9, k + " closes on " + w + "x" + h);
    }
// the sheen is out of sight (260 px and more off the shape) where it starts over
const s = Live.pace("sheen", { w: 430, h: 220 });
ok(src.includes("- travel + 260.0") && s.period - 260 - (430 + 110) >= 260, "the sheen starts over out of sight");
// what goes by `time` divides the 4096 s the time starts over at
for (const m of src.matchAll(/time \/ (\d+)\.0/g)) ok(4096 % +m[1] === 0 && Number.isInteger(Math.log2(+m[1])), "time / " + m[1]);

// every movement has a number, a name and a sentence, and the shader is compiled
const codes = Object.keys(Live.kinds).map(k => Live.kinds[k].code);
eq(new Set(codes).size, codes.length);
for (const part in Live.parts) for (const k of Live.parts[part].options) ok(k === "none" || (Live.label(k) !== "Still" && Live.about(k)), k);
ok(fs.statSync(S("live/live.frag.qsb")).size > 4000, "compiled");
// Showcase's words and cards, and the media plate
const Ink = Object.assign(Style.defaults(), { liveInk: "drift" });
ok(Live.inkMoving(Ink).length === 1 && !Live.inkMoving(Style.defaults()).length && !Live.inkMoving({}).length, "words are still until chosen");
for (const k of Live.ink.options) ok(k === "none" || Live.kinds[k], "words: " + k);
ok(src.includes("ground"), "what is written in the background's colour stays readable");
for (const f of ["plugins/showcase/qml/js/Schema.js", "plugins/media/qml/js/Schema.js", "style/Follow.js"]) {
    const t = fs.readFileSync(path.join(V, "hyprland", f), "utf8");
    for (const k of ["liveLines", "liveSurface", "liveOrnaments", "liveSpeed", "liveStrength"]) ok(t.includes(k), f + " has " + k);
}
for (const v of ["niri", "labwc"]) for (const f of ["plugins/atelier/LiveParts.qml", "plugins/showcase/qml/desk/WidgetView.qml", "plugins/showcase/qml/js/Card.js", "plugins/media/qml/bar/Plate.qml", "plugins/media/qml/js/Paint.js", "style/live/Live.js", "style/live/Live.qml", "style/live/live.frag", "style/live/live.frag.qsb", "style/PanelBody.qml", "style/Paint.js", "settings/LiveClock.qml"])
    ok(fs.readFileSync(path.join(V, v, f)).equals(fs.readFileSync(path.join(V, "hyprland", f))), v + " has the same " + f);
console.log("live looks: " + n + " ok");
