.pragma library

// What a notification is and what becomes of it, without Qt, so node can test it:
//   clean(cfg)      the settings (Control Center -> Notifications), whatever the file holds
//   read(n, apps)   who really sent it (a website, one of your web apps, an app) and its text
//   decide(...)     "show" | "quiet" (kept in the history only) | "off" (dropped)
//   group(list)     several of one sender as one card

var DEFAULTS = {
    style: "card",          // card | compact | line
    width: 380,
    text: "normal",         // small | normal | large
    icons: true, bar: true, hideText: false,
    screen: "all",          // all | focused
    seconds: 0,             // 0: as each app asks, -1: until you close them
    max: 5,                 // cards on screen at once
    group: true,
    hours: false, from: 22, to: 7,
    urgent: false,          // critical ones come through while quiet
    apps: {},               // sender -> quiet | off | always
    ownWindow: true,        // a web app's message opens that web app, not a browser tab
    background: []          // browsers kept running without a window
};
var ONE_OF = { style: ["card", "compact", "line"], text: ["small", "normal", "large"], screen: ["all", "focused"] };
var WITHIN = { width: [300, 560], seconds: [-1, 60], max: [1, 10], from: [0, 23], to: [0, 23] };
var RULES = ["quiet", "off", "always"];

function clean(raw) {
    var d = raw && typeof raw === "object" && !Array.isArray(raw) ? raw : {}, out = {};
    for (var k in DEFAULTS) {
        var was = DEFAULTS[k], v = d[k];
        if (ONE_OF[k]) out[k] = ONE_OF[k].indexOf(v) >= 0 ? v : was;
        else if (WITHIN[k]) out[k] = typeof v === "number" && isFinite(v) ? Math.max(WITHIN[k][0], Math.min(WITHIN[k][1], Math.round(v))) : was;
        else if (typeof was === "boolean") out[k] = typeof v === "boolean" ? v : was;
    }
    out.apps = {};
    if (d.apps && typeof d.apps === "object") for (var a in d.apps) if (RULES.indexOf(d.apps[a]) >= 0) out.apps[a] = d.apps[a];
    out.background = Array.isArray(d.background) ? d.background.filter(function(b) { return typeof b === "string" && /^[a-z-]+$/.test(b); }) : [];
    return out;
}

var BROWSER = /chrom|brave|edge|vivaldi|opera|firefox|librewolf|zen|waterfox|floorp/i;
var ENTITY = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'", nbsp: " " };

// the text without its markup: the tags notifications may carry, and nothing else that
// happens to have a < in it
function plain(s) {
    return String(s || "")
        .replace(/<br\s*\/?>/gi, "\n")
        .replace(/<\/?(b|i|u|a|p|img|span|font|small|big|strong|em|tt|sub|sup)(\s[^>]*)?\/?>/gi, "")
        .replace(/&(#x?[0-9a-f]+|[a-z]+);/gi, function(all, name) {
            if (name[0] !== "#") return ENTITY[name.toLowerCase()] || all;
            var n = /^#x/i.test(name) ? parseInt(name.slice(2), 16) : parseInt(name.slice(1), 10);
            return n > 0 && n < 0x110000 ? String.fromCodePoint(n) : all;
        }).trim();
}

function hostOf(url) {
    var m = /^(?:[a-z-]+:\/\/)?([^\/?#:\s]+)/i.exec(String(url || ""));
    return m ? m[1].toLowerCase().replace(/^www\./, "") : "";
}

// apps: your web apps, [{ name, url, icon, slug }]
function read(n, apps) {
    var who = String(n.appName || ""), entry = String(n.desktopEntry || "").replace(/\.desktop$/, "");
    var body = String(n.body || ""), site = "";
    var browser = BROWSER.test(entry) || BROWSER.test(who);
    if (browser) {
        // a Chromium-based browser puts the site first, as a link or as it is, on a line of its own
        var m = /^\s*<a href="(https?:\/\/[^"]+)"[^>]*>[^<]*<\/a>\s*/i.exec(body)
            || /^\s*((?:[a-z0-9-]+\.)+[a-z]{2,}|localhost)(?::\d+)?(?:\n\s*|\s*$)/i.exec(body);
        if (m) { site = hostOf(m[1]); body = body.slice(m[0].length); }
    }
    var app = null;
    if (site) (apps || []).forEach(function(a) { if (!app && a && hostOf(a.url) === site) app = a; });
    return {
        key: site ? "site:" + site : "app:" + (entry || who || "?").toLowerCase(),
        source: app ? String(app.name) : site || who,
        site: site, browser: browser, entry: entry,
        webapp: app ? String(app.slug || app.name) : "",   // the web app it belongs to
        icon: app ? String(app.icon || (app.slug ? "aequalyn-webapp-" + app.slug : "")) : "",
        summary: plain(n.summary), body: plain(body)
    };
}

// a Chromium-based browser names a web app's window after its address: chrome-<host>__<path>-<profile>
function isWebapp(appId, site) {
    var m = /^[a-z]+-(.+?)__/i.exec(String(appId || ""));
    return !!m && site !== "" && m[1].toLowerCase().replace(/^www\./, "") === site;
}

// one a website's message can open in: the browser's own, or the site's app window
function isBrowserWindow(appId, entry, site) {
    var id = String(appId || "").toLowerCase();
    return id !== "" && (id === String(entry || "").toLowerCase() || isWebapp(appId, site));
}

// when a message put off comes back: "hour", "tonight" (20:00) or "tomorrow" (9:00), in ms;
// 0: tonight is already over
function laterAt(which, now) {
    if (which === "hour") return now.getTime() + 3600000;
    var d = new Date(now.getFullYear(), now.getMonth(), now.getDate() + (which === "tomorrow" ? 1 : 0), which === "tomorrow" ? 9 : 20);
    return d > now ? d.getTime() : 0;
}

function quietHour(cfg, hour) {
    if (!cfg.hours || cfg.from === cfg.to) return false;
    return cfg.from < cfg.to ? hour >= cfg.from && hour < cfg.to : hour >= cfg.from || hour < cfg.to;
}

function decide(cfg, key, urgency, dnd, hour) {
    var rule = cfg.apps[key] || "";
    if (rule === "off" || rule === "quiet") return rule;
    if (rule === "always") return "show";
    if (dnd || quietHour(cfg, hour)) return cfg.urgent && urgency === 2 ? "show" : "quiet";
    return "show";
}

// list: newest first, each with `key` and `seqId` -> [{ id, items }], newest first
function group(list, on) {
    var out = [], at = {};
    (list || []).forEach(function(n) {
        var id = on ? n.key : n.seqId;
        if (at[id] === undefined) { at[id] = out.length; out.push({ id: id, items: [] }); }
        out[at[id]].items.push(n);
    });
    return out;
}

// how long it stays, in ms; 0: until it is closed. asked: the app's own wish (-1: none, 0: for good)
function stays(cfg, asked, urgency) {
    if (urgency === 2 || cfg.seconds < 0) return 0;
    if (cfg.seconds > 0) return cfg.seconds * 1000;
    return asked > 0 ? asked : asked === 0 ? 0 : 5000;
}
