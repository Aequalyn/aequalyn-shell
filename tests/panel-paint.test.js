// A panel's glow and shadow are drawn as soft strokes, never with the canvas's shadowBlur:
// Qt blurs that pixel by pixel on the thread that runs the desktop, which froze it for
// seconds each time a big panel opened. This paints every look at a panel's size on a
// canvas that only counts.
const fs = require("fs"), path = require("path"), vm = require("vm"), assert = require("assert");
let checks = 0;
const ok = (c, m) => { assert(c, m); checks++; };

function load(dir) {
    const seen = {};
    const one = file => {
        if (seen[file]) return seen[file];
        const src = fs.readFileSync(file, "utf8"), box = seen[file] = { Math, JSON, Object, Array, Number, String, Proxy, isFinite, parseInt, parseFloat, console };
        for (const m of src.matchAll(/^\.import "([^"]+)" as (\w+)/gm)) box[m[2]] = one(path.resolve(path.dirname(file), m[1]));
        vm.runInNewContext(src.replace(/^\.(pragma|import).*$/gm, ""), box);
        return box;
    };
    return { Paint: one(path.join(dir, "Paint.js")), Lines: one(path.join(dir, "parts/Lines.js")), Surfaces: one(path.join(dir, "parts/Surfaces.js")) };
}

function canvas() {
    const s = { blurred: 0, strokes: 0 };
    const state = { shadowBlur: 0, globalAlpha: 1, lineWidth: 1 };
    const grad = { addColorStop() {} };
    return { s, ctx: new Proxy(state, {
        get: (t, n) => n in t ? t[n] : n === "stroke" || n === "fill" || n === "fillRect"
            ? () => { s.strokes++; if (t.shadowBlur > 0) s.blurred++; }
            : /^create/.test(String(n)) ? () => grad : () => undefined,
        set: (t, n, v) => { if (n === "globalAlpha") assert(v >= 0 && v <= 1 && isFinite(v), "alpha " + v); t[n] = v; return true; } }) };
}

for (const v of ["hyprland", "niri", "labwc"]) {
    const { Paint, Lines, Surfaces } = load(path.join(__dirname, "../variants", v, "style"));
    const params = { width: 1500, height: 950, margin: 12, r: 16, ends: "rounded", fill: "rgba(20,20,30,0.9)", line: "#88ccff", lineWidth: 2,
                     mark: "#88ccff", markWidth: 2, shadow: "rgba(0,0,0,0.4)", shadowBlur: 10, endCap: 48 };
    for (const l of Lines.list) {
        const c = canvas();
        Paint.paint(c.ctx, Object.assign({}, params, { lines: l.key, surface: "filled" }));
        ok(c.s.blurred === 0, v + ": a panel with " + l.key + " lines is blurred by the canvas");
    }
    for (const s of Surfaces.list.filter(s => s.key !== "underglow")) {   // a 2 px strip of its own
        const c = canvas();
        Paint.paint(c.ctx, Object.assign({}, params, { lines: "none", surface: s.key }));
        ok(c.s.blurred === 0, v + ": a panel with a " + s.key + " surface is blurred by the canvas");
    }
    ok(Paint.alphaOf("rgba(1, 2, 3, 0.25)") === 0.25 && Paint.alphaOf("#80112233") > 0.5 && Paint.alphaOf("#112233") === 1, "alphaOf");
}
console.log("panel-paint: " + checks + " checks passed");
