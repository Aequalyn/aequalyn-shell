// Folders and glued apps on a dock (DockGroups.js).
const fs = require("fs"), path = require("path"), assert = require("assert"), vm = require("vm");
const V = ["hyprland", "niri", "labwc"], file = v => fs.readFileSync(path.join(__dirname, "..", "variants", v, "plugins/docks/DockGroups.js"), "utf8");
for (const v of V) assert.strictEqual(file(v), file("hyprland"), v + " has the same rules");
const G = vm.createContext({}); vm.runInContext(file("hyprland").replace(".pragma library", ""), G);
const eq = (a, b, m) => assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b, m);
const D = (apps, folders, pairs) => ({ apps, folders: folders || {}, pairs: pairs || [] });

// a dock from before folders is as it was
eq(G.clean({ apps: ["kitty.desktop", "a", "a", 5, ""] }), D(["kitty", "a"]));
// what was edited by hand comes out right
eq(G.clean(D(["folder:f1", "a", "folder:gone", "folder:f2", "folder:../x"], { f1: { name: " W\n ", apps: ["b", "a", "b"] }, f2: { apps: ["c"] }, unused: { apps: ["x", "y"] } })),
   D(["folder:f1", "c"], { f1: { name: "W", apps: ["b", "a"] } }), "an app is in one place, one app is no folder");
eq(G.clean(D(["a", "x", "b"], {}, [["a", "b"], ["b", "x"], ["a", "a"], ["q", "x"], "no"])), D(["a", "b", "x"], {}, [["a", "b"]]), "a pair stands together");

let d = G.combine(D(["a", "b", "c"]), "a", "c");
eq(d, D(["b", "folder:f1"], { f1: { name: "", apps: ["c", "a"] } }), "dropped onto another app");
d = G.rename(d, "f1", "Work"); d = G.combine(d, "b", "folder:f1");
eq(d, D(["folder:f1"], { f1: { name: "Work", apps: ["c", "a", "b"] } }), "dropped onto a folder");
eq(G.all(d), ["c", "a", "b"]);
eq(G.takeOut(d, "f1", "a"), D(["folder:f1", "a"], { f1: { name: "Work", apps: ["c", "b"] } }));
eq(G.takeOut(G.takeOut(d, "f1", "a"), "f1", "c"), D(["b", "c", "a"]), "the last one left is no folder any more");
eq(G.empty(d, "f1"), D(["c", "a", "b"]));
eq(G.put(D(["z", "folder:f1"], { f1: { name: "", apps: ["a", "b"] } }), "f1", "z").folders.f1.apps, ["a", "b", "z"], "an app already on the dock moves in");
eq(G.without(d, "folder:f1"), D([])); eq(G.without(d, "a").folders.f1.apps, ["c", "b"]);
const two = G.combine(G.combine(D(["a", "b", "c", "d"]), "a", "b"), "c", "d");
eq(G.combine(two, "folder:f1", "folder:f2"), D(["folder:f2"], { f2: { name: "", apps: ["d", "c", "b", "a"] } }), "a folder onto a folder");
eq(G.combine(D(["x", "folder:f1"], { f1: { name: "N", apps: ["a", "b"] } }), "folder:f1", "x"), D(["folder:f1"], { f1: { name: "N", apps: ["x", "a", "b"] } }), "a folder onto an app keeps its name");

// glued
let p = G.glue(D(["a", "b", "c", "d"]), "b", "c");
eq([G.partner(p, "b"), G.partner(p, "c"), G.partner(p, "a")], ["c", "b", ""]);
eq(G.move(p, 1, 2).apps, ["a", "d", "b", "c"], "a pair moves as one, by its first"); eq(G.move(p, 2, 1).apps, ["b", "c", "a", "d"], "and by its second");
eq(G.move(p, 0, 1).apps, ["b", "c", "a", "d"], "never between the two"); eq(G.move(p, 3, 2).apps, ["a", "d", "b", "c"]);
eq(G.move(p, 1, 99).apps, ["a", "d", "b", "c"]); eq(G.move(D(["a", "b", "c"]), 0, 2).apps, ["b", "c", "a"]);
eq([0, 1, 2, 3].map(i => G.aside(p, i, 1, 2)), [0, 0, 0, -2]); eq([0, 1, 2].map(i => G.aside(D(["a", "b", "c"]), i, 2, 0)), [1, 1, 0]);
eq(G.glue(p, "a", "b").pairs, [["a", "b"]], "the old pair lets go"); eq(G.unglue(p, "c").pairs, []);
eq(G.without(p, "b"), D(["a", "c", "d"]));
eq(G.pairToFolder(p, "c"), D(["a", "folder:f1", "d"], { f1: { name: "", apps: ["c", "b"] } }));
eq(G.folderToPair(G.pairToFolder(p, "b"), "f1").pairs, [["b", "c"]]);
eq(G.combine(p, "b", "a"), D(["folder:f1", "c", "d"], { f1: { name: "", apps: ["a", "b"] } }), "into a folder, it is glued no more");
// nothing it was given changed
eq(p, D(["a", "b", "c", "d"], {}, [["b", "c"]]));
console.log("dock-groups: ok");
