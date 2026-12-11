.pragma library
.import "Ends.js" as Ends
.import "Surfaces.js" as Surfaces
.import "Ornaments.js" as Ornaments
.import "../Style.js" as Style
// Community parts: ends, surfaces and ornaments that a look brings as data, never code
// (look.json "parts", checked by aequalyn-store, gathered into ~/.local/share/aequalyn/
// parts.json). Each is drawn here from its data and joins the built-in ones everywhere
// (bar, docks, panels, tiles), named "<look>/<part>". A part whose look is gone is simply
// not there: the saved value then falls back to Aequalyn's default (Style.cleanValue).
//
//   ends       { id, label, points: [[u, v], ...] }  u 0..1 how deep, v 1 (bottom) .. 0 (top)
//   surfaces   { id, label, fill?: 0..1, layers: [ gradient | stripes | dots | grid | highlight ] }
//   ornaments  { id, label, mark: dot|ring|diamond|star|cross, at: corners|sides|ends, size: 1..12 }

var added = { ends: [], surfaces: [], ornaments: [] };

// a colour of the palette the painter has worked out (Style.params)
function colour(g, name) {
    var p = g.p;
    if (name === "bg") return p.fill || "rgba(0,0,0,0.5)";
    if (name === "text" || name === "light") return p.light || "rgba(255,255,255,0.3)";
    if (name === "dark") return p.dark || "rgba(0,0,0,0.3)";
    return p.mark || g.ink || g.tone;
}
function num(v, lo, hi, d) { var n = Number(v); return isFinite(n) ? Math.max(lo, Math.min(hi, n)) : d; }

// ---- surfaces: layers drawn inside the shape (Paint.js has clipped to it) --------------
function surfaceInside(layers) {
    return function (g) {
        var ctx = g.ctx, x0 = g.x0, y0 = g.y0, x1 = g.x1, y1 = g.y1, L = g.L, T = g.T, S = g.S || T;
        for (var i = 0; i < layers.length; i++) {
            var l = layers[i];
            ctx.save();
            ctx.globalAlpha = num(l.alpha, 0, 1, 0.3);
            if (l.type === "gradient") {
                var a = num(l.angle, 0, 359, 90) * Math.PI / 180, cx = x0 + L / 2, cy = y0 + T / 2;
                var r = Math.abs(Math.cos(a)) * L / 2 + Math.abs(Math.sin(a)) * T / 2;
                var gr = ctx.createLinearGradient(cx - Math.cos(a) * r, cy - Math.sin(a) * r, cx + Math.cos(a) * r, cy + Math.sin(a) * r);
                gr.addColorStop(0, colour(g, l.from));
                gr.addColorStop(1, colour(g, l.to));
                ctx.fillStyle = gr;
                ctx.fillRect(x0, y0, L, T);
            } else if (l.type === "highlight") {
                var h = Math.min(T, S) * 0.45, top = l.side !== "bottom";
                var hg = ctx.createLinearGradient(0, top ? y0 : y1, 0, top ? y0 + h : y1 - h);
                hg.addColorStop(0, colour(g, "light"));
                hg.addColorStop(1, "rgba(255,255,255,0)");
                ctx.fillStyle = hg;
                ctx.fillRect(x0, top ? y0 : y1 - h, L, h);
            } else {
                // a pattern, its size what it is on a bar 32 px thick
                var sz = Math.max(2, num(l.size, 2, 64, 8) * S / 32);
                ctx.fillStyle = colour(g, l.color);
                ctx.strokeStyle = colour(g, l.color);
                ctx.lineWidth = Math.max(0.6, sz / 8);
                if (l.type === "stripes") {
                    for (var sx = x0 - T; sx < x1 + T; sx += sz * 2) {
                        ctx.beginPath();
                        ctx.moveTo(sx, y1); ctx.lineTo(sx + sz, y1); ctx.lineTo(sx + sz + T, y0); ctx.lineTo(sx + T, y0);
                        ctx.closePath(); ctx.fill();
                    }
                } else if (l.type === "dots") {
                    var dr = Math.max(0.6, sz / 5);
                    for (var dy = y0 + sz / 2, row = 0; dy < y1; dy += sz, row++)
                        for (var dx = x0 + (row % 2 ? sz : sz / 2); dx < x1; dx += sz)
                            { ctx.beginPath(); ctx.arc(dx, dy, dr, 0, Math.PI * 2, false); ctx.fill(); }
                } else if (l.type === "grid") {
                    ctx.beginPath();
                    for (var gx = x0 + sz; gx < x1; gx += sz) { ctx.moveTo(gx, y0); ctx.lineTo(gx, y1); }
                    for (var gy = y0 + sz; gy < y1; gy += sz) { ctx.moveTo(x0, gy); ctx.lineTo(x1, gy); }
                    ctx.stroke();
                }
            }
            ctx.restore();
        }
    };
}

