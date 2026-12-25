// The screenshot editor: the picture in the middle of the screen, the tools under it.
//   a letter   a tool          1 2 3    how thick       Ctrl + Z / Ctrl + Shift + Z
//   Enter      save and copy   Ctrl + C copy            Ctrl + S save          Esc  leave it
// What is drawn lies in the picture's own pixels (js/Edit.js) and is saved at its full size.
// It is one window over the screen, the same in every session.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "."
import "js/Edit.js" as Edit
import "root:/i18n"
import "root:/settings"
import "root:/style"
import "root:/style/backdrop"

PanelWindow {
    id: ed
    required property var theme
    required property var store
    required property string path
    // how: "copy", "save", "both", or "" when left as it was; edited: the new picture's file
    signal left(string how, string edited)

    property var steps: Edit.start()
    readonly property var now: ed.steps.now
    readonly property bool changed: Edit.changed(ed.steps)
    property string tool: Edit.tool(String(ed.store.get("tool"))).key
    property string lastTool: ed.tool === "crop" || ed.tool === "move" ? "arrow" : ed.tool
    property string ink: String(ed.store.get("color"))
    property int size: Math.max(0, Math.min(2, Number(ed.store.get("size")) || 0))
    property var draft: null                 // what is being drawn now
    property var cropping: null              // the part being chosen, two points
    property int picked: -1                  // the mark the Move tool holds
    property var writing: null               // the text being written: { at, i } (i: -1 for a new one)
    property bool sure: false                // Esc was pressed once with something drawn
    property bool busy: false
    property string trouble: ""

    readonly property real dpr: ed.screen ? ed.screen.devicePixelRatio : 1
    readonly property real unit: Math.max(1, ed.dpr)
    readonly property var whole: ({ x: 0, y: 0, w: picture.implicitWidth, h: picture.implicitHeight })
    readonly property var view: ed.tool === "crop" ? ed.whole : ed.now.crop || ed.whole
    readonly property bool ready: picture.status === Image.Ready
    readonly property var colors: ["#ff3b30", "#ff9500", "#ffd60a", "#34c759", "#0a84ff", "#bf5af2", "#ffffff", "#101010"]

    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aequalyn_panel_screenshot"
    WlrLayershell.keyboardFocus: AequalynSettings.askingRoot ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }

    function commit(state) { ed.steps = Edit.step(ed.steps, state); ed.sure = false }
    function pick(key) {
        ed.endText()
        ed.picked = -1
        ed.draft = null
        ed.cropping = null
        ed.tool = key
        ed.sure = false
        if (key !== "crop" && key !== "move") { ed.lastTool = key; ed.store.set("tool", key) }
    }
    // a colour or a size is for what comes next, and for the mark or the text in hand
    function wear(key, value) {
        if (key === "color") ed.ink = value; else ed.size = value
        ed.store.set(key, value)
        if (ed.picked >= 0) ed.commit(Edit.swap(ed.now, ed.picked, Object.assign({}, ed.now.marks[ed.picked], { [key]: value })))
    }
    function back() { ed.endText(); ed.picked = -1; ed.steps = Edit.undo(ed.steps) }
    function forth() { ed.endText(); ed.picked = -1; ed.steps = Edit.redo(ed.steps) }
    function remove() { if (ed.picked < 0) return; const i = ed.picked; ed.picked = -1; ed.commit(Edit.drop(ed.now, i)) }

    function write(at, i) {
        ed.endText()
        const m = i >= 0 ? ed.now.marks[i] : null
        if (m) { ed.ink = m.color; ed.size = m.size }
        ed.writing = { at: m ? m.a : at, i: i }
        pen.text = m ? m.text : ""
        pen.cursorPosition = pen.text.length
        pen.forceActiveFocus()
    }
    function endText() {
        if (!ed.writing) return
        const w = ed.writing, mark = { kind: "text", color: ed.ink, size: ed.size, a: w.at, text: pen.text.replace(/\s+$/, "") }
        ed.writing = null
        keys.forceActiveFocus()
        const old = w.i >= 0 ? ed.now.marks[w.i] : null
        if (!Edit.meant(mark, ed.unit)) { if (old) ed.commit(Edit.drop(ed.now, w.i)); return }
        if (!old) ed.commit(Edit.add(ed.now, mark))
        else if (JSON.stringify(old) !== JSON.stringify(mark)) ed.commit(Edit.swap(ed.now, w.i, mark))
    }

    function leave() {
        if (ed.changed && !ed.sure) { ed.sure = true; return }
        ed.left("", "")
    }
    function finish(how) {
        if (ed.busy || !ed.ready) return
        ed.endText()
        ed.draft = null
        ed.picked = -1
        if (ed.tool === "crop") ed.pick(ed.lastTool)
        if (!ed.changed) { ed.left(how, ""); return }
        ed.busy = true
        const file = (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/aequalyn-screenshot-" + Date.now() + ".png"
        const taken = sheet.grabToImage(result => {
            ed.busy = false
            if (result.saveToFile(file)) ed.left(how, file)
            else ed.trouble = "The picture could not be written."
        }, Qt.size(ed.view.w, ed.view.h))
        if (!taken) { ed.busy = false; ed.trouble = "The picture could not be written." }
    }

    Backdrop { id: veil; open: true; theme: ed.theme; tintAlpha: 0.6 }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        opacity: veil.progress
        Component.onCompleted: forceActiveFocus()
        Keys.onPressed: event => {
            const ctrl = event.modifiers & Qt.ControlModifier, shift = event.modifiers & Qt.ShiftModifier
            event.accepted = true
            if (event.key === Qt.Key_Escape) {
                if (ed.draft || ed.cropping) { ed.draft = null; ed.cropping = null; hand.held = false }
                else if (hand.moving) { hand.moving = null; hand.held = false }
                else if (ed.picked >= 0) ed.picked = -1
                else ed.leave()
            }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) ed.finish("both")
            else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) ed.remove()
            else if (ctrl && event.key === Qt.Key_Z) shift ? ed.forth() : ed.back()
            else if (ctrl && event.key === Qt.Key_Y) ed.forth()
            else if (ctrl && event.key === Qt.Key_C) ed.finish("copy")
            else if (ctrl && event.key === Qt.Key_S) ed.finish("save")
            else if (!ctrl && event.key >= Qt.Key_1 && event.key <= Qt.Key_3) ed.wear("size", event.key - Qt.Key_1)
            else if (!ctrl && Edit.toolFor(event.text) !== "") ed.pick(Edit.toolFor(event.text))
            else event.accepted = false
        }

        // ---- the picture ----
        Item {
            id: room
            anchors { fill: parent; margins: 32; bottomMargin: 32 + 24 + strip.height * strip.scale }
        }
        Rectangle {                          // its edge
            x: stage.x - 1; y: stage.y - 1
            width: stage.width * stage.scale + 2; height: stage.height * stage.scale + 2
            color: "transparent"
            border.color: ed.theme ? ed.theme.bgBorder : "#333333"
            visible: ed.ready
        }
        Item {
            id: stage
            width: ed.view.w; height: ed.view.h
            transformOrigin: Item.TopLeft
            scale: ed.ready ? Edit.zoom(ed.view.w, ed.view.h, room.width, room.height, ed.dpr) : 1
            x: Math.round(room.x + (room.width - width * scale) / 2)
            y: Math.round(room.y + (room.height - height * scale) / 2)

            // what is saved, at its full size
            Item {
                id: sheet
                anchors.fill: parent
                clip: true
                Item {
                    id: paper
                    x: -ed.view.x; y: -ed.view.y
                    width: ed.whole.w; height: ed.whole.h
                    Image {
                        id: picture
                        source: "file://" + ed.path.split("/").map(encodeURIComponent).join("/")
                        cache: false
                        asynchronous: true
                        mipmap: true
                        onStatusChanged: if (status === Image.Error) ed.trouble = "The picture could not be read."
                    }
                    Repeater {
                        id: marks
                        model: ed.now.marks.length
                        delegate: Mark {
                            required property int index
                            mark: (hand.moving && ed.picked === index ? hand.moving : ed.now.marks[index]) || ({ kind: "", color: "#000000", size: 0 })
                            unit: ed.unit; font: AequalynSettings.uiFont; photo: picture
                            visible: !ed.writing || ed.writing.i !== index
                        }
                    }
                    Loader {
                        active: ed.draft !== null
                        z: ed.draft && ed.draft.kind === "blur" ? 0 : 1
                        sourceComponent: Mark { mark: ed.draft; unit: ed.unit; font: AequalynSettings.uiFont; photo: picture }
                    }
                }
            }

            // on it, never saved: the part being cropped, the mark in hand, the text being written
            Item {
                id: over
                x: -ed.view.x; y: -ed.view.y
                width: ed.whole.w; height: ed.whole.h
                readonly property real hair: 1 / stage.scale
                readonly property var part: ed.tool !== "crop" ? null
                    : ed.cropping ? Edit.rect(ed.cropping.a, ed.cropping.b) : ed.now.crop
                component Shade: Rectangle { visible: over.part !== null; color: "#a0000000" }
                Shade { width: over.width; height: over.part ? over.part.y : 0 }
                Shade { y: over.part ? over.part.y + over.part.h : 0; width: over.width; height: Math.max(0, over.height - y) }
                Shade { y: over.part ? over.part.y : 0; width: over.part ? over.part.x : 0; height: over.part ? over.part.h : 0 }
                Shade { x: over.part ? over.part.x + over.part.w : 0; y: over.part ? over.part.y : 0; width: Math.max(0, over.width - x); height: over.part ? over.part.h : 0 }
                Rectangle {
                    visible: over.part !== null
                    x: over.part ? over.part.x : 0; y: over.part ? over.part.y : 0
                    width: over.part ? over.part.w : 0; height: over.part ? over.part.h : 0
                    color: "transparent"
                    border.color: ed.theme ? ed.theme.accentPrimary : "#ffffff"
                    border.width: 2 * over.hair
                }
                Rectangle {
                    readonly property var mark: ed.picked >= 0 ? ed.now.marks[ed.picked] || null : null
                    readonly property var area: mark ? Edit.bounds(hand.moving || mark, ed.unit, hand.sizeOf(ed.picked)) : null
                    visible: area !== null
                    x: area ? area.x - 4 * over.hair : 0; y: area ? area.y - 4 * over.hair : 0
                    width: area ? area.w + 8 * over.hair : 0; height: area ? area.h + 8 * over.hair : 0
                    color: "transparent"
                    radius: 4 * over.hair
                    border.color: ed.theme ? ed.theme.accentPrimary : "#ffffff"
                    border.width: 1.5 * over.hair
                }

                MouseArea {
                    id: hand
                    anchors.fill: parent
                    enabled: ed.ready && !ed.busy
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: ed.tool === "text" ? Qt.IBeamCursor : ed.tool !== "move" ? Qt.CrossCursor
                               : held ? Qt.ClosedHandCursor : under >= 0 ? Qt.OpenHandCursor : Qt.ArrowCursor
                    property bool held: false
                    property var from: null
                    property var moving: null      // the mark in hand, where it is now
                    readonly property int under: ed.tool === "move" && containsMouse && !held
                        ? Edit.hit(ed.now.marks, { x: mouseX, y: mouseY }, ed.unit, hand.sizes()) : -1
                    function sizeOf(i) { const m = marks.itemAt(i); return m ? { w: m.textSize.width, h: m.textSize.height } : undefined }
                    function sizes() { const o = {}; for (let i = 0; i < marks.count; i++) o[i] = hand.sizeOf(i); return o }
                    function look(m) { return Object.assign({ color: ed.ink, size: ed.size }, m) }

                    onPressed: mouse => hand.down({ x: mouse.x, y: mouse.y })
                    onPositionChanged: mouse => { if (hand.held) hand.along({ x: mouse.x, y: mouse.y }, (mouse.modifiers & Qt.ShiftModifier) !== 0) }
                    onReleased: hand.up()
                    onCanceled: { held = false; moving = null; ed.draft = null; ed.cropping = null }

                    function down(p) {
                        const wrote = ed.writing !== null
                        ed.endText()
                        keys.forceActiveFocus()
                        ed.sure = false
                        held = true
                        from = p
                        if (ed.tool === "crop") ed.cropping = { a: p, b: p }
                        else if (ed.tool === "move") ed.picked = Edit.hit(ed.now.marks, p, ed.unit, hand.sizes())
                        else if (ed.tool === "number") {
                            ed.commit(Edit.add(ed.now, look({ kind: "number", a: p, n: Edit.nextNumber(ed.now) })))
                            held = false
                        } else if (ed.tool === "text") {
                            held = false
                            const i = Edit.hit(ed.now.marks, p, ed.unit, hand.sizes())
                            if (i >= 0 && ed.now.marks[i].kind === "text") ed.write(p, i)
                            else if (!wrote) ed.write({ x: p.x, y: p.y - Edit.letter(ed.size, ed.unit) * 0.6 }, -1)
                        } else if (ed.tool === "pen" || ed.tool === "marker") ed.draft = look({ kind: ed.tool, points: [p] })
                        else ed.draft = look({ kind: ed.tool, a: p, b: p })
                    }
                    function along(at, straight) {
                        const p = { x: Math.max(ed.view.x, Math.min(ed.view.x + ed.view.w, at.x)),
                                    y: Math.max(ed.view.y, Math.min(ed.view.y + ed.view.h, at.y)) }
                        if (ed.cropping) ed.cropping = { a: from, b: p }
                        else if (ed.draft && ed.draft.points) {
                            const last = ed.draft.points[ed.draft.points.length - 1]
                            if (Edit.far(last, p) >= 2 * over.hair) ed.draft = Object.assign({}, ed.draft, { points: ed.draft.points.concat([p]) })
                        } else if (ed.draft)
                            ed.draft = Object.assign({}, ed.draft, { b: straight ? Edit.straight(ed.draft.kind, from, p) : p })
                        else if (ed.tool === "move" && ed.picked >= 0) {
                            moving = Edit.moved(ed.now.marks[ed.picked], at.x - from.x, at.y - from.y)
                        }
                    }
                    function up() {
                        if (!held) return
                        held = false
                        if (ed.cropping) {
                            const c = Edit.crop(ed.cropping.a, ed.cropping.b, ed.whole.w, ed.whole.h)
                            const far = Edit.far(ed.cropping.a, ed.cropping.b) >= 8
                            ed.cropping = null
                            if (far) { ed.commit({ marks: ed.now.marks, crop: c }); ed.pick(ed.lastTool) }
                        } else if (ed.draft) {
                            const m = ed.draft
                            ed.draft = null
                            if (Edit.meant(m, ed.unit)) ed.commit(Edit.add(ed.now, m))
                        } else if (moving) {
                            const m = moving, i = ed.picked
                            moving = null
                            ed.commit(Edit.swap(ed.now, i, m))
                        }
                    }
                }

                TextEdit {
                    id: pen
                    visible: ed.writing !== null
                    x: ed.writing ? ed.writing.at.x : 0; y: ed.writing ? ed.writing.at.y : 0
                    width: Math.max(implicitWidth, font.pixelSize * 0.6)
                    color: ed.ink
                    textFormat: TextEdit.PlainText
                    font.family: AequalynSettings.uiFont
                    font.pixelSize: Edit.letter(ed.size, ed.unit)
                    font.bold: true
                    selectByMouse: true
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape || ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier))) {
                            ed.endText()
                            event.accepted = true
                        }
                    }
                    Rectangle {
                        anchors { fill: parent; margins: -4 * over.hair }
                        z: -1
                        radius: 4 * over.hair
                        color: "#30808080"
                        border.color: ed.theme ? ed.theme.accentPrimary : "#ffffff"
                        border.width: over.hair
                    }
                }
            }
        }

        // ---- the tools ----
        PanelBody {
            anchors { fill: strip; topMargin: -glow; bottomMargin: -glow; leftMargin: -glow - reach; rightMargin: -glow - reach }
            transformOrigin: Item.Bottom
            scale: strip.scale
            look: AequalynSettings.panelStyle("keybinds")
            theme: ed.theme
        }
        Item {
            id: strip
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 32 }
            width: cols.width + 28
            height: cols.height + 20
            transformOrigin: Item.Bottom
            scale: Math.min(1, (keys.width - 80) / width)
            property string tip: ""
            readonly property string say: ed.trouble !== "" ? ed.trouble
                : ed.sure ? "Press Esc again to throw away what you drew."
                : strip.tip !== "" ? strip.tip : Edit.tool(ed.tool).hint

            Column {
                id: cols
                anchors.centerIn: parent
                spacing: 8
                Row {
                    id: line
                    spacing: 4
                    component Gap: Item {
                        width: 17; height: 38
                        Rectangle { anchors.centerIn: parent; width: 1; height: 22; color: ed.theme ? ed.theme.bgBorder : "#333333" }
                    }
                    Repeater {
                        model: Edit.tools
                        delegate: ToolButton {
                            required property var modelData
                            theme: ed.theme
                            icon: modelData.icon
                            name: modelData.label
                            on: ed.tool === modelData.key
                            onPressed: ed.pick(modelData.key)
                            onHoveredChanged: strip.tip = hovered ? Tr.t(modelData.label) + "  ·  " + modelData.keys : ""
                        }
                    }
                    Gap {}
                    Repeater {
                        model: ed.colors
                        delegate: Item {
                            id: spot
                            required property string modelData
                            readonly property bool on: ed.ink === spot.modelData
                            width: 26; height: 38
                            Accessible.role: Accessible.Button
                            Accessible.name: Tr.t("Color") + " " + spot.modelData
                            Rectangle {
                                anchors.centerIn: parent
                                width: 26; height: 26; radius: 13
                                color: "transparent"
                                border.width: spot.on ? 2 : 0
                                border.color: ed.theme ? ed.theme.accentPrimary : "#ffffff"
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 18; height: 18; radius: 9
                                color: spot.modelData
                                border.width: 1
                                border.color: "#60808080"
                            }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: ed.wear("color", spot.modelData) }
                        }
                    }
                    Gap {}
                    Repeater {
                        model: ["Thin", "Medium", "Thick"]
                        delegate: ToolButton {
                            id: weight
                            required property string modelData
                            required property int index
                            theme: ed.theme
                            name: modelData
                            on: ed.size === index
                            onPressed: ed.wear("size", index)
                            onHoveredChanged: strip.tip = hovered ? Tr.t(modelData) + "  ·  " + (index + 1) : ""
                            Rectangle { anchors.centerIn: parent; width: 5 + weight.index * 5; height: width; radius: width / 2; color: weight.ink }
                        }
                    }
                    Gap {}
                    ToolButton {
                        theme: ed.theme; icon: "\u{F054C}"; name: "Undo"; enabled: ed.steps.past.length > 0
                        onPressed: ed.back()
                        onHoveredChanged: strip.tip = hovered ? Tr.t("Undo") + "  ·  Ctrl + Z" : ""
                    }
                    ToolButton {
                        theme: ed.theme; icon: "\u{F044E}"; name: "Redo"; enabled: ed.steps.next.length > 0
                        onPressed: ed.forth()
                        onHoveredChanged: strip.tip = hovered ? Tr.t("Redo") + "  ·  Ctrl + Shift + Z" : ""
                    }
                }
                Item {
                    width: line.width
                    height: 38
                    Text {
                        anchors { left: parent.left; leftMargin: 8; right: ends.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
                        text: Tr.maybe(strip.say)
                        color: ed.trouble !== "" || ed.sure ? (ed.theme ? ed.theme.accentRed : "#ff6060") : (ed.theme ? ed.theme.textSecondary : "#c0c0c0")
                        font.family: AequalynSettings.uiFont
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                    Row {
                        id: ends
                        anchors.right: parent.right
                        spacing: 4
                        ToolButton {
                            theme: ed.theme; icon: "\u{F0156}"; label: "Close"
                            onPressed: ed.leave()
                            onHoveredChanged: strip.tip = hovered ? Tr.t("Keep the picture as it was taken") + "  ·  Esc" : ""
                        }
                        ToolButton {
                            theme: ed.theme; icon: "\u{F018F}"; label: "Copy"; enabled: ed.ready && !ed.busy
                            onPressed: ed.finish("copy")
                            onHoveredChanged: strip.tip = hovered ? Tr.t("Copy") + "  ·  Ctrl + C" : ""
                        }
                        ToolButton {
                            theme: ed.theme; icon: "\u{F0193}"; label: "Save"; enabled: ed.ready && !ed.busy
                            onPressed: ed.finish("save")
                            onHoveredChanged: strip.tip = hovered ? Tr.t("Save") + "  ·  Ctrl + S" : ""
                        }
                        ToolButton {
                            theme: ed.theme; icon: "\u{F012C}"; label: "Save and copy"; accent: true; enabled: ed.ready && !ed.busy
                            onPressed: ed.finish("both")
                            onHoveredChanged: strip.tip = hovered ? Tr.t("Save and copy") + "  ·  Enter" : ""
                        }
                    }
                }
            }
        }
    }
}
