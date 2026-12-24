.pragma library
// The apps that open at login (settings.json, "startup"): what the Start-up page changes and
// aequalyn-startup reads. Each session has a list of its own, or uses another one's:
//   lists: { hyprland: [{ app, workspace, screen, model, on }], ... }
//   same:  { niri: "hyprland" }        niri uses Hyprland's list
//   main:  { screen, model }           the main screen, empty: found by itself
// Every function gives back a new config; none changes the one it was given.

var sessions = ["hyprland", "niri", "labwc"];
var names = { hyprland: "Hyprland", niri: "niri", labwc: "labwc" };

function clean(cfg) {
    var c = cfg && typeof cfg === "object" ? cfg : {};
    var out = { lists: {}, same: {}, main: {} };
    for (var i = 0; i < sessions.length; i++) {
        var s = sessions[i], l = (c.lists || {})[s], t = (c.same || {})[s];
        out.lists[s] = Array.prototype.slice.call(Array.isArray(l) ? l : []).filter(function (e) { return e && e.app; })
            .map(function (e) {
                return { app: String(e.app), workspace: Math.max(1, Math.min(10, Math.round(Number(e.workspace)) || 1)),
                         screen: String(e.screen || ""), model: String(e.model || ""), on: e.on !== false };
            });
        if (sessions.indexOf(t) >= 0 && t !== s) out.same[s] = t;
    }
    var m = c.main || {};
    out.main = { screen: String(m.screen || ""), model: String(m.model || "") };
    return out;
}

// whose list a session uses
function owner(cfg, session) {
    var same = (cfg && cfg.same) || {}, at = session;
    for (var i = 0; i < sessions.length; i++) {
        var t = same[at];
        if (sessions.indexOf(t) < 0 || t === at) break;
        at = t;
    }
    return at;
}
function list(cfg, session) { return clean(cfg).lists[owner(cfg, session)]; }
// the other sessions that open the same list
function sharers(cfg, session) {
    var o = owner(cfg, session);
    return sessions.filter(function (s) { return s !== session && owner(cfg, s) === o; });
}

// session uses other's list from now on; other === "" or session: one of its own again, the
// one it had before it shared, or else a copy of the shared one. The sessions that shared session's list keep it.
function share(cfg, session, other) {
    var c = clean(cfg), own = {}, i, s;
    for (i = 0; i < sessions.length; i++) own[sessions[i]] = owner(c, sessions[i]);
    var had = c.lists[own[session]];
    var alone = !other || other === session;
    if (!alone && own[other] === own[session]) return c;
    if (alone && !sessions.some(function (x) { return x !== session && own[x] === own[session]; })) return c;
    // those who used session's own list go on with it, kept by the first of them
    if (own[session] === session) {
        var left = sessions.filter(function (x) { return x !== session && own[x] === session; });
        for (i = 0; i < left.length; i++) own[left[i]] = left[0];
        if (left.length) c.lists[left[0]] = had.slice();
    }
    if (alone) { own[session] = session; if (!c.lists[session].length) c.lists[session] = had.slice(); }
    else own[session] = own[other];
    c.same = {};
    for (i = 0; i < sessions.length; i++) { s = sessions[i]; if (own[s] !== s) c.same[s] = own[s]; }
    return c;
}

function withList(cfg, session, change) {
    var c = clean(cfg), o = owner(c, session);
    var l = c.lists[o].slice();
    c.lists[o] = change(l) || l;
    return c;
}
function add(cfg, session, app, workspace) {
    return withList(cfg, session, function (l) { l.push({ app: app, workspace: workspace || 1, screen: "", model: "", on: true }); });
}
function remove(cfg, session, i) { return withList(cfg, session, function (l) { l.splice(i, 1); }); }
function edit(cfg, session, i, set) {
    return withList(cfg, session, function (l) { if (l[i]) l[i] = Object.assign({}, l[i], set); });
}
function setMain(cfg, screen) {
    var c = clean(cfg);
    c.main = { screen: screen ? screen.name : "", model: screen ? String(screen.model || "") : "" };
    return c;
}

// ---- the screens, [{ name, model, x, y }], as aequalyn-startup finds them
function findScreen(screens, name, model) {
    if (!name && !model) return null;
    var named = null, alike = [];
    for (var i = 0; i < screens.length; i++) {
        if (screens[i].name === name) named = screens[i];
        if (model && screens[i].model === model) alike.push(screens[i]);
    }
    if (named && (!model || !named.model || named.model === model)) return named;
    return alike.length === 1 ? alike[0] : named;
}
function mainScreen(cfg, screens) {
    var m = clean(cfg).main, chosen = findScreen(screens, m.screen, m.model);
    if (chosen || !screens.length) return chosen;
    function rank(s) { return [/^(eDP|LVDS|DSI)/i.test(s.name) ? 0 : 1, Math.abs(s.x || 0) + Math.abs(s.y || 0)]; }
    return screens.slice().sort(function (a, b) {
        var x = rank(a), y = rank(b);
        return x[0] - y[0] || x[1] - y[1] || (a.name < b.name ? -1 : a.name > b.name ? 1 : 0);
    })[0];
}
