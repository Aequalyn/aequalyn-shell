.pragma library
// The equaliser's bands and ready-made settings, and the curve they make together.
// aequalyn-sound has the same bands and turns the whole down by what they raise.

var freqs = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000];
var most = 12;
var q = 1.41;

var presets = [
    { key: "flat", label: "Flat", bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] },
    { key: "bass", label: "More bass", bands: [6, 5, 4, 2, 0, 0, 0, 0, 0, 0] },
    { key: "treble", label: "More treble", bands: [0, 0, 0, 0, 0, 0, 2, 3, 5, 6] },
    { key: "voice", label: "Clear voices", bands: [-4, -3, -1, 0, 2, 4, 4, 3, 1, 0] },
    { key: "lively", label: "Lively", bands: [4, 3, 1, 0, -1, -1, 0, 2, 3, 4] },
    { key: "soft", label: "Soft", bands: [0, 0, 0, 0, 0, -1, -2, -4, -5, -6] },
    { key: "laptop", label: "Laptop speakers", bands: [-6, -2, 3, 4, 2, 0, 0, 1, 2, 2] }
];

function preset(key) {
    for (var i = 0; i < presets.length; i++) if (presets[i].key === key) return presets[i];
    return null;
}
function label(key) { var p = preset(key); return p ? p.label : "Your own"; }

function clamp(v) { return Math.max(-most, Math.min(most, Math.round(v))); }

// what choosing a preset changes; "own" brings back the last curve made by hand
function choose(eq, key) {
    var p = preset(key);
    return p ? { preset: p.key, bands: p.bands.slice() } : { preset: "own", bands: (eq.own || presets[0].bands).slice() };
}
// one band moved by hand
function move(eq, i, v) {
    var b = eq.bands.slice();
    b[i] = clamp(v);
    return { preset: "own", bands: b, own: b.slice() };
}

// where a frequency is on the graph: every octave is as wide
function x(f) { return Math.log(f / 22) / Math.log(22000 / 22); }
function frequency(t) { return 22 * Math.pow(1000, t); }

// how many dB the bands together change frequency f, as PipeWire's filters do
function response(bands, f) {
    var total = 0, w = 2 * Math.PI * f / 48000, cw = Math.cos(w), sw = -Math.sin(w), c2 = Math.cos(2 * w), s2 = -Math.sin(2 * w);
    for (var i = 0; i < freqs.length; i++) {
        if (!bands[i]) continue;
        var a = Math.pow(10, bands[i] / 40), w0 = 2 * Math.PI * freqs[i] / 48000;
        var al = Math.sin(w0) / (2 * q), c = -2 * Math.cos(w0);
        var size = function (m) {
            var re = (1 + al * m) + c * cw + (1 - al * m) * c2, im = c * sw + (1 - al * m) * s2;
            return Math.sqrt(re * re + im * im);
        };
        total += 20 * Math.log(size(a) / size(1 / a)) / Math.LN10;
    }
    return total;
}

function hertz(f) { return f >= 1000 ? (f / 1000) + "k" : String(f); }
function decibel(v) { return (v > 0 ? "+" : v < 0 ? "−" : "") + Math.abs(Math.round(v)); }
