import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import  "../../style/Effects.js" as Fx
import  "../../style/Style.js" as Style
import "root:/settings"
import  "../../style/Paint.js" as Paint
import "../../style/live"
import "DockFit.js" as DockFit
import "DockGroups.js" as Groups
import "root:/settings/AppList.js" as AppList
import "root:/i18n"

PanelWindow {
  id: win

  required property var svc
  property int idx: 0
  // the monitor this window shows the dock on (a dock can show on several)
  property string atMon: ""
  // what the service keeps per window: shown, and how thick it is drawn
  readonly property string key: idx + "@" + mon

  readonly property var cfg: svc.effective(idx)
  // The primary dock is the first one (Dock 1); delete it and the next one is primary.
  readonly property bool primary: idx === 0
  // pinned apps, then on the primary dock every open app (web apps too) that isn't
  // pinned, unless that is turned off (Dock › Your docks)
  readonly property var shownApps: {
    const pinned = Array.isArray(cfg.apps) ? cfg.apps.slice() : [];
    const norm = x => String(x).toLowerCase().replace(/\.desktop$/, "");
    const pinnedSet = new Set(Groups.all(cfg).map(norm));
    const out = pinned.slice();
    if (!win.primary || AequalynSettings.dockUnpinned !== "primary") return out;
    AppEntries.rev;
    try {
      for (const t of ToplevelManager.toplevels.values) {
        if (!t || !t.appId) continue;
        const e = AppEntries.lookup(t.appId);
        if (!e || !e.id || e.noDisplay) continue;
        const key = norm(e.id);
        if (pinnedSet.has(key)) continue;
        pinnedSet.add(key);
        out.push(e.id);
      }
    } catch (err) {}
    return out;
  }
  readonly property var pal: svc.palette(cfg)
  // pop-ups (menu, add app, previews) wear the shell's own theme, like the rest of Aequalyn
  AequalynDefaultTheme { id: defaultTheme }
  readonly property var ui: svc.shellTheme ? svc.shellTheme : defaultTheme
  readonly property string uiFont: AequalynSettings.uiFont

  // by category: a steady hue per app from its first category (dot + hover). other modes use the accent

  // an app started through aequalyn-launch, which scales it back up on a screen below 1
  // (0.75, 0.5) so it is the size it was made for; run as it is when the helper is not there
  function launchEntry(e) {
    if (!e) return;
    const args = (e.workingDirectory ? ["--cwd", e.workingDirectory] : []).concat(e.runInTerminal ? ["--terminal"] : []);
    Quickshell.execDetached(["sh", "-c", 'L="$HOME/.local/bin/aequalyn-launch"; if [ -x "$L" ]; then exec "$L" "$@"; fi; while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do shift; done; shift; exec "$@"',
                             "sh"].concat(args).concat(["--"]).concat(e.command || []));
  }
  function toneFor(e) {
    if (cfg.style !== "category") return pal.ac;
    const cats = (e && e.categories) ? e.categories : [];
    const main = cats.filter(c => ["GTK", "Qt", "KDE", "GNOME", "Application"].indexOf(c) < 0)[0] || (e ? e.id : "");
    return Qt.hsla(svc.hueOf(main), 0.55, 0.68, 1);
  }
  readonly property bool hz: cfg.edge === "top" || cfg.edge === "bottom"
  // popup edges: the accent when the dock's line is in the accent, else a plain line
  function edgeColor(base) { return cfg.border === "accent" ? Qt.alpha(pal.ac, 0.8) : Qt.alpha(pal.fg, base) }
  // the size the settings ask for, or the biggest one that keeps every icon inside the dock:
  // a bigger desktop scale or more open apps than there is room for shrink them (DockFit.js)
  readonly property var fit: DockFit.fit(cfg.size, shownApps.length + 1, svc.slotLen(idx, mon),
                                         (thick, pad) => Style.endRoom(cfg, thick, pad))
  readonly property int pad: fit.pad
  readonly property int gap: fit.gap
  readonly property int cell: fit.cell
  readonly property int step: cell + gap
  readonly property int thick: fit.thick
  onThickChanged: svc.setThick(key, thick)
  // the icons can be bigger or smaller than the dock's size, but never past its outline:
  // at most the slot they sit in, a pixel short on each side
  readonly property int iconPx: DockFit.icon(fit, cfg.iconScale, cfg.ends, cfg.radius)
  // pointed or curled ends reach in: the icons start this much further along
  readonly property int endRoom: Style.endRoom(cfg, thick, pad)
  readonly property int padAlong: pad + endRoom
  readonly property int along: DockFit.length(fit, shownApps.length + 1, endRoom)
  // room past the dock's inner side for its shadow, glow and ornaments
  readonly property int glow: Style.marginFor(cfg)

  // which monitor this window is on (its home, or one more it shows on)
  readonly property string mon: atMon !== "" ? atMon : svc.monOf(cfg)
  screen: svc.screenByName(mon) || svc.screenFor(cfg)
  readonly property var screenNames: {
    const out = [];
    for (let k = 0; k < Quickshell.screens.length; k++) out.push(Quickshell.screens[k].name);
    return out;
  }
  readonly property bool monitorMissing: cfg.monitor !== "" && screenNames.indexOf(cfg.monitor) < 0

  readonly property var group: svc.groupOn(mon, cfg.edge)
  readonly property int groupSize: Math.max(1, group.length)
  readonly property int groupPos: Math.max(0, group.indexOf(idx))

  readonly property var corners: svc.cornersFor(svc.docks, mon, cfg.edge)
  readonly property int usableW: Math.max(0, svc.edgeLen(mon, cfg.edge) - corners.start - corners.end)
  readonly property int slotStart: corners.start + Math.floor(usableW / groupSize) * groupPos
  readonly property int slotW: Math.max(thick, svc.slotLen(idx, mon))

  // pinning goes by the monitor that holds the fewest, as the dock is the same on all
  readonly property int maxApps: svc.capacity(idx, "")
  readonly property bool full: shownApps.length >= maxApps
  readonly property int popEdge: ({ bottom: Edges.Top, top: Edges.Bottom, left: Edges.Right, right: Edges.Left })[cfg.edge]

  // margin lives inside the window: window = thickness + margin, dock inset by the margin.
  // keeps the auto-hide strip on the very edge and the reserved band the same size
  readonly property int margin: svc.marginOf(cfg.edge)
  readonly property int winThick: thick + margin
  // bar on this edge -> start behind its inner side so the dock sits above it, never over it
  readonly property int barOffset: svc.barOffset(mon, cfg.edge)

  // what colors/opacity/radius apply to
  property int scopeIdx: 0
  readonly property string scope: ["dock", "edge", "all"][scopeIdx]
  readonly property var scopeLabels: ["this dock", cfg.edge + " edge" + (screenNames.length > 1 ? " here" : ""), "all docks"]

  property int dragFrom: -1
  property int dragTo: -1
  // the slot an app is held over, and then, a moment later, the one it will be dropped onto
  property real dragOff: 0
  property int dropNear: -1
  property int dropOn: -1
  Timer { id: dropHold; interval: 320; onTriggered: win.dropOn = win.dropNear }
  function nearSlot(i) {
    if (i === dropNear) return;
    dropNear = i; dropOn = -1;
    if (i >= 0) dropHold.restart(); else dropHold.stop();
  }
  // the folder that is open beside the dock, and the one an app is being added to
  property string openFolder: ""
  property string addInto: ""
  property var hoverSlot: null
  property var previewSlot: null
  property var menuSlot: null
  property bool addOpen: false
  // settings live in Atelier -> Docks
  readonly property bool setOpen: false
  function openSettings() { closePopups(); svc.openSettings(idx, screen ? screen.name : ""); }
  property bool lingering: false
  // pointer on the dock or its strip (after the show delay)
  property bool hoverOpen: false
  readonly property bool popOpen: menuSlot !== null || openFolder !== "" || addOpen || setOpen || previewPop.visible
  readonly property bool open: !cfg.autohide || hoverOpen || popOpen || lingering

  // auto-hide. hideT: 0 shown, 1 hidden. animated by hand (not a Behavior)
  // so showing and hiding can use different easings
  property real hideT: 0
  readonly property string effect: cfg.hideEffect || "slide"
  readonly property int strip: Math.max(1, Math.min(thick, cfg.revealStrip || 3))
  readonly property var fx: Fx.state(effect, hideT, winThick - strip)
  readonly property int speed: cfg.hideSpeed || 180
  // wave: delay between icons
  readonly property int waveStep: Math.max(12, Math.min(45, Math.round(speed / 4)))

  NumberAnimation {
    id: hideAnim
    target: win
    property: "hideT"
  }

  function animateHide() {
    hideAnim.stop();
    hideAnim.to = open ? 0 : 1;
    const springy = Fx.springy(effect);
    hideAnim.easing.type = open
      ? (springy ? Easing.OutBack : Easing.OutCubic)
      : (springy ? Easing.InBack : Easing.InCubic);
    hideAnim.easing.overshoot = effect === "pop" ? 2.2 : 1.7;
    hideAnim.duration = speed;
    hideAnim.start();
  }

  // tell the service if we're on screen (auto-hide docks only reserve while visible)
  onOpenChanged: { svc.setShown(key, open); animateHide(); }
  onCfgChanged: { svc.setShown(key, open); svc.setThick(key, thick); }
  Component.onCompleted: { hideT = open ? 0 : 1; svc.setShown(key, open); svc.setThick(key, thick); }
  Component.onDestruction: svc.setShown(key, false)

  anchors {
    top: cfg.edge === "top" || !hz
    bottom: cfg.edge === "bottom"
    left: cfg.edge === "left" || hz
    right: cfg.edge === "right"
  }
  margins {
    top: cfg.edge === "top" ? barOffset : (hz ? 0 : slotStart)
    bottom: cfg.edge === "bottom" ? barOffset : 0
    left: cfg.edge === "left" ? barOffset : (hz ? slotStart : 0)
    right: cfg.edge === "right" ? barOffset : 0
  }
  implicitWidth: hz ? slotW : winThick + glow
  implicitHeight: hz ? winThick + glow : slotW

  // the dock never reserves itself, the spacers in Service.qml do
  exclusionMode: ExclusionMode.Ignore
  exclusiveZone: 0
  color: "transparent"
  // only the dock catches the mouse. with auto-hide also a band on the edge:
  // the strip while hidden, and while shown everything from the edge to the dock,
  // so going from the strip onto the dock never leaves the window
  mask: Region {
    item: barHit
    Region { item: edgeHit }
  }

  // The dock is never blurred. Its surface spans the whole edge, so Hyprland blurred a full
  // strip around the dock's shape. The blur rules match "aequalyn-.*" and "quickshell-.*",
  // so this name must stay outside both (an underscore, not a dash).
  WlrLayershell.namespace: "aequalyn_dock"
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: (addOpen || setOpen || openFolder !== "") ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  function windowsOf(e) {
    if (!e) return [];
    const raw = (e.id || "").toLowerCase();
    const id = raw.replace(/\.desktop$/, "");
    const last = id.split(".").pop();
    const sc = (e.startupClass || "").toLowerCase();
    const also = AppList.aliases(id);
    return ToplevelManager.toplevels.values.filter(t => {
      const a = (t.appId || "").toLowerCase();
      if (!a) return false;
      if (a === raw || a === id || a === sc) return true;
      if (last && last !== id && a === last) return true;
      if (also.indexOf(a) >= 0) return true;   // a snap
      return false;
    });
  }

  // urgent windows (chat message, finished build...). hyprland clears the flag on focus.
  // service follows the urgent events; quickshell's own flag is a second source when it exists
  function isUrgent(t) {
    if (!t) return false;
    if (svc.classUrgent(t.appId)) return true;
    try {
      const list = Hyprland.toplevels.values;
      for (let k = 0; k < list.length; k++) {
        if (list[k].wayland === t && list[k].urgent) return true;
      }
    } catch (e) {}
    return false;
  }

  // all windows asking for attention, across all docks
  readonly property bool anyUrgent: {
    if (cfg.attention === "off") return false;
    for (let k = 0; k < shownApps.length; k++) {
      const ws = windowsAt(shownApps[k]);
      for (let j = 0; j < ws.length; j++) if (isUrgent(ws[j])) return true;
    }
    return false;
  }

  // the windows of what stands in a slot: an app's, or every app's in a folder
  function windowsAt(x) {
    AppEntries.rev;
    if (!Groups.isFolder(x)) return windowsOf(AppEntries.byId(x));
    const f = (cfg.folders || {})[Groups.idOf(x)];
    return f ? f.apps.reduce((l, a) => l.concat(windowsOf(AppEntries.byId(a))), []) : [];
  }
  // two apps glued together: what isn't open opens, the left one first, and both come forward,
  // the one you clicked last. Where windows float, each then takes its half of the screen.
  function openPair(clicked) {
    const other = Groups.partner(cfg, clicked), i = cfg.apps.indexOf(clicked), j = cfg.apps.indexOf(other);
    const order = (i < j ? [clicked, other] : [other, clicked]).map(a => AppEntries.byId(a)).filter(Boolean);
    const closed = order.filter(e => windowsOf(e).length === 0);
    if (closed.length === 0) {
      const a = windowsOf(AppEntries.byId(other)), b = windowsOf(AppEntries.byId(clicked));
      if (b.some(t => t.activated)) { activate(AppEntries.byId(clicked), b); return; }
      a[0].activate(); pairSecond.w = b[0]; pairSecond.restart();
      return;
    }
    order.filter(e => closed.indexOf(e) < 0).forEach(e => windowsOf(e)[0].activate());
    launchEntry(closed[0]);
    if (closed.length > 1) { pairNext.e = closed[1]; pairNext.since = Date.now(); pairNext.first = closed[0]; pairNext.restart(); }
    pairPlace.order = order; pairPlace.since = Date.now(); pairPlace.restart();
  }
  Timer { id: pairSecond; property var w: null; interval: 120; onTriggered: if (w) w.activate() }
  // the second once the first has its window, so they stand in their order; or after 2 seconds
  Timer {
    id: pairNext
    property var e: null
    property var first: null
    property double since: 0
    interval: 150; repeat: true
    onTriggered: if (win.windowsOf(first).length > 0 || Date.now() - since > 2000) { stop(); win.launchEntry(e); }
  }
  Timer {
    id: pairPlace
    property var order: []
    property double since: 0
    interval: 300; repeat: true
    onTriggered: {
      if (Date.now() - since > 15000) { stop(); return; }
      const ws = order.map(e => win.windowsOf(e)[0]);
      if (ws.length !== 2 || !ws[0] || !ws[1]) return;
      stop();
      svc.halves(ws[0], ws[1]);
    }
  }

  function activate(e, ws) {
    if (!e) return;
    if (ws.length === 0) { win.launchEntry(e); return; }
    // the one asking for attention first, then normal cycling
    const u = ws.find(t => isUrgent(t));
    if (u && cfg.attention !== "off") { u.activate(); return; }
    const i = ws.findIndex(t => t.activated);
    ws[(i + 1) % ws.length].activate();
  }

  function closePopups() { openFolder = ""; menuSlot = null; addOpen = false; previewSlot = null; }

  Timer { id: linger; interval: win.cfg.hideDelay; onTriggered: win.lingering = false }
  Timer { id: showDelay; interval: win.cfg.showDelay; onTriggered: win.hoverOpen = true }
  Timer {
    id: hoverDelay
    interval: 250
    onTriggered: {
      if (win.hoverSlot && win.hoverSlot.wins.length > 0 && win.openFolder === "" && !win.hoverSlot.folder && win.menuSlot === null && !win.addOpen && !win.setOpen)
        win.previewSlot = win.hoverSlot;
    }
  }
  Timer {
    id: hoverLeave
    interval: 350
    onTriggered: { if (!previewHover.hovered) win.previewSlot = null; win.hoverSlot = null; }
  }

  Item {
    id: stage
    anchors.fill: parent

    // rest geometry (fully shown)
    readonly property real barAlong: win.cfg.stretch ? win.slotW : Math.min(win.along, win.slotW)
    readonly property real barW: win.hz ? barAlong : win.thick
    readonly property real barH: win.hz ? win.thick : barAlong
    function placeAlong(total) {
      return win.cfg.align === "start" ? 0 : win.cfg.align === "end" ? total - barAlong : (total - barAlong) / 2;
    }
    readonly property real restX: win.hz ? placeAlong(width) : (win.cfg.edge === "left" ? win.margin : width - barW - win.margin)
    readonly property real restY: win.hz ? (win.cfg.edge === "top" ? win.margin : height - barH - win.margin) : placeAlong(height)
    // +1 when "toward the edge" is +x/+y, else -1
    readonly property int outward: (win.cfg.edge === "bottom" || win.cfg.edge === "right") ? 1 : -1

    // hover anywhere on the input region
    HoverHandler {
      id: stageHover
      onHoveredChanged: {
        if (hovered) {
          linger.stop();
          if (!win.open && win.cfg.autohide && win.cfg.showDelay > 0) showDelay.restart();
          else win.hoverOpen = true;
        } else {
          showDelay.stop();
          if (win.hoverOpen) { win.lingering = true; linger.restart(); }
          win.hoverOpen = false;
        }
      }
    }

    // input region pieces (see mask)
    Item {
      id: barHit
      x: stage.restX; y: stage.restY
      width: win.open ? stage.barW : 0
      height: win.open ? stage.barH : 0
    }
    Item {
      id: edgeHit
      readonly property real band: win.cfg.autohide ? (win.open ? win.margin + win.strip : win.strip) : 0
      x: win.hz ? stage.restX : (win.cfg.edge === "left" ? 0 : stage.width - band)
      y: win.hz ? (win.cfg.edge === "top" ? 0 : stage.height - band) : stage.restY
      width: win.hz ? stage.barW : band
      height: win.hz ? band : stage.barH
    }

    // little pill on the edge while hidden so you know where it is. attention color when an app asks
    Rectangle {
      id: edgeHint
      visible: win.cfg.autohide && win.cfg.edgeHint && opacity > 0.01
      readonly property real len: Math.max(28, Math.min(stage.barAlong * 0.35, 160))
      width: win.hz ? len : 3
      height: win.hz ? 3 : len
      radius: 1.5
      x: win.hz ? stage.restX + (stage.barW - width) / 2 : (win.cfg.edge === "left" ? 1 : stage.width - width - 1)
      y: win.hz ? (win.cfg.edge === "top" ? 1 : stage.height - height - 1) : stage.restY + (stage.barH - height) / 2
      color: win.anyUrgent ? win.pal.hot : win.pal.fg
      opacity: Math.max(0, Math.min(1, win.hideT)) * (win.anyUrgent ? hintPulse : 0.5)
      property real hintPulse: 1
      SequentialAnimation on hintPulse {
        running: edgeHint.visible && win.anyUrgent && win.cfg.attention === "pulse"
        loops: Animation.Infinite
        NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
      }
    }

  Rectangle {
    id: bar
    width: stage.barW
    height: stage.barH
    x: stage.restX + (win.hz ? 0 : stage.outward * win.fx.off)
    y: stage.restY + (win.hz ? stage.outward * win.fx.off : 0)
    opacity: Math.max(0, Math.min(1, win.fx.opacity))
    visible: opacity > 0.005
    transform: Scale {
      // grow from / shrink onto the edge (center for pop)
      origin.x: win.fx.center || win.hz ? bar.width / 2 : (win.cfg.edge === "left" ? 0 : bar.width)
      origin.y: win.fx.center || !win.hz ? bar.height / 2 : (win.cfg.edge === "top" ? 0 : bar.height)
      xScale: win.fx.scale * (win.hz ? 1 : win.fx.fold)
      yScale: win.fx.scale * (win.hz ? win.fx.fold : 1)
    }
    // the rectangle only holds the icons in place; the body is painted just below it
    color: "transparent"
    property real barPulse: 0.9
    readonly property real bgFade: Math.max(0, Math.min(1, win.fx.bg))

    // the dock's body: ends, surface, lines and ornaments (js/Style.js, js/Paint.js)
    Canvas {
      id: body
      x: -win.glow
      y: -win.glow
      width: bar.width + win.glow * 2
      height: bar.height + win.glow * 2
      z: -1
      opacity: bar.bgFade
      readonly property string key: JSON.stringify([Style.styleOf(win.cfg), win.cfg.opacity, win.cfg.radius,
                                                    win.cfg.edge, win.pal, width, height, AequalynSettings.softened, svc.barShown])
      onKeyChanged: requestPaint()
      onVisibleChanged: if (visible) requestPaint()
      function build() {
        return Style.params(win.cfg, win.pal, width, height, win.glow, { edge: win.cfg.edge, blur: AequalynSettings.softened && svc.barShown, barHidden: !svc.barShown, blurEnabled: AequalynSettings.softened });
      }
      onPaint: Paint.paint(getContext("2d"), body.build())
      // what moves over it, while the dock is out
      Loader {
        anchors.fill: parent
        active: Style.isLive(win.cfg)
        sourceComponent: Live {
          look: win.cfg
          pal: win.pal
          playing: win.hideT < 0.99 && bar.visible
          params: { void body.key; return body.build(); }
        }
      }
    }
    // an app asking for attention: the outline pulses in the attention color
    Canvas {
      id: urgentRing
      x: -win.glow
      y: -win.glow
      width: body.width
      height: body.height
      z: -1
      visible: win.anyUrgent
      opacity: bar.barPulse * bar.bgFade
      readonly property string key: body.key + win.pal.hot
      onKeyChanged: requestPaint()
      onVisibleChanged: if (visible) requestPaint()
      onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const p = Style.params(win.cfg, win.pal, width, height, win.glow, { edge: win.cfg.edge, blur: AequalynSettings.softened && svc.barShown, barHidden: !svc.barShown, blurEnabled: AequalynSettings.softened });
        p.surface = "clear"; p.lines = "solid"; p.ornament = "none"; p.line = String(win.pal.hot);
        p.lineGrad = []; p.lineWidth = 2; p.shadowBlur = 0; p.fill2 = ""; p.glass = false; p.pattern = ""; p.depth = "";
        Paint.paint(ctx, p);
      }
    }
    SequentialAnimation on barPulse {
      running: win.anyUrgent && win.cfg.attention === "pulse"
      loops: Animation.Infinite
      NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
      NumberAnimation { to: 0.9; duration: 900; easing.type: Easing.InOutSine }
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.RightButton
      onPressed: { win.previewSlot = null; win.openSettings(); }
    }

    // where the open folder's slot is: kept apart from the slots, which are made again whenever
    // the dock changes, and would take the folder's window with them
    Item {
      id: folderAt
      property int index: 0
      x: grid.x + (win.hz ? index * win.step : 0)
      y: grid.y + (win.hz ? 0 : index * win.step)
      width: win.cell; height: win.cell
    }

    Grid {
      id: grid
      columns: win.hz ? 1000 : 1
      spacing: win.gap
      function place(free) {
        return win.cfg.align === "start" ? win.padAlong : win.cfg.align === "end" ? free - win.padAlong : free / 2;
      }
      x: win.hz ? (win.cfg.stretch ? place(bar.width - width) : win.padAlong) : win.pad
      y: win.hz ? win.pad : (win.cfg.stretch ? place(bar.height - height) : win.padAlong)

      Repeater {
        model: win.shownApps

        delegate: Item {
          id: slot
          required property string modelData
          required property int index
          // reading rev re-runs this when the apps change, so it never goes stale
          readonly property var entry: { AppEntries.rev; return AppEntries.byId(modelData); }
          // a folder's { name, apps }, null for an app; and whether it is glued to the slot before or after
          readonly property var folder: Groups.isFolder(modelData) ? (win.cfg.folders || {})[Groups.idOf(modelData)] || null : null
          readonly property string twin: folder ? "" : Groups.partner(win.cfg, modelData)
          readonly property bool twinNext: twin !== "" && win.shownApps[index + 1] === twin
          readonly property var wins: win.windowsAt(modelData)
          readonly property color tone: win.toneFor(entry)
          readonly property bool attention: win.cfg.attention !== "off" && wins.some(t => win.isUrgent(t))
          property bool dragging: false
          property real off: 0
          onOffChanged: if (dragging) win.dragOff = off
          readonly property real shift: {
            if (dragging) return off;
            if (win.dragFrom < 0) return 0;
            // the other half of a glued pair comes along
            if (twin !== "" && win.shownApps[win.dragFrom] === twin) return win.dragOff;
            if (win.dropOn >= 0 || index >= win.cfg.apps.length) return 0;
            return Groups.aside(win.cfg, index, win.dragFrom, win.dragTo) * win.step;
          }

          // wave: icons pop one after another
          property real pt: 0
          readonly property real waveT: win.effect === "wave" ? Math.max(0, Math.min(1, pt)) : 0
          Connections {
            target: win
            function onOpenChanged() { waveAnim.run(slot.index, win.shownApps.length + 1); }
          }
          Component.onCompleted: pt = win.open ? 0 : 1
          SequentialAnimation {
            id: waveAnim
            function run(i, n) {
              stop();
              if (win.effect !== "wave") { slot.pt = win.open ? 0 : 1; return; }
              pause.duration = (win.open ? i : n - 1 - i) * win.waveStep;
              grow.to = win.open ? 0 : 1;
              grow.duration = win.speed;
              grow.easing.type = win.open ? Easing.OutBack : Easing.InCubic;
              start();
            }
            PauseAnimation { id: pause }
            NumberAnimation { id: grow; target: slot; property: "pt" }
          }

          width: win.cell
          height: win.cell
          z: dragging ? 10 : 0
          opacity: (dragging ? 0.85 : 1) * (1 - waveT)
          scale: 1 - 0.6 * waveT

          transform: Translate {
            x: win.hz ? slot.shift : 0
            y: win.hz ? 0 : slot.shift
            Behavior on x { enabled: !slot.dragging; NumberAnimation { duration: 120 } }
            Behavior on y { enabled: !slot.dragging; NumberAnimation { duration: 120 } }
          }

          // glued: one tile under both, and the two halves of a clasp where they meet
          Rectangle {
            visible: slot.twinNext
            z: -1
            width: win.hz ? win.cell * 2 + win.gap : win.cell
            height: win.hz ? win.cell : win.cell * 2 + win.gap
            radius: 12
            color: Qt.alpha(win.pal.fg, 0.08)
            border.width: 1
            border.color: Qt.alpha(win.pal.ac, 0.55)
            Rectangle {
              anchors.centerIn: parent
              width: win.hz ? Math.max(8, win.gap + 4) : Math.round(win.cell * 0.28)
              height: win.hz ? Math.round(win.cell * 0.28) : Math.max(8, win.gap + 4)
              radius: 4
              color: win.pal.ac
            }
          }
          // an app held over this one: let go and they share a folder
          Rectangle {
            anchors.fill: parent
            visible: win.dropOn === slot.index
            radius: 14
            color: Qt.alpha(win.pal.ac, 0.22)
            border.width: 2
            border.color: win.pal.ac
          }

          Rectangle {
            anchors.fill: parent
            radius: 12
            color: win.cfg.style === "category"
              ? Qt.alpha(slot.tone, ma.containsMouse || slot.dragging ? 0.22 : 0)
              : Qt.alpha(win.pal.fg, ma.containsMouse || slot.dragging ? 0.14 : 0)
          }

          AppIcon {
            id: appIcon
            anchors.centerIn: parent
            size: win.iconPx
            entry: slot.entry
            wins: slot.wins
            visible: !slot.folder
          }
          // a folder: a tile with the first four it holds
          Rectangle {
            id: tile
            anchors.centerIn: parent
            visible: slot.folder !== null
            width: win.iconPx; height: win.iconPx
            radius: width * 0.28
            color: Qt.alpha(win.pal.fg, 0.13)
            border.width: 1
            border.color: Qt.alpha(win.openFolder !== "" && Groups.token(win.openFolder) === slot.modelData ? win.pal.ac : win.pal.fg, win.openFolder !== "" ? 0.7 : 0.18)
            Grid {
              anchors.centerIn: parent
              columns: 2
              spacing: Math.max(1, Math.round(tile.width * 0.07))
              Repeater {
                model: slot.folder ? slot.folder.apps.slice(0, 4) : []
                AppIcon {
                  required property string modelData
                  size: Math.max(4, Math.round(tile.width * 0.36))
                  entry: { AppEntries.rev; return AppEntries.byId(modelData); }
                }
              }
            }
          }

          // letter tile when there's no icon at all
          Rectangle {
            anchors.centerIn: parent
            width: win.iconPx; height: win.iconPx
            radius: width * 0.25
            visible: appIcon.missing && !slot.folder
            color: Qt.alpha(win.pal.fg, 0.15)
            Text {
              anchors.centerIn: parent
              text: Tr.maybe((slot.modelData || "?").charAt(0).toUpperCase())
              color: win.pal.fg
              font.pixelSize: parent.height * 0.5
              font.bold: true
            }
          }

          // glow while the app wants attention
          Rectangle {
            id: glow
            anchors.fill: parent
            radius: 12
            visible: slot.attention && win.cfg.attention === "pulse"
            color: Qt.alpha(win.pal.hot, 0.18)
            border.width: 2
            border.color: win.pal.hot
            opacity: 0.9
            SequentialAnimation on opacity {
              running: glow.visible
              loops: Animation.Infinite
              NumberAnimation { to: 0.25; duration: 900; easing.type: Easing.InOutSine }
              NumberAnimation { to: 0.9; duration: 900; easing.type: Easing.InOutSine }
            }
          }

          Rectangle {
            visible: slot.wins.length > 0
            width: slot.attention ? 8 : 5; height: width; radius: width / 2
            color: slot.attention ? win.pal.hot : slot.tone
            x: win.hz ? (parent.width - width) / 2 : (win.cfg.edge === "left" ? 1 : parent.width - width - 1)
            y: win.hz ? (win.cfg.edge === "top" ? 1 : parent.height - height - 1) : (parent.height - height) / 2
          }

          MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            property real startPos: 0
            property bool moved: false

            function along(m) {
              const p = mapToItem(grid, m.x, m.y);
              return win.hz ? p.x : p.y;
            }

            function reset() {
              slot.dragging = false; slot.off = 0; moved = false;
              win.dragFrom = -1; win.dragTo = -1; win.nearSlot(-1);
            }

            onEntered: { hoverLeave.stop(); win.hoverSlot = slot; hoverDelay.restart(); }
            onExited: { hoverDelay.stop(); hoverLeave.restart(); }

            onPressed: m => {
              if (m.button !== Qt.RightButton) { startPos = along(m); moved = false; }
            }
            // open on click, not press: the popups use grabFocus, so opening on
            // press lets the release of that same click dismiss them at once
            onClicked: m => {
              if (m.button === Qt.RightButton) {
                win.previewSlot = null; win.addOpen = false; win.openFolder = "";
                win.menuSlot = slot;
              }
            }

            onPositionChanged: m => {
              if (!(pressedButtons & Qt.LeftButton)) return;
              // only pinned apps can be reordered; open-but-unpinned web apps just activate
              if (win.cfg.apps.indexOf(slot.modelData) < 0) return;
              const d = along(m) - startPos;
              if (!moved && Math.abs(d) < 10) return;
              moved = true;
              win.previewSlot = null;
              slot.dragging = true;
              slot.off = d;
              win.dragFrom = slot.index;
              win.dragTo = Math.max(0, Math.min(win.cfg.apps.length - 1, slot.index + Math.round(d / win.step)));
              // held right over another one (not a glued one, nor while it is glued itself)
              const over = d / win.step, at = slot.index + Math.round(over);
              win.nearSlot(Math.abs(over - Math.round(over)) < 0.3 && at !== slot.index && at >= 0 && at < win.cfg.apps.length
                           && slot.twin === "" && Groups.partner(win.cfg, win.cfg.apps[at]) === "" ? at : -1);
            }

            onReleased: m => {
              if (m.button !== Qt.LeftButton) return;
              if (moved) {
                const to = win.dragTo, from = slot.index, onto = win.dropOn >= 0 ? win.cfg.apps[win.dropOn] : "", me = slot.modelData;
                reset();
                if (onto !== "") win.svc.combine(win.idx, me, onto);
                else if (to !== from) win.svc.moveApp(win.idx, from, to);
              } else if (slot.folder) {
                const id = Groups.idOf(slot.modelData);
                win.previewSlot = null; win.addOpen = false;
                folderAt.index = slot.index;
                // the click that closed it is not one that opens it again
                if (folderPop.closed === id && Date.now() - folderPop.closedAt < 250) return;
                win.openFolder = id;
              } else if (slot.twin !== "") {
                win.openPair(slot.modelData);
              } else {
                win.activate(slot.entry, slot.wins);
              }
            }

            onCanceled: reset()
          }
        }
      }

      Item {
        id: addBtn
        width: win.cell
        height: win.cell
        property real pt: 0
        readonly property real waveT: win.effect === "wave" ? Math.max(0, Math.min(1, pt)) : 0
        opacity: 1 - waveT
        scale: 1 - 0.6 * waveT
        Component.onCompleted: pt = win.open ? 0 : 1
        Connections {
          target: win
          function onOpenChanged() {
            addWave.stop();
            if (win.effect !== "wave") { addBtn.pt = win.open ? 0 : 1; return; }
            addPause.duration = win.open ? win.shownApps.length * win.waveStep : 0;
            addGrow.to = win.open ? 0 : 1;
            addGrow.duration = win.speed;
            addGrow.easing.type = win.open ? Easing.OutBack : Easing.InCubic;
            addWave.start();
          }
        }
        SequentialAnimation {
          id: addWave
          PauseAnimation { id: addPause }
          NumberAnimation { id: addGrow; target: addBtn; property: "pt" }
        }

        Rectangle {
          anchors.fill: parent
          radius: 12
          color: Qt.alpha(win.pal.fg, addMa.containsMouse ? 0.14 : 0)
        }
        Text {
          textFormat: Text.PlainText
          anchors.centerIn: parent
          text: Tr.maybe(win.full ? "⋯" : "+")
          color: win.pal.fg
          font.pixelSize: win.fit.size * 0.6
        }
        MouseArea {
          id: addMa
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          // grabFocus popups must be opened on click: on press, the release
          // of the same click lands outside the popup and closes it instantly
          onClicked: m => {
            win.previewSlot = null; win.menuSlot = null;
            if (m.button === Qt.RightButton || win.full) { win.addOpen = false; win.openSettings(); }
            else win.addOpen = !win.addOpen;
          }
        }
      }
    }
  }
  }

  DockFolder {
    id: folderPop
    win: win
    folder: win.openFolder
    property string closed: ""
    property double closedAt: 0
    property string was: ""
    onFolderChanged: { if (folder === "") { closed = was; closedAt = Date.now(); } was = folder; }
    anchor.item: folderAt
    anchor.edges: win.popEdge
    anchor.gravity: win.popEdge
    anchor.adjustment: PopupAdjustment.Slide
  }

  PopupWindow {
    id: previewPop
    // keep the last list so the popup doesn't collapse into a tiny empty bubble while hiding
    property var shownWins: []
    property var shownSlot: null
    Connections {
      target: win
      function onPreviewSlotChanged() {
        if (win.previewSlot !== null && win.previewSlot.wins.length > 0) {
          previewPop.shownSlot = win.previewSlot;
          previewPop.shownWins = win.previewSlot.wins;
        }
      }
    }
    visible: win.previewSlot !== null && win.previewSlot.wins.length > 0 && shownWins.length > 0
    anchor.item: shownSlot
    anchor.edges: win.popEdge
    anchor.gravity: win.popEdge
    anchor.adjustment: PopupAdjustment.Slide
    implicitWidth: Math.max(previewRow.implicitWidth + 16, 236)
    implicitHeight: Math.max(previewRow.implicitHeight + 16, 166)
    color: "transparent"

    HoverHandler {
      id: previewHover
      onHoveredChanged: if (hovered) hoverLeave.stop(); else hoverLeave.restart();
    }

    Rectangle {
      anchors.fill: parent
      radius: 12
      visible: previewPop.visible && previewPop.shownWins.length > 0
      color: win.ui.bgBase
      border.width: 1
      border.color: win.ui.bgBorder

      Row {
        id: previewRow
        anchors.centerIn: parent
        spacing: 8

        Repeater {
          model: previewPop.shownWins

          delegate: Item {
            id: card
            required property var modelData
            readonly property bool urgent: win.cfg.attention !== "off" && win.isUrgent(modelData)
            width: 220
            height: 150

            Rectangle {
              anchors.fill: parent
              radius: 10
              color: cardMa.containsMouse ? win.ui.bgHover : win.ui.bgSurface
              border.width: card.urgent ? 2 : 0
              border.color: win.ui.accentRed
            }
            ScreencopyView {
              x: 6; y: 6
              width: 208; height: 118
              captureSource: card.modelData
              live: true
            }
            Text {
              textFormat: Text.PlainText
              x: 8; y: 126
              width: 204
              text: Tr.maybe(card.modelData.title)
              color: win.ui.textPrimary
              elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
              font.pixelSize: 11; font.family: win.uiFont
            }
            MouseArea {
              id: cardMa
              anchors.fill: parent
              hoverEnabled: true
              onClicked: { card.modelData.activate(); win.previewSlot = null; }
            }
          }
        }
      }
    }
  }

  PopupWindow {
    id: menuPop
    grabFocus: true
    onVisibleChanged: if (!visible) win.menuSlot = null
    readonly property var items: {
      const s = win.menuSlot;
      const out = [];
      if (s && s.folder) {
        const id = Groups.idOf(s.modelData), at = s.index;
        out.push({ t: "Open the folder", f: () => { folderAt.index = at; win.openFolder = id; } });
        out.push({ t: "Rename", f: () => { folderAt.index = at; win.openFolder = id; Qt.callLater(folderPop.edit); } });
        out.push({ t: "Add an app", f: () => { win.addInto = id; win.addOpen = true; } });
        if (s.folder.apps.length === 2) out.push({ t: "Glue them: one click opens both", f: () => win.svc.folderToPair(win.idx, id) });
        out.push({ t: "Take everything out", f: () => win.svc.emptyFolder(win.idx, id) });
      } else if (s && s.twin !== "") {
        const me = s.modelData;
        out.push({ t: "Open both", f: () => win.openPair(me) });
        out.push({ t: "Open only this one", f: () => win.activate(s.entry, s.wins) });
        out.push({ t: "Unglue", f: () => win.svc.unglue(win.idx, me) });
        out.push({ t: "Make a folder of them", f: () => win.svc.pairToFolder(win.idx, me) });
      } else if (s && win.cfg.apps.indexOf(s.modelData) >= 0) {
        // the apps beside it, each to glue it to
        for (const k of [s.index - 1, s.index + 1]) {
          const o = win.cfg.apps[k], e = o && !Groups.isFolder(o) && Groups.partner(win.cfg, o) === "" ? AppEntries.byId(o) : null, me = s.modelData;
          if (e) out.push({ t: Tr.t("Glue to %1: one click opens both", [e.name]), f: () => k < s.index ? win.svc.glue(win.idx, o, me) : win.svc.glue(win.idx, me, o) });
        }
      }
      if (s && s.entry) {
        out.push({ t: "New window", f: () => win.launchEntry(s.entry) });
        (s.entry.actions || []).forEach(a => { out.push({ t: a.name, f: () => win.launchEntry(a) }); });
        s.wins.forEach(t => { out.push({ t: Tr.t("Focus: %1", [t.title.slice(0, 32)]), f: () => t.activate() }); });
        if (s.wins.length > 0) out.push({ t: "Close window(s)", f: () => s.wins.forEach(t => t.close()) });
      }
      // "Remove from dock" is always available — even for placeholder entries
      // whose desktop entry is missing, so they can always be unpinned.
      if (s) out.push({ t: "Remove from dock", f: () => win.svc.removeApp(win.idx, s.modelData) });
      return out;
    }
    visible: win.menuSlot !== null
    anchor.item: win.menuSlot
    anchor.edges: win.popEdge
    anchor.gravity: win.popEdge
    anchor.adjustment: PopupAdjustment.Slide
    implicitWidth: 240
    implicitHeight: menuCol.implicitHeight + 12
    color: "transparent"

    Rectangle {
      anchors.fill: parent
      radius: 12
      color: win.ui.bgBase
      border.width: 1
      border.color: win.ui.bgBorder

      Column {
        id: menuCol
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }

        Repeater {
          model: menuPop.items

          delegate: Rectangle {
            id: row
            required property var modelData
            width: menuCol.width
            height: 28
            radius: 8
            color: rowMa.containsMouse ? win.ui.bgHover : "transparent"

            Text {
              textFormat: Text.PlainText
              anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
              text: Tr.maybe(row.modelData.t)
              color: win.ui.textPrimary
              elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
              font.pixelSize: 12; font.family: win.uiFont
            }
            MouseArea {
              id: rowMa
              anchors.fill: parent
              hoverEnabled: true
              onClicked: { const f = row.modelData.f; win.menuSlot = null; f(); }
            }
          }
        }
      }
    }
  }

  PopupWindow {
    id: addPop
    grabFocus: true
    readonly property var choices: win.addOpen
      ? AppList.find(AppEntries.apps, search.text).filter(e => win.shownApps.indexOf(e.id) < 0 && Groups.all(win.cfg).indexOf(e.id) < 0) : []
    visible: win.addOpen
    anchor.item: addBtn
    anchor.edges: win.popEdge
    anchor.gravity: win.popEdge
    anchor.adjustment: PopupAdjustment.Slide
    implicitWidth: 300
    implicitHeight: 380
    color: "transparent"
    onVisibleChanged: {
      if (visible) { search.clear(); search.forceActiveFocus(); }
      else { win.addOpen = false; win.addInto = ""; }
    }

    Rectangle {
      anchors.fill: parent
      radius: 12
      color: win.ui.bgBase
      border.width: 1
      border.color: win.ui.bgBorder

      Rectangle {
        id: searchBox
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
        height: 32
        radius: 8
        color: win.ui.bgSurface; border.color: win.ui.bgBorder

        // no TextInput here on purpose, see SearchField.qml
        SearchField {
          id: search
          anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
          color: win.ui.textPrimary
          selectionColor: win.ui.bgSelected
          fontPixelSize: 12
          fontFamily: win.uiFont
        }
        Text {
          textFormat: Text.PlainText
          anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
          visible: search.text === ""
          text: Tr.maybe("Search apps…")
          color: win.ui.textMuted
          font.pixelSize: 12; font.family: win.uiFont
        }
      }

      ListView {
        anchors { left: parent.left; right: parent.right; top: searchBox.bottom; bottom: parent.bottom; margins: 10 }
        clip: true
        model: addPop.choices

        delegate: Rectangle {
          id: choice
          required property var modelData
          width: ListView.view.width
          height: 36
          radius: 8
          color: choiceMa.containsMouse ? win.ui.bgHover : "transparent"

          AppIcon {
            id: choiceIcon
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            size: 24
            entry: choice.modelData
          }
          Text {
            textFormat: Text.PlainText
            anchors { left: choiceIcon.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter }
            text: Tr.maybe(choice.modelData.name)
            color: win.ui.textPrimary
            elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            font.pixelSize: 12; font.family: win.uiFont
          }
          MouseArea {
            id: choiceMa
            anchors.fill: parent
            hoverEnabled: true
            // closing empties choices and destroys this delegate at once, so capture
            // what the add needs before closing, not after
            onClicked: {
              const appId = choice.modelData.id, svc = win.svc, idx = win.idx, into = win.addInto;
              win.addOpen = false;
              if (into !== "") svc.putInFolder(idx, into, appId);
              else svc.addApp(idx, appId);
            }
          }
        }
      }
    }
  }
}
