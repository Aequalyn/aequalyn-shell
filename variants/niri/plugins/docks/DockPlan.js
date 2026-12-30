.pragma library

// Where docks show, and how many icons each can hold: pure numbers, tested by
// tests/dock-plan.test.js. DocksService gives it the screens and the bar.
//
// A dock has a home screen (`monitor`, "" for the main one) and can show the same on other
// screens too (`also`: their names, or "*" for every screen, the ones plugged in later
// included). Each place it shows is an appearance, and the rules hold for every appearance:
// 4 docks at most on an edge of a screen, so 16 on a screen; the docks on one edge share its
// length, less what the bar and the docks on the two edges across take at its ends; and a
// dock holds as many icons as fit in its share at its size, on every screen it shows on.
//
// While its home screen is unplugged a dock shows on the main screen instead, if it isn't
// there already and that edge has room; its other appearances wait for their screens, and an
// appearance whose edge there already has 4 waits too.
//
// g: { screens: [{ name, width, height }], barEdge, barThick, barShown, margins: { edge: px },
//      endRoom(dock, thick): how far the dock's ends reach in }

var PER_EDGE = 4;
var PER_MONITOR = 16;
var EDGES = ["bottom", "left", "right", "top"];

function thick(d) { return d.size + 28; }

function screenByName(g, name) {
    for (var k = 0; k < g.screens.length; k++) if (g.screens[k].name === name) return g.screens[k];
    return null;
}

function primary(g) { return g.screens.length > 0 ? g.screens[0].name : null; }

function alsoOf(d) { return Array.isArray(d.also) ? d.also : []; }

// every place the docks show right now: [{ i: dock index, mon: screen name, home: bool }],
// the homes first (in the docks' order), then the other screens
function appearances(list, g) {
    var out = [], main = primary(g), k, m;
    var count = {};
    var key = function (mon, e) { return mon + "\u0001" + e; };
    var on = function (i, mon) {
        for (var x = 0; x < out.length; x++) if (out[x].i === i && out[x].mon === mon) return true;
        return false;
    };
    var add = function (i, mon, home) {
        out.push({ i: i, mon: mon, home: home });
        count[key(mon, list[i].edge)] = (count[key(mon, list[i].edge)] || 0) + 1;
    };
    var waiting = [];
    for (k = 0; k < list.length; k++) {
        m = list[k].monitor ? (screenByName(g, list[k].monitor) ? list[k].monitor : null) : main;
        if (m) add(k, m, true); else waiting.push(k);
    }
    // a home screen unplugged: on the main one, if the dock doesn't show there anyway
    for (var w = 0; w < waiting.length; w++) {
        k = waiting[w];
        var also = alsoOf(list[k]);
        var shownThere = also.indexOf("*") >= 0 || also.indexOf(main) >= 0;
        if (main && !shownThere && (count[key(main, list[k].edge)] || 0) < PER_EDGE) add(k, main, true);
    }
    for (k = 0; k < list.length; k++) {
        var more = alsoOf(list[k]);
        var names = more.indexOf("*") >= 0 ? g.screens.map(function (s) { return s.name; }) : more;
        // an edge that already has 4 there: it waits, so the rules hold when a screen is
        // plugged in that a dock shows on along with every other
        for (var a = 0; a < names.length; a++)
            if (screenByName(g, names[a]) && !on(k, names[a])
                && (count[key(names[a], list[k].edge)] || 0) < PER_EDGE) add(k, names[a], false);
    }
    return out;
}

function edgeLen(g, mon, edge) {
    var s = screenByName(g, mon), hz = edge === "top" || edge === "bottom";
    return s ? (hz ? s.width : s.height) : (hz ? 1920 : 1080);
}

function marginOf(g, edge) { var v = g.margins ? g.margins[edge] : undefined; return v === undefined ? 6 : v; }
// barAt: a free bar's thickness at each edge
function barOffset(g, edge) { return g.barAt ? (g.barShown ? g.barAt[edge] || 0 : 0) : edge === g.barEdge && g.barShown ? g.barThick : 0; }

// how far in from that edge of that screen the bar and the docks reach
function extent(list, apps, g, mon, edge) {
    var deep = 0, any = false;
    for (var k = 0; k < apps.length; k++) {
        var d = list[apps[k].i];
        if (apps[k].mon !== mon || d.edge !== edge) continue;
        any = true;
        deep = Math.max(deep, thick(d));
    }
    return barOffset(g, edge) + (any ? marginOf(g, edge) + deep : 0);
}

function corners(list, apps, g, mon, edge) {
    var hz = edge === "top" || edge === "bottom";
    return { start: extent(list, apps, g, mon, hz ? "left" : "top"),
             end: extent(list, apps, g, mon, hz ? "right" : "bottom") };
}

function usableLen(list, apps, g, mon, edge) {
    var c = corners(list, apps, g, mon, edge);
    return Math.max(0, edgeLen(g, mon, edge) - c.start - c.end);
}

// the docks on that edge of that screen, in their order: their indexes
function group(list, apps, mon, edge) {
    var out = [];
    for (var k = 0; k < apps.length; k++) if (apps[k].mon === mon && list[apps[k].i].edge === edge) out.push(apps[k].i);
    return out.sort(function (a, b) { return a - b; });
}

// the length of dock i's share of its edge on screen mon
function slotLen(list, apps, g, i, mon) {
    var d = list[i];
    if (!d) return 0;
    var n = group(list, apps, mon, d.edge).length;
    if (n === 0) return 0;
    return Math.floor(usableLen(list, apps, g, mon, d.edge) / n) - (n > 1 ? 6 : 0);
}

