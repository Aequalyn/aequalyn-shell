// Monitor/displays service, niri and labwc (the same file in both).
// The same API as Hyprland's MonitorService, so the monitor manager (Super + O) and the
// Screens page are the same on every compositor. The outputs are read, set and kept by
// the variant's helper:
//   niri:  aequalyn-niri-monitors (niri msg output; kept in ~/.config/niri/aequalyn/outputs.kdl)
//   labwc: aequalyn-labwc-monitors (wlr-randr; kept in ~/.config/aequalyn/labwc-outputs.json,
//          set again at every login)
// Neither compositor can mirror one screen onto another, so mirroring is not offered.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  property var  monitors:             []
  property bool loading:              false
  readonly property bool onNiri:      (Quickshell.env("NIRI_SOCKET") || "") !== ""
  readonly property string helper:    onNiri ? "aequalyn-niri-monitors" : "aequalyn-labwc-monitors"
  readonly property bool persistenceAvailable: true
  readonly property string configFormat: onNiri ? "kdl" : "json"
  readonly property bool canMirror:   false
  readonly property string persistHint: onNiri
      ? "Persistence disabled — ~/.config/niri/aequalyn.kdl must include aequalyn/outputs.kdl."
      : "Persistence disabled — the screens are set again at login by aequalyn-labwc-monitors restore."

  property var  _lastEdits:     []
  property bool _pendingVerify: false

  signal monitorsLoaded()
  signal applyDone(bool hasErrors, string errorText)

  function refresh() {
    refreshDebounce.restart();
  }

  function _doRefresh() {
    if (loading) return;
    loading = true;
    queryProc.running = true;
  }

  function apply(edits) {
    if (applyProc.running) return;
    _lastEdits = edits;
    applyProc.command = [root.helper, "live", JSON.stringify(edits)];
    applyProc.running = true;
  }

  function persistToFile(edits) {
    writeProc.command = [root.helper, "save", JSON.stringify(edits)];
    writeProc.running = true;
  }

  function verifyApply() {
    const mismatches = [];
    for (const edit of _lastEdits) {
      const live = monitors.find(m => m.name === edit.name);
      if (!live) {
        mismatches.push(`${edit.name}: not found after apply`);
        continue;
      }
      if (live.disabled !== edit.disabled)
        mismatches.push(`${edit.name}: enabled state did not apply`);
      if (!edit.disabled && live.selectedMode !== edit.selectedMode)
        mismatches.push(`${edit.name}: mode ${edit.selectedMode} → got ${live.selectedMode}`);
    }
    _pendingVerify = false;
    applyDone(mismatches.length > 0, mismatches.join("; "));
  }

  onMonitorsLoaded: {
    if (_pendingVerify) verifyApply();
  }

  // Debounce timer — absorbs hotplug bursts (DisplayPort negotiation)
  Timer {
    id: refreshDebounce
    interval: 250
    repeat: false
    onTriggered: root._doRefresh()
  }

  // Query live monitor state
  Process {
    id: queryProc
    command: [root.helper, "list"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const raw = JSON.parse(text);
          root.monitors = (Array.isArray(raw) ? raw : []).map(m => ({
            name:           String(m.name || ""),
            description:    String(m.description || m.name || ""),
            width:          Number(m.width) || 0,
            height:         Number(m.height) || 0,
            refreshRate:    Number(m.refreshRate) || 60,
            x:              Number(m.x) || 0,
            y:              Number(m.y) || 0,
            selectedMode:   String(m.selectedMode || ""),
            scale:          Number(m.scale) || 1,
            transform:      Number(m.transform) || 0,
            disabled:       m.disabled === true,
            mirrorOf:       "",
            availableModes: Array.isArray(m.availableModes) ? m.availableModes : [],
          }));
          root.loading = false;
          root.monitorsLoaded();
        } catch (e) {
          console.error("MonitorService: JSON parse failed:", e);
          root.loading = false;
        }
      }
    }
    stderr: StdioCollector {
      onStreamFinished: {
        if (text.trim() !== "") console.warn("MonitorService queryProc:", text.trim());
      }
    }
  }

  // Apply monitor configuration: the helper prints "ok", or one line per problem
  Process {
    id: applyProc
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        const lines  = text.trim().split("\n");
        const errors = lines.filter(l => l.trim() !== "" && l.trim() !== "ok");

        if (errors.length > 0) {
          root.applyDone(true, errors.join("; "));
        } else {
          root._pendingVerify = true;
          root.loading = true;
          if (!queryProc.running) queryProc.running = true;
        }
      }
    }
    stderr: StdioCollector {
      onStreamFinished: {
        if (text.trim() !== "") {
          root.applyDone(true, text.trim());
        }
      }
    }
  }

  // Keep the layout — fire and forget; log errors
  Process {
    id: writeProc
    running: false
    stdout: StdioCollector {}
    stderr: StdioCollector {
      onStreamFinished: {
        if (text.trim() !== "")
          console.error("MonitorService: saving the screens failed:", text.trim());
      }
    }
  }

  // Hotplug: a screen comes or goes
  Connections {
    target: Quickshell
    function onScreensChanged() { root.refresh(); }
  }
}
