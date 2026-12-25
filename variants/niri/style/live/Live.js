.pragma library
.import "../Colors.js" as Colors

// Live looks: what can move over the lines, the surface and the ornaments of a look, for
// everything Paint.js paints. The part itself stays as it was painted; live.frag puts light
// and colour over it. Plain functions, so they can be tested.

// `code` is the number live.frag knows a movement by
var kinds = {
    run:     { code: 1,  label: "Running light", about: "A light runs round the edge." },
    sparks:  { code: 2,  label: "Sparks", about: "Small lights follow each other round the edge." },
    flow:    { code: 3,  label: "Flowing colours", about: "The theme's colours flow along it." },
    breathe: { code: 4,  label: "Breathing", about: "It slowly glows and fades." },
    flicker: { code: 5,  label: "Old tube", about: "Its light is a little unsteady, like an old neon tube." },
    sheen:   { code: 6,  label: "Sheen", about: "A soft shine passes over it now and then." },
    clouds:  { code: 7,  label: "Clouds", about: "Clouds in the theme's colours drift through it." },
    waves:   { code: 8,  label: "Waves", about: "Slow waves roll along the bottom." },
    scan:    { code: 9,  label: "Old screen", about: "The lines of an old screen roll down." },
    twinkle: { code: 10, label: "Twinkle", about: "Each one shines in its own time." },
    drift:   { code: 11, label: "Drifting colours", about: "The theme's colours drift through the words." }
};
var parts = {
    lines:     { key: "liveLines", options: ["none", "run", "sparks", "flow", "breathe", "flicker"], strength: [0.45, 0.75, 1] },
    // words sit on a surface, so what moves there stays faint
    surface:   { key: "liveSurface", options: ["none", "sheen", "clouds", "waves", "scan", "breathe"], strength: [0.06, 0.11, 0.18] },
    ornaments: { key: "liveOrnaments", options: ["none", "twinkle", "sheen", "flow", "breathe"], strength: [0.45, 0.75, 1] }
};
// what is written on a look, or straight on the wallpaper (Showcase's widgets)
var ink = { key: "liveInk", options: ["none", "drift", "sheen", "twinkle", "breathe", "flicker"], strength: [0.5, 0.8, 1] };
var speeds = { slow: 0.5, normal: 1, fast: 2 };
var strengths = { soft: 0, normal: 1, strong: 2 };

function label(k) { return kinds[k] ? kinds[k].label : "Still"; }
function about(k) { return kinds[k] ? kinds[k].about : ""; }

// the parts of a look that move: [{ part, kind }]. `p` is what Paint.js paints it from; a part
// that is not there has nothing to move
function moving(look, p, noFill) {
    var out = [];
    if (!look || !p) return out;
    for (var part in parts) {
        var k = look[parts[part].key];
        if (!kinds[k] || parts[part].options.indexOf(k) < 0) continue;
        if (part === "lines" && (!p.lines || p.lines === "none")) continue;
        if (part === "ornaments" && (!p.ornament || p.ornament === "none")) continue;
        if (part === "surface" && noFill) continue;
        out.push({ part: part, kind: k });
    }
    return out;
}

function inkMoving(look) {
    var k = look ? look[ink.key] : "";
    return kinds[k] && ink.options.indexOf(k) >= 0 ? [{ part: "ink", kind: k }] : [];
}

// the same picture with only that part in it, in full colour: live.frag reads how much of it
// is where
function maskOf(p, part) {
    var out = {};
    for (var k in p) out[k] = p[k];
    out.only = part;
    out.line = "#ffffff"; out.mark = "#ffffff";
    out.lineGrad = []; out.markGrad = [];
    return out;
}

// where the shape is in its picture (Paint.js, draw())
function boxOf(p) {
    var m = p.margin || 0, start = p.edge === "start" ? 0 : m, end = p.edge === "end" ? 0 : m;
    return p.vertical ? { x: start, y: m, w: Math.max(1, p.width - start - end), h: Math.max(1, p.height - 2 * m) }
                      : { x: m, y: start, w: Math.max(1, p.width - 2 * m), h: Math.max(1, p.height - start - end) };
}

// how far a movement goes until it is where it began, and how fast, in px (a second). Round
// the edge a whole number fits, so nothing is cut where it closes
function pace(kind, box) {
    var round = 2 * (box.w + box.h);
    if (kind === "run") return { period: round / Math.max(1, Math.round(round / 1500)), speed: 240 };
    if (kind === "sparks") return { period: round / Math.max(1, Math.round(round / 26)), speed: 36 };
    if (kind === "flow") { var f = round / Math.max(1, Math.round(round / 1500)); return { period: f, speed: f / 10 }; }
    // the sheen comes from out of sight, passes, and is out of sight again where it starts over
    if (kind === "sheen") return { period: box.w + box.h * 0.5 + 520 + 500, speed: 320 };
    if (kind === "drift") return { period: 520, speed: 52 };
    if (kind === "scan") return { period: 6, speed: 9 };
    return { period: 1, speed: 0 };
}
function strengthOf(look, part) { var s = strengths[look.liveStrength]; return (part === "ink" ? ink : parts[part]).strength[s === undefined ? 1 : s]; }
function speedOf(look) { return speeds[look.liveSpeed] || 1; }

// ---- its colours -----------------------------------------------------------------------

function rgb(c) { return [1, 3, 5].map(function (i) { return parseInt(c.substr(i, 2), 16); }); }
function mix(a, b, k) {
    var x = rgb(a), y = rgb(b);
    return "#" + x.map(function (v, i) { return ("0" + Math.round(v + (y[i] - v) * k).toString(16)).slice(-2); }).join("");
}
function lum(c) { var v = rgb(c); return (0.299 * v[0] + 0.587 * v[1] + 0.114 * v[2]) / 255; }
// a light is brighter than the accent on a dark look; on a pale one it is deeper, or it
// could not be seen
function lightOf(pal) { return lum(pal.bg) > 0.6 ? mix(pal.ac, "#000000", 0.25) : mix(pal.ac, "#ffffff", 0.65); }
// four colours that lead into each other, and the last into the first
function coloursOf(pal) {
    var s = (pal.spectrum || []).map(Colors.hex);
    if (s.length < 2) return [pal.ac, mix(pal.ac, "#ffffff", 0.45), pal.ac, mix(pal.ac, "#000000", 0.35)];
    return [0, 1, 2, 3].map(function (i) { return s[s.length >= 4 ? Math.round(i * (s.length - 1) / 3) : i % s.length]; });
}
