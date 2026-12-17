.pragma library

// The installed apps as plain rows, and how they are named, sorted and searched. No Qt in
// here, so it is tested in Node (tests/app-list.test.js). AppEntries.qml holds the list.

// an Exec line as an argument list: quotes and backslashes as the Desktop Entry
// specification has them, field codes (%f, %U, ...) left out
function argv(exec) {
    var out = [], cur = "", has = false, quote = "";
    var s = String(exec || "");
    for (var i = 0; i < s.length; i++) {
        var c = s[i];
        if (quote) {
            if (c === quote) quote = "";
            else if (c === "\\" && quote === "\"" && i + 1 < s.length) cur += s[++i];
            else cur += c;
        } else if (c === "\"" || c === "'") { quote = c; has = true; }
        else if (c === "\\" && i + 1 < s.length) { cur += s[++i]; has = true; }
        else if (c === " " || c === "\t") { if (has) out.push(cur); cur = ""; has = false; }
        else if (c === "%" && i + 1 < s.length) {
            if (s[++i] === "%") { cur += "%"; has = true; }
        } else { cur += c; has = true; }
    }
    if (has) out.push(cur);
    return out;
}

// what else an app's windows may call it. A snap's entry is <snap>_<app>, its window
// usually just <snap> or <app>
function aliases(id) {
    var s = String(id || "").toLowerCase().replace(/\.desktop$/, "");
    var m = s.match(/^([a-z0-9][a-z0-9-]*)_([a-z0-9][a-z0-9._-]*)$/);
    return m ? [m[1], m[2], m[1] + "." + m[2]].filter(function (x, i, a) { return a.indexOf(x) === i; }) : [];
}

// a copy of a desktop entry. The launchers search and sort these instead of the entries
// themselves: reading a property of each entry on every key press is slow, and the entries
// are deleted under the launcher when the system's apps change
function row(e) {
    var name = String(e.name || e.id || "");
    var r = {
        id: String(e.id || ""), name: name, genericName: String(e.genericName || ""), comment: String(e.comment || ""),
        icon: String(e.icon || ""), startupClass: String(e.startupClass || ""),
        runInTerminal: e.runInTerminal === true, noDisplay: e.noDisplay === true,
        workingDirectory: String(e.workingDirectory || ""),
        command: Array.prototype.slice.call(e.command || []),
        categories: Array.prototype.slice.call(e.categories || []),
        keywords: Array.prototype.slice.call(e.keywords || [])
    };
    return index(r);
}

// the row's words, lowered once
function index(r) {
    r.low = r.name.trim().toLowerCase();
    r.words = [r.low, String(r.genericName || "").toLowerCase()]
        .concat((r.keywords || []).map(function (k) { return String(k).toLowerCase(); }))
        .concat((r.categories || []).map(function (c) { return String(c).toLowerCase(); })).join("\n");
    r.rank = r.isCli === true || r.runInTerminal === true ? 1 : 0;   // terminal programs list last
    return r;
}

function sort(rows) {
    return rows.sort(function (a, b) { return a.rank - b.rank || a.low.localeCompare(b.low); });
}

// one row per name and id, the first one wins, sorted
function merge(lists) {
    var ids = {}, names = {}, out = [];
    for (var i = 0; i < lists.length; i++) for (var j = 0; j < lists[i].length; j++) {
        var r = lists[i][j];
        if (!r.low || r.noDisplay || names["n" + r.low] || ids["i" + r.id]) continue;
        names["n" + r.low] = ids["i" + r.id] = true;
        out.push(r);
    }
    return sort(out);
}

// the rows matching q, from a sorted list: apps before terminal programs, and in each the
// names that start with q first
function find(rows, q) {
    q = String(q || "").trim().toLowerCase();
    if (q === "") return rows;
    var parts = [[], [], [], []];
    for (var i = 0; i < rows.length; i++) {
        var r = rows[i];
        if (r.words.indexOf(q) >= 0) parts[r.rank * 2 + (r.low.indexOf(q) === 0 ? 0 : 1)].push(r);
    }
    return parts[0].concat(parts[1], parts[2], parts[3]);
}

// the applications directories as AppEntries' scan prints them (id, key, value by line) -> rows
function parseScan(text) {
    var by = {}, out = [];
    var lines = String(text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var f = lines[i].split("\t");
        if (f.length < 3) continue;
        var e = by["i" + f[0]];
        if (!e) e = by["i" + f[0]] = { id: f[0] };
        if (e[f[1]] === undefined) e[f[1]] = f.slice(2).join("\t");
    }
    for (var k in by) {
        var d = by[k];
        if (d.Type !== "Application" || d.NoDisplay === "true" || d.Hidden === "true" || !d.Name || !d.Exec) continue;
        out.push(row({ id: d.id, name: d.Name, genericName: d.GenericName, comment: d.Comment, icon: d.Icon,
                       startupClass: d.StartupWMClass, runInTerminal: d.Terminal === "true",
                       workingDirectory: d.Path, command: argv(d.Exec),
                       categories: (d.Categories || "").split(";").filter(Boolean),
                       keywords: (d.Keywords || "").split(";").filter(Boolean) }));
    }
    return out;
}