// ---- ornaments: one mark, at the corners, the middle of the long sides or each end ------
function mark(ctx, kind, x, y, s) {
    ctx.beginPath();
    if (kind === "ring") { ctx.arc(x, y, s, 0, Math.PI * 2, false); ctx.stroke(); return; }
    if (kind === "diamond") { ctx.moveTo(x - s, y); ctx.lineTo(x, y - s * 0.75); ctx.lineTo(x + s, y); ctx.lineTo(x, y + s * 0.75); ctx.closePath(); ctx.fill(); return; }
    if (kind === "cross") { ctx.moveTo(x - s, y); ctx.lineTo(x + s, y); ctx.moveTo(x, y - s); ctx.lineTo(x, y + s); ctx.stroke(); return; }
    if (kind === "star") {
        for (var k = 0; k < 10; k++) {
            var a = -Math.PI / 2 + k * Math.PI / 5, r = k % 2 ? s * 0.45 : s;
            if (k === 0) ctx.moveTo(x + Math.cos(a) * r, y + Math.sin(a) * r); else ctx.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r);
        }
        ctx.closePath(); ctx.fill(); return;
    }
    ctx.arc(x, y, s, 0, Math.PI * 2, false); ctx.fill();
}
function ornamentDraw(o) {
    return function (g) {
        var p = g.p;
        if (!p.mark) return;
        var ctx = g.ctx, S = g.S || g.T, H = g.T, s = Math.max(1, num(o.size, 1, 12, 3) * S / 32);
        var inX = Math.max(g.r * 0.5, S * 0.3), inY = Math.max(2, S * 0.18) + s;
        var at = [];
        if (o.at === "sides") at = [[g.x0 + g.L / 2, g.y0 + inY], [g.x0 + g.L / 2, g.y1 - inY]];
        else if (o.at === "ends") at = [[g.x0 + inX, g.y0 + H / 2], [g.x1 - inX, g.y0 + H / 2]];
        else at = [[g.x0 + inX, g.y0 + inY], [g.x1 - inX, g.y0 + inY], [g.x0 + inX, g.y1 - inY], [g.x1 - inX, g.y1 - inY]];
        ctx.save();
        ctx.fillStyle = p.mark;
        ctx.strokeStyle = p.mark;
        ctx.lineWidth = Math.max(0.8, s / 3);
        ctx.globalAlpha = 0.85;
        for (var i = 0; i < at.length; i++) mark(ctx, o.mark, at[i][0], at[i][1], s);
        ctx.restore();
    };
}

// ---- registering -------------------------------------------------------------------------
function drop(arr, key) { var i = arr.indexOf(key); if (i >= 0) arr.splice(i, 1); }
function dropFrom(mod, list, key) {
    delete mod.byKey[key];
    for (var i = mod.list.length - 1; i >= 0; i--) if (mod.list[i].key === key) mod.list.splice(i, 1);
    drop(list.options, key);
    delete list.labels[key];
    if (list.abouts) delete list.abouts[key];
}
function addTo(mod, list, entry, about) {
    mod.list.push(entry);
    mod.byKey[entry.key] = entry;
    list.options.push(entry.key);
    list.labels[entry.key] = entry.label;
    if (list.abouts) list.abouts[entry.key] = about;
}
// every community part out, then the ones in `doc` (parts.json) in; returns how many
function load(doc) {
    var k;
    for (k = 0; k < added.ends.length; k++) { dropFrom(Ends, Style.ends, added.ends[k]); delete Ends.forms[added.ends[k]]; }
    for (k = 0; k < added.surfaces.length; k++) dropFrom(Surfaces, Style.surfaces, added.surfaces[k]);
    for (k = 0; k < added.ornaments.length; k++) dropFrom(Ornaments, Style.ornaments, added.ornaments[k]);
    added = { ends: [], surfaces: [], ornaments: [] };
    var looks = doc && doc.looks && typeof doc.looks === "object" ? doc.looks : {};
    var n = 0;
    for (var look in looks) {
        var parts = looks[look] || {}, by = "From the look " + look + ".";
        (parts.ends || []).forEach(function (e) {
            var key = look + "/" + e.id, pts = e.points;
            if (Ends.byKey[key] || !Array.isArray(pts) || pts.length < 2) return;
            Ends.forms[key] = function (T, L) {
                var s = Math.min(T * 0.5, L / 3), out = [], links = [];
                for (var i = 0; i < pts.length; i++) { out.push([num(pts[i][0], 0, 1, 0) * s, num(pts[i][1], 0, 1, 0) * T]); if (i) links.push(null); }
                return { pts: out, links: links };
            };
            addTo(Ends, Style.ends, { key: key, label: String(e.label || e.id), about: by, form: function () { return key; },
                                      room: { deep: 0.12 }, extraMargin: true, community: true }, by);
            added.ends.push(key); n++;
        });
        (parts.surfaces || []).forEach(function (s) {
            var key = look + "/" + s.id;
            if (Surfaces.byKey[key] || !Array.isArray(s.layers)) return;
            addTo(Surfaces, Style.surfaces, { key: key, label: String(s.label || s.id), about: by, fill: num(s.fill, 0, 1, 1),
                                              noTexture: true, community: true, inside: surfaceInside(s.layers) }, by);
            added.surfaces.push(key); n++;
        });
        (parts.ornaments || []).forEach(function (o) {
            var key = look + "/" + o.id;
            if (Ornaments.byKey[key]) return;
            addTo(Ornaments, Style.ornaments, { key: key, label: String(o.label || o.id), about: by, community: true,
                                                draw: ornamentDraw(o) }, by);
            added.ornaments.push(key); n++;
        });
    }
    return n;
}
