// Aequalyn's top bar: one per screen, in three regions (left, center, right). Which
// widgets sit where, and in what order, comes from AequalynSettings (barLeft / barCenter /
// barRight); you can drag them around on the bar itself. Each widget is its own file in
// widgets/ (see widgets/Widgets.js), placed by BarSlot in a BarSection, with the bar's
// shapes painted behind them by BarDecor. This file keeps what the widgets share: the
// theme, the look, brightness, recording and popup state, and the actions they call.
// IPC target "bar": toggle.
import Quickshell
import QtQuick
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import "root:/settings"
import "root:/plugins/bar/quick"
import "widgets/Widgets.js" as Widgets
import  "../../style/Shapes.js" as Shapes
import  "../../style/BarLooks.js" as BarLooks
import  "../../style/Colors.js" as Colors
import  "../../style/BarFree.js" as BarFreeLook
import "root:/plugins/atelier"
import "root:/style/Wheel.js" as Wheel
import "root:/i18n"

Scope {
  id: root
  property var theme: DefaultTheme {}
  property string font: AequalynSettings.uiFont
  property string monoFont: AequalynSettings.monoFont
  property string iconFont: AequalynSettings.monoFont
  property bool barVisible: true
  property bool quickPanelVisible: false
  // the quick panel a widget's right click opened ("" for none): one at a time, and
  // never with the gear's (quick/QuickPopup.qml)
  property string widgetPopup: ""
  function toggleWidgetPopup(id, scr) {
    const open = root.togglePopup(root.widgetPopup === id, scr);
    root.widgetPopup = open ? id : "";
    if (open) root.quickPanelVisible = false;
  }
  onQuickPanelVisibleChanged: if (quickPanelVisible) root.widgetPopup = ""
  Connections {
    target: Quick
    function onCloseAll() { root.closePanels(); }
  }
  // what a click on widget `id` does, as you chose (Bar page): "quick" (its quick panel),
  // "main" (its own thing), "right" (its own right click) or "middle". The click its
  // quick panel takes from the left button moves the main thing to the right one.
  function clickRole(id, button) {
    const c = AequalynSettings.quickClick(id, Widgets.quickDefault(id));
    const name = button === Qt.RightButton ? "right" : button === Qt.MiddleButton ? "middle" : "left";
    if (name === c) return "quick";
    if (name === "left") return "main";
    if (name === "right") return c === "left" ? "main" : "right";
    return "middle";
  }
  // every screen has its own bar, but the popups above share one switch: they open only on
  // the screen they were opened from
  property var popupScreen: null
  // toggle a popup from screen `scr`; open on another screen, it moves there instead
  function togglePopup(open, scr) {
    const moving = open && root.popupScreen !== scr;
    root.popupScreen = scr;
    return moving ? true : !open;
  }

  Shortcut {
    sequence: "Escape"
    context: Qt.ApplicationShortcut
    enabled: root.quickPanelVisible
    onActivated: root.quickPanelVisible = false
  }

  Shortcut {
    sequence: "Escape"
    context: Qt.ApplicationShortcut
    enabled: root.widgetPopup !== ""
    onActivated: root.widgetPopup = ""
  }

  // every quick panel takes the bar's palette and font
  Component.onCompleted: {
    root.resetBoxes();
    Quick.theme = Qt.binding(() => root.theme);
    Quick.mono = Qt.binding(() => root.monoFont);
    Quick.sans = Qt.binding(() => root.font);
  }

  // ---- the bar's look (Atelier -> Bar) ------------------------------------
  // Shapes painted behind the widgets (BarDecor): one band, a pill, an island
  // per group or a pill per widget, floating or stuck to the edge.
  // free: in three parts anywhere on the screen (BarFree.qml), else in one piece at an edge
  readonly property bool free: AequalynSettings.barFree.on
  readonly property var look: {
    const l = BarLooks.clean(AequalynSettings.barStyleWorn);
    return root.free ? BarFreeLook.lookFor(l) : l;
  }
  readonly property bool styled: look.enabled
  readonly property int barSize: AequalynSettings.barHeight
  // widgets keep their own chips unless every widget already sits in a pill
  readonly property bool chips: !styled || (look.shape !== "widgets" && AequalynSettings.barStyleCfg.chips !== false)
  readonly property color chipColor: chips ? theme.bgSurface : "transparent"
  // the look the bar widgets' panels wear (Atelier -> Panels): a widget's own panel can wear
  // it too, painted with PanelBody (root:/style); boxed widgets get it through slots.json
  readonly property var panelLook: AequalynSettings.panelStyle("widgets")
  readonly property int floatGap: styled ? Shapes.floatGapFor(look) : 0
  readonly property int bandThickness: styled ? Shapes.thicknessFor(barSize, look) : barSize
  readonly property int windowThickness: bandThickness + floatGap
  // the screen edge it sits on (Settings -> Bar): "top", "bottom", "left" or "right".
  // Plugins read position to open their panels on the other side of it
  readonly property string position: !root.free && ["bottom", "left", "right"].indexOf(AequalynSettings.barPosition) >= 0
                                     ? AequalynSettings.barPosition : "top"
  readonly property bool atBottom: position === "bottom"
  // a side bar: its regions run top to bottom and its widgets stack (bar.vertical)
  readonly property bool vertical: position === "left" || position === "right"
  // the screen edge is where the band starts (top, left) or where it ends (bottom, right)
  readonly property bool edgeAtStart: position === "top" || position === "left"
  // how wide a widget may be on a side bar
  readonly property int chipAcross: Math.max(22, barSize - 6)
  readonly property int sectionMargin: styled ? Math.round(Shapes.sectionMargin(look, 8, barSize)) : 8
  readonly property int widgetSpacing: styled && look.shape === "widgets" ? Math.max(6, Shapes.pillSpacing(look, barSize)) : 8

  // ---- the widgets' colours (Bar page): their own, or the theme's in a pattern ---------
  // the theme's colours in order (its own gradient when it has one, else its accents)
  readonly property var inkColors: Colors.fromTheme(theme).spectrum
  // the colour of the widget at `order` along the bar, "transparent" for its own
  function inkAt(order) {
    if (AequalynSettings.barInk !== "theme") return "transparent";
    const c = Colors.inkAt(root.inkColors, AequalynSettings.barInkPattern, order);
    return c !== "" ? c : "transparent";
  }
  // what a widget paints with: the colour the bar gives it, else its own
  function inked(ink, own) { return ink && ink.a > 0 ? ink : own; }
  // the colour for text and icons on the bar: the theme's, your own, or always
  // readable (black or white when the shapes get too close to the theme's text)
  readonly property color textColor: {
    if (!styled || look.widgetText === "theme") return theme.textPrimary;
    if (look.widgetText === "custom") return Qt.color(look.customFg);
    const bg = Qt.color(Colors.forMode(theme, look.colorMode, look).bg);
    const lum = c => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
    return Math.abs(lum(theme.textPrimary) - lum(bg)) < 0.4
      ? (lum(bg) > 0.5 ? "#101010" : "#f5f5f5") : theme.textPrimary;
  }
  // a reading short enough for a side bar: no %, "°C" as "°", no decimals ("16.2%" -> "16")
  function compact(t) {
    let s = String(t === undefined || t === null ? "" : t).replace("%", "").replace(/°[CF]/, "°").trim();
    const m = s.match(/^(-?\d+(?:\.\d+)?)(°?)$/);
    return m ? String(Math.round(Number(m[1]))) + m[2] : s;
  }

  property var activePlayer: {
    const players = Mpris.players.values;
    if (!players || players.length === 0) return null;
    for (const p of players) {
      if (p.playbackState === MprisPlaybackState.Playing) return p;
    }
    return players[0];
  }

  IpcHandler {
    target: "bar"
    function toggle(): void { root.barVisible = !root.barVisible; }
    // the free bar: its parts to drag and to size, and free or fixed
    function arrange(): void {
      if (!AequalynSettings.barFree.on) AequalynSettings.setBarFree({ on: true });
      AequalynSettings.barArranging = !AequalynSettings.barArranging;
    }
    function free(): void { AequalynSettings.setBarFree({ on: !AequalynSettings.barFree.on }); }
    // the Bluetooth popup on the focused screen (`qs ipc call bar bluetooth`)
    function bluetooth(): void {
      const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
      const scr = Quickshell.screens.find(s => s.name === name) || Quickshell.screens[0] || null;
      root.toggleWidgetPopup("bluetooth", scr);
    }
    // the quick panel on the focused screen (`qs ipc call bar quick`)
    function quick(): void {
      const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
      const scr = Quickshell.screens.find(s => s.name === name) || Quickshell.screens[0] || null;
      root.quickPanelVisible = root.togglePopup(root.quickPanelVisible, scr);
    }
    // a widget's quick panel on the focused screen, as its right click opens it
    // (`qs ipc call bar popup media`: a widget's id, as Widgets.js names it: media,
    // network, bluetooth, battery, volume, timer...)
    function popup(id: string): void {
      const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
      const scr = Quickshell.screens.find(s => s.name === name) || Quickshell.screens[0] || null;
      root.toggleWidgetPopup(id, scr);
    }
  }

  // Track default audio sink for volume state in bar audio widgets.
  PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

  // ---- brightness state --------------------------------------------------
  property real brightnessValue: 0
  property real brightnessMax: 1

  FileView {
    id: brightnessFile
    path: ""
    watchChanges: true
    onFileChanged: brightnessReadProc.running = true
  }

  Process {
    id: brightnessReadProc
    command: ["brightnessctl", "get"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        const val = parseInt(text.trim());
        if (!isNaN(val) && root.brightnessMax > 0)
          root.brightnessValue = val / root.brightnessMax;
      }
    }
  }

  Process {
    id: brightnessSetProc
    running: false
    onExited: if (root.brightnessPending >= 0) { const v = root.brightnessPending; root.brightnessPending = -1; root.setBrightness(v); }
  }
  readonly property bool hasBacklight: brightnessFile.path !== ""
  // the quick panel's slider: a level asked for while the last is still being set waits,
  // so only the newest is set next
  property int brightnessPending: -1
  function setBrightness(percent) {
    const v = Math.max(1, Math.min(100, Math.round(percent)));
    root.brightnessValue = v / 100;
    if (brightnessSetProc.running) { root.brightnessPending = v; return; }
    brightnessSetProc.command = ["brightnessctl", "-q", "set", v + "%"];
    brightnessSetProc.running = true;
  }

  Process {
    id: backlightDiscovery
    command: ["sh", "-c", "p=$(ls -d /sys/class/backlight/*/brightness 2>/dev/null | head -1); [ -n \"$p\" ] && echo \"$p\" && cat \"${p%brightness}max_brightness\""]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        const lines = text.trim().split("\n");
        if (lines.length >= 2) {
          const max = parseInt(lines[1]);
          if (!isNaN(max) && max > 0) root.brightnessMax = max;
          brightnessFile.path = lines[0];
          brightnessReadProc.running = true;
        }
      }
    }
  }

  // ---- IPC helpers (other targets in this same shell) -------------------
  // Bar buttons trigger other shell modules by calling their IPC targets via
  // `qs ipc call ...` processes (launcher, settings, power, recorder, etc.).
  Process { id: launcherProc; running: false }
  Process { id: settingsProc; running: false }
  Process { id: powerProc; running: false }
  Process { id: recorderProc; running: false }
  property bool recordingActive: false
  function toggleRecording() {
    recorderToggleProc.command = ["aequalyn-record", "toggle"];
    recorderToggleProc.running = true;
  }
  function takeScreenshot() {
    Quickshell.execDetached(["aequalyn-screenshot", "region-clip"]);
  }
  Process {
    id: recorderToggleProc
    running: false
    stdout: StdioCollector {
      onStreamFinished: recorderStatusProc.running = true
    }
    onExited: recorderStatusProc.running = true
  }
  Process {
    id: recorderStatusProc
    running: true
    command: ["aequalyn-record", "status"]
    stdout: StdioCollector {
      onStreamFinished: root.recordingActive = text.trim() === "recording"
    }
  }
  Timer {
    interval: 3000
    repeat: true
    running: true
    onTriggered: if (!recorderStatusProc.running) recorderStatusProc.running = true
  }
  function openLauncher() {
    launcherProc.command = ["qs", "ipc", "call", "launcher", "toggle"];
    launcherProc.running = true;
  }
  function openSettings() {
    settingsProc.command = ["qs", "ipc", "call", "aequalyn", "settings"];
    settingsProc.running = true;
  }
  // a page of the Aequalyn settings (wifi, bluetooth, ...): widgets' right click
  function openSettingsPage(page) {
    settingsProc.command = ["qs", "ipc", "call", "aequalyn", page];
    settingsProc.running = true;
  }
  // a page of the control center by its name (center/Pages.js)
  function openPage(name) {
    settingsProc.command = ["qs", "ipc", "call", "aequalyn", "page", name];
    settingsProc.running = true;
  }
  function openPowerMenu() {
    powerProc.command = ["qs", "ipc", "call", "power", "toggle"];
    powerProc.running = true;
  }

  // ---- screen corners and frame, from the bar's look ----------------------
  ScreenDecor { theme: root.theme }

  // ---- boxed widgets --------------------------------------------------------------
  // A Store plugin's widget is drawn by its own walled process, over a slot kept here.
  // Each slot says where it is on its screen; the bar writes them, with the colours to
  // draw in, to the plugin's own folder (slots.json): the one file its process reads.
  property var boxSlots: ({})          // id -> { screen name: rect }
  property int boxSerials: 0
  function nextBoxSerial() { return ++root.boxSerials; }
  function reportBox(id, key, rect) {
    const all = Object.assign({}, root.boxSlots);
    const mine = Object.assign({}, all[id] || {});
    if (rect) mine[key] = rect; else delete mine[key];
    all[id] = mine;
    root.boxSlots = all;
    root.boxSeen[id + "|" + key] = Date.now();
    Qt.callLater(root.writeBoxes);      // at once: the widget follows its slot within a frame or two
  }
  // a live slot says it is still there twice a second; a place no slot has confirmed for
  // 1.5 s (a slot gone without its goodbye) is dropped, so no widget is left somewhere old
  property var boxSeen: ({})
  // still there: true when the bar still has its place (false: say it again)
  function touchBox(id, key) {
    root.boxSeen[id + "|" + key] = Date.now();
    return !!(root.boxSlots[id] && root.boxSlots[id][key]);
  }
  Timer {
    interval: 1000; repeat: true; running: true
    onTriggered: {
      const now = Date.now();
      let gone = false;
      const all = Object.assign({}, root.boxSlots);
      for (const id in all) {
        const mine = Object.assign({}, all[id]);
        for (const key in mine) if (!(now - (root.boxSeen[id + "|" + key] || 0) < 1500)) { delete mine[key]; gone = true; }
        all[id] = mine;
      }
      if (gone) { root.boxSlots = all; Qt.callLater(root.writeBoxes); }
    }
  }
  onThemeChanged: Qt.callLater(root.writeBoxes)
  // and when its colours change inside the same theme object
  readonly property string boxThemeKey: theme ? [theme.bgBase, theme.bgSurface, theme.textPrimary, theme.textMuted,
                                                 theme.accentPrimary, theme.bgSelected, chipColor, textColor].join() : ""
  onBoxThemeKeyChanged: Qt.callLater(root.writeBoxes)
  onPanelLookChanged: Qt.callLater(root.writeBoxes)
  // a new bar: every boxed widget hides until its slot is laid out again (no widget left
  // over a place where something else now is); called when the bar is made
  function resetBoxes() {
    const all = {};
    for (const p of UserPlugins.list) if (p.boxed) all[p.id] = {};
    root.boxSlots = all;
    root.boxSent = ({});
    Qt.callLater(root.writeBoxes);
  }
  readonly property string boxBase: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aequalyn/"
  // one writer per boxed plugin, written in place (its folder is its own, made by its wall)
  property var boxSent: ({})
  function writeBoxes() {
    const t = root.theme || {};
    const pal = {};
    // the whole palette (DefaultTheme's colours): a boxed plugin's panels wear the theme as the shell's do
    for (const k of ["bgBase", "bgSurface", "bgOverlay", "bgHover", "bgSelected", "bgBorder", "textPrimary", "textSecondary",
                     "textMuted", "accentPrimary", "accentCyan", "accentGreen", "accentOrange", "accentRed",
                     "urgencyLow", "urgencyNormal", "urgencyCritical", "batteryGood", "batteryWarning", "batteryCritical"])
      if (t[k] !== undefined) pal[k] = String(t[k]);
    // a theme's own gradient, for the lines of a panel that wears the bar's look
    if (t.borderColors && t.borderColors.length) pal.borderColors = Array.from(t.borderColors).map(c => String(c));
    const sent = Object.assign({}, root.boxSent);
    for (let i = 0; i < boxWriters.count; i++) {
      const w = boxWriters.objectAt(i);
      if (!w || !(w.pluginId in root.boxSlots)) continue;
      const slots = Object.values(root.boxSlots[w.pluginId]);
      // on a free bar its panel opens beside the slot itself: from the edge it is nearer to
      const own = root.free && slots.length ? slots[0] : null;
      const scr = own ? Quickshell.screens.find(s => s.name === own.screen) : null;
      const tall = !!own && own.vertical === true;
      const low = !!scr && (tall ? own.x + own.w / 2 > scr.width / 2 : own.y + own.h / 2 > scr.height / 2);
      const side = !own ? root.position : tall ? (low ? "right" : "left") : low ? "bottom" : "top";
      const doc = JSON.stringify({ slots: slots, theme: pal, position: side,
                                   vertical: own ? tall : root.vertical, thickness: root.bandThickness,
                                   window: own && scr ? ({ top: own.y + own.h, bottom: scr.height - own.y, left: own.x + own.w, right: scr.width - own.x })[side] : root.windowThickness,
                                   iconFont: root.iconFont, chipAcross: root.chipAcross, barSize: root.barSize,
                                   chipColor: String(root.chipColor), textColor: String(root.textColor),
                                   panelLook: root.panelLook });
      if (sent[w.pluginId] === doc) continue;
      sent[w.pluginId] = doc;
      w.setText(doc);
    }
    root.boxSent = sent;
  }
  Instantiator {
    id: boxWriters
    model: UserPlugins.list.filter(p => p.boxed && /^[a-z][a-z0-9-]{1,39}$/.test(p.id)).map(p => p.id)
    delegate: FileView {
      required property string modelData
      readonly property string pluginId: modelData
      path: root.boxBase + modelData + "/slots.json"
      atomicWrites: true
      printErrors: false
    }
  }

  // ---- closing an open panel (a click on the bar's own empty parts: below) ------
  readonly property bool panelOpen: root.widgetPopup !== "" || root.quickPanelVisible
  function closePanels() {
    root.widgetPopup = "";
    root.quickPanelVisible = false;
  }

  // ---- windows (one bar per screen) --------------------------------------
  BarFree { bar: root }
  Variants {
    model: root.free ? [] : Quickshell.screens

    PanelWindow {
      id: barWindow
      required property var modelData
      screen: modelData
      visible: root.barVisible

      anchors {
        top: root.position !== "bottom"; bottom: root.position !== "top"
        left: root.position !== "right"; right: root.position !== "left"
      }
      implicitHeight: root.windowThickness
      implicitWidth: root.windowThickness
      exclusionMode: ExclusionMode.Auto
      exclusiveZone: root.barVisible ? root.windowThickness : 0
      onExclusiveZoneChanged: AtelierHost.roomChanged()
      // styled: the shapes are the background; plain: one band in the theme
      color: root.styled ? "transparent"
           : Qt.rgba(root.theme.bgBase.r, root.theme.bgBase.g, root.theme.bgBase.b, AequalynSettings.barOpacity / 100)

      // the bar's own empty parts are outside an open panel too
      MouseArea {
        anchors.fill: parent
        enabled: root.panelOpen
        acceptedButtons: Qt.AllButtons
        onPressed: root.closePanels()
      }

      // the strip the shapes and widgets live in (the float gap between it and the edge)
      Item {
        id: band
        x: root.position === "left" ? root.floatGap : 0
        y: root.position === "top" ? root.floatGap : 0
        width: root.vertical ? root.bandThickness : parent.width
        height: root.vertical ? parent.height : root.bandThickness

        property string dragRegion: ""
        property int dragIndex: -1
        property string dragPlugin: ""
        property string hoverRegion: ""
        property int hoverIndex: -1
        property string dragGhostLabel: ""
        // the slot being dragged. Dragging only counts while its handler is really active: if
        // the slot goes away mid-drag (its widget list changed) or a popup takes the pointer and
        // the release never arrives, the bar can't get stuck showing a drag
        property var dragSlot: null
        readonly property bool dragging: dragRegion !== "" && dragSlot !== null && dragSlot.dragActive === true

        // Dragging a widget: drop it in another place or region, or off the bar to remove it.
        // The drop reorders the Repeater models, which destroys the dragged slot, so everything
        // here lives on the band and the state is cleared before the move is applied.
        function startDrag(slot, region, index, plugin) {
          dragSlot = slot
          dragRegion = region
          dragIndex = index
          dragPlugin = plugin
          hoverRegion = region
          hoverIndex = index
          dragGhostLabel = AequalynSettings.userWidgetLabels[plugin] !== undefined ? AequalynSettings.userWidgetLabels[plugin]
            : Tr.maybe(AequalynSettings.pluginLabels[plugin] || plugin)
        }
        function trackDrag(slot, pos) {
          const p = slot.mapToItem(band, pos.x, pos.y)
          barDragGhost.x = p.x - barDragGhost.width / 2
          barDragGhost.y = p.y - barDragGhost.height / 2
          // along the bar and across it (a side bar runs top to bottom)
          const along = root.vertical ? p.y : p.x, across = root.vertical ? p.x : p.y
          const length = root.vertical ? band.height : band.width, thick = root.vertical ? band.width : band.height
          if (across < -20 || across > thick + 20) { hoverRegion = ""; hoverIndex = -1; return }
          const third = length / 3
          const region = along < third ? "left" : (along < third * 2 ? "center" : "right")
          const section = (region === "left" ? leftSec : (region === "center" ? centerSec : rightSec)).row
          const sp = band.mapToItem(section, p.x, p.y)
          // count widget slots only (the row also holds its Repeater) and use their model index
          let idx = 0
          for (let i = 0; i < section.children.length; i++) {
            const c = section.children[i]
            if (c.index === undefined || !c.visible) continue
            if (root.vertical ? sp.y > c.y + c.height / 2 : sp.x > c.x + c.width / 2) idx = c.index + 1
          }
          const len = region === "left" ? AequalynSettings.barLeft.length
                    : region === "center" ? AequalynSettings.barCenter.length : AequalynSettings.barRight.length
          hoverRegion = region
          hoverIndex = Math.max(0, Math.min(len, idx))
          // the logo (the apps menu) opens the bar: nothing else is dropped before it
          if (region === "left" && hoverIndex === 0 && dragPlugin !== "appsmenu" && AequalynSettings.barLeft[0] === "appsmenu")
            hoverIndex = 1
        }
        function finishDrag() {
          const from = dragRegion, fromIndex = dragIndex, to = hoverRegion, toIndex = hoverIndex
          dragSlot = null
          dragRegion = ""
          dragIndex = -1
          dragPlugin = ""
          hoverRegion = ""
          hoverIndex = -1
          dragGhostLabel = ""
          if (from === "") return
          if (to === "") AequalynSettings.removeBarPlugin(from, fromIndex)
          else if (!(to === from && (toIndex === fromIndex || toIndex === fromIndex + 1)))
            AequalynSettings.moveBarPlugin(from, fromIndex, to, toIndex)
        }

        // Floating drag ghost
        Rectangle {
          id: barDragGhost
          visible: band.dragging
          z: 1000
          width: Math.max(120, ghostText.implicitWidth + 24)
          height: 26
          radius: 7
          color: root.theme.bgSelected
          border.color: root.theme.accentPrimary
          border.width: 1
          Text {
            id: ghostText
            anchors.centerIn: parent
            text: band.dragGhostLabel
            color: root.textColor
            font.pixelSize: 11
            font.family: root.font
          }
        }

        BarDecor {
          id: decor
          anchors.fill: parent
          visible: root.styled
          z: -1
          theme: root.theme
          look: root.look
          barSize: root.barSize
          edgeAtStart: root.edgeAtStart
          vertical: root.vertical
          sections: [leftSec.row, centerSec.row, rightSec.row]
          // a widget scrolled out of its region gets no shape
          viewports: [leftSec, centerSec, rightSec]
          regionNames: ["left", "center", "right"]
        }

        // Three regions (left / center / right). Their order and contents come from
        // AequalynSettings (barLeft / barCenter / barRight). Each is as wide as its widgets,
        // up to a limit: its share of the bar set in Settings -> Bar (0 = no limit of its own) and the room
        // left before it would run into the next region. Past that it scrolls sideways.
        // On a side bar "left" is the top region, "center" the middle and "right" the bottom:
        // everything below is measured along the bar.
        Item {
          id: regions
          anchors.fill: parent
          anchors.leftMargin: root.vertical ? 0 : root.sectionMargin
          anchors.rightMargin: root.vertical ? 0 : root.sectionMargin
          anchors.topMargin: root.vertical ? root.sectionMargin : 0
          anchors.bottomMargin: root.vertical ? root.sectionMargin : 0

          // the room kept free between two regions
          readonly property int gap: 12
          readonly property real length: root.vertical ? height : width
          readonly property real sideMax: AequalynSettings.barSidePercent > 0 ? length * AequalynSettings.barSidePercent / 100 : length
          readonly property real centerMax: AequalynSettings.barCenterPercent > 0 ? length * AequalynSettings.barCenterPercent / 100 : length
          readonly property real leftNeed: root.vertical ? leftSec.row.height : leftSec.row.width
          readonly property real centerNeed: root.vertical ? centerSec.row.height : centerSec.row.width
          readonly property real rightNeed: root.vertical ? rightSec.row.height : rightSec.row.width
          // the center comes first and stays centered on the bar
          readonly property real centerW: centerNeed > 0 ? Math.max(0, Math.min(centerNeed, centerMax, length - 2 * gap)) : 0
          // with a center, each side gets the room on its half; without one, what the other side leaves
          function sideRoom(otherNeed) {
            if (centerW > 0) return Math.max(0, (length - centerW) / 2 - gap);
            return Math.max(0, length - gap - Math.min(otherNeed, sideMax, (length - gap) / 2));
          }
          readonly property real leftW: Math.min(leftNeed, sideMax, sideRoom(rightNeed))
          readonly property real rightW: Math.min(rightNeed, sideMax, sideRoom(leftNeed))

          BarSection {
            id: leftSec
            region: "left"; bar: root; band: band; screen: barWindow.screen
            x: 0
            y: 0
            width: root.vertical ? parent.width : regions.leftW
            height: root.vertical ? regions.leftW : parent.height
          }
          BarSection {
            id: centerSec
            region: "center"; bar: root; band: band; screen: barWindow.screen
            // the colour pattern runs on along the bar, left to right (top to bottom)
            inkStart: leftSec.shown
            x: root.vertical ? 0 : (parent.width - width) / 2
            y: root.vertical ? (parent.height - height) / 2 : 0
            width: root.vertical ? parent.width : regions.centerW
            height: root.vertical ? regions.centerW : parent.height
          }
          BarSection {
            id: rightSec
            region: "right"; bar: root; band: band; screen: barWindow.screen
            inkStart: leftSec.shown + centerSec.shown
            x: root.vertical ? 0 : parent.width - width
            y: root.vertical ? parent.height - height : 0
            width: root.vertical ? parent.width : regions.rightW
            height: root.vertical ? regions.rightW : parent.height
          }
          // the full region at a place along the bar: the one there, else the nearest
          function fullAt(x, y) {
            let best = null, least = Infinity;
            for (const s of [leftSec, centerSec, rightSec]) {
              if (!s.overflowing) continue;
              const from = root.vertical ? s.y : s.x, to = from + (root.vertical ? s.height : s.width);
              const at = root.vertical ? y : x, d = Math.max(0, from - at, at - to);
              if (d < least) { least = d; best = s; }
            }
            return best;
          }
        }
      }

      // The mouse wheel (and a touchpad's two-finger swipe) slides a full region, from
      // anywhere on the bar: its widgets, the room between them, a region that fits, the
      // empty bar and its edge alike. No widget takes the wheel itself: it never changes the
      // volume, the brightness or anything else. A MouseArea, not a WheelHandler: a
      // WheelHandler never hears a real mouse wheel here.
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => {
          wheel.accepted = true;
          if (band.dragging) return;
          const p = mapToItem(regions, wheel.x, wheel.y), s = regions.fullAt(p.x, p.y);
          if (s) s.scrollBy(-Wheel.amount(wheel) / 2);
        }
      }
    }
  }
}
