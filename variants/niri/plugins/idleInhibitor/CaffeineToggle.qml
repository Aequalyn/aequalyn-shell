// Idle inhibitor ("caffeine") host window.
// Holds the actual Wayland IdleInhibitor on an always-mapped, invisible 1x1
// layer surface (required for inhibition to remain active). There is no
// on-screen badge or button: caffeine shows only in the bar widget
// (plugins/bar/widgets/Caffeine.qml) and the quick-panel tile, and the
// empty input region means clicks pass straight through, e.g. to a
// fullscreen video under the corner this surface sits in.
// State/persistence/IPC live in CaffeineService.
import Quickshell
import Quickshell.Wayland
import QtQuick

Scope {
  PanelWindow {
    id: host
    // Always mapped — the Wayland idle inhibitor only holds while this
    // window stays mapped, so this must never be tied to active state.
    visible: true
    focusable: false
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-idle-inhibitor"

    exclusionMode: ExclusionMode.Ignore
    // No input region: nothing here can be clicked, or block a click.
    mask: Region {}

    anchors {
      bottom: true
      right: true
    }
    implicitWidth: 1
    implicitHeight: 1

    IdleInhibitor {
      enabled: CaffeineService.active
      window: host
    }
  }
}
