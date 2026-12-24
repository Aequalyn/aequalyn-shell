// Everything around an open bar panel: a clear layer over each screen, under the panel (a
// popup is always above its bar's layer), so the panel gets the pointer only while it is over
// it, and a click anywhere else is told to its owner, which closes it.
//
// A popup's own grab is not used for that: while one holds, Hyprland sends the panel every
// move and click made outside it too, and its buttons lit up and worked from there.
//
//   ClickCatcher {
//       active: panelIsOpen
//       keysOn: theScreenItIsOn      // Esc closes it there (null: the keyboard is left alone)
//       spare: "top"; spareSize: 32  // the bar itself stays free: a click on another widget
//                                    // opens that one's panel at once
//       onDismissed: ...
//   }
//
// The layers themselves are ClickLayers.qml's, shared, and come right after the panel: it is
// never kept waiting for them.
import QtQuick
import Quickshell

Scope {
    id: catcher
    property bool active: false
    property var keysOn: null
    property string spare: ""
    property int spareSize: 0
    signal dismissed()
    // the layers on the screen now, for an owner whose grab has to let them in
    readonly property var windows: ClickLayers.owner === catcher
                                   ? Array.from(ClickLayers.windows).filter(w => w && w.backingWindowVisible) : []

    onActiveChanged: if (!catcher.active) ClickLayers.release(catcher)
    Timer {
        running: catcher.active
        interval: 50
        onTriggered: ClickLayers.claim(catcher)
    }
    Component.onDestruction: ClickLayers.release(catcher)
}
