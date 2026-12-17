.pragma library

// The sizes of a dock's parts, and the biggest icon size that keeps every icon inside the
// dock. Pure numbers, tested by tests/dock-fit.test.js.
//
// The size in the settings is what the dock wants. A bigger desktop scale leaves fewer
// logical pixels along the edge, and open apps join the first dock on their own, so the
// icons shrink when they would run past the dock's ends, and grow back when there is room.

var MIN = 8;

// the parts for icons of size s in a dock set to size want: slot, gap and padding shrink along
function parts(s, want) {
    var k = want > 0 ? Math.min(1, s / want) : 1;
    var cell = s + Math.max(2, Math.round(12 * k));
    var pad = Math.max(3, Math.round(8 * k));
    return { size: s, cell: cell, gap: Math.max(1, Math.round(6 * k)), pad: pad, thick: cell + pad * 2 };
}

// how long the dock is with count slots; end is the room its ends take (one side)
function length(p, count, end) {
    return count * (p.cell + p.gap) - p.gap + 2 * (p.pad + end);
}

// the parts at the biggest size, up to want, whose count slots fit in room.
// endRoom(thick, pad) measures the ends for a thickness. No room known yet: as wanted
function fit(want, count, room, endRoom) {
    var s = Math.max(1, Math.round(want));
    var low = Math.min(s, MIN);
    for (; s > low; s--) {
        var p = parts(s, want);
        if (!(room > 0) || length(p, count, endRoom(p.thick, p.pad)) <= room) return p;
    }
    return parts(low, want);
}

// the biggest icon that stays in its slot and clear of rounded corners: a square centred in
// the thickness touches a corner of radius r once it is closer than 0.293 r to both edges
function icon(p, scale, ends, radius) {
    var px = Math.min(p.cell - 2, Math.round(p.size * scale / 100));
    if (ends === "rounded") px = Math.min(px, Math.floor(p.thick - 0.586 * Math.min(radius, p.thick / 2)));
    return Math.max(4, px);
}
