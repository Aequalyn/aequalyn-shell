import QtQuick
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/plugins/compositor"
import "root:/i18n"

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

  // labwc workspaces are global: one workspace covers all outputs, so every
  // bar shows the same pill set and the same active workspace. `output` is
  // "all" for every labwc workspace, so no per-monitor filtering is needed.
  readonly property var visibleWorkspaces: {
    const all = Array.from(LabwcService.workspaces || []);
    const mine = all.filter(w => !w.output || w.output === "all")
                    .sort((a, b) => Number(a.idx) - Number(b.idx));
    const count = Math.max(1, Math.min(10, Number(AequalynSettings.workspaceCount) || 5));
    const showEmpty = AequalynSettings.workspaceShowEmpty !== false;
    const focusedId = LabwcService.focusedWorkspace ? Number(LabwcService.focusedWorkspace.id) : 0;
    const result = [];
    for (let i = 0; i < mine.length; i++) {
      const w = mine[i];
      const occupied = !!w.active_window_id || !!w.is_urgent
        || (LabwcService.windows || []).some(win => win.workspace_id === w.id);
      const pos = Number(w.idx) || (i + 1);
      if ((pos <= count && showEmpty) || occupied || w.id === focusedId) {
        result.push({ id: Number(w.id), slot: pos, output: w.output, urgent: !!w.is_urgent,
                      focused: !!w.is_active || w.id === focusedId,
                      activate: () => LabwcService.activateWorkspace(w.id) });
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
          text: Tr.maybe(labelFor(Number(modelData.slot)))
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
