.pragma library

// The screenshot editor's sums, with no drawing in them (tests/screenshot-editor.test.js).
// Every place is counted in the picture's own pixels, so what is drawn is what is saved.
//
// A mark is { kind, color, size, ... }:
//   arrow, line, box, oval, blur   a, b       two corners or ends, { x, y }
//   pen, marker                    points     [{ x, y }, ...]
//   text                           a, text
//   number                         a, n
// and a state is { marks, crop }, crop being { x, y, w, h } or null for the whole picture.

var tools = [
    { key: "move",   label: "Move",        keys: "V", icon: "\u{F01BE}", hint: "Drag something you drew. Delete takes it away." },
    { key: "arrow",  label: "Arrow",       keys: "A", icon: "\u{F005C}", hint: "Drag to what you want to point at." },
    { key: "line",   label: "Line",        keys: "L", icon: "\u{F055E}", hint: "Drag a line. Shift keeps it straight." },
    { key: "box",    label: "Box",         keys: "R", icon: "\u{F0763}", hint: "Drag a box. Shift makes it square." },
    { key: "oval",   label: "Oval",        keys: "O", icon: "\u{F0766}", hint: "Drag an oval. Shift makes it a circle." },
    { key: "pen",    label: "Pen",         keys: "P", icon: "\u{F03EB}", hint: "Draw freely." },
    { key: "marker", label: "Highlighter", keys: "H", icon: "\u{F0652}", hint: "Draw over what matters." },
    { key: "text",   label: "Text",        keys: "T", icon: "\u{F0284}", hint: "Click where to write. Shift + Enter starts a new line." },
    { key: "number", label: "Number",      keys: "N", icon: "\u{F0CA0}", hint: "Each click places the next number." },
    { key: "blur",   label: "Blur",        keys: "B", icon: "\u{F00B5}", hint: "Drag over what nobody should read." },
    { key: "crop",   label: "Crop",        keys: "C", icon: "\u{F019E}", hint: "Drag over the part to keep." }
];
function toolFor(letter) {
    var l = String(letter || "").toUpperCase();
    for (var i = 0; i < tools.length; i++) if (tools[i].keys === l) return tools[i].key;
    return "";
}
function tool(key) {
    for (var i = 0; i < tools.length; i++) if (tools[i].key === key) return tools[i];
    return tools[1];
}

// ---- steps back and forward ----
function start() { return { past: [], now: { marks: [], crop: null }, next: [] }; }
function step(h, state) { return { past: h.past.concat([h.now]).slice(-100), now: state, next: [] }; }
function undo(h) {
    return h.past.length === 0 ? h : { past: h.past.slice(0, -1), now: h.past[h.past.length - 1], next: [h.now].concat(h.next) };
}
function redo(h) {
    return h.next.length === 0 ? h : { past: h.past.concat([h.now]), now: h.next[0], next: h.next.slice(1) };
}
function changed(h) { return h.now.marks.length > 0 || h.now.crop !== null; }

function add(state, mark) { return { marks: state.marks.concat([mark]), crop: state.crop }; }
function swap(state, i, mark) {
    return { marks: state.marks.map(function (m, k) { return k === i ? mark : m; }), crop: state.crop };
}
function drop(state, i) { return { marks: state.marks.filter(function (m, k) { return k !== i; }), crop: state.crop }; }
function nextNumber(state) {
    var n = 0;
    state.marks.forEach(function (m) { if (m.kind === "number") n = Math.max(n, m.n); });
    return n + 1;
}

// ---- shapes ----
// how thick a mark of size 0, 1 or 2 is; `unit` is a point of the screen in picture pixels
function thick(size, unit) { return [3, 5, 9][size] * unit; }
function letter(size, unit) { return Math.round([18, 28, 44][size] * unit); }
function far(a, b) { return Math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)); }

