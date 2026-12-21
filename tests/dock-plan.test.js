// node tests/dock-plan.test.js -- a dock shown the same on more screens keeps the rules on
// every one: 4 on an edge, 16 on a screen, never more icons than it holds there.
const assert = require("assert");
const path = require("path");
const load = require("./jsload.js");

const root = path.join(__dirname, "..", "variants");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };

for (const v of ["hyprland", "niri", "labwc"]) {
    const P = load(path.join(root, v, "plugins/docks/DockPlan.js"));
    const Style = load(path.join(root, v, "style/Style.js"));
    const screens = [{ name: "eDP-1", width: 2560, height: 1440 },      // a laptop at 0.75
                     { name: "HDMI-A-1", width: 1920, height: 1080 },
                     { name: "DP-2", width: 1280, height: 720 }];
    const geo = list => ({ screens: list, barEdge: "top", barThick: 40, barShown: true,
                           margins: { top: 6, bottom: 6, left: 6, right: 6 },
                           endRoom: (d, t) => Style.endRoom(d, t, 8) });
    const g = geo(screens), laptop = geo([screens[0]]);
    const apps = k => Array.from({ length: k }, (_, i) => "app" + i);
    const dock = set => Object.assign(Style.defaults(), { apps: [], edge: "bottom", size: 44, monitor: "", also: [] }, set);
    const where = (list, gg) => P.appearances(list, gg).map(a => a.i + "@" + a.mon).join(" ");

    // ---- where docks show ----
    let list = [dock({ apps: apps(5) }), dock({ monitor: "HDMI-A-1", edge: "left" })];
    ok(where(list, g) === "0@eDP-1 1@HDMI-A-1", `${v}: each dock on its home screen, "" the main one`);
    ok(where(list, laptop) === "0@eDP-1 1@eDP-1", `${v}: its home unplugged, a dock comes to the main screen`);
    const four = Array.from({ length: 4 }, () => dock({ edge: "left" }));
    ok(!where(four.concat([dock({ monitor: "HDMI-A-1", edge: "left" })]), laptop).includes("4@"),
       `${v}: ... but not onto an edge that already has 4`);

    // ---- one dock on more screens ----
    list = [dock({ apps: apps(8) })];
    let r = P.showOn(list, 0, ["HDMI-A-1"], g);
    ok(r.added.join() === "HDMI-A-1" && where(r.list, g) === "0@eDP-1 0@HDMI-A-1", `${v}: one dock on one more screen`);
    ok(r.list.length === 1, `${v}: the same dock, not a copy`);
    r = P.showOn(list, 0, ["*"], g);
    ok(r.refused.length === 0 && JSON.stringify(r.list[0].also) === '["*"]' && where(r.list, g) === "0@eDP-1 0@HDMI-A-1 0@DP-2",
       `${v}: on every screen`);
    ok(where(r.list, geo(screens.concat([{ name: "DP-3", width: 1920, height: 1080 }]))).includes("0@DP-3"),
       `${v}: every screen includes one plugged in later`);
    ok(where(r.list, laptop) === "0@eDP-1", `${v}: unplugged, it shows once`);
    const h = P.hideOn(r.list, 0, "DP-2", g);
    ok(JSON.stringify(h[0].also) === '["HDMI-A-1"]', `${v}: taken off one screen, it stays on the others`);
    ok(P.hideOn(r.list, 0, "*", g)[0].also.length === 0, `${v}: taken off all, it is on its home only`);
    ok(P.showOn(list, 0, ["eDP-1"], g).added.length === 0, `${v}: its home screen is not counted twice`);
    ok(P.showOn(list, 0, ["VGA-9"], g).added.length === 0, `${v}: a screen that isn't there is ignored`);

    // ---- every dock on more screens ----
    list = ["bottom", "left", "right", "top"].map(e => dock({ edge: e, apps: apps(4) }));
    r = P.showAllOn(list, ["*"], g);
    ok(r.added === 8 && r.refused.length === 0 && P.layoutOk(r.list, g), `${v}: four docks on every screen`);
    ok(P.appearances(r.list, g).filter(a => a.mon === "DP-2").length === 4, `${v}: all four on each`);

    // ---- 4 on an edge, 16 on a screen ----
    list = [dock({ apps: apps(3) })].concat(Array.from({ length: 4 }, () => dock({ monitor: "HDMI-A-1" })));
    r = P.showOn(list, 0, ["HDMI-A-1"], g);
    ok(r.added.length === 0 && r.refused[0].why === "edge", `${v}: not onto an edge that has 4 there`);
    list = [];
    for (const m of ["eDP-1", "HDMI-A-1"]) for (const e of P.EDGES) for (let k = 0; k < 4; k++) list.push(dock({ monitor: m, edge: e }));
    ok(list.length === 32 && P.layoutOk(list, g), `${v}: 16 on each screen, 32 in all`);
    r = P.showOn(list, 0, ["HDMI-A-1"], g);
    ok(r.added.length === 0, `${v}: no 17th on a full screen`);

    // a screen plugged in later whose edge is full: the dock waits there, the rule holds
    list = [dock({ apps: apps(2), also: ["*"] })].concat(Array.from({ length: 4 }, () => dock({ monitor: "DP-2" })));
    ok(!where(list, g).includes("0@DP-2") && P.layoutOk(list, g), `${v}: on every screen, but not onto a full edge`);

    // a hand-edited layout that never fitted blocks only the docks that are changed
    list = [dock({ apps: apps(60) }), dock({ edge: "left", apps: apps(2) })];
    ok(!P.layoutOk(list, g), `${v}: (60 icons don't fit)`);
    const grown = list.slice(); grown[1] = Object.assign({}, grown[1], { apps: apps(3) });
    ok(P.keeps(list, grown, g), `${v}: another dock can still be changed`);
    const worse = list.slice(); worse[0] = Object.assign({}, worse[0], { apps: apps(61) });
    ok(!P.keeps(list, worse, g), `${v}: the one that doesn't fit can't take more`);

    // ---- how many icons: by the room on the edge and the size ----
    list = [dock({ apps: apps(22) })];
    ok(P.layoutOk(list, g), `${v}: 22 icons fit along the laptop`);
    r = P.showOn(list, 0, ["*"], g);
    const small = r.refused.find(x => x.mon === "DP-2");
    ok(small && small.why === "room" && small.holds > 0 && small.holds < 22,
       `${v}: a screen too short for its icons is refused, saying how many it holds`);
    ok(r.added.join() === "HDMI-A-1" && P.layoutOk(r.list, g), `${v}: the screens with room take it`);
    ok(!r.list[0].also.includes("*"), `${v}: "every screen" only when every screen took it`);
    const d = dock({ apps: apps(small.holds) });
    ok(P.showOn([d], 0, ["DP-2"], g).added.length === 1, `${v}: exactly that many icons do go on it`);
    ok(P.showOn([dock({ apps: apps(small.holds + 1) })], 0, ["DP-2"], g).added.length === 0, `${v}: one more does not`);
    // what a dock holds is the fewest of its screens
    const both = P.showOn([d], 0, ["DP-2"], g).list;
    const ap = P.appearances(both, g);
    ok(P.capacity(both, ap, g, 0) === Math.min(P.capacityOn(both, ap, g, 0, "eDP-1"), P.capacityOn(both, ap, g, 0, "DP-2")),
       `${v}: a dock holds the fewest icons of the screens it is on`);
    // a dock shown on another screen takes room there from the docks across
    list = [dock({ apps: apps(3), edge: "left" }), dock({ monitor: "HDMI-A-1", apps: apps(28) })];
    r = P.showOn(list, 0, ["HDMI-A-1"], g);
    ok(P.layoutOk(r.list, g), `${v}: and never squeezes the docks already on that screen past their icons`);
}

console.log("dock-plan:", n, "checks ok");
