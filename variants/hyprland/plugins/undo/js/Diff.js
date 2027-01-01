.pragma library

// What changed between two versions of the settings, and how to put it back. Plain
// functions, so node can test them. A change is { path: [keys], had, old }.

// what the shell notes down for itself: undoing that would do nothing anyone asked for
var OWN = ["pluginsKnown", "noSandboxPlugins", "rootAllowed", "version", "updateChannel"];

function isMap(v) { return !!v && typeof v === "object" && !Array.isArray(v); }

function changes(before, after) {
    var out = [];
    (function walk(a, b, path) {
        var keys = Object.keys(a).concat(Object.keys(b).filter(function(k) { return !(k in a); }));
        keys.forEach(function(k) {
            if (path.length === 0 && OWN.indexOf(k) >= 0) return;
            if (isMap(a[k]) && isMap(b[k])) walk(a[k], b[k], path.concat([k]));
            else if (JSON.stringify(a[k]) !== JSON.stringify(b[k])) out.push({ path: path.concat([k]), had: k in a, old: a[k] });
        });
    })(isMap(before) ? before : {}, isMap(after) ? after : {}, []);
    return out;
}

// the settings with those changes taken back; everything else stays as it is now
function back(now, list) {
    var out = JSON.parse(JSON.stringify(now));
    list.forEach(function(c) {
        var at = out;
        for (var i = 0; i < c.path.length - 1; i++) { if (!isMap(at[c.path[i]])) at[c.path[i]] = {}; at = at[c.path[i]]; }
        var k = c.path[c.path.length - 1];
        if (c.had) at[k] = c.old; else delete at[k];
    });
    return out;
}

// two changes close together (a slider on its way) are one: the older values win
function join(first, next) {
    var seen = {}, out = first.slice();
    first.forEach(function(c) { seen[c.path.join("\n")] = true; });
    next.forEach(function(c) { if (!seen[c.path.join("\n")]) out.push(c); });
    return out;
}