// the rectangle between two points
function rect(a, b) { return { x: Math.min(a.x, b.x), y: Math.min(a.y, b.y), w: Math.abs(a.x - b.x), h: Math.abs(a.y - b.y) }; }
// the same in whole pixels and inside the picture; null when too small to be meant
function crop(a, b, w, h) {
    var x0 = Math.max(0, Math.round(Math.min(a.x, b.x))), x1 = Math.min(w, Math.round(Math.max(a.x, b.x)));
    var y0 = Math.max(0, Math.round(Math.min(a.y, b.y))), y1 = Math.min(h, Math.round(Math.max(a.y, b.y)));
    if (x1 - x0 < 8 || y1 - y0 < 8) return null;
    return x0 === 0 && y0 === 0 && x1 === w && y1 === h ? null : { x: x0, y: y0, w: x1 - x0, h: y1 - y0 };
}
// b with Shift held: a line in steps of 45 degrees, a box or an oval as wide as it is high
function straight(kind, a, b) {
    var dx = b.x - a.x, dy = b.y - a.y;
    if (kind === "arrow" || kind === "line") {
        var turn = Math.round(Math.atan2(dy, dx) / (Math.PI / 4)) * (Math.PI / 4), len = far(a, b);
        return { x: a.x + Math.cos(turn) * len, y: a.y + Math.sin(turn) * len };
    }
    var side = Math.max(Math.abs(dx), Math.abs(dy));
    return { x: a.x + (dx < 0 ? -side : side), y: a.y + (dy < 0 ? -side : side) };
}
// an arrow's outline: thin at its tail, wide at its head, and never longer than it is
function arrow(a, b, t) {
    var len = Math.max(0.001, far(a, b)), ux = (b.x - a.x) / len, uy = (b.y - a.y) / len;
    var head = Math.min(len, t * 4.6), wide = head * 0.46, neck = Math.min(t * 0.62, wide * 0.6), tail = neck * 0.45;
    function at(along, out) { return { x: a.x + ux * along - uy * out, y: a.y + uy * along + ux * out }; }
    return [at(0, tail), at(len - head * 0.86, neck), at(len - head, wide), at(len, 0),
            at(len - head, -wide), at(len - head * 0.86, -neck), at(0, -tail), at(0, tail)];
}
// a drawn line as a path, its corners rounded through the middles of its parts
function path(points) {
    if (points.length === 0) return "";
    function p(q) { return q.x.toFixed(1) + " " + q.y.toFixed(1); }
    var s = "M " + p(points[0]);
    if (points.length === 1) return s + " l 0.1 0";
    for (var i = 1; i < points.length - 1; i++)
        s += " Q " + p(points[i]) + " " + p({ x: (points[i].x + points[i + 1].x) / 2, y: (points[i].y + points[i + 1].y) / 2 });
    return s + " L " + p(points[points.length - 1]);
}
// worth keeping: a click that was not a drag draws nothing
function meant(mark, unit) {
    if (mark.kind === "text") return mark.text.trim() !== "";
    if (mark.kind === "number" || mark.kind === "pen") return true;
    if (mark.kind === "marker") return mark.points.length > 1;
    var r = rect(mark.a, mark.b);
    return mark.kind === "blur" ? r.w >= 4 * unit && r.h >= 4 * unit : Math.max(r.w, r.h) >= 4 * unit;
}

// ---- moving ----
function moved(mark, dx, dy) {
    var m = Object.assign({}, mark), go = function (p) { return { x: p.x + dx, y: p.y + dy }; };
    if (m.a) m.a = go(m.a);
    if (m.b) m.b = go(m.b);
    if (m.points) m.points = m.points.map(go);
    return m;
}
// the room a mark takes; a text's own size comes from whoever drew it
function bounds(mark, unit, textSize) {
    var t = thick(mark.size, unit);
    if (mark.kind === "text") return { x: mark.a.x, y: mark.a.y, w: (textSize || {}).w || t * 6, h: (textSize || {}).h || letter(mark.size, unit) };
    if (mark.kind === "number") { var d = letter(mark.size, unit) * 1.5; return { x: mark.a.x - d / 2, y: mark.a.y - d / 2, w: d, h: d }; }
    var ps = mark.points || [mark.a, mark.b], xs = ps.map(function (p) { return p.x; }), ys = ps.map(function (p) { return p.y; });
    var out = mark.kind === "blur" ? 0 : mark.kind === "marker" ? t * 2 : mark.kind === "arrow" ? t * 2 : t / 2;
    var x = Math.min.apply(null, xs) - out, y = Math.min.apply(null, ys) - out;
    return { x: x, y: y, w: Math.max.apply(null, xs) + out - x, h: Math.max.apply(null, ys) + out - y };
}
function toLine(p, a, b) {
    var l2 = (b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y);
    var k = l2 === 0 ? 0 : Math.max(0, Math.min(1, ((p.x - a.x) * (b.x - a.x) + (p.y - a.y) * (b.y - a.y)) / l2));
    return far(p, { x: a.x + k * (b.x - a.x), y: a.y + k * (b.y - a.y) });
}
// the mark under a point, the last drawn first (blurs lie under the rest); -1 for none
function hit(marks, p, unit, textSizes) {
    function on(m, i) {
        var near = thick(m.size, unit) / 2 + 6 * unit;
        if (m.kind === "arrow" || m.kind === "line") return toLine(p, m.a, m.b) <= near + (m.kind === "arrow" ? thick(m.size, unit) : 0);
        if (m.points) {
            if (m.kind === "marker") near += thick(m.size, unit) * 1.5;
            return m.points.some(function (q, k) { return toLine(p, m.points[Math.max(0, k - 1)], q) <= near; });
        }
        var r = bounds(m, unit, (textSizes || {})[i]);
        return p.x >= r.x - near && p.x <= r.x + r.w + near && p.y >= r.y - near && p.y <= r.y + r.h + near;
    }
    for (var pass = 0; pass < 2; pass++)
        for (var i = marks.length - 1; i >= 0; i--)
            if ((marks[i].kind === "blur") === (pass === 1) && on(marks[i], i)) return i;
    return -1;
}

// ---- the view ----
// how large the picture is shown: whole, never past its own size, but a tiny one up to twice
function zoom(w, h, roomW, roomH, dpr) {
    var fit = Math.min(roomW / w, roomH / h), own = 1 / dpr;
    return Math.min(fit, Math.max(w, h) * own < 360 ? own * 2 : own);
}
// black or white, whichever is read on a colour
function onColor(r, g, b) { return 0.299 * r + 0.587 * g + 0.114 * b > 0.6 ? "#101010" : "#ffffff"; }
