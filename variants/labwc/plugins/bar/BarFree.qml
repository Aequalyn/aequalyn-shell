// The bar when it is free (Control Center -> Bar -> Size and place): its three parts, each in a
// small window of its own, wherever you put it and as big as you made it, on every screen.
// Arranging shows them on a clear layer over the whole screen, to drag and to size: they are
// moved there and not in their own windows, whose pointer would move along with them.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/settings"
import "root:/i18n"
import "root:/plugins/atelier"
import "root:/style/backdrop"
import "root:/style/Wheel.js" as Wheel
import "root:/style/BarFree.js" as Free

Scope {
    id: free
    required property var bar
    readonly property var cfg: AequalynSettings.barFree
    readonly property bool arranging: AequalynSettings.barArranging && cfg.on
    onArrangingChanged: if (arranging) bar.closePanels()
    // a panel opened meanwhile (a key, the quick panel) ends it
    readonly property bool busy: bar.widgetPopup !== "" || bar.quickPanelVisible
    onBusyChanged: if (busy) AequalynSettings.barArranging = false

    Variants {
        model: free.cfg.on ? Quickshell.screens : []
        Scope {
            id: perScreen
            required property var modelData
            property real middle: 0      // how wide the middle part is
            // the longest a part may be: the screen, or for one at a side in the middle one's
            // row, up to that (as on a fixed bar)
            function limitFor(region) {
                const p = free.cfg.parts, w = modelData.width
                if (p[region].vertical) return modelData.height
                if (p.center.vertical) return w
                const side = region === "left" ? p.left.x <= 0.002 : region === "right" && p.right.x >= 0.998
                return side && middle > 1 && Math.abs(p[region].y - p.center.y) < 0.01 && Math.abs(p.center.x - 0.5) < 0.01
                    ? Math.max(120, (w - middle) / 2 - 8) : w
            }

            Variants {
                model: Free.PARTS
                PanelWindow {
                    id: win
                    required property string modelData
                    readonly property var place: free.cfg.parts[modelData]
                    // for the panels its widgets open (QuickPopup and the ones that take the
                    // keyboard): the side it is on, how far in it reaches, where it starts
                    readonly property bool far: place.vertical ? margins.left + width / 2 > screen.width / 2 : margins.top + height / 2 > screen.height / 2
                    readonly property string barSide: place.vertical ? (far ? "right" : "left") : (far ? "bottom" : "top")
                    readonly property int barReach: ({ top: margins.top + height, bottom: screen.height - margins.top, left: margins.left + width, right: screen.width - margins.left })[barSide]
                    readonly property int offX: margins.left
                    readonly property int offY: margins.top
                    screen: perScreen.modelData
                    visible: free.bar.barVisible && !free.arranging && !part.empty
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.layer: free.cfg.under ? WlrLayer.Bottom : WlrLayer.Top
                    anchors { top: true; left: true }
                    margins.left: Free.at(place.x, screen.width, implicitWidth)
                    margins.top: Free.at(place.y, screen.height, implicitHeight)
                    implicitWidth: Math.max(1, part.implicitWidth)
                    implicitHeight: Math.max(1, part.implicitHeight)

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.AllButtons
                        onPressed: free.bar.closePanels()
                        onWheel: wheel => { wheel.accepted = true; part.scrollBy(-Wheel.amount(wheel) / 2) }
                    }
                    BarPart {
                        id: part; region: win.modelData; bar: free.bar; screen: win.screen
                        limit: perScreen.limitFor(win.modelData)
                        far: win.far
                        onImplicitWidthChanged: if (win.modelData === "center") perScreen.middle = part.empty ? 0 : implicitWidth
                        Component.onCompleted: if (win.modelData === "center") perScreen.middle = part.empty ? 0 : implicitWidth
                    }
                    // a small grip at its start while the pointer is over it: click it to arrange
                    HoverHandler { id: over }
                    Item {
                        visible: !free.cfg.locked
                        opacity: grip.containsMouse ? 1 : over.hovered ? 0.55 : 0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                        width: win.place.vertical ? parent.width : Math.max(10, free.bar.sectionMargin * part.size)
                        height: win.place.vertical ? Math.max(10, free.bar.sectionMargin * part.size) : parent.height
                        Text {
                            anchors.centerIn: parent
                            text: "\u{F01DD}"
                            rotation: win.place.vertical ? 90 : 0
                            color: grip.containsMouse ? free.bar.theme.accentPrimary : free.bar.textColor
                            font.family: free.bar.iconFont
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: grip
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.SizeAllCursor
                            onClicked: AequalynSettings.barArranging = true
                        }
                    }
                }
            }

            // the room windows leave to the parts along an edge
            Variants {
                model: free.cfg.clear && !free.cfg.under ? ["top", "bottom", "left", "right"] : []
                PanelWindow {
                    id: room
                    required property string modelData
                    readonly property int need: Math.ceil(free.bar.bandThickness * Free.sizeAt(free.cfg, modelData))
                    screen: perScreen.modelData
                    visible: free.bar.barVisible && need > 0
                    color: "transparent"
                    mask: Region {}
                    WlrLayershell.layer: WlrLayer.Bottom
                    WlrLayershell.namespace: "aequalyn-bar-room"
                    anchors { top: modelData !== "bottom"; bottom: modelData !== "top"; left: modelData !== "right"; right: modelData !== "left" }
                    implicitHeight: 1
                    implicitWidth: 1
                    exclusiveZone: need
                    onExclusiveZoneChanged: AtelierHost.roomChanged()
                }
            }

            // behind the parts while arranging: the desktop as behind every panel
            // (Control Center -> Windows -> Behind panels); the parts' layer shows just after it, above it
            property bool started: false
            Component.onCompleted: started = true
            property bool above: false
            Timer { id: lift; interval: 50; onTriggered: perScreen.above = true }
            Connections {
                target: free
                function onArrangingChanged() {
                    perScreen.above = false
                    if (free.arranging && shade.backingWindowVisible) lift.restart()
                }
            }
            PanelWindow {
                id: shade
                screen: perScreen.modelData
                visible: veil.shown
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: veil.layerName("bar_arrange")
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                anchors { top: true; bottom: true; left: true; right: true }
                onBackingWindowVisibleChanged: if (backingWindowVisible && free.arranging) lift.restart()
                // opens once this screen is set up: arranging can be what turned the free bar on
                Backdrop { id: veil; screen: perScreen.modelData; open: free.arranging && perScreen.started; theme: free.bar.theme; tintAlpha: 0.35 }
            }

            LazyLoader {
                active: free.arranging && perScreen.above
                PanelWindow {
                    id: desk
                    screen: perScreen.modelData
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.layer: WlrLayer.Overlay
                    // not aequalyn-*: the compositor would blur it whole, whatever Behind panels says
                    WlrLayershell.namespace: "aequalyn_bar_arrange"
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
                    anchors { top: true; bottom: true; left: true; right: true }
                    property real guideX: -1
                    property real guideY: -1

                    Item {
                        id: board
                        anchors.fill: parent
                        focus: true
                        Component.onCompleted: forceActiveFocus()
                        Shortcut { sequences: ["Escape", "Return", "Enter"]; onActivated: AequalynSettings.barArranging = false }
                        Rectangle { visible: desk.guideX >= 0; x: Math.min(desk.guideX, board.width - 1); width: 1; height: parent.height; color: free.bar.theme.accentPrimary }
                        Rectangle { visible: desk.guideY >= 0; y: Math.min(desk.guideY, board.height - 1); height: 1; width: parent.width; color: free.bar.theme.accentPrimary }

                        Repeater {
                            id: tiles
                            model: Free.PARTS
                            Item {
                                id: tile
                                required property string modelData
                                readonly property var place: free.cfg.parts[modelData]
                                // while it is dragged or sized: here only, saved when let go
                                property var now: null
                                readonly property real size: now ? now.size : place.size
                                readonly property bool far: place.vertical ? x + width / 2 > board.width / 2 : y + height / 2 > board.height / 2
                                visible: !inside.empty
                                width: inside.implicitWidth
                                height: inside.implicitHeight
                                x: now ? now.x : Free.at(place.x, board.width, width)
                                y: now ? now.y : Free.at(place.y, board.height, height)
                                function drop() {
                                    if (!tile.now) return
                                    AequalynSettings.setBarPart(tile.modelData, { x: Free.share(tile.x, board.width, tile.width),
                                        y: Free.share(tile.y, board.height, tile.height), size: Math.round(tile.size) })
                                    tile.now = null
                                    desk.guideX = desk.guideY = -1
                                }
                                function resize(to) {
                                    const s = Math.max(Free.SIZE[0], Math.min(Free.SIZE[1], to))
                                    // it grows away from the edge it is nearer to
                                    const sx = Free.share(tile.x, board.width, tile.width), sy = Free.share(tile.y, board.height, tile.height)
                                    tile.now = { x: tile.x, y: tile.y, size: s }
                                    tile.now = { x: Free.at(sx, board.width, tile.width), y: Free.at(sy, board.height, tile.height), size: s }
                                }

                                // (the widgets take no part in it: their own dragging would take this one over)
                                BarPart { id: inside; enabled: false; region: tile.modelData; bar: free.bar; screen: desk.screen; size: tile.size / 100; limit: perScreen.limitFor(tile.modelData); far: tile.far }
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: -3
                                    radius: 10
                                    color: "transparent"
                                    border.width: 1
                                    border.color: free.bar.theme.accentPrimary
                                    opacity: move.containsMouse || move.pressed || corner.pressed ? 1 : 0.5
                                }
                                Rectangle {  // level or vertical
                                    z: 2
                                    y: said.y + (said.height - height) / 2
                                    x: said.x + said.width + 8
                                    width: 24; height: 24; radius: 12
                                    color: turn.containsMouse ? free.bar.theme.accentPrimary : free.bar.theme.bgSurface
                                    Text { anchors.centerIn: parent; text: "\u{F0467}"; font.family: free.bar.iconFont; font.pixelSize: 14; color: turn.containsMouse ? free.bar.theme.bgBase : free.bar.theme.textPrimary }
                                    Accessible.role: Accessible.Button; Accessible.name: Tr.t("Turn it")
                                    MouseArea { id: turn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: AequalynSettings.setBarPart(tile.modelData, { vertical: !tile.place.vertical }) }
                                }
                                Text {
                                    id: said
                                    readonly property bool below: tile.y < 34
                                    y: below ? (tile.height + 40 > board.height - tile.y ? 8 : tile.height + 9) : -height - 9
                                    x: tile.place.vertical && below && tile.height + 40 > board.height - tile.y ? (tile.far ? -width - 44 : tile.width + 10)
                                       : Math.max(-tile.x + 4, Math.min(0, board.width - tile.x - width - 40))
                                    text: Tr.t({ left: "Left", center: "Middle", right: "Right" }[tile.modelData]) + "  " + Math.round(tile.size) + "%"
                                    color: free.bar.theme.textPrimary
                                    font.family: free.bar.font
                                    font.pixelSize: 12
                                }
                                MouseArea {
                                    id: move
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.SizeAllCursor
                                    property point grab
                                    onPressed: m => { const p = mapToItem(board, m.x, m.y); grab = Qt.point(p.x - tile.x, p.y - tile.y) }
                                    onPositionChanged: m => {
                                        if (!pressed) return
                                        const p = mapToItem(board, m.x, m.y), others = []
                                        for (let i = 0; i < tiles.count; i++) { const o = tiles.itemAt(i); if (o && o !== tile && o.visible) others.push(o) }
                                        const inX = Math.max(0, Math.min(board.width - tile.width, p.x - move.grab.x)), inY = Math.max(0, Math.min(board.height - tile.height, p.y - move.grab.y))
                                        const x = Free.snap(inX, Free.linesFor(board.width, tile.width, others.map(o => ({ a: o.x, len: o.width }))), 10)
                                        const y = Free.snap(inY, Free.linesFor(board.height, tile.height, others.map(o => ({ a: o.y, len: o.height }))), 10)
                                        tile.now = { x: x.pos, y: y.pos, size: tile.size }
                                        desk.guideX = x.line; desk.guideY = y.line
                                    }
                                    onReleased: tile.drop()
                                    onCanceled: tile.drop()
                                    onWheel: w => { w.accepted = true; tile.resize(tile.size + (Wheel.amount(w) > 0 ? 5 : -5)); tile.drop() }
                                }
                                Rectangle {  // its corner towards the middle of the screen: bigger and smaller
                                    id: knob
                                    property bool atLeft: false
                                    property bool atTop: false
                                    Binding { target: knob; property: "atLeft"; value: tile.x + tile.width / 2 > board.width / 2 + 2; when: !corner.pressed; restoreMode: Binding.RestoreNone }
                                    Binding { target: knob; property: "atTop"; value: tile.y + tile.height / 2 > board.height / 2 + 2; when: !corner.pressed; restoreMode: Binding.RestoreNone }
                                    x: atLeft ? -width / 2 : parent.width - width / 2; y: atTop ? -height / 2 : parent.height - height / 2
                                    width: 14; height: 14; radius: 7
                                    color: free.bar.theme.accentPrimary
                                    MouseArea {
                                        id: corner
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        cursorShape: knob.atLeft === knob.atTop ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                                        property real start: 100
                                        property real reach: 1
                                        property point anchor
                                        function far(m) { const p = mapToItem(board, m.x, m.y); return Math.max(8, Math.hypot(p.x - anchor.x, p.y - anchor.y)) }
                                        onPressed: m => { start = tile.size; anchor = Qt.point(tile.x + (knob.atLeft ? tile.width : 0), tile.y + (knob.atTop ? tile.height : 0)); reach = far(m) }
                                        onPositionChanged: m => { if (pressed) tile.resize(Math.round(corner.start * far(m) / corner.reach / 2) * 2) }
                                        onReleased: tile.drop()
                                        onCanceled: tile.drop()
                                    }
                                }
                            }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(parent.width - 40, help.implicitWidth + 40); height: help.implicitHeight + 36
                            radius: 16
                            color: free.bar.theme.bgBase
                            border.width: 1
                            border.color: free.bar.theme.bgBorder
                            z: -1
                            Column {
                                id: help
                                anchors.centerIn: parent
                                spacing: 14
                                Text {
                                    text: Tr.t("Drag each part where you want it. Its corner or the wheel makes it bigger or smaller, the round arrow turns it.")
                                    width: Math.min(implicitWidth, 460)
                                    wrapMode: Text.WordWrap
                                    horizontalAlignment: Text.AlignHCenter
                                    color: free.bar.theme.textPrimary
                                    font.family: free.bar.font
                                    font.pixelSize: 14
                                }
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 10
                                    Repeater {
                                        model: [{ t: "Put them back", go: () => AequalynSettings.setBarFree({ parts: {} }) }, { t: "Done", main: true, go: () => AequalynSettings.barArranging = false }]
                                        Rectangle {
                                            required property var modelData
                                            width: word.implicitWidth + 32; height: 34; radius: 10
                                            color: modelData.main ? free.bar.theme.accentPrimary : press.containsMouse ? free.bar.theme.bgBorder : free.bar.theme.bgSurface
                                            Text {
                                                id: word
                                                anchors.centerIn: parent
                                                text: Tr.t(parent.modelData.t)
                                                color: parent.modelData.main ? free.bar.theme.bgBase : free.bar.theme.textPrimary
                                                font.family: free.bar.font
                                                font.pixelSize: 13
                                            }
                                            MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.go() }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
