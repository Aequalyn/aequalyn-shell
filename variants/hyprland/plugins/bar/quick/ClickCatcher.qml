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
import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: catcher
    property bool active: false
    property var keysOn: null
    property string spare: ""
    property int spareSize: 0
    signal dismissed()
    // the layers now shown, for an owner whose grab has to let them in
    readonly property alias windows: layers.instances

    Variants {
        id: layers
        model: catcher.active ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            screen: win.modelData
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            // no "aequalyn-" / "quickshell-": Hyprland's rules for those would blur all under it
            WlrLayershell.namespace: "panel-click-catcher"
            WlrLayershell.keyboardFocus: catcher.keysOn !== null && catcher.keysOn === win.modelData
                                         ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            mask: Region { item: area }
            Item {
                id: area
                anchors.fill: parent
                anchors.topMargin: catcher.spare === "top" ? catcher.spareSize : 0
                anchors.bottomMargin: catcher.spare === "bottom" ? catcher.spareSize : 0
                anchors.leftMargin: catcher.spare === "left" ? catcher.spareSize : 0
                anchors.rightMargin: catcher.spare === "right" ? catcher.spareSize : 0
                focus: true
                Keys.onEscapePressed: catcher.dismissed()
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onPressed: catcher.dismissed()
                }
            }
        }
    }
}
