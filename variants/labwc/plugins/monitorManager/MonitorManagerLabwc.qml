// labwc monitor manager: one arrange panel. Drag outputs on the map, then Apply
// writes their logical positions via wlr-randr.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/monitorManager"

Scope {
    id: root
    property bool panelVisible: false
    property var edits: ({})

    IpcHandler {
        target: "monitors"
        function toggle(): void { root.panelVisible = !root.panelVisible; if (root.panelVisible) root.reload() }
        function open(): void { root.panelVisible = true; root.reload() }
        function close(): void { root.panelVisible = false }
        function refresh(): void { root.reload() }
        function list(): string { return JSON.stringify(MonitorServiceLabwc.monitors || []) }
        function apply(): void { root.apply() }
        function position(name: string, x: int, y: int): string {
            root.setEdit(name, Number(x), Number(y)); return "ok"
        }
    }
    function reload() { MonitorServiceLabwc.refresh(); root.edits = ({}) }
    function value(m, key, fallback) {
        const e = root.edits[m.name] || {};
        return e[key] !== undefined ? e[key] : fallback;
    }
    function setEdit(name, x, y) {
        const n = Object.assign({}, root.edits);
        n[name] = { x: x, y: y };
        root.edits = n;
    }
    function apply() {
        const out = [];
        for (const m of (MonitorServiceLabwc.monitors || [])) {
            out.push({ name: m.name,
                       x: Number(root.value(m, "x", m.x)) || 0,
                       y: Number(root.value(m, "y", m.y)) || 0,
                       scale: Number(root.value(m, "scale", m.scale)) || 1,
                       transform: Number(root.value(m, "transform", m.transform)) || 0 });
        }
        MonitorServiceLabwc.apply(out);
        root.panelVisible = false;
    }

    PanelWindow {
        id: win
        visible: root.panelVisible
        color: "#1e1e24"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "aequalyn_monitors"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        Item {
            anchors.fill: parent
            Keys.onEscapePressed: root.panelVisible = false
            Rectangle {
                anchors.centerIn: parent
                width: Math.min(760, parent.width - 60)
                height: Math.min(540, parent.height - 60)
                radius: 12; color: "#25252c"
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 20; spacing: 10
                    Text { text: "Arrange screens"; color: "#eaeaf0"; font.pixelSize: 20; font.bold: true }
                    Text {
                        text: "Drag a screen where you want it, then Apply. Positions are applied via wlr-randr."
                        color: "#9a9aa5"; font.pixelSize: 11; wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                    MonitorMap {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        monitors: MonitorServiceLabwc.monitors || []
                        edits: root.edits
                        onMoved: function (name, x, y) { root.setEdit(name, x, y) }
                    }
                    // Manual positions: drag is unreliable on some compositors,
                    // so every output can also be placed numerically.
                    Repeater {
                        model: MonitorServiceLabwc.monitors || []
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 8
                            Text { text: modelData.name; color: "#eaeaf0"; Layout.preferredWidth: 120 }
                            Text { text: "X"; color: "#9a9aa5" }
                            TextField {
                                text: String(root.value(modelData, "x", modelData.x))
                                onEditingFinished: {
                                    const n = Number(text);
                                    if (!isNaN(n)) root.setEdit(modelData.name, n, Number(root.value(modelData, "y", modelData.y)) || 0);
                                }
                                Layout.preferredWidth: 80
                            }
                            Text { text: "Y"; color: "#9a9aa5" }
                            TextField {
                                text: String(root.value(modelData, "y", modelData.y))
                                onEditingFinished: {
                                    const n = Number(text);
                                    if (!isNaN(n)) root.setEdit(modelData.name, Number(root.value(modelData, "x", modelData.x)) || 0, n);
                                }
                                Layout.preferredWidth: 80
                            }
                        }
                    }
                    RowLayout {
                        spacing: 10
                        Button { text: "Refresh"; onClicked: root.reload() }
                        Button { text: "Cancel"; onClicked: root.panelVisible = false }
                        Button { text: "Apply"; onClicked: root.apply() }
                    }
                }
            }
        }
    }
}
