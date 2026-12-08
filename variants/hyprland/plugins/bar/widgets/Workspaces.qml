import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "root:/settings"
import "root:/i18n"

Item {
  required property var bar
  // the colour the bar gives it (Bar page: the widgets' colours), transparent for its own
  property color ink: "transparent"
  property var screen
  implicitWidth: wsRow.implicitWidth
  implicitHeight: bar.vertical ? wsRow.implicitHeight : 24
  function labelFor(index) {
    const style = AequalynSettings.workspaceLabelStyle;
    if (style === "roman") {
      const ones = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"];
      return ones[index] || String(index);
    }
    if (style === "japanese") return ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"][index - 1] || String(index);
    if (style === "symbols") return ["●", "◆", "▲", "■", "★", "✦", "⬟", "⬢", "✿", "✚"][index - 1] || String(index);
    return String(index);
  }
  readonly property var visibleWorkspaces: {
    const m = Hyprland.workspaces;
    let list = [];
    try { list = Array.from(m.values || []); } catch (e) { console.log('ARRFROMERR', e); }
    const monName = (screen && screen.name) ? screen.name : ((bar && bar.screen && bar.screen.name) ? bar.screen.name : "");
    const out = [];
    const count = Math.max(1, Math.min(10, Number(AequalynSettings.workspaceCount) || 5));

    // `r~N` selects the Nth workspace on the current monitor, NOT the workspace
    // with global id/name N. Hyprland's ids are shared across monitors, so on a
    // multi-monitor setup the ids on one monitor have gaps (e.g. 1, 3, 4 on
    // eDP-1 while 2 lives on HDMI-A-4). Number pills by their position in this
    // monitor's id-sorted workspace list -- exactly what `r~N` addresses.
    const mine = list.filter(function(w) {
      if (!w || Number(w.id) < 1) return false; // skip named/special workspaces
      const wm = (typeof w.monitor === "string") ? w.monitor : (w.monitor && w.monitor.name ? w.monitor.name : "");
      return !monName || !wm || wm === monName;
    }).sort(function(a, b) { return Number(a.id) - Number(b.id); });

    function occupied(w) {
      return (w.toplevels && w.toplevels.values && w.toplevels.values.length > 0)
        || w.active || w.focused || w.urgent;
    }
    // Keep the configured slots, and only add positions above them while a
    // workspace there has windows. Empty positions between are never shown.
    let needed = count;
    for (let i = 0; i < mine.length; i++) {
      if (occupied(mine[i]) && i + 1 > needed) needed = i + 1;
    }
    // Build the numbered slots. Empty ones still get an activate that opens
    // the workspace on this monitor via `r~N`.
    const slots = new Array(needed);
    for (let i = 0; i < needed; i++) {
      const id = i + 1;
      slots[i] = { id: id, wsId: 0, active: false, focused: false, urgent: false, toplevels: { values: [] },
        activate: function() { Hyprland.dispatch('hl.dsp.focus({ workspace = "r~' + id + '" })'); } };
    }
    // Overlay real workspaces at their per-monitor position. Keep the slot's
    // own activate: a raw HyprlandWorkspace's activate() targets its global
    // name, which is the wrong workspace on a multi-monitor setup.
    for (let i = 0; i < mine.length && i < needed; i++) {
      const w = mine[i];
      const slot = slots[i];
      slots[i] = {
        id: slot.id,
        wsId: Number(w.id),
        active: !!w.active,
        focused: !!w.focused,
        urgent: !!w.urgent,
        toplevels: w.toplevels || { values: [] },
        activate: slot.activate
      };
    }
    for (let i = 0; i < slots.length; i++) {
      const w = slots[i];
      // "show empty" applies to the configured slots only; positions above
      // them exist just to keep an occupied workspace visible, and disappear
      // once it is empty again
      if (occupied(w) || (i < count && AequalynSettings.workspaceShowEmpty)) out.push(w);
    }
    return out;
  }
  // a row of pills, a column on a side bar (the focused one longer along the bar)
  Grid {
    id: wsRow
    anchors.fill: parent
    columns: bar.vertical ? 1 : 99
    columnSpacing: 4
    rowSpacing: 4
    Repeater {
      model: visibleWorkspaces
      Rectangle {
        id: wsPill
        required property var modelData
        required property int index
        property bool urgentBlink: false
        readonly property bool isCurrent: modelData.wsId && Hyprland.focusedWorkspace && Number(modelData.wsId) === Number(Hyprland.focusedWorkspace.id)
        width: !bar.vertical && (modelData.focused || modelData.active || isCurrent) ? 32 : 24
        height: bar.vertical && (modelData.focused || modelData.active || isCurrent) ? 32 : 24
        radius: 12
        color: (modelData.focused || modelData.active || isCurrent) ? bar.inked(ink, bar.theme.accentPrimary) :
               modelData.urgent && urgentBlink ? bar.theme.accentRed : bar.chipColor
        Behavior on color { ColorAnimation { duration: 150 } }
        SequentialAnimation {
          loops: Animation.Infinite
          running: wsPill.modelData.urgent && !(wsPill.modelData.focused || wsPill.modelData.active || wsPill.isCurrent)
          PropertyAction { target: wsPill; property: "urgentBlink"; value: true }
          PauseAnimation { duration: 500 }
          PropertyAction { target: wsPill; property: "urgentBlink"; value: false }
          PauseAnimation { duration: 500 }
          onStopped: wsPill.urgentBlink = false
        }
        Text {
          anchors.centerIn: parent
          text: Tr.maybe(labelFor(Number(modelData.id)))
          color: (wsPill.modelData.focused || wsPill.modelData.active || wsPill.isCurrent) ? bar.theme.bgBase : bar.theme.textPrimary
          font.pixelSize: 11
          font.family: bar.font
          font.bold: wsPill.modelData.focused || wsPill.modelData.active || wsPill.isCurrent
        }
        MouseArea {
          anchors.fill: parent
          onClicked: wsPill.modelData.activate()
        }
        Behavior on width { NumberAnimation { duration: 150 } }
      }
    }
  }
}
