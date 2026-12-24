// The clear layers of ClickCatcher.qml, one over each screen, shared by every panel that has
// one: only one panel is open at a time. They are made once and then only shown and hidden.
// Made anew for each opening, they held the panel itself back until they were set up.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland

Singleton {
    id: root
    // the ClickCatcher of the panel that is open, null for none
    property var owner: null
    readonly property alias windows: layers.instances
    property bool made: false
    function claim(c) { root.made = true; root.owner = c; }
    function release(c) { if (root.owner === c) root.owner = null; }

    Variants {
        id: layers
        model: root.made ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            readonly property var by: root.owner
            readonly property string spare: win.by ? win.by.spare : ""
            readonly property int spareSize: win.by ? win.by.spareSize : 0
            screen: win.modelData
            visible: win.by !== null
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            // Hyprland's rules go by this name: aequalyn_panel_ is shown at once, with no fade that
            // draws the whole screen again and again; aequalyn- and quickshell- would blur all under it
            WlrLayershell.namespace: "aequalyn_panel_catcher"
            WlrLayershell.keyboardFocus: win.by && win.by.keysOn !== null && win.by.keysOn === win.modelData
                                         ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            mask: Region { item: area }
            Item {
                id: area
                anchors.fill: parent
                anchors.topMargin: win.spare === "top" ? win.spareSize : 0
                anchors.bottomMargin: win.spare === "bottom" ? win.spareSize : 0
                anchors.leftMargin: win.spare === "left" ? win.spareSize : 0
                anchors.rightMargin: win.spare === "right" ? win.spareSize : 0
                focus: true
                Keys.onEscapePressed: if (win.by) win.by.dismissed()
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onPressed: if (win.by) win.by.dismissed()
                }
            }
        }
    }
}
