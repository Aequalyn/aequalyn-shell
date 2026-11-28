import QtQuick
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/plugins/compositor"

Item {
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

  // niri workspaces are named, persistent and belong to an output. `idx` is
  // that output's 1-based position, so pills map directly: no r~N workaround.
  readonly property var visibleWorkspaces: {
    const outName = (screen && screen.name) ? screen.name : ((bar && bar.screen && bar.screen.name) ? bar.screen.name : "");
    const all = Array.from(NiriService.workspaces || []);
    const mine = all.filter(w => !outName || w.output === outName)
                    .sort((a, b) => Number(a.idx) - Number(b.idx));
    const count = Math.max(1, Math.min(10, Number(AequalynSettings.workspaceCount) || 5));
    const showEmpty = AequalynSettings.workspaceShowEmpty !== false;
    const focusedId = NiriService.focusedWorkspace ? Number(NiriService.focusedWorkspace.id) : 0;
    const result = [];
    for (let i = 0; i < mine.length; i++) {
      const w = mine[i];
      const occupied = !!w.active_window_id || !!w.is_urgent
        || (NiriService.windows || []).some(win => win.workspace_id === w.id);
      const pos = Number(w.idx) || (i + 1);
      if ((pos <= count && showEmpty) || occupied || w.id === focusedId) {
        // niri keeps one active workspace per output, while is_focused is
        // global. Highlight the active one on every bar, not just the bar on
        // the monitor that currently has keyboard focus.
        result.push({ id: Number(w.id), slot: pos, output: w.output, urgent: !!w.is_urgent,
                      focused: !!w.is_active || w.id === focusedId,
                      activate: () => NiriService.activateWorkspace(w.id, w.output) });
      }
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
      model: visibleWorkspaces
      Rectangle {
        id: wsPill
        required property var modelData
        required property int index
        readonly property bool isCurrent: modelData.focused
        width: !bar.vertical && isCurrent ? 32 : 24
        height: bar.vertical && isCurrent ? 32 : 24
        radius: 12
        color: isCurrent ? bar.inked(ink, bar.theme.accentPrimary)
             : modelData.urgent ? bar.theme.accentRed : bar.chipColor
        Behavior on color { ColorAnimation { duration: 150 } }
        Text {
          anchors.centerIn: parent
          text: labelFor(Number(modelData.slot))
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
