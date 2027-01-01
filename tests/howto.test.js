// The guides, the tips, undo's differences and messages put off.
const fs = require("fs"), path = require("path"), assert = require("assert"), vm = require("vm");
const V = ["hyprland", "niri", "labwc"], read = (v, f) => fs.readFileSync(path.join(__dirname, "..", "variants", v, f), "utf8");
const load = f => { const c = { console }; vm.createContext(c); vm.runInContext(read("hyprland", f).replace(/^\.(pragma|import).*/gm, ""), c); return c; };
const plain = x => JSON.parse(JSON.stringify(x)), eq = (a, b, m) => assert.deepStrictEqual(plain(a), b, m);
for (const f of ["howto/HowTo.qml", "howto/Guides.js", "tips/Tips.qml", "tips/js/Tips.js", "undo/Undo.qml", "undo/js/Diff.js", "today/Today.qml", "privacy/Privacy.qml", "windowMemory/WindowMemory.qml", "plugged/Plugged.qml", "tidy/Tidy.qml", "whatsNew/WhatsNew.qml", "whatsNew/News.js", "docks/DockFolder.qml", "docks/AppIcon.qml", "bar/CalendarEvents.qml", "bar/widgets/CalendarQuick.qml"])
  for (const v of V) assert.strictEqual(read(v, "plugins/" + f), read("hyprland", "plugins/" + f), v + " has the same " + f);

// every step lights up a control that is there, in every session
const G = load("plugins/howto/Guides.js");
for (const v of V) {
  const index = read(v, "settings/center/SettingsIndex.js"), ids = ["aequalyn"].concat([...read(v, "Plugins.js").matchAll(/\{ id: "([a-zA-Z]+)"/g)].map(m => m[1]));
  for (const g of G.list) for (const s of g.steps) {
    assert.ok(s.text, g.id);
    if (s.page) assert.ok(index.includes(`{"page": ${JSON.stringify(s.page)}, "title": ${JSON.stringify(s.label)}`), `${v}: ${g.id}: ${s.page} / ${s.label}`);
    if (s.ipc) assert.ok(ids.includes(s.ipc[0]), `${v}: ${g.id}: ${s.ipc[0]}`);
  }
}
assert.strictEqual(new Set(G.list.map(g => g.id)).size, G.list.length);

const T = load("plugins/tips/js/Tips.js");
for (const t of T.list) if (t.guide) assert.ok(G.of(t.guide), "tip " + t.id + " has its guide");
for (const v of V) for (const t of T.list) if (t.ipc) assert.ok(t.ipc[0] === "aequalyn" || read(v, "Plugins.js").includes(`{ id: "${t.ipc[0]}"`), v + ": tip " + t.id);
const at = (d, h) => new Date(2026, 0, d, h), cfg = o => Object.assign({ period: "week", days: 30, hour: 10, start: at(1, 15).getTime(), last: 0 }, o);
eq([T.due(cfg(), at(1, 9)), T.due(cfg(), at(1, 16)), T.due(cfg(), at(7, 10)), T.due(cfg(), at(8, 10))], [false, true, true, false], "the first week is seven days");
eq([T.due(cfg({ period: "days", days: 10 }), at(10, 10)), T.due(cfg({ period: "days", days: 10 }), at(11, 10)), T.due(cfg({ period: "always" }), new Date(2029, 1, 1, 12))], [true, false, true]);
assert.strictEqual(T.due(cfg({ last: T.day(at(2, 1)) }), at(2, 20)), false, "one a day");
assert.strictEqual(T.next(cfg(), [], [], []).id, "apps");
assert.strictEqual(T.next(cfg(), ["apps", "keys", "search"], [], ["clipscape"]).id, "wallpaper", "what is used already is left out");
assert.ok(!T.list.filter(t => t.needs).some(t => T.next(cfg(), T.list.filter(x => x.id !== t.id).map(x => x.id), [], [])), "nothing of a plugin that is off");
const all = T.list.map(t => t.id);
assert.strictEqual(T.next(cfg(), all, all, []), null); assert.strictEqual(T.next(cfg({ period: "always" }), all, all, []).id, all[0]);

const D = load("plugins/undo/js/Diff.js");
const a = { bar: { height: 32, side: "top" }, list: [1], pluginsKnown: [] }, b = { bar: { height: 40, side: "top", extra: 1 }, list: [1, 2], pluginsKnown: ["x"] };
const diff = D.changes(a, b);
eq(diff.map(c => c.path.join(".")), ["bar.height", "bar.extra", "list"]);
eq(D.back(b, diff), { bar: { height: 32, side: "top" }, list: [1], pluginsKnown: ["x"] });
eq(D.back({ bar: { height: 50, side: "left" } }, diff.slice(0, 1)), { bar: { height: 32, side: "left" } }, "later changes stay");
eq(D.join(diff, D.changes(b, { bar: { height: 48, side: "left", extra: 1 }, list: [1, 2] })).map(c => [c.path.join("."), c.old]), [["bar.height", 32], ["bar.extra", null], ["list", [1]], ["bar.side", "top"]].map(x => x[1] === null ? [x[0], null] : x));
eq(D.changes(null, null), []);

const R = load("plugins/notifications/js/Rules.js"), n = at(5, 12);
eq([R.laterAt("hour", n), R.laterAt("tonight", n), R.laterAt("tomorrow", n), R.laterAt("tonight", at(5, 21))], [at(5, 13).getTime(), at(5, 20).getTime(), at(6, 9).getTime(), 0]);
const pin = v => read(v, "plugins/pinView/PinView.qml").replace(/byScreen: (true|false)/, "byScreen");
for (const v of V) assert.strictEqual(pin(v), pin("hyprland"), v + " has the same PinView but for the one line");
assert.ok(/byScreen: true/.test(read("labwc", "plugins/pinView/PinView.qml")) && /byScreen: false/.test(read("niri", "plugins/pinView/PinView.qml")));
for (const v of V) assert.strictEqual(read(v, "settings/center/TidyRules.qml"), read("hyprland", "settings/center/TidyRules.qml"));

// what's new: what came since, never more, and everything it shows is there
const N = load("plugins/whatsNew/News.js");
eq([N.compare("0.2.5.0", "0.2.6.0"), N.compare("v0.2.6.0", "0.2.6.0"), N.compare("0.10.0.0", "0.2.9.9"), N.compare("0.2.6.0-1", "0.2.6.0")], [-1, 0, 1, 1]);
eq([N.since("0.2.6.0", "0.2.7.0").length, N.since("0.2.5.0", "0.2.5.1").length], [0, 0]);
assert.ok(N.since("0.2.5.0", "0.2.6.0").length > 0);
for (const v of V) for (const n of N.list) for (const it of n.items) {
  if (it.plugin) assert.ok(read(v, "Plugins.js").includes(`{ id: "${it.plugin}"`), v + ": " + it.plugin);
  if (it.call && it.call[1] === "reveal") assert.ok(read(v, "settings/center/SettingsIndex.js").includes(`{"page": ${JSON.stringify(it.call[2])}, "title": ${JSON.stringify(it.call[3])}`), v + ": " + it.call);
}
console.log("howto: ok");
