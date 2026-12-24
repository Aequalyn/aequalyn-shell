// node tests/files-look.test.js -- Aequalyn FM's look: the defaults are the window as it was,
// nothing a settings file may hold breaks it, and the parts the window works out by it.
const assert = require("assert");
const path = require("path");
const load = require("./jsload.js");
const at = f => path.join(__dirname, "../variants/hyprland", f);
const F = load(at("style/FilesLook.js"));
const plain = o => JSON.parse(JSON.stringify(o));
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const eq = (a, b, msg) => { assert.deepStrictEqual(plain(a), b, msg); n++; };

// ---- cleaning
const d = plain(F.clean(null));
ok(d.look === "plain" && d.colors === "theme" && d.opacity === 100 && d.light === 0 && d.click === "none", "it comes plain");
ok(d.gap === 12 && d.sidebarWidth === 200 && d.previewWidth === 300 && F.sizes[d.density].row === 36, "and laid out as it was");
eq(F.clean({ look: "nope", opacity: 5, gap: "x", tiles: 1, customBg: "red", extra: 1, actions: "rm" }), Object.assign({}, d, { opacity: 30 }), "anything it may not be is the default");
eq(F.clean([1]), d, "a list is no settings");
for (const look of ["panels", "bar", "dock", "cursor", "own"]) ok(F.clean({ look }).look === look, look);
const set = F.clean({ look: "bar", density: "airy", actions: [{ label: " A ", command: " x " }] });
eq(F.clean(set), plain(set), "cleaning twice changes nothing");
for (const k in F.sizes) ok(["row", "place", "icon", "cell"].every(s => F.sizes[k][s] > 0), k);

// ---- your actions
eq(F.cleanActions([{ label: " Small ", command: "a \"$@\"", on: "files" }, { label: "", command: "x" }, { label: "y" }, null, 3, { label: "z", command: "z", on: "odd" }]),
   [{ label: "Small", command: "a \"$@\"", on: "files" }, { label: "z", command: "z", on: "any" }], "only whole ones are kept");
ok(F.cleanActions(Array(99).fill({ label: "a", command: "b" })).length === 24, "a menu's worth");
const acts = [{ label: "any", on: "any" }, { label: "files", on: "files" }, { label: "folders", on: "folders" }];
const dir = { kind: "dir", path: "/a" }, file = { kind: "file", path: "/b" };
const names = sel => plain(F.actionsFor(acts, sel)).map(a => a.at);
eq(names([file]), [0, 1], "a file"); eq(names([dir]), [0, 2], "a folder"); eq(names([dir, file]), [0], "both");
eq(names([]), [], "nothing"); eq(names([{ kind: "file", path: "" }]), [], "one with no path here");

// ---- the columns view
eq(F.above("/home/pat/a/b", "/home/pat", 6), ["/home/pat", "/home/pat/a"], "home is where they start");
eq(F.above("/home/pat", "/home/pat", 6), [], "home itself has none above it");
eq(F.above("/home/pat/a/b/c", "/home/pat", 1), ["/home/pat/a/b"], "the nearest stay when there is little room");
eq(F.above("/usr/share", "/home/pat", 6), ["/", "/usr"], "outside home, from the root");
eq(F.above("/", "/home/pat", 6), [], "the root");
eq(F.above("sftp://host/a", "/home/pat", 6), [], "an address has none");
eq(F.above("/home/pat/a", "/home/pat", -2), [], "no room");

ok(F.colorAt("Music", 5) === F.colorAt("Music", 5) && F.colorAt("Muzică", 5) < 5 && F.colorAt("x", 0) === 0, "a folder keeps its color");
ok(F.corner(null) === 10 && F.corner({ ends: "square" }) === 0 && F.corner({ ends: "rounded", radius: 20 }) === 20, "corners");
// ---- the sidebar's order
const id = x => x;
eq(F.ordered(["a", "b", "c"], ["c", "a"], id), ["c", "a", "b"], "one the order does not know goes after");
eq(F.ordered(["a", "b"], undefined, id), ["a", "b"], "none saved"); eq(F.ordered(["a", "b"], "ba", id), ["a", "b"], "not a list");
eq(F.ordered(["a", "b"], { 0: "b", length: 1 }, id), ["b", "a"], "a list as QML reads it back");
eq(F.remember({ 0: "x", 1: "a", length: 2 }, ["a"]), ["x", "a"], "and remembered");
eq(F.moved(["a", "b", "c"], 0, 2), ["b", "c", "a"], "down"); eq(F.moved(["a", "b", "c"], 2, 0), ["c", "a", "b"], "up");
eq(F.moved(["a"], 0, 4), ["a"], "nowhere");
eq(F.remember(["a", "usb", "b"], ["b", "a"]), ["b", "a", "usb"], "a drive away keeps the one it followed");
eq(F.remember(["usb", "a"], ["a"]), ["usb", "a"], "or its place on top"); eq(F.remember(undefined, ["a"]), ["a"], "the first order");
const x = { u: 1 }, y = { u: 2 }, h = { u: 3 };
eq(F.refill([x, h, y], [y, x]), [y, h, x], "a bookmark with no row stays where it was");

console.log("files look: " + n + " checks passed");