// how many icons dock i holds on screen mon at its size
function capacityOn(list, apps, g, i, mon) {
    var d = list[i];
    if (!d) return 0;
    var step = d.size + 12 + 6;
    return Math.max(0, Math.floor((slotLen(list, apps, g, i, mon) - 10 - 2 * g.endRoom(d, thick(d))) / step) - 1);
}

// how many icons dock i holds: the fewest of any screen it shows on
function capacity(list, apps, g, i) {
    var best = -1;
    for (var k = 0; k < apps.length; k++)
        if (apps[k].i === i) { var c = capacityOn(list, apps, g, i, apps[k].mon); best = best < 0 ? c : Math.min(best, c); }
    return Math.max(0, best);
}

// the appearances that break a rule: too many on their edge, or more icons than they hold.
// [{ i, mon, why: "edge" | "room", holds }]
function problems(list, g) {
    var apps = appearances(list, g), out = [];
    for (var k = 0; k < apps.length; k++) {
        var i = apps[k].i, mon = apps[k].mon;
        if (group(list, apps, mon, list[i].edge).length > PER_EDGE) { out.push({ i: i, mon: mon, why: "edge", holds: 0 }); continue; }
        var holds = capacityOn(list, apps, g, i, mon);
        if (list[i].apps.length > holds) out.push({ i: i, mon: mon, why: "room", holds: holds });
    }
    return out;
}

function layoutOk(list, g) { return problems(list, g).length === 0; }

// after breaks no rule that before kept. A dock that changed (its icons, size, edge or
// screens) must fit everywhere it shows; one that didn't may stay as it was, so a hand-edited
// layout that never fitted doesn't block every other change
function changed(a, b) {
    return !a || !b || a.apps.length !== b.apps.length || a.size !== b.size || a.edge !== b.edge
        || a.monitor !== b.monitor;
}

function keeps(before, after, g) {
    var was = problems(before, g).map(function (p) { return p.i + "\u0001" + p.mon; });
    var now = problems(after, g);
    for (var k = 0; k < now.length; k++)
        if (changed(before[now[k].i], after[now[k].i]) || was.indexOf(now[k].i + "\u0001" + now[k].mon) < 0) return false;
    return true;
}

function shows(list, g, i, mon) {
    var apps = appearances(list, g);
    for (var k = 0; k < apps.length; k++) if (apps[k].i === i && apps[k].mon === mon) return true;
    return false;
}

function copy(o, set) {
    var out = {}, k;
    for (k in o) out[k] = o[k];
    for (k in set) out[k] = set[k];
    return out;
}

// Dock i shown on the screens `want` too (names, or ["*"]), keeping the rules. A screen it
// can't show on (its edge there full, or too short for its icons at its size) is left out.
// Returns { list, added: [names], refused: [{ mon, why, holds }] }; "*" is kept only when
// every screen took it.
function showOn(list, i, want, g) {
    var d = list[i];
    if (!d) return { list: list, added: [], refused: [] };
    var every = want.indexOf("*") >= 0;
    var names = every ? g.screens.map(function (s) { return s.name; }) : want.slice();
    var home = appearances(list, g).filter(function (a) { return a.i === i && a.home; }).map(function (a) { return a.mon; })[0];
    var out = list.slice(), added = [], refused = [];
    var also = alsoOf(d).filter(function (m) { return m !== "*"; });
    for (var k = 0; k < names.length; k++) {
        var mon = names[k];
        if (mon === home || also.indexOf(mon) >= 0 || !screenByName(g, mon)) continue;
        var next = out.slice();
        next[i] = copy(out[i], { also: also.concat([mon]) });
        if (shows(next, g, i, mon) && keeps(out, next, g)) { out = next; also = also.concat([mon]); added.push(mon); continue; }
        var p = problems(next, g).filter(function (x) { return x.i === i && x.mon === mon; })[0];
        refused.push({ mon: mon, why: p ? p.why : "edge", holds: p ? p.holds : 0 });
    }
    if (every && refused.length === 0) out[i] = copy(out[i], { also: ["*"] });
    return { list: out, added: added, refused: refused };
}

// dock i no longer shown on mon ("*": on no screen but its home). From every screen, the
// others it was on stay, by name
function hideOn(list, i, mon, g) {
    var d = list[i];
    if (!d) return list;
    var also = alsoOf(d);
    if (also.indexOf("*") >= 0) {
        var home = appearances(list, g).filter(function (a) { return a.i === i && a.home; }).map(function (a) { return a.mon; })[0];
        also = g.screens.map(function (s) { return s.name; }).filter(function (m) { return m !== home; });
    }
    var out = list.slice();
    out[i] = copy(d, { also: mon === "*" ? [] : also.filter(function (m) { return m !== mon; }) });
    return out;
}

// every dock shown on `want` too: showOn for each, in the docks' order
function showAllOn(list, want, g) {
    var out = list, added = 0, refused = [];
    for (var i = 0; i < list.length; i++) {
        var r = showOn(out, i, want, g);
        out = r.list;
        added += r.added.length;
        for (var k = 0; k < r.refused.length; k++)
            refused.push({ i: i, mon: r.refused[k].mon, why: r.refused[k].why, holds: r.refused[k].holds });
    }
    return { list: out, added: added, refused: refused };
}
