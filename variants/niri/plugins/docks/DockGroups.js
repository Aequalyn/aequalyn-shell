.pragma library

// Folders and glued apps on a dock. Pure rules, tested by tests/dock-groups.test.js.
//
// A dock's `apps` stays one list of strings, so everything that counts or orders it keeps
// working: an app's id, or "folder:<id>" for a folder. What a folder holds is beside it, in
// `folders` { <id>: { name, apps } }, and `pairs` [[a, b]] are the apps glued together: two
// apps next to each other that open with one click. Nothing here changes what it is given:
// each answers the new { apps, folders, pairs }.

var MARK = "folder:";
var MOST = 24;          // apps in a folder
var NAME = 32;          // letters in its name

function isFolder(x) { return typeof x === "string" && x.indexOf(MARK) === 0; }
function idOf(x) { return String(x).slice(MARK.length); }
function token(id) { return MARK + id; }
function appId(a) { return typeof a === "string" && a.length <= 255 && !/[\u0000-\u001f\u007f]/.test(a) ? a.replace(/\.desktop$/, "") : ""; }
function nameOf(s) { return String(s === undefined || s === null ? "" : s).replace(/[\u0000-\u001f\u007f]/g, " ").trim().slice(0, NAME); }

// every rule at once: an app is in one place, a folder holds two or more (one left is just
// that app, none is nothing), a pair is two apps on the dock itself, side by side
function clean(d) {
    var seen = {}, apps = [], folders = {}, pairs = [], from = d.folders && typeof d.folders === "object" ? d.folders : {};
    var take = function (a) { var id = appId(a); if (id === "" || isFolder(id) || seen["a:" + id]) return ""; seen["a:" + id] = true; return id; };
    (Array.isArray(d.apps) ? d.apps : []).forEach(function (x) {
        if (!isFolder(x)) { var one = take(x); if (one) apps.push(one); return; }
        var id = idOf(x), f = from[id];
        if (!/^[A-Za-z0-9]{1,16}$/.test(id) || folders[id] || !f || !Array.isArray(f.apps)) return;
        var held = f.apps.map(take).filter(Boolean).slice(0, MOST);
        if (held.length < 2) { if (held.length) apps.push(held[0]); return; }
        folders[id] = { name: nameOf(f.name), apps: held };
        apps.push(x);
    });
    apps = apps.slice(0, 64);
    var glued = {};
    (Array.isArray(d.pairs) ? d.pairs : []).forEach(function (p) {
        if (!Array.isArray(p) || p.length !== 2) return;
        var a = appId(p[0]), b = appId(p[1]);
        if (a === b || glued[a] || glued[b] || isFolder(a) || isFolder(b) || apps.indexOf(a) < 0 || apps.indexOf(b) < 0) return;
        glued[a] = b; glued[b] = a; pairs.push([a, b]);
    });
    // the second of a pair stands right after the first
    pairs.forEach(function (p) {
        apps.splice(apps.indexOf(p[1]), 1);
        apps.splice(apps.indexOf(p[0]) + 1, 0, p[1]);
    });
    for (var k in folders) if (apps.indexOf(token(k)) < 0) delete folders[k];
    return { apps: apps, folders: folders, pairs: pairs };
}

// every app the dock holds, the ones in folders too
function all(d) {
    var out = [];
    (d.apps || []).forEach(function (x) { if (isFolder(x)) { var f = (d.folders || {})[idOf(x)]; if (f) out = out.concat(f.apps); } else out.push(x); });
    return out;
}
function partner(d, a) {
    var p = (d.pairs || []).filter(function (x) { return x[0] === a || x[1] === a; })[0];
    return p ? (p[0] === a ? p[1] : p[0]) : "";
}
function copy(d) {
    var f = {};
    for (var k in (d.folders || {})) f[k] = { name: d.folders[k].name, apps: d.folders[k].apps.slice() };
    return { apps: (d.apps || []).slice(), folders: f, pairs: (d.pairs || []).map(function (p) { return p.slice(); }) };
}
function freshId(d) { for (var n = 1; ; n++) if (!(d.folders || {})["f" + n]) return "f" + n; }

