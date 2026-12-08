import QtQuick
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/plugins/compositor"
import "root:/i18n"

Item {
  id: page
  required property var bar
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

  readonly property string barOutput: (screen && screen.name) ? screen.name
      : ((bar && bar.screen && bar.screen.name) ? bar.screen.name : "")

  // niri's workspaces are dynamic, so the fixed slots are kept as workspaces named
  // 1..N (NiriService makes and trims them); this widget just asks for its output's.
  function maintain() {
    if (barOutput === "") return;
    const n = Math.max(1, Math.min(10, Number(AequalynSettings.workspaceCount) || 5));
    NiriService.ensureSlots(barOutput, n, false);
    NiriService.trimSlots(barOutput, n);
  }
  Component.onCompleted: waitForWorkspaces.start()
  Timer {
    id: waitForWorkspaces
    interval: 700
    repeat: true
    onTriggered: {
      if ((NiriService.workspaces || []).length === 0) return;
      stop();
      page.maintain();
    }
  }
  Connections {
    target: AequalynSettings
    function onWorkspaceCountChanged() { page.maintain() }
  }

  // One pill per slot: a workspace named N sits in slot N, an unnamed one in the
  // slot of its position, and a slot with no workspace yet is drawn empty (and
  // makes it when clicked), as Hyprland's reserved ones are.
  readonly property var visibleWorkspaces: {
    const outName = page.barOutput;
    const count = Math.max(1, Math.min(10, Number(AequalynSettings.workspaceCount) || 5));
    const showEmpty = AequalynSettings.workspaceShowEmpty !== false;
    const focusedId = NiriService.focusedWorkspace ? Number(NiriService.focusedWorkspace.id) : 0;
    const mine = Array.from(NiriService.workspaces || [])
      .filter(w => !outName || w.output === outName)
      .sort((a, b) => Number(a.idx) - Number(b.idx));

    function occupied(w) {
      return !!w && (!!w.active_window_id || !!w.is_urgent || w.is_active
        || (NiriService.windows || []).some(win => win.workspace_id === w.id));
    }

    const bySlot = ({});
    const loose = [];
    for (let i = 0; i < mine.length; i++) {
      const w = mine[i];
      const s = NiriService.slotNumber(w);
      if (s > 0) {
        if (bySlot[s]) loose.push(w); else bySlot[s] = w;
      }
    }
    for (let i = 0; i < mine.length; i++) {
      const w = mine[i];
      if (w.name) continue;
      const s = Number(w.idx);
      if (!bySlot[s]) bySlot[s] = w; else loose.push(w);
    }

    let top = count;
    for (let i = 0; i < mine.length; i++) top = Math.max(top, Number(mine[i].idx));
    for (const k in bySlot) top = Math.max(top, Number(k));

    const result = [];
    for (let s = 1; s <= top; s++) {
      const w = bySlot[s];
      const inUse = occupied(w);
      // as on Hyprland: the configured slots while "show empty" is on, the rest only in use
      if (!inUse && !(s <= count && showEmpty)) continue;
      result.push({
        id: w ? Number(w.id) : 0,
        slot: s,
        exists: !!w,
        output: w ? w.output : outName,
        urgent: w ? !!w.is_urgent : false,
        focused: w ? (!!w.is_active || Number(w.id) === focusedId) : false,
        activate: w ? () => NiriService.activateWorkspace(w.id, w.output)
                   : () => NiriService.ensureSlots(outName, s, true)
      });
    }
    for (let i = 0; i < loose.length; i++) {
      const w = loose[i];
      result.push({
        id: Number(w.id), slot: Number(w.idx), exists: true, output: w.output,
        urgent: !!w.is_urgent, focused: !!w.is_active || Number(w.id) === focusedId,
        activate: () => NiriService.activateWorkspace(w.id, w.output)
      });
    }
    return result;
  }

  Grid {
    id: wsRow
    anchors.fill: parent
    columns: bar.vertical ? 1 : 99
    columnSpacing: 4
    rowSpacing: 4
    Repeater {
      model: page.visibleWorkspaces
      Rectangle {
        id: wsPill
        required property var modelData
        required property int index
        readonly property bool isCurrent: modelData.focused
        width: !bar.vertical && isCurrent ? 32 : 24
        height: bar.vertical && isCurrent ? 32 : 24
        radius: 12
        color: isCurrent ? bar.inked(ink, bar.theme.accentPrimary)
             : modelData.urgent ? bar.theme.accentRed
             : modelData.exists ? bar.chipColor : "transparent"
        border.width: modelData.exists ? 0 : 1
        border.color: bar.theme.textMuted
        opacity: modelData.exists ? 1 : 0.55
        Behavior on color { ColorAnimation { duration: 150 } }
        Text {
          anchors.centerIn: parent
          text: Tr.maybe(page.labelFor(Number(modelData.slot)))
          color: isCurrent ? bar.theme.bgBase : bar.theme.textPrimary
          font.pixelSize: 11
          font.family: bar.font
          font.bold: isCurrent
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
