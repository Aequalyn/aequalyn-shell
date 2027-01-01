// Keep an eye (Super + Alt + W): pick a window, drag over the part that matters, and a small live
// view of it stays over everything: a download, a match, a render. Drag it where you want it,
// scroll on it to size it, click it to go to its window. labwc gives no picture of one window, so
// there you drag over a part of the screen, and the view shows what is there.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/plugins/kit"
import "root:/plugins/altscape/switcher"
import "root:/settings"
import "root:/style"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    readonly property bool byScreen: false   // the one line that is different on labwc
    property var pins: []                    // [{ id, top, r: { x, y, w, h } in shares of the window }]
    readonly property var windows: ToplevelManager.toplevels.values
    // a window that closed takes its view with it
    onWindowsChanged: if (!root.byScreen && root.pins.some(p => root.windows.indexOf(p.top) < 0)) root.pins = root.pins.filter(p => root.windows.indexOf(p.top) >= 0)
    property var picked: null                // the window whose part is being chosen
    property int count: 0
    function pin(top, r) {
        root.pins = root.pins.concat([{ id: "p" + (++root.count), top: top, r: r }]).slice(-4)
        panel.open = false
        root.drawing = false
    }
    property bool drawing: false             // the part of the screen is being chosen (labwc)
    function close(id) { root.pins = root.pins.filter(p => p.id !== id) }

    KitPanel {
        id: panel
        theme: root.theme
        name: "pinView"
        icon: "\u{F0208}"
        title: root.picked ? "Drag over the part to keep an eye on" : "Keep an eye on a window"
        input: false
        panelWidth: 860
        panelHeight: 600
        countText: ""
        emptyText: "No windows are open"
        items: root.picked ? [] : root.windows.map(w => ({ title: w.title || w.appId, top: w }))
        columns: 0
        hints: root.picked ? [["Enter", "the whole window"], ["Esc", "close"]] : [["↑ ↓", "move"], ["Enter", "choose"], ["Esc", "close"]]
        actions: root.pins.length ? [{ key: "none", label: "Take all views away" }] : []
        onAction: { root.pins = []; panel.open = false }
        onOpenChanged: root.picked = null
        onActivated: item => { if (root.picked) root.pin(root.picked, { x: 0, y: 0, w: 1, h: 1 }); else if (item) root.picked = item.top }
        onKeyPressed: event => { if (root.picked && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) { root.pin(root.picked, { x: 0, y: 0, w: 1, h: 1 }); event.accepted = true } }
        body: Component {
            Item {
                GridView {
                    id: grid
                    anchors.fill: parent
                    visible: !root.picked
                    clip: true
                    cellWidth: width / 3; cellHeight: 178
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.picked ? [] : root.windows
                    Text { anchors.centerIn: parent; visible: grid.count === 0 && !root.picked; text: Tr.t("No windows are open"); color: panel.c_muted; font.family: panel.font; font.pixelSize: 13 }
                    delegate: Item {
                        id: one
                        required property var modelData
                        required property int index
                        width: grid.cellWidth; height: grid.cellHeight
                        Rectangle {
                            anchors { fill: parent; margins: 5 }
                            radius: 12
                            color: one.index === panel.current || area.containsMouse ? panel.c_hover : panel.c_surface
                            border.width: one.index === panel.current ? 1 : 0; border.color: panel.c_accent
                            SmoothShot {
                                id: shot
                                readonly property real k: Math.min((parent.width - 16) / nativeW, 124 / nativeH)
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 8 + (124 - height) / 2
                                width: hasContent ? nativeW * k : parent.width - 16; height: hasContent ? nativeH * k : 124
                                captureSource: one.modelData
                            }
                            Text { visible: !shot.hasContent; anchors.centerIn: shot; text: "\u{F05AF}"; color: panel.c_muted; font.family: panel.mono; font.pixelSize: 30 }
                            Text { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 9 } horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText; text: one.modelData.title || one.modelData.appId; color: panel.c_text; font.family: panel.font; font.pixelSize: 12 }
                        }
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked = one.modelData }
                    }
                }
                Item {
                    id: stage
                    anchors.fill: parent
                    visible: !!root.picked
                    SmoothShot {
                        id: big
                        readonly property real k: Math.min(stage.width / nativeW, stage.height / nativeH)
                        anchors.centerIn: parent
                        width: hasContent ? nativeW * k : stage.width; height: hasContent ? nativeH * k : stage.height
                        captureSource: root.picked
                        live: stage.visible
                    }
                    Text { visible: stage.visible && !big.hasContent; anchors.centerIn: parent; width: parent.width * 0.7; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: Tr.t("This window can't be seen right now. Show it on its workspace first."); color: panel.c_muted; font.family: panel.font; font.pixelSize: 13 }
                    // what is left out is darker while you draw
                    component Shade: Rectangle { color: Qt.rgba(0, 0, 0, 0.55); visible: cut.width > 0 }
                    Shade { x: big.x; y: big.y; width: big.width; height: cut.y - big.y }
                    Shade { x: big.x; y: cut.y + cut.height; width: big.width; height: big.y + big.height - y }
                    Shade { x: big.x; y: cut.y; width: cut.x - big.x; height: cut.height }
                    Shade { x: cut.x + cut.width; y: cut.y; width: big.x + big.width - x; height: cut.height }
                    Rectangle { id: cut; color: "transparent"; border.width: 2; border.color: panel.c_accent; visible: width > 0 }
                    MouseArea {
                        anchors.fill: big
                        enabled: big.hasContent
                        cursorShape: Qt.CrossCursor
                        property point from
                        onPressed: m => { from = Qt.point(m.x, m.y); cut.width = 0; cut.height = 0 }
                        onPositionChanged: m => {
                            const x = Math.max(0, Math.min(width, m.x)), y = Math.max(0, Math.min(height, m.y))
                            cut.x = big.x + Math.min(from.x, x); cut.y = big.y + Math.min(from.y, y)
                            cut.width = Math.abs(x - from.x); cut.height = Math.abs(y - from.y)
                        }
                        onReleased: {
                            const r = { x: (cut.x - big.x) / width, y: (cut.y - big.y) / height, w: cut.width / width, h: cut.height / height }
                            const small = cut.width < 24 || cut.height < 16
                            cut.width = 0; cut.height = 0
                            if (!small) root.pin(root.picked, r)
                        }
                    }
                }
            }
        }
    }

    // ---- a part of the screen
    Variants {
        model: root.byScreen && root.drawing ? Quickshell.screens : []
        PanelWindow {
            id: draw
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "aequalyn_panel_draw"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: Qt.rgba(0, 0, 0, 0.35)
            Item { focus: true; Keys.onEscapePressed: root.drawing = false }
            Rectangle {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 70 }
                width: hint.implicitWidth + 40; height: 44; radius: 12
                color: root.theme ? root.theme.bgBase : "#111"
                Text { id: hint; anchors.centerIn: parent; text: Tr.t("Drag over the part to keep an eye on"); color: root.theme ? root.theme.textPrimary : "white"; font.family: AequalynSettings.uiFont; font.pixelSize: 14 }
            }
            Rectangle { id: box; color: Qt.rgba(1, 1, 1, 0.08); border.width: 2; border.color: root.theme ? root.theme.accentPrimary : "white"; visible: width > 0 }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.CrossCursor
                property point from
                onPressed: m => { if (m.button === Qt.RightButton) root.drawing = false; from = Qt.point(m.x, m.y); box.width = 0; box.height = 0 }
                onPositionChanged: m => { box.x = Math.min(from.x, m.x); box.y = Math.min(from.y, m.y); box.width = Math.abs(m.x - from.x); box.height = Math.abs(m.y - from.y) }
                onReleased: if (box.width > 24 && box.height > 16) root.pin(draw.modelData, { x: box.x / width, y: box.y / height, w: box.width / width, h: box.height / height })
            }
        }
    }

    Variants {
        model: root.pins
        PanelWindow {
            id: view
            required property var modelData
            readonly property var r: modelData.r
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "aequalyn_panel_view"
            readonly property int edge: 5 + body.glow
            readonly property real aspect: shot.hasContent ? (shot.nativeW * r.w) / Math.max(1, shot.nativeH * r.h) : 1.6
            property real wide: 320
            readonly property real picW: Math.max(90, Math.min(wide, (screen ? screen.height : 900) * 0.7 * aspect))
            readonly property real picH: picW / aspect
            implicitWidth: Math.round(picW) + 2 * edge
            implicitHeight: Math.round(picH) + 2 * edge
            // where it is: in the corner at first, one above the other
            property real px: -1
            property real py: -1
            readonly property real maxX: Math.max(0, (screen ? screen.width : 1600) - implicitWidth)
            readonly property real maxY: Math.max(0, (screen ? screen.height : 900) - implicitHeight)
            readonly property int place: root.pins.indexOf(modelData)
            anchors { top: true; left: true }
            margins { left: Math.round(px < 0 ? Math.min(maxX, 18) : Math.min(maxX, px)); top: Math.round(py < 0 ? Math.max(40, maxY - 18 - Math.max(0, place) * 70) : Math.min(maxY, py)) }
            PanelBody { id: body; anchors.fill: parent; endCap: 12; readable: false; look: Object.assign({}, AequalynSettings.panelStyle("quick"), { ends: "rounded", ornaments: "none" }); theme: root.theme }
            Item {
                x: view.edge; y: view.edge; width: view.picW; height: view.picH
                clip: true
                SmoothShot {
                    id: shot
                    width: view.picW / view.r.w; height: view.picH / view.r.h
                    x: -view.r.x * width; y: -view.r.y * height
                    captureSource: view.modelData.top
                    live: true
                }
                Text { visible: !shot.hasContent; anchors.centerIn: parent; text: "\u{F0208}"; color: root.theme ? root.theme.textMuted : "#999"; font.family: AequalynSettings.monoFont; font.pixelSize: 26 }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: pressed && moved ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                property point from
                property bool moved: false
                onPressed: m => { from = Qt.point(m.x, m.y); moved = false }
                onPositionChanged: m => {
                    if (!pressed || (!moved && Math.abs(m.x - from.x) + Math.abs(m.y - from.y) < 8)) return
                    moved = true
                    const x = view.margins.left + m.x - from.x, y = view.margins.top + m.y - from.y
                    view.px = Math.max(0, Math.min(view.maxX, x)); view.py = Math.max(0, Math.min(view.maxY, y))
                }
                onClicked: if (!moved && view.modelData.top.activate) view.modelData.top.activate()
                onWheel: w => view.wide = Math.max(120, Math.min(1200, view.picW * (w.angleDelta.y > 0 ? 1.1 : 0.9)))
            }
            Rectangle {
                visible: area.containsMouse || shut.containsMouse
                anchors { right: parent.right; top: parent.top; margins: view.edge + 4 }
                width: 24; height: 24; radius: 12
                color: root.theme ? root.theme.bgBase : "#111"
                Text { anchors.centerIn: parent; text: "\u{F0156}"; color: root.theme ? root.theme.textPrimary : "white"; font.family: AequalynSettings.monoFont; font.pixelSize: 14 }
                MouseArea { id: shut; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.close(view.modelData.id) }
            }
        }
    }
    function toggle() { if (root.byScreen) root.drawing = !root.drawing; else panel.toggle() }
    IpcHandler {
        target: "pinView"
        function toggle(): void { root.toggle() }
        function clear(): void { root.pins = [] }
        function list(): string { return JSON.stringify(root.pins.map(p => [p.top.title || p.top.name, p.r])) }
    }
    Component.onCompleted: KitHost.register("pinView", root)
    Component.onDestruction: KitHost.unregister("pinView", root)
}
