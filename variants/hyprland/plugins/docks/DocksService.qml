// Docks on any edge of any monitor: 4 on an edge, so 16 on a monitor, each with its own
// apps, place, size, auto-hide effect and look. A dock has a home monitor and can show the
// same on other monitors too (DockPlan.js keeps the rules on every one). A dock can wear the bar's look
// ("Same as the bar"), so the bar and its docks are styled together, or a look
// of its own. Settings live in Atelier -> Docks; right-click a dock to get there.
//
// Saved to ~/.config/aequalyn/docks.json. The first start takes the old single
// dock's settings (pinned apps, edge, size, auto-hide, screen) from settings.json.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import  "../../style/Style.js" as Style
import "DockPlan.js" as DockPlan
import "DockGroups.js" as Groups
import  "../../style/Shapes.js" as Shapes
import  "../../style/BarLooks.js" as BarLooks
import  "../../style/Colors.js" as Colors
import  "../../style/AequalynLooks.js" as AequalynLooks
import "root:/plugins/atelier"
import "root:/plugins/kit"
import "root:/settings"
import "root:/style/BarFree.js" as BarFree
import "root:/i18n"

Scope {
  id: root

  // the shell's palette (ThemeSwitcher's theme)
  property var shellTheme
  readonly property bool enabled: AequalynSettings.dockEnabled

  readonly property string home: Quickshell.env("HOME")
  readonly property string cfgDir: home + "/.config/aequalyn"
  readonly property string cfgPath: cfgDir + "/docks.json"
  readonly property string cacheDir: home + "/.cache/aequalyn"

  // 4 on an edge, so 16 on a monitor; maxDocks only bounds the file (16 for each of 4 monitors)
  readonly property int maxDocks: 64
  readonly property int maxPerEdge: DockPlan.PER_EDGE
  readonly property int maxPerMonitor: DockPlan.PER_MONITOR
  // a dock's settings. the body's shape, surface, edge and ornaments come from style/Style.js
  readonly property var defaults: Object.assign({
    apps: [], folders: ({}), pairs: [], edge: "bottom", align: "center", stretch: false,
    autohide: false, reserve: true, style: "theme", size: 44, iconScale: 100,
    opacity: 90, radius: 16, monitor: "", attention: "pulse",
    hideEffect: "slide", hideSpeed: 180, showDelay: 0, hideDelay: 450,
    revealStrip: 3, edgeHint: true, followBar: true,
    customBg: "#141414", customFg: "#e0e0e0", accentColor: "#ff6a1f"
  }, Style.defaults())

  // color modes: theme, theme + your accent, greys, or theme with a tint per app category
  readonly property var styles: ["theme", "custom", "monochrome", "category"]
  // custom color swatches: backgrounds, text, accents
  readonly property var swatches: [
    "#141414", "#1d1510", "#1a1b26", "#282a36", "#2e3440", "#2d353b", "#1f1f28", "#3b2a1f",
    "#e0e0e0", "#eadbc8", "#ffffff", "#c0caf5", "#d8dee9", "#dcd7ba", "#f8f8f2", "#e0def4",
    "#d4a35a", "#c8925a", "#7aa2f7", "#cba6f7", "#a7c080", "#88c0d0", "#fabd2f", "#ff6a1f"
  ]

  function validHex(v, fallback) {
    const t = String(v === undefined || v === null ? "" : v).trim();
    return /^#[0-9a-fA-F]{6}$/.test(t) ? t.toLowerCase() : fallback;
  }

  // stable hue (0..1) per category name
  function hueOf(name) {
    const t = String(name || "");
    let h = 0;
    for (let k = 0; k < t.length; k++) h = (h * 31 + t.charCodeAt(k)) % 360;
    return h / 360;
  }

  // hide effects, in settings order
  readonly property var hideEffects: ["slide", "fade", "glide", "zoom", "fold", "bounce", "pop", "wave"]

  // allowed range per number, used to clean hand edited configs and resets
  readonly property var ranges: ({
    size: [1, 64], iconScale: [50, 200], opacity: [1, 100], radius: [1, 64],
    hideSpeed: [60, 800], showDelay: [0, 1000], hideDelay: [0, 2000], revealStrip: [1, 12]
  })

  function cleanDock(x) {
    const d = Object.assign({}, defaults, x, Style.clean(x));
    delete d.outline;   // older configs: became an accent line in Style.clean
    for (const k in ranges) {
      const v = Number(d[k]);
      d[k] = isFinite(v) ? Math.max(ranges[k][0], Math.min(ranges[k][1], Math.round(v))) : defaults[k];
    }
    if (hideEffects.indexOf(d.hideEffect) < 0) d.hideEffect = defaults.hideEffect;
    if (["bottom", "top", "left", "right"].indexOf(d.edge) < 0) d.edge = defaults.edge;
    if (["start", "center", "end"].indexOf(d.align) < 0) d.align = defaults.align;
    if (["off", "dot", "pulse"].indexOf(d.attention) < 0) d.attention = defaults.attention;
    if (d.style === "mono") d.style = "monochrome";
    if (styles.indexOf(d.style) < 0) d.style = defaults.style;
    for (const c of ["customBg", "customFg", "accentColor"]) d[c] = validHex(d[c], defaults[c]);
    // app ids ("kitty", not "kitty.desktop", as DesktopEntries.byId wants them) and folders, each
    // once, and the apps glued together (DockGroups.js)
    Object.assign(d, Groups.clean(d));
    for (const b of ["stretch", "autohide", "reserve", "edgeHint"]) d[b] = d[b] === true;
    d.followBar = d.followBar !== false;
    d.monitor = typeof d.monitor === "string" && d.monitor.length <= 64 ? d.monitor : "";
    // the other monitors it shows on: names, or "*" for every one
    d.also = (Array.isArray(d.also) ? d.also : [])
      .filter((m, k, all) => typeof m === "string" && m.length > 0 && m.length <= 64
                             && !/[\u0000-\u001f\u007f]/.test(m) && all.indexOf(m) === k).slice(0, 16);
    if (d.also.indexOf("*") >= 0) d.also = ["*"];
    delete d.clone;
    return d;
  }
  readonly property var mono: ({ bg: "#161616", fg: "#e0e0e0", ac: "#ffffff", hot: "#ff6b5e", spectrum: [] })
  readonly property var defaultMargins: ({ top: 6, bottom: 6, left: 6, right: 6 })

  // empty until the config is read, so a default bottom dock never reserves space at startup
  property var docks: []

  // the shell's colors, in the painter's terms (hot = attention color,
  // spectrum = the theme's own colors, for gradients beyond the accent)
  // the theme's colours, each read here so a theme change redraws every dock at once
  readonly property var theme: root.shellTheme ? Colors.fromTheme({
    bgBase: root.shellTheme.bgBase, textPrimary: root.shellTheme.textPrimary,
    accentPrimary: root.shellTheme.accentPrimary, accentCyan: root.shellTheme.accentCyan,
    accentGreen: root.shellTheme.accentGreen, accentOrange: root.shellTheme.accentOrange,
    accentRed: root.shellTheme.accentRed, borderColors: root.shellTheme.borderColors
  }) : Colors.fromTheme(null)

  // ---- the bar --------------------------------------------------------------
  // the bar's look, and how far it reaches in from the top of every screen
  readonly property var barStyle: BarLooks.clean(AequalynSettings.barStyleWorn)
  readonly property int barThickness: {
    const size = AequalynSettings.barHeight;
    if (AequalynSettings.barFree.on) return barEdge === "" ? 0 : barAt[barEdge];
    if (!barStyle.enabled) return size;
    return Shapes.thicknessFor(size, barStyle) + Shapes.floatGapFor(barStyle);
  }
  property bool barShown: true

  // what a dock following the bar takes from it
  readonly property var barKeys: Style.keys.concat(["opacity", "radius", "style", "customBg", "customFg", "accentColor"])

  // a dock about to stop following the bar starts from the bar's look
  function unlinked(j, set) {
    const d = docks[j];
    if (!d.followBar || set.followBar !== false) return d;
    const e = effective(j), out = Object.assign({}, d);
    for (const k of barKeys) out[k] = e[k];
    return out;
  }

  // a dock as it is drawn: its own settings, with the bar's look on top when it follows the bar
  function effective(i) {
    const d = docks[i];
    if (!d) return defaults;
    // one look everywhere: what every dock wears but the one it comes from
    const match = KitFollow.dockOver(i);
    if (match) return Object.assign({}, d, match);
    return d.followBar ? Object.assign({}, d, BarLooks.styleOf(barStyle)) : d;
  }

  // gap between the edge (or the bar) and the docks, one per edge, shared
  property var margins: Object.assign({}, defaultMargins)

  // a dock on the bar's edge sits past the bar
  // a free bar can be along several edges: how thick it is at each, null for a fixed one
  readonly property var barAt: {
    if (!AequalynSettings.barFree.on) return null;
    const size = AequalynSettings.barHeight, one = barStyle.enabled ? Shapes.thicknessFor(size, BarFree.lookFor(barStyle)) : size, out = {};
    for (const e of ["top", "bottom", "left", "right"]) out[e] = Math.ceil(one * BarFree.sizeAt(AequalynSettings.barFree, e));
    return out;
  }
  readonly property string barEdge: barAt ? (["top", "bottom", "left", "right"].find(e => barAt[e] > 0) || "")
                                    : ["bottom", "left", "right"].indexOf(AequalynSettings.barPosition) >= 0
                                    ? AequalynSettings.barPosition : "top"
  function barOffset(mon, edge) { return barAt ? (barShown ? barAt[edge] : 0) : edge === barEdge && barShown ? barThickness : 0; }
  function barInfoFor(mon) { return barShown ? barEdge + " " + barThickness + "px" : "hidden"; }
  function marginOf(edge) { const v = margins[edge]; return v === undefined ? 6 : v; }

  // colors for a dock or a style name. custom = your own bg/text/accent, attention stays the theme's
  function palette(d) {
    const style = typeof d === "string" ? d : (d ? d.style : "theme");
    if (style === "monochrome") return mono;
    if (style === "custom") return {
      bg: validHex(d && d.customBg, defaults.customBg),
      fg: validHex(d && d.customFg, defaults.customFg),
      ac: validHex(d && d.accentColor, defaults.accentColor),
      hot: theme.hot,
      spectrum: []
    };
    return theme;
  }

  // saving
  function save() {
    Quickshell.execDetached(["sh", "-c",
      'umask 077; mkdir -p "$1" && chmod 700 "$1" && printf %s "$2" > "$3.tmp" && mv -f "$3.tmp" "$3"', "sh",
      cfgDir, JSON.stringify({ version: 1, docks: docks, margins: margins }, null, 2), cfgPath]);
  }

  function commit(next) {
    docks = next;
    save();
  }

  property string notice: ""

  Timer { id: noticeTimer; interval: 4000; onTriggered: root.notice = "" }
  function warn(text) { notice = text; noticeTimer.restart(); }

  // monitors. no monitor set, or not connected -> primary screen (its home: where it is set)
  function screenByName(name) {
    const list = Quickshell.screens;
    for (let k = 0; k < list.length; k++) if (list[k].name === name) return list[k];
    return null;
  }

  function screenFor(d) {
    const found = (d && d.monitor) ? screenByName(d.monitor) : null;
    if (found) return found;
    return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
  }

  function monOf(d) { const s = screenFor(d); return s ? s.name : ""; }
  function sameGroup(a, b) { return !!a && !!b && a.edge === b.edge && monOf(a) === monOf(b); }

  // what DockPlan needs to know about the screens and the bar
  readonly property var geo: ({
    screens: Quickshell.screens.map(s => ({ name: s.name, width: s.width, height: s.height })),
    gen: root.screenGen,
    barEdge: root.barEdge, barThick: root.barThickness, barAt: root.barAt, barShown: root.barShown,
    margins: root.margins,
    endRoom: (d, t) => Style.endRoom(d, t, 8)
  })
  // every place a dock shows: [{ i, mon, home }]
  readonly property var appearances: DockPlan.appearances(docks, geo)
  function appsOf(list) { return list === docks ? appearances : DockPlan.appearances(list, geo); }
  // the monitors dock i shows on
  function screensOf(i) { return appearances.filter(a => a.i === i).map(a => a.mon); }

  function edgeLen(mon, edge) { return DockPlan.edgeLen(geo, mon, edge); }

  function dockThick(d) { return d.size + 28; }
  // how far pointed or curled ends reach in, so the first and last icon stay clear of them
  function endRoom(d) { return Style.endRoom(d, dockThick(d), 8); }

  function cornersFor(list, mon, edge) { return DockPlan.corners(list, appsOf(list), geo, mon, edge); }
  function usableLen(list, mon, edge) { return DockPlan.usableLen(list, appsOf(list), geo, mon, edge); }
  // the docks on that edge of that monitor, by index
  function groupOn(mon, edge) { return DockPlan.group(docks, appearances, mon, edge); }
  // dock i's share of its edge on mon, and how many icons it holds: on mon, or ("" ) on the
  // monitor that holds the fewest of the ones it shows on
  function slotLen(i, mon) { return DockPlan.slotLen(docks, appearances, geo, i, mon); }
  function capacity(i, mon) {
    return mon ? DockPlan.capacityOn(docks, appearances, geo, i, mon) : DockPlan.capacity(docks, appearances, geo, i);
  }
  // the change from the docks now to list keeps the rules (see DockPlan.keeps)
  function layoutOk(list) { return DockPlan.keeps(docks, list, geo); }

  // reserve space. index -> is that dock on screen right now (only matters with auto-hide)
  property var shown: ({})

  // keys are "index@monitor": a dock on two monitors has a window on each
  function setShown(i, v) {
    if ((shown[i] === true) === v) return;
    const n = Object.assign({}, shown);
    if (v) n[i] = true; else delete n[i];
    shown = n;
  }

  // index -> how thick that dock is drawn, thinner than its setting when its icons had to
  // shrink (see DockWindow); the space it holds follows
  property var drawn: ({})
  function setThick(i, v) {
    if (drawn[i] === v) return;
    drawn = Object.assign({}, drawn, { [i]: v });
  }
  function drawnThick(i, mon) { const k = i + "@" + mon; return drawn[k] > 0 ? drawn[k] : dockThick(docks[i]); }

  // a visible dock holds its space. with auto-hide it gives it back while hidden,
  // the setting itself doesn't change
  function reserving(i, mon) {
    const d = docks[i];
    return !!d && d.reserve && (!d.autohide || shown[i + "@" + mon] === true);
  }

  function edgeZone(mon, edge) {
    // window is thickness + margin deep (see DockWindow), so the band matches exactly
    let zone = 0;
    for (const i of groupOn(mon, edge))
      if (reserving(i, mon)) zone = Math.max(zone, drawnThick(i, mon) + marginOf(edge));
    return zone;
  }

  // how far in from that edge of that monitor the docks on screen reach, reserving or not
  // (the bar beside them included): what a notification keeps clear of
  function edgeSpan(mon, edge) {
    let span = 0;
    for (const i of groupOn(mon, edge))
      if (!docks[i].autohide || shown[i + "@" + mon] === true)
        span = Math.max(span, barOffset(mon, edge) + drawnThick(i, mon) + marginOf(edge));
    return span;
  }

  // changes
  function patch(i, key, value) {
    const n = docks.slice();
    if (key === "reserve") {
      // reserve is shared by every dock on the same edge of the same monitor
      const ref = n[i];
      for (let j = 0; j < n.length; j++) {
        if (sameGroup(n[j], ref)) n[j] = Object.assign({}, n[j], { reserve: value });
      }
    } else {
      n[i] = Object.assign({}, n[i], { [key]: value });
      if (key === "monitor") n[i].also = n[i].also.filter(m => m !== value);
    }
    if ((key === "edge" || key === "size" || key === "monitor") && !layoutOk(n)) {
      warn(key !== "size" && (DockPlan.problems(n, geo).some(p => p.i === i && p.why === "edge"))
        ? Tr.t("That edge already has %1 docks.", [maxPerEdge])
        : "Not enough room for those icons there. Remove some icons or pick a smaller size, another edge or another monitor.");
      return;
    }
    commit(n);
  }

  // look settings for one dock, its edge, or everything
  function patchScope(i, key, value, scope) {
    patchManyScope(i, { [key]: value }, scope);
  }
  function patchManyScope(i, set, scope) {
    const ref = docks[i];
    if (!ref) return false;
    // a dock that gets a look of its own stops following the bar
    if (Object.keys(set).some(k => root.barKeys.indexOf(k) >= 0) && set.followBar === undefined)
      set = Object.assign({ followBar: false }, set);
    const look = Object.keys(set).some(k => root.barKeys.indexOf(k) >= 0);
    const n = docks.map((d, j) => (j === i || (scope === "all") || (scope === "edge" && sameGroup(d, ref)))
      ? cleanDock(Object.assign({}, unlinked(j, set), set)) : d);
    // deeper ends take room from the icons (a layout that already didn't fit, say from a
    // hand edited config, isn't blocked by it)
    if (!layoutOk(n)) {
      warn("Those ends need more room than this dock has. Remove some icons or pick a smaller icon size first.");
      return false;
    }
    commit(n);
    if (look) AequalynSettings.touched("dock", i);
    return true;
  }

  // ready made looks, with one step back. undo remembers each dock's body before the
  // last look and is forgotten when the shell restarts
  property var undoStyles: ({})
  function applyLook(i, key, scope) {
    const set = AequalynLooks.dockSet(key);
    if (!set || !docks[i]) return false;
    const ref = docks[i];
    const before = {};
    for (let j = 0; j < docks.length; j++)
      if (j === i || scope === "all" || (scope === "edge" && sameGroup(docks[j], ref)))
        before[j] = Object.assign(Style.styleOf(docks[j]), { followBar: docks[j].followBar });
    if (!patchManyScope(i, set, scope)) return false;
    undoStyles = before;
    return true;
  }
  readonly property bool canUndo: Object.keys(undoStyles).length > 0
  function undoLook() {
    const before = undoStyles;
    if (Object.keys(before).length === 0) return false;
    const n = docks.map((d, j) => before[j] ? cleanDock(Object.assign({}, d, before[j])) : d);
    if (!layoutOk(n)) { warn("The previous look no longer fits. Remove some icons first."); return false; }
    undoStyles = ({});
    commit(n);
    return true;
  }

  function setMargin(edge, value) {
    const next = Object.assign({}, margins, { [edge]: value });
    // the docks stay, the room changes: nothing that fits now may stop fitting
    const was = DockPlan.problems(docks, geo).map(p => p.i + "@" + p.mon);
    if (DockPlan.problems(docks, Object.assign({}, geo, { margins: next })).some(p => was.indexOf(p.i + "@" + p.mon) < 0)) {
      warn("That margin leaves too little room for the icons on the other edges.");
      return;
    }
    margins = next;
    save();
  }

  function addApp(i, id) {
    id = String(id || "").replace(/\.desktop$/, "");
    if (!id || Groups.all(docks[i]).indexOf(id) >= 0) return;
    const n = docks.slice();
    n[i] = Object.assign({}, n[i], { apps: n[i].apps.concat([id]) });
    if (!layoutOk(n)) { warn("This dock is full. Use a smaller icon size or fewer docks on this edge."); return; }
    commit(n);
  }

  // an app, or a folder with what is in it
  function removeApp(i, id) { regroup(i, d => Groups.without(d, id)); }

  // two windows side by side where windows float: Snap knows how (a tiling layout has them so already)
  function halves(a, b) { const s = KitHost.get("snap"); if (s && s.halves) s.halves(a, b); }

  // ---- folders and glued apps (DockGroups.js): each takes dock i to what `rule` makes of it
  function regroup(i, rule) {
    if (!docks[i]) return false;
    const n = docks.slice();
    n[i] = Object.assign({}, n[i], rule(n[i]));
    if (n[i].apps.length > docks[i].apps.length && !layoutOk(n)) {
      warn("This dock is full. Use a smaller icon size or fewer docks on this edge.");
      return false;
    }
    commit(n);
    return true;
  }
  function combine(i, moved, onto) { return regroup(i, d => Groups.combine(d, moved, onto)); }
  function putInFolder(i, folder, id) { return regroup(i, d => Groups.put(d, folder, id)); }
  function takeOut(i, folder, id) { return regroup(i, d => Groups.takeOut(d, folder, id)); }
  function emptyFolder(i, folder) { return regroup(i, d => Groups.empty(d, folder)); }
  function renameFolder(i, folder, name) { return regroup(i, d => Groups.rename(d, folder, name)); }
  function glue(i, a, b) { return regroup(i, d => Groups.glue(d, a, b)); }
  function unglue(i, a) { return regroup(i, d => Groups.unglue(d, a)); }
  function folderToPair(i, folder) { return regroup(i, d => Groups.folderToPair(d, folder)); }
  function pairToFolder(i, a) { return regroup(i, d => Groups.pairToFolder(d, a)); }

  // Uninstalled apps leave the docks by themselves. Apps are only ever pinned from the
  // desktop entries, so one whose entry is gone was uninstalled. It has to stay gone a
  // while first, so a package being replaced or a rescan of the entries doesn't count,
  // and nothing is decided before the entries have been read at all.
  property var missingSince: ({})
  property int goneAfter: 20000
  function pruneUninstalled() {
    const list = AppEntries.apps;
    if (!list || list.length < 5 || docks.length === 0) return;
    const now = Date.now(), since = {}, gone = [];
    for (const d of docks) for (const id of Groups.all(d)) {
      if (AppEntries.byId(id)) continue;
      since[id] = missingSince[id] || now;
      if (now - since[id] >= goneAfter && gone.indexOf(id) < 0) gone.push(id);
    }
    missingSince = since;
    if (gone.length === 0) return;
    // more than half of them at once looks like the entries not being read right,
    // not like uninstalling: leave the docks alone
    const pinned = [];
    for (const d of docks) for (const id of Groups.all(d)) if (pinned.indexOf(id) < 0) pinned.push(id);
    if (gone.length > 1 && gone.length * 2 > pinned.length) return;
    commit(docks.map(d => Groups.all(d).some(a => gone.indexOf(a) >= 0)
      ? Object.assign({}, d, gone.reduce((n, a) => Groups.without(n, a), d)) : d));
    warn(gone.length === 1 ? gone[0].replace(/\.desktop$/, "") + " is no longer installed, so it left the dock."
                           : gone.length + " apps are no longer installed, so they left the docks.");
  }
  Timer {
    interval: 5000
    running: true
    repeat: true
    onTriggered: root.pruneUninstalled()
  }

  function moveApp(i, from, to) {
    regroup(i, d => Groups.move(d, from, to));
  }

  // new dock goes on the monitor of the dock whose settings are open
  function addDock(from) {
    if (docks.length >= maxDocks) { warn(Tr.t("Maximum of %1 docks.", [maxDocks])); return; }
    const monitor = (from !== undefined && docks[from]) ? docks[from].monitor : "";
    const mon = monOf({ monitor: monitor });
    const count = e => groupOn(mon, e).length;
    if (["bottom", "left", "right", "top"].every(e => count(e) >= maxPerEdge)) {
      warn(Tr.t("This screen has %1 docks, the most it can have.", [maxPerMonitor])); return;
    }
    const order = ["bottom", "left", "right", "top"].filter(e => count(e) < maxPerEdge)
      .sort((a, b) => count(a) - count(b));
    for (let k = 0; k < order.length; k++) {
      const next = docks.concat([cleanDock(Object.assign({}, defaults, { apps: [], edge: order[k], monitor: monitor }))]);
      if (layoutOk(next)) { commit(next); return; }
    }
    warn("No room for another dock. Shrink icons or remove some apps first.");
  }

  // reset everything except what the dock is (apps, edge, position, monitor)
  function resetDock(i) {
    const d = docks[i];
    if (!d) return;
    const n = docks.slice();
    n[i] = cleanDock({ apps: d.apps, folders: d.folders, pairs: d.pairs, edge: d.edge, align: d.align, monitor: d.monitor, also: d.also, reserve: d.reserve });
    if (!layoutOk(n)) { warn("The default icon size does not fit here. Remove some icons first."); return; }
    commit(n);
  }

  // Show dock i (or every dock, i < 0) on more monitors too: a name, "*" for every monitor.
  // Where the rules don't let it (its edge there full, or too short for its icons at its
  // size) it doesn't go, and the notice says why
  function showOn(i, mon) {
    const want = [mon || "*"];
    const r = i < 0 ? DockPlan.showAllOn(docks, want, geo) : DockPlan.showOn(docks, i, want, geo);
    if (r.list !== docks) commit(r.list);
    const refused = r.refused.map(x => Object.assign({ i: i }, x));
    if (refused.length === 0) return true;
    const f = refused[0], n = (f.i + 1);
    warn(f.why === "edge"
      ? Tr.t("Dock %1 can't show on %2: that edge already has %3 docks there.", [n, f.mon, maxPerEdge])
      : Tr.t("Dock %1 can't show on %2: it has %3 icons and that screen holds %4 at its size.",
             [n, f.mon, docks[f.i].apps.length, f.holds]));
    return false;
  }
  function hideOn(i, mon) {
    if (i < 0) { commit(docks.map(d => Object.assign({}, d, { also: [] }))); return; }
    commit(DockPlan.hideOn(docks, i, mon || "*", geo));
  }

  function removeDock(i) {
    if (docks.length > 1) commit(docks.filter((d, j) => j !== i));
  }

  // ---- the bar and the docks together -----------------------------------------
  // Follow the bar (or stop): one dock, its edge or all of them.
  function setFollow(i, on, scope) {
    const ref = docks[i];
    if (!ref) return;
    let n = docks.map((d, j) => (j === i || scope === "all" || (scope === "edge" && sameGroup(d, ref)))
      ? Object.assign({}, d, on ? { followBar: true } : Object.assign({ followBar: false }, Style.styleOf(effective(j)))) : d);
    if (!layoutOk(n)) { warn("The bar's ends need more room than this dock has. Remove some icons first."); return; }
    commit(n);
  }
  // A dock's look onto the bar, and every dock following the bar.
  function lookToBar(i) {
    const d = docks[i];
    if (!d) return;
    const s = Style.styleOf(effective(i));
    const next = Object.assign({}, AequalynSettings.barStyleCfg, s, { opacity: d.opacity });
    if (d.style === "custom" || d.style === "monochrome") {
      next.colorMode = d.style;
      next.customBg = d.customBg; next.customFg = d.customFg; next.accentColor = d.accentColor;
    }
    AequalynSettings.setBarStyle(next);
    setFollow(i, true, "all");
  }

  // An ensemble: the bar's look, and every dock either wearing it or a look of its own.
  function applyEnsemble(key) {
    const e = AequalynLooks.byKey(AequalynLooks.ensembles, key);
    if (!e) return;
    AequalynSettings.setBarStyle(Object.assign(BarLooks.applyLook(AequalynSettings.barStyleCfg, e.bar),
      { enabled: true, chips: AequalynSettings.barStyleCfg.chips }));
    if (docks.length === 0) return;
    if (e.dock === "follow") setFollow(0, true, "all");
    else applyLook(0, e.dock, "all");
  }
  // the looks a theme's docks had (KitMatch), by their place; the rest stay as they are
  function wearLooks(list) {
    const n = docks.map((d, j) => {
      if (!list[j]) return d;
      const set = { followBar: list[j].followBar !== false };
      for (const k of barKeys) if (list[j][k] !== undefined) set[k] = list[j][k];
      return cleanDock(Object.assign({}, d, set));
    });
    if (layoutOk(n)) commit(n);
  }
  // the ensemble the bar and docks are wearing right now, or ""
  function ensembleOf() {
    const barKey = BarLooks.lookOf(barStyle);
    for (const e of AequalynLooks.ensembles) {
      if (e.bar !== barKey) continue;
      const ok = docks.every(d => e.dock === "follow" ? d.followBar : (!d.followBar && AequalynLooks.dockLookOf(d) === e.dock));
      if (ok) return e.key;
    }
    return "";
  }

  FileView {
    id: cfgFile
    path: root.cfgPath
    blockLoading: true
    printErrors: false
    onLoaded: {
      try {
        const j = JSON.parse(text());
        const d = j.docks;
        if (d && d.length)
          root.docks = d.slice(0, root.maxDocks).map(x => root.cleanDock(x));
        if (j.margins) {
          const m = Object.assign({}, root.defaultMargins);
          for (const k of ["top", "bottom", "left", "right"]) {
            const v = Number(j.margins[k]);
            if (isFinite(v)) m[k] = Math.max(0, Math.min(64, Math.round(v)));
          }
          root.margins = m;
        }
      } catch (e) {}
      root.ensureDock();
    }
    onLoadFailed: root.ensureDock()
  }

  // no docks.json yet: start with one dock made from the old dock settings
  function ensureDock() {
    if (docks.length > 0) return;
    const S = AequalynSettings;
    const edge = ["bottom", "top", "left", "right"].indexOf(S.dockPosition) >= 0 ? S.dockPosition : "bottom";
    docks = [cleanDock(Object.assign({}, defaults, {
      apps: (S.dockPinned || []).map(a => String(a).replace(/\.desktop$/, "")),
      edge: edge,
      autohide: S.dockAutohide === true,
      size: Math.max(24, Math.min(64, S.dockIconSize || 44)),
      monitor: S.dockScreen && S.dockScreen !== "all" ? S.dockScreen : ""
    }))];
    save();
  }

  // settings for a dock: the control center's Dock page, on that dock
  function openSettings(i, screenName) {
    AtelierHost.dockFocus = i;
    AtelierHost.open("docks", screenName || "");
  }

  // qs ipc call dock toggle | show | hide | add | settings [n] | importLook <json>
  //                  | showOn <n> <monitor|all> | hideOn <n> <monitor|all>   (n 0: every dock)
  IpcHandler {
    target: "dock"
    // a dock look (a Store look's dock piece): its style keys, worn by every dock, which
    // stop following the bar. Keys the docks don't know are dropped; cleanDock checks the rest
    function importLook(json: string): string {
      let set = null;
      try { set = JSON.parse(json); } catch (e) { return "not a look"; }
      if (!set || typeof set !== "object" || Array.isArray(set)) return "not a look";
      if (root.docks.length === 0) return "no docks";
      set = Style.fromLook(set);
      const named = root.barKeys.filter(k => set[k] !== undefined);
      if (named.length === 0) return "not a look";
      // on a plain dock, so it is the same whatever was worn before
      const picked = Style.defaults();
      for (const k of named) picked[k] = set[k];
      return root.patchManyScope(0, Object.assign({ followBar: false }, picked), "all") ? "ok" : "does not fit";
    }
    function toggle(): void { AequalynSettings.togglePlugin("docks", !root.enabled); }
    function show(): void { AequalynSettings.togglePlugin("docks", true); }
    function hide(): void { AequalynSettings.togglePlugin("docks", false); }
    function add(): void { root.addDock(0); }
    // folders and glued apps, on dock n: what is on it, an app onto another, two apps as one
    function apps(n: int): string { const d = root.docks[n - 1]; return d ? JSON.stringify({ apps: d.apps, folders: d.folders, pairs: d.pairs }) : ""; }
    function combine(n: int, app: string, onto: string): string { return root.combine(n - 1, app, onto) ? "ok" : root.notice; }
    function glue(n: int, first: string, second: string): string { return root.glue(n - 1, first, second) ? "ok" : root.notice; }
    // dock n (0: every dock) also on a monitor ("all": every monitor), or no longer
    function showOn(n: int, monitor: string): string {
      return root.showOn(n - 1, monitor === "all" ? "*" : monitor) ? "ok" : root.notice;
    }
    function hideOn(n: int, monitor: string): void { root.hideOn(n - 1, monitor === "all" ? "*" : monitor); }
    function settings(n: int): void { root.openSettings(Math.max(0, Math.min(root.docks.length - 1, n - 1)), ""); }
  }

  Component.onCompleted: AtelierHost.docks = root
  Component.onDestruction: if (AtelierHost.docks === root) AtelierHost.docks = null

  // attention. hyprland sends urgent>>ADDRESS and drops it on focus/close.
  // we follow those events ourselves instead of relying on what quickshell exposes.
  // urgentMap: address (hex, no 0x) -> app class ("" until known)
  property var urgentMap: ({})
  readonly property string clientsPath: cacheDir + "/clients.json"
  property bool clientsAgain: false

  function classUrgent(cls) {
    const c = String(cls || "").toLowerCase();
    if (c === "") return false;
    for (const k in urgentMap) if (urgentMap[k] === c) return true;
    return false;
  }

  function normAddr(a) {
    return String(a || "").trim().toLowerCase().split(",")[0].replace(/^0x/, "");
  }

  function markUrgent(a) {
    const addr = normAddr(a);
    if (addr === "") return;
    if (!(addr in urgentMap)) {
      const n = Object.assign({}, urgentMap);
      n[addr] = "";
      urgentMap = n;
    }
    probeClients();
  }

  function clearUrgent(a) {
    const addr = normAddr(a);
    if (addr === "" || !(addr in urgentMap)) return;
    const n = Object.assign({}, urgentMap);
    delete n[addr];
    urgentMap = n;
  }

  function probeClients() {
    if (clientsProbe.running) { clientsAgain = true; return; }
    clientsProbe.running = true;
  }

  // fill in the class of each urgent window, forget the ones that are gone
  function resolveClients(json) {
    let list;
    try { list = JSON.parse(json); } catch (e) { return; }
    if (!Array.isArray(list)) return;
    const byAddr = {};
    for (const c of list) byAddr[normAddr(c.address)] = String(c["class"] || c["initialClass"] || "").toLowerCase();
    const n = {};
    let changed = false;
    for (const k in urgentMap) {
      if (!(k in byAddr)) { changed = true; continue; }
      n[k] = byAddr[k];
      if (n[k] !== urgentMap[k]) changed = true;
    }
    if (changed) urgentMap = n;
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "urgent") root.markUrgent(event.data);
      else if (event.name === "activewindowv2" || event.name === "closewindow") root.clearUrgent(event.data);
    }
  }

  Process {
    id: clientsProbe
    command: ["sh", "-c",
      // titles in here, so private: owner-only dir/file, old copy removed first (> keeps the old mode)
      'umask 077; mkdir -p "$1" && chmod 700 "$1" && rm -f "$1/clients.json" && ' +
      'hyprctl -j clients > "$1/clients.json" 2>/dev/null || true',
      "sh", root.cacheDir]
    running: false
    onExited: {
      clientsFile.reload();
      if (root.clientsAgain) { root.clientsAgain = false; running = true; }
    }
  }

  FileView {
    id: clientsFile
    path: root.clientsPath
    blockLoading: true
    printErrors: false
    onLoaded: root.resolveClients(text())
  }

  // A generation of the screens. A dock is one window moved between screens in place, so
  // when its output goes away (a suspend, a monitor unplugged) its layer surface is put on
  // a screen that is no real output, and is not shown again when the output comes back.
  // Like the bar, which is made per screen, every dock is made again when the screens change.
  property int screenGen: 0
  Connections {
    target: Quickshell
    function onScreensChanged() { root.screenGen++ }
  }

  // one window for each place a dock shows
  Variants {
    model: root.enabled ? root.appearances.map(a => a.i + "@" + a.mon + "#" + root.screenGen) : []

    DockWindow {
      required property string modelData
      idx: parseInt(modelData)
      atMon: modelData.slice(modelData.indexOf("@") + 1, modelData.lastIndexOf("#"))
      svc: root
    }
  }

  // spacers for reserved space, one per monitor and edge
  Variants {
    model: root.enabled ? Quickshell.screens : []

    Scope {
      id: perScreen
      required property var modelData

      Spacer { svc: root; screen: perScreen.modelData; edge: "top" }
      Spacer { svc: root; screen: perScreen.modelData; edge: "bottom" }
      Spacer { svc: root; screen: perScreen.modelData; edge: "left" }
      Spacer { svc: root; screen: perScreen.modelData; edge: "right" }
    }
  }
}
