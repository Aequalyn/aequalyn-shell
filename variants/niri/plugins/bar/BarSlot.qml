// One widget's place in a bar region: loads the widget's file (widgets/Widgets.js), keeps
// a little room around it, hides when the widget is switched off, its plugin is off, or
// it has nothing to show, and lets you drag it to another place, another region, or off
// the bar.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/settings"
import "widgets"
import "widgets/Widgets.js" as Widgets

Item {
  id: slot
  required property string modelData   // the widget id
  required property int index
  required property string region      // "left", "center" or "right"
  required property var bar            // Bar.qml
  required property var band           // the strip the bar's shapes and regions live in
  property var screen                  // the screen this bar is on

  readonly property string file: Widgets.fileFor(modelData)
  // or the widget of a plugin from the Store, by the plugin's id
  readonly property string userFile: file === "" ? UserPlugins.widgetOf(modelData) : ""
  // or a boxed one: drawn by the plugin's own walled process over this slot, nothing of
  // its code here; its width along the bar, 0 for every other widget
  readonly property int boxed: file === "" && userFile === "" ? UserPlugins.boxedOf(modelData) : 0
  // a widget of a plugin that is off is not loaded at all (Widgets.js: plugins)
  readonly property string plugin: userFile !== "" || boxed > 0 ? modelData : Widgets.pluginFor(modelData)
  readonly property bool pluginOn: plugin === "" || AequalynSettings.enabledPlugins.indexOf(plugin) >= 0
  readonly property bool beingDragged: band.dragging && band.dragRegion === region && band.dragIndex === index
  // BarDecor measures these slots and only counts the ones that say whether they're hovered
  readonly property bool hovered: hh.hovered
  // and whether the widget's panel is open: the bar draws its own mark for that
  readonly property bool open: bar && (bar.widgetPopup === modelData || bar.widgetPopup === "atelier-" + modelData)

  // ---- its colour, when the widgets take the theme's (Bar page) -----------------------
  // A widget that can take one says so with `property color ink`; the others (the tray's
  // app icons, Media with colours of its own) keep theirs and aren't counted in the
  // pattern, so it never shows a step that isn't there.
  property int inkStart: 0
  readonly property bool inkable: boxed > 0 || (!!loader.item && loader.item.ink !== undefined)
  // its place among the widgets here that take a colour and show
  readonly property int inkOrder: {
    if (!parent) return -1;
    let n = 0;
    const kids = parent.children;
    for (let i = 0; i < kids.length; i++) {
      if (kids[i] === slot) return n;
      if (kids[i].inkable && kids[i].visible) n++;
    }
    return -1;
  }
  readonly property color tone: inkable && inkOrder >= 0 ? bar.inkAt(inkStart + inkOrder) : "transparent"
  Binding {
    target: loader.item
    property: "ink"
    value: slot.tone
    when: slot.inkable
  }

  // along the bar: the widget's own size and some room; across it: the whole band
  readonly property real itemW: loader.item ? (loader.item.implicitWidth > 0 ? loader.item.implicitWidth : (loader.item.width > 0 ? loader.item.width : 24)) : 24
  readonly property real itemH: loader.item ? (loader.item.implicitHeight > 0 ? loader.item.implicitHeight : (loader.item.height > 0 ? loader.item.height : 24)) : 24
  width: bar.vertical ? band.width : (slot.boxed > 0 ? slot.boxedW + 8 : (loader.item ? itemW + 8 : 32))
  height: bar.vertical ? (slot.boxed > 0 ? slot.boxedW + 8 : (loader.item ? itemH + 8 : 32)) : band.height
  opacity: beingDragged ? 0.35 : (AequalynSettings.pluginVisible(modelData) ? 1.0 : 0.0)
  // a widget with nothing to show (`wanted: false`) or an unknown id takes no room and gets no shape
  visible: ((file !== "" || boxed > 0 || (userFile !== "" && loader.status !== Loader.Error)) && pluginOn && AequalynSettings.pluginVisible(modelData) && !(loader.item && loader.item.wanted === false))
           || beingDragged

  Loader {
    id: loader
    anchors.centerIn: parent
    active: slot.pluginOn && (slot.file !== "" || slot.userFile !== "")
    visible: AequalynSettings.pluginVisible(slot.modelData)
    HoverHandler { id: hh }
    // (an update of a Store plugin: its folder is new, so its widget is loaded again)
    onStatusChanged: if (status === Loader.Error && slot.userFile !== "") console.error("Plugin widget failed to load:", slot.modelData)
    function loadUser() { if (slot.userFile !== "") setSource(slot.userFile, { bar: slot.bar }); }
    Connections {
      target: slot
      function onUserFileChanged() { if (slot.userFile !== "") loader.loadUser(); else if (slot.file === "") loader.source = ""; }
    }
    // setSource hands the widget its bar before its bindings first run
    Component.onCompleted: if (slot.userFile !== "") loadUser(); else if (slot.file !== "") {
      const props = { bar: slot.bar };
      if (slot.file === "Workspaces.qml") props.screen = slot.screen;
      setSource(Qt.resolvedUrl("widgets/" + slot.file), props);
    }
  }

  // a boxed slot says where it is on its screen, the moment it moves (a scroll of its
  // section, the row shifting, the slot itself), so its widget follows it there; scrolled
  // partly out of view, or not shown, it says it is nowhere and the widget hides
  property string boxedAt: ""
  // this slot's own key: the bar makes a new slot when a widget moves to another section, and
  // the old one's goodbye must not erase the new one's place
  readonly property string boxKey: (slot.screen ? slot.screen.name : "") + "#" + slot.boxSerial
  property int boxSerial: 0               // taken once, when the slot is made
  Component.onCompleted: boxSerial = slot.bar.nextBoxSerial()
  // its widget's own size, as its host measured it (size.json): the slot is that wide, at most `boxed`
  property int boxW: 0
  readonly property int boxedW: boxed > 0 ? Math.max(16, Math.min(boxed, boxW > 0 ? boxW : boxed)) : 0
  readonly property var boxViewport: {
    for (let p = slot.parent; p; p = p.parent) if (p.contentWidth !== undefined && p.clip) return p;
    return null;
  }
  function boxRect() {
    if (!(slot.boxed > 0 && slot.visible && slot.screen && !slot.beingDragged)) return null;
    const vp = slot.boxViewport;
    if (vp) {
      const a = slot.mapToItem(vp, 0, 0);
      if (a.x < -0.5 || a.y < -0.5 || a.x + slot.width > vp.width + 0.5 || a.y + slot.height > vp.height + 0.5) return null;
    }
    const p = slot.mapToItem(null, 0, 0), win = slot.QsWindow.window;
    // (a part of a free bar is a window somewhere on the screen, at a size of its own)
    if (win && win.offX !== undefined) {
      const far = slot.mapToItem(null, slot.width, slot.height);
      p.x = win.offX + (p.x + far.x - slot.width) / 2;
      p.y = win.offY + (p.y + far.y - slot.height) / 2;
    }
    const key = slot.screen.name;
    const ink = slot.tone.a > 0 ? String(slot.tone) : "";
    return slot.bar.vertical
      ? { screen: key, x: Math.round(p.x), y: Math.round(p.y + 4), w: Math.round(slot.width), h: slot.boxedW, ink: ink, vertical: true }
      : { screen: key, x: Math.round(p.x + 4), y: Math.round(p.y), w: slot.boxedW, h: Math.round(slot.height), ink: ink };
  }
  function reportBox() {
    // being dragged by its own surface: that surface stays where it is until the drop (hiding
    // it would end the drag under the pointer)
    // not before it has its key (a report made sooner would leave a place behind under key 0)
    if (slot.boxed <= 0 || slot.boxSerial === 0) return;
    // dragged: it stays where it was, and says it is still there
    if (slot.boxDragging) { slot.bar.touchBox(slot.modelData, slot.boxKey); return; }
    const key = slot.boxKey;
    const r = slot.boxRect();
    const s = r ? JSON.stringify(r) : "";
    // unchanged: it says it is still there; were its place dropped meanwhile, it is said again
    if (s === slot.boxedAt && (!r || slot.bar.touchBox(slot.modelData, key))) return;
    slot.boxedAt = s;
    slot.bar.reportBox(slot.modelData, key, r);
  }
  onXChanged: reportBox()
  onYChanged: reportBox()
  onWidthChanged: reportBox()
  onVisibleChanged: reportBox()
  Connections {
    target: slot.boxed > 0 ? slot.boxViewport : null
    function onContentXChanged() { slot.reportBox(); }
    function onContentYChanged() { slot.reportBox(); }
    function onWidthChanged() { slot.reportBox(); }
    function onXChanged() { slot.reportBox(); }
  }
  Connections {
    target: slot.boxed > 0 ? slot.parent : null
    function onXChanged() { slot.reportBox(); }
    function onYChanged() { slot.reportBox(); }
  }
  // and now and then, for what moves it without a signal here (the bar's own window)
  Timer { interval: 500; repeat: true; triggeredOnStart: true; running: slot.boxed > 0; onTriggered: slot.reportBox() }
  FileView {
    path: slot.boxed > 0 ? (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
                           + "/aequalyn/" + slot.modelData + "/size.json" : ""
    watchChanges: true
    printErrors: false
    onFileChanged: { reload(); slot.boxStarting = false; }
    onLoaded: { try { const d = JSON.parse(text()); slot.boxW = Math.round(Number(slot.bar.vertical ? d.h : d.w)) || 0; } catch (e) {} }
  }
  // turned on while the shell runs, its walled process takes a few seconds to start: until it
  // has drawn its widget (it writes size.json then) the slot shows the plugin's own icon
  property bool boxStarting: false
  onPluginOnChanged: {
    slot.boxStarting = slot.boxed > 0 && slot.pluginOn;
    if (slot.boxStarting) boxStartTimeout.restart();
  }
  Timer { id: boxStartTimeout; interval: 15000; onTriggered: slot.boxStarting = false }
  Text {
    visible: slot.boxStarting && slot.boxed > 0
    anchors.centerIn: parent
    text: { const p = UserPlugins.byId(slot.modelData); return p && p.info && p.info.icon ? p.info.icon : "\u{F0431}"; }
    color: slot.bar.textColor
    opacity: 0.5
    font.family: slot.bar.iconFont
    font.pixelSize: 16
  }

  // a boxed widget is dragged on its own surface: its host writes where the pointer is
  // (drag.json, in the plugin's folder) and the bar moves it as it moves any widget. Only
  // its own place can be changed this way.
  property bool boxDragging: false
  function endBoxDrag() {
    boxDragTimeout.stop();
    slot.boxDragging = false;
    // the drop may destroy this slot (its section's list changed): the slot that holds the
    // widget now reports itself
    slot.band.finishDrag();
  }
  // a drag whose end never came (its plugin restarted mid-drag): it ends where it is
  Timer { id: boxDragTimeout; interval: 2000; onTriggered: if (slot.boxDragging) slot.endBoxDrag() }
  FileView {
    path: slot.boxed > 0 ? (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
                           + "/aequalyn/" + slot.modelData + "/drag.json" : ""
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      let d = null;
      try { d = JSON.parse(text()); } catch (e) { return; }
      if (!d || !slot.screen || d.screen !== slot.screen.name) return;
      const x = Number(d.x), y = Number(d.y);
      if (!isFinite(x) || !isFinite(y)) return;
      // along the bar only: off the bar is how a widget is taken off it, never by a wobble
      const win = slot.QsWindow.window;
      const along = slot.mapFromItem(null, x - (win && win.offX || 0), y - (win && win.offY || 0));
      if (slot.bar.vertical) along.x = slot.width / 2; else along.y = slot.height / 2;
      if (d.phase === "move") {
        if (!slot.boxDragging) {
          slot.boxDragging = true;
          slot.band.startDrag(slot, slot.region, slot.index, slot.modelData);
        }
        slot.band.trackDrag(slot, along);
        boxDragTimeout.restart();
      } else if (slot.boxDragging) {
        slot.band.trackDrag(slot, along);
        slot.endBoxDrag();
      }
    }
  }

  readonly property bool dragActive: drag.active
  // going away mid-drag (its region's widget list changed): let go of the drag
  Component.onDestruction: {
    if (band.dragSlot === slot) band.dragSlot = null;
    if (slot.boxedAt !== "") slot.bar.reportBox(slot.modelData, slot.boxKey, null);
  }
  DragHandler {
    id: drag
    target: null
    onActiveChanged: active ? slot.band.startDrag(slot, slot.region, slot.index, slot.modelData) : slot.band.finishDrag()
    onCentroidChanged: if (active) slot.band.trackDrag(slot, centroid.position)
  }
}