// one dropped onto another: an app onto an app makes a folder there, onto a folder goes in it;
// a folder onto either takes it in, and keeps its name
function combine(d, moved, onto) {
    var n = copy(d);
    if (moved === onto || n.apps.indexOf(moved) < 0 || n.apps.indexOf(onto) < 0) return clean(n);
    var held = function (x) { return isFolder(x) ? n.folders[idOf(x)].apps : [x]; };
    var id = isFolder(onto) ? idOf(onto) : isFolder(moved) ? idOf(moved) : freshId(n);
    var name = isFolder(onto) ? n.folders[id].name : isFolder(moved) ? n.folders[id].name : "";
    var list = held(onto).concat(held(moved));
    if (list.length > MOST) return clean(n);
    n.apps[n.apps.indexOf(onto)] = token(id);
    n.apps = n.apps.filter(function (x, i, l) { return x !== moved && l.indexOf(x) === i; });
    if (n.apps.indexOf(token(id)) < 0) n.apps.push(token(id));
    n.folders[id] = { name: name, apps: list };
    return clean(n);
}
function put(d, id, app) {
    var n = copy(d), a = appId(app);
    if (!n.folders[id] || a === "" || n.folders[id].apps.length >= MOST) return clean(n);
    n = without(n, a, true);
    if (n.folders[id]) n.folders[id].apps.push(a);
    return clean(n);
}
// out of its folder, onto the dock right after it
function takeOut(d, id, app) {
    var n = copy(d), f = n.folders[id];
    if (!f || f.apps.indexOf(app) < 0) return clean(n);
    f.apps = f.apps.filter(function (a) { return a !== app; });
    n.apps.splice(n.apps.indexOf(token(id)) + 1, 0, app);
    return clean(n);
}
// every app back onto the dock, where the folder was
function empty(d, id) {
    var n = copy(d), at = n.apps.indexOf(token(id));
    if (at < 0) return clean(n);
    n.apps = n.apps.slice(0, at).concat(n.folders[id].apps, n.apps.slice(at + 1));
    delete n.folders[id];
    return clean(n);
}
function rename(d, id, name) {
    var n = copy(d);
    if (n.folders[id]) n.folders[id].name = nameOf(name);
    return clean(n);
}
// an app gone from everywhere, or a folder with what it holds
function without(d, x, raw) {
    var n = copy(d);
    n.apps = n.apps.filter(function (a) { return a !== x; });
    if (isFolder(x)) delete n.folders[idOf(x)];
    else for (var k in n.folders) n.folders[k].apps = n.folders[k].apps.filter(function (a) { return a !== x; });
    return raw ? n : clean(n);
}
// a and b open together from now on; a pair either was in lets go
function glue(d, a, b) {
    var n = unglue(unglue(d, a), b);
    n.pairs.push([a, b]);
    return clean(n);
}
function unglue(d, a) {
    var n = copy(d);
    n.pairs = n.pairs.filter(function (p) { return p[0] !== a && p[1] !== a; });
    return clean(n);
}
// a folder of two becomes a pair, and a pair a folder
function folderToPair(d, id) {
    var f = (d.folders || {})[id];
    if (!f || f.apps.length !== 2) return clean(d);
    return glue(empty(d, id), f.apps[0], f.apps[1]);
}
function pairToFolder(d, a) { var b = partner(d, a); return b ? combine(unglue(d, a), b, a) : clean(d); }

// the places [first, last] what stands at i moves with: a pair goes as one
function block(d, i) {
    var b = partner(d, d.apps[i]);
    if (!b) return [i, i];
    var j = d.apps.indexOf(b);
    return [Math.min(i, j), Math.max(i, j)];
}
// where the block starts once what was at `from` is dropped at `to`
function landing(d, from, to) {
    var b = block(d, from), size = b[1] - b[0] + 1;
    return Math.max(0, Math.min(d.apps.length - size, b[0] + to - from));
}
function move(d, from, to) {
    var n = copy(d), b = block(d, from), at = landing(d, from, to);
    var held = n.apps.splice(b[0], b[1] - b[0] + 1);
    // not between two that are glued
    if (at > 0 && at < n.apps.length && partner(d, n.apps[at]) === n.apps[at - 1]) at += to > from ? 1 : -1;
    n.apps = n.apps.slice(0, at).concat(held, n.apps.slice(at));
    return clean(n);
}
// how many places the one at index i stands aside while `from` is held over `to`
function aside(d, i, from, to) {
    var b = block(d, from), size = b[1] - b[0] + 1, at = landing(d, from, to);
    if (i > b[1] && i < at + size) return -size;
    if (i < b[0] && i >= at) return size;
    return 0;
}
