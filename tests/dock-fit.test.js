// node tests/dock-fit.test.js -- every icon stays inside its dock, for every kind of
// end, icon size, number of apps and desktop scale.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
const load = require("./jsload.js");

const root = path.join(__dirname, "..", "variants");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };

const Fit = load(path.join(root, "hyprland/plugins/docks/DockFit.js"));
const Style = load(path.join(root, "hyprland/style/Style.js"));
const Ends = load(path.join(root, "hyprland/style/parts/Ends.js"));

for (const ends of Object.keys(Ends.byKey)) for (const pointing of ["right", "left", "both"])
    for (const scale of [0.5, 0.75, 1, 1.25, 1.5, 2, 3]) for (const want of [24, 44, 64]) for (const count of [1, 9, 20]) {
        const cfg = Object.assign(Style.defaults(), { ends, pointing, radius: 16 });
        const room = 1080 / scale - 200 / scale;
        const end = (t, p) => Style.endRoom(cfg, t, p);
        const p = Fit.fit(want, count, room, end);
        const what = `${ends}/${pointing} scale ${scale} size ${want} x${count}`;
        ok(p.size <= want, `${what}: never bigger than the setting`);
        if (p.size > Fit.MIN) ok(Fit.length(p, count, end(p.thick, p.pad)) <= room, `${what}: fits along the edge`);
        for (const zoom of [50, 100, 200]) ok(Fit.icon(p, zoom, ends, 16) <= p.thick - 2 * p.pad, `${what}: icon inside its slot`);
    }

// with room to spare the dock is exactly what it was: slot +12, gap 6, padding 8
const roomy = Fit.fit(44, 5, 2000, () => 0);
assert.deepStrictEqual({ ...roomy }, { size: 44, cell: 56, gap: 6, pad: 8, thick: 72 }); n++;

const code = fs.readFileSync(path.join(root, "hyprland/plugins/docks/DockFit.js"), "utf8");
for (const v of ["niri", "labwc"])
    ok(fs.readFileSync(path.join(root, v, "plugins/docks/DockFit.js"), "utf8") === code, `${v}: same DockFit.js`);

console.log(`dock-fit: ${n} checks passed`);
