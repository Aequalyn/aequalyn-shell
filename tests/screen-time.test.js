// Screen time's days (plugins/screenTime/js/Days.js).
const fs = require("fs"), path = require("path"), assert = require("assert"), vm = require("vm");
const read = (v, f) => fs.readFileSync(path.join(__dirname, "..", "variants", v, f), "utf8");
for (const f of ["screenTime/js/Days.js", "screenTime/ScreenTime.qml", "island/Island.qml", "modes/Modes.qml", "overlay/Overlay.qml"])
  for (const v of ["niri", "labwc"]) assert.strictEqual(read(v, "plugins/" + f), read("hyprland", "plugins/" + f), v + " has the same " + f);
const D = {}; vm.createContext(D); vm.runInContext(read("hyprland", "plugins/screenTime/js/Days.js").replace(/^\.pragma.*/m, ""), D);
let d = D.add(null, "kitty", 9, 10); d = D.add(d, "kitty", 9, 10); d = D.add(d, "zen", 10, 30);
assert.strictEqual(D.total(d), 50); assert.strictEqual(d.hours[9], 20);
assert.strictEqual(D.add({ hours: Array(24).fill(3599) }, "a", 3, 10).hours[3], 3600, "an hour is never longer than one");
const now = new Date(2026, 2, 1, 0, 5), names = D.last(now, 3);
assert.strictEqual(names.join(), "2026-02-27,2026-02-28,2026-03-01");
const all = { "2026-03-01": d, "2026-02-27": { apps: { zen: 100, bad: -5 } }, "2025-01-01": d, junk: 1 };
const s = D.sum(all, names);
assert.strictEqual(s.total, 150); assert.strictEqual(s.apps.map(a => a.id + a.secs).join(), "zen130,kitty20"); assert.strictEqual(s.bars.join(), "100,0,50");
assert.strictEqual(D.sum(all, ["2026-03-01"]).bars.length, 24);
assert.strictEqual(Object.keys(D.prune(all, now, 60)).sort().join(), "2026-02-27,2026-03-01");
console.log("screen-time: ok");
