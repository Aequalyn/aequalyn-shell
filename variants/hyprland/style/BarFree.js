.pragma library

// The bar in three parts, each anywhere on the screen and at its own size (Control Center ->
// Bar -> Size and place). Plain functions, so node can test them.
//
// A part's place is a share of the room it has to move in: x 0 is against the left edge, 1
// against the right one, 0.5 in the middle. So it stays where it was put when its widgets get
// wider, and on a screen of another size.

var PARTS = ["left", "center", "right"];
var HOME = { left: { x: 0, y: 0, size: 100 }, center: { x: 0.5, y: 0, size: 100 }, right: { x: 1, y: 0, size: 100 } };
var SIZE = [60, 200];

function num(v, lo, hi, or) { return typeof v === "number" && isFinite(v) ? Math.max(lo, Math.min(hi, v)) : or; }

// on: free (else against an edge, in one piece); locked: they can't be dragged;
// clear: windows keep clear of the parts at the top and the bottom; under: they lie on the
// desktop, under the windows
function clean(raw) {
    var d = raw && typeof raw === "object" && !Array.isArray(raw) ? raw : {}, out = {};
    out.on = d.on === true;
    out.locked = d.locked === true;
    out.clear = d.clear !== false;
    out.under = d.under === true;
    out.parts = {};
    PARTS.forEach(function(k) {
        var p = d.parts && typeof d.parts === "object" && d.parts[k] ? d.parts[k] : {}, h = HOME[k];
        out.parts[k] = { x: num(p.x, 0, 1, h.x), y: num(p.y, 0, 1, h.y), size: Math.round(num(p.size, SIZE[0], SIZE[1], h.size)), vertical: p.vertical === true };
    });
    return out;
}

// where a part of that size goes, in pixels, and back
function at(share, room, size) { return Math.round(share * Math.max(0, room - size)); }
function share(pos, room, size) { return room - size <= 0 ? 0 : Math.max(0, Math.min(1, pos / (room - size))); }

// the edge a part lies along: a level one the top or the bottom, a vertical one the left or
// the right; "" away from both
function edgeOf(p) {
    var v = p.vertical ? p.x : p.y;
    return v <= 0.002 ? (p.vertical ? "left" : "top") : v >= 0.998 ? (p.vertical ? "right" : "bottom") : "";
}
// how much bigger than the bar's own thickness what sits at that edge is; 0: nothing there
function sizeAt(cfg, edge) {
    return PARTS.reduce(function(m, k) { return edgeOf(cfg.parts[k]) === edge ? Math.max(m, cfg.parts[k].size / 100) : m; }, 0);
}

// a dragged side: to the nearest line within `near` px. lines: [{ at, line }], line is where
// the guide is drawn
function snap(pos, lines, near) {
    var best = null, d = near;
    lines.forEach(function(l) { var e = Math.abs(l.at - pos); if (e <= d) { best = l; d = e; } });
    return best ? { pos: best.at, line: best.line } : { pos: pos, line: -1 };
}
// the lines along one axis for a part `size` long: the screen's edges and middle, then each
// other part's start, middle and end ([{ a, len }])
function linesFor(room, size, others) {
    var out = [{ at: 0, line: 0 }, { at: (room - size) / 2, line: room / 2 }, { at: room - size, line: room }];
    others.forEach(function(o) {
        out.push({ at: o.a, line: o.a }, { at: o.a + (o.len - size) / 2, line: o.a + o.len / 2 }, { at: o.a + o.len - size, line: o.a + o.len });
    });
    return out;
}

// the look a part wears: the bar's, but one shape no longer than its widgets, away from the edge
function lookFor(look) {
    var l = Object.assign({}, look, { attach: false, floatGap: 0, sideGap: 0, centerMin: 0, mirrorSides: false, regions: "all" });
    if (l.shape === "full") l.edgeGap = 2;
    if (l.shape === "full" || l.shape === "pill") { l.shape = "pill"; l.pillFit = true; }
    return l;
}
