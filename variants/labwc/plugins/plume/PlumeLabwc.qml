// Cursor settings for the labwc variant. labwc has no per-frame cursor position
// IPC and no hyprcursor, so trails/halos/shake cannot be reproduced; the standard
// XCursor theme and size are written to an included cursor.kdl instead.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/plume"

Scope {
    id: root
    property bool panelVisible: false
    property string theme: "Bibata-Modern-Ice"
    property int size: 24
    property string statusText: ""

    Process { id: cursorProc; command: []; running: false }

    // The bar's Plume button and quick panel look for this service. labwc has
    // no pointer effects, so the shim exposes the cursor settings themselves.
    readonly property var cfg: ({ enabled: true, trail: false, halo: false,
                                  colorMode: "theme", pointerTheme: theme })
    readonly property var store: ({ loaded: true })
    function setSetting(key, value) {
        if (key === "enabled") root.panelVisible = !!value
    }
    function find() { root.apply(root.theme, root.size) }
    function current() { return "" }
    function stepLook() { }
    function wearCursor(key) { root.apply(key, root.size) }
    function applyLook() { }
    Component.onCompleted: PlumeHost.svc = root
    Component.onDestruction: if (PlumeHost.svc === root) PlumeHost.svc = null

    IpcHandler {
        target: "plume"
        function status(): string {
            return JSON.stringify({ effects: false, trail: false, halo: false,
                reason: "labwc has no cursor-position IPC", theme: root.theme, size: root.size })
        }
        function toggle(): string { root.panelVisible = !root.panelVisible; return root.panelVisible ? "on" : "off" }
        function on(): string { root.panelVisible = true; return "on" }
        function off(): string { root.panelVisible = false; return "off" }
        function find(): string { return "labwc: no pointer IPC; move the mouse" }
        function apply(theme: string, size: int): string {
            root.theme = theme; root.size = size
            cursorProc.command = ["aequalyn-labwc-cursor", "apply", theme, String(size)]
            cursorProc.running = true
            return "ok"
        }
    }

    PanelWindow {
        id: win
        visible: root.panelVisible
        color: "#1e1e24"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "aequalyn_cursor"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        Item {
            anchors.fill: parent
            Keys.onEscapePressed: root.panelVisible = false
            Rectangle {
                anchors.centerIn: parent
                width: 400; height: 220; radius: 12; color: "#25252c"
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 20; spacing: 12
                    Text { text: "Cursor (labwc)"; color: "#eaeaf0"; font.pixelSize: 20; font.bold: true }
                    Text { text: "Trails and halos need a cursor-position protocol labwc does not expose."; color: "#9a9aa5"; font.pixelSize: 11; wrapMode: Text.Wrap }
                    RowLayout {
                        spacing: 8
                        Text { text: "Theme"; color: "#eaeaf0"; Layout.preferredWidth: 60 }
                        TextField { id: themeField; text: root.theme; Layout.fillWidth: true }
                    }
                    RowLayout {
                        spacing: 8
                        Text { text: "Size"; color: "#eaeaf0"; Layout.preferredWidth: 60 }
                        TextField { id: sizeField; text: String(root.size); Layout.preferredWidth: 80 }
                    }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        spacing: 10
                        Button { text: "Cancel"; onClicked: root.panelVisible = false }
                        Button {
                            text: "Apply"
                            onClicked: {
                                root.apply(themeField.text, parseInt(sizeField.text, 10) || 24)
                                root.panelVisible = false
                            }
                        }
                    }
                }
            }
        }
    }
}
