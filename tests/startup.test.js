// node tests/startup.test.js -- the Start-up page's lists (settings/Startup.js): every way three
// sessions can share them, and the screen an app opens on when its own is not plugged in.
const fs = require("fs"), path = require("path"), load = require("./jsload.js");
const root = path.join(__dirname, "..", "variants");
let checks = 0, fails = 0;
function same(a, b, what) {
    checks++;
    if (JSON.stringify(a) !== JSON.stringify(b)) { fails++; console.log("FAIL", what, "\n  got ", JSON.stringify(a), "\n  want", JSON.stringify(b)); }
}
const S = load(path.join(root, "hyprland/settings/Startup.js"));
for (const f of ["settings/Startup.js", "settings/center/pages/Startup.qml"])
    for (const v of ["niri", "labwc"])
        same(fs.readFileSync(path.join(root, v, f), "utf8") === fs.readFileSync(path.join(root, "hyprland", f), "utf8"), true, v + ": the same " + f);

const apps = (c, s) => S.list(c, s).map(e => e.app);
const groups = c => S.sessions.map(s => S.owner(c, s)).map((o, i, all) => all.indexOf(o)).join("");
let base = S.clean(null);
for (const s of S.sessions) base = S.add(base, s, "app-" + s, 1);
same(S.sessions.map(s => apps(base, s)), [["app-hyprland"], ["app-niri"], ["app-labwc"]], "each session has its own list");

// every combination can be reached from every other, and nobody's list is lost on the way
const seen = {}, queue = [base];
while (queue.length) {
    const c = queue.pop(), key = groups(c) + JSON.stringify([c.same, S.sessions.map(s => apps(c, s))]);
    if (seen[key]) continue;
    seen[key] = c;
    for (const s of S.sessions) for (const o of ["", ...S.sessions]) {
        const n = S.share(c, s, o), what = key + ": " + s + " -> " + (o || "own");
        if (o && o !== s) {
            same(S.owner(n, s) === S.owner(n, o), true, what + ": they share");
            same(apps(n, s), apps(c, o), what + ": the list of the one asked for");
            same(apps(n, o), apps(c, o), what + ": which keeps it");
        } else {
            same(S.sharers(n, s), [], what + ": alone");
            const kept = S.owner(c, s) !== s && c.lists[s].length ? c.lists[s].map(e => e.app) : apps(c, s);
            same(apps(n, s), kept, what + ": with its own apps back, or a copy of the shared ones");
        }
        for (const x of S.sessions) if (x !== s) same(apps(n, x), apps(c, x), what + ": " + x + " opens what it did");
        const edited = S.add(n, s, "new", 3);
        for (const x of S.sessions)
            same(apps(edited, x).includes("new"), x === s || S.sharers(n, s).includes(x), what + ": a new app is there for " + x + " only when it shares");
        queue.push(n);
    }
}
same([...new Set(Object.values(seen).map(groups))].sort(), ["000", "002", "010", "011", "012"], "all five combinations of three sessions");

let t = S.share(S.share(base, "labwc", "niri"), "labwc", "");
same(apps(t, "labwc"), ["app-labwc"], "sharing by mistake and back: its own list is still there");
t = S.share(S.share(S.add(null, "niri", "x", 1), "labwc", "niri"), "labwc", "");
same(apps(t, "labwc"), ["x"], "one that never had a list starts from the shared one");

let c = S.add(S.clean({ lists: { hyprland: [{ app: "a", workspace: 99 }, { workspace: 2 }, null] } }), "hyprland", "b", 4);
same(S.list(c, "hyprland").map(e => [e.app, e.workspace, e.on]), [["a", 10, true], ["b", 4, true]], "bad entries go, a workspace is 1 to 10");
c = S.edit(c, "hyprland", 1, { screen: "HDMI-A-1", on: false });
same([S.list(c, "hyprland")[1].screen, S.list(c, "hyprland")[1].on, apps(S.remove(c, "hyprland", 0), "hyprland")], ["HDMI-A-1", false, ["b"]], "edited and removed");
same(S.owner({ same: { niri: "labwc", labwc: "niri" } }, "niri") in S.names, true, "a ring made by hand does not hang");

const lap = { name: "eDP-1", model: "Panel", x: 1920, y: 0 }, ext = { name: "HDMI-A-1", model: "DELL", x: 0, y: 0 };
const name = s => s && s.name;
same(name(S.findScreen([lap, ext], "HDMI-A-1", "DELL")), "HDMI-A-1", "a plugged in screen is found");
same(S.findScreen([lap], "HDMI-A-1", "DELL"), null, "one that is not, is not");
same(name(S.findScreen([lap, { name: "DP-3", model: "DELL" }], "HDMI-A-1", "DELL")), "DP-3", "it is known by its model on another connector");
same(name(S.findScreen([lap, { name: "HDMI-A-1", model: "LG" }], "HDMI-A-1", "DELL")), "HDMI-A-1", "another screen on its connector stands in for it");
same(name(S.mainScreen(null, [ext, lap])), "eDP-1", "the laptop's own screen is the main one");
same(name(S.mainScreen(S.setMain(null, ext), [lap, ext])), "HDMI-A-1", "or the one chosen");
same(name(S.mainScreen(S.setMain(null, ext), [lap])), "eDP-1", "while it is plugged in");
same(name(S.mainScreen(null, [{ name: "DP-2", x: 1920, y: 0 }, { name: "DP-1", x: 0, y: 0 }])), "DP-1", "with no laptop screen, the one at the top left");

console.log(fails ? fails + " of " + checks + " failed" : "startup: " + checks + " ok");
process.exit(fails ? 1 : 0);
