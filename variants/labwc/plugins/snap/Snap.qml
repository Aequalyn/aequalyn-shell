// Snap layouts for niri.
//
// niri has no arbitrary window geometry: windows live in columns, so snapping
// means setting the focused column's width and arranging it. Every action below
// is a plain `niri msg action ...`, started detached so the shell never waits on
// the compositor. This file replaces plugins/snap/Snap.qml in the niri build.
//
// IPC (same target/functions as the Hyprland plugin, plus niri-native ones):
//   qs ipc call snap show | hide | toggle
//   qs ipc call snap preset 33%|50%|67%|100%
//   qs ipc call snap maximize | restore | center | float | expel | consume
//   qs ipc call snap status
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/settings"
import "root:/plugins/compositor"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    readonly property string font: AequalynSettings.monoFont

    property bool open: false
    property string lastWidth: ""
    property int chosenWidth: 1

    readonly property var widths: ["33%", "50%", "67%", "100%"]
    readonly property var widthLabels: ["Third", "Half", "Two thirds", "Full"]

    readonly property var actions: [
        { key: "maximize", label: "Maximize" },
        { key: "center", label: "Center" },
        { key: "float", label: "Float" },
        { key: "expel", label: "Expel" },
        { key: "consume", label: "Consume" }
    ]

    // The screen holding the focused labwc workspace; fall back to the first one.
    readonly property var targetScreen: {
        const list = Quickshell.screens || []
        const name = LabwcService.focusedMonitor
        for (let i = 0; i < list.length; i++)
            if (list[i].name === name) return list[i]
        return list.length ? list[0] : null
    }

    function run(name, args) {
        Quickshell.execDetached(["niri", "msg", "action", name].concat(args || []))
    }

    // Accept the width itself ("50%") or a friendly name ("half", "2/3", ...).
    function preset(value) {
        const s = String(value || "").trim().toLowerCase()
        const aliases = {
            "third": "33%", "33": "33%", "1/3": "33%",
            "half": "50%", "50": "50%", "1/2": "50%",
            "two-thirds": "67%", "twothirds": "67%", "67": "67%", "2/3": "67%",
            "full": "100%", "100": "100%", "1": "100%"
        }
        const width = aliases[s] || s
        const i = root.widths.indexOf(width)
        if (i < 0) return false
        root.chosenWidth = i
        root.lastWidth = width
        root.run("set-column-width", [width])
        return true
    }

    // niri's maximize-column is a toggle: it restores the previous width too.
    function maximize() { root.run("maximize-column", []); return true }
    function restore() { root.run("maximize-column", []); return true }
    function center() { root.run("center-column", []); return true }
    function centerWindow() { root.run("center-window", []); return true }
    function floatWindow() { root.run("toggle-window-floating", []); return true }
    function expel() { root.run("expel-window-from-column", []); return true }
    function consume() { root.run("consume-window-into-column", []); return true }

    function apply(key) {
        if (key === "maximize") return root.maximize()
        if (key === "restore") return root.restore()
        if (key === "center") return root.center()
        if (key === "float") return root.floatWindow()
        if (key === "expel") return root.expel()
        if (key === "consume") return root.consume()
        return root.preset(key)
    }

    function show() { root.open = true }
    function hide() { root.open = false }
    function toggle() { root.open = !root.open }

    readonly property color c_bg: theme ? theme.bgBase : "#17171b"
    readonly property color c_surface: theme ? theme.bgSurface : "#24242b"
    readonly property color c_border: theme ? theme.bgBorder : "#3a3a44"
    readonly property color c_text: theme ? theme.textPrimary : "#f2f2f5"
    readonly property color c_muted: theme ? theme.textSecondary : "#b8b8c0"
    readonly property color c_accent: theme ? theme.accentPrimary : "#7aa2f7"

    IpcHandler {
        target: "snap"
        function show(): void { root.show() }
        function hide(): void { root.hide() }
        function toggle(): void { root.toggle() }
        function preset(width: string): string {
            return root.preset(width) ? "ok" : "unknown width; use 33%, 50%, 67% or 100%"
        }
        function maximize(): string { root.maximize(); return "ok" }
        function restore(): string { root.restore(); return "ok" }
        function center(): string { root.center(); return "ok" }
        function float(): string { root.floatWindow(); return "ok" }
        function expel(): string { root.expel(); return "ok" }
        function consume(): string { root.consume(); return "ok" }
        function status(): string {
            return JSON.stringify({ compositor: "niri", open: root.open,
                                    width: root.lastWidth,
                                    monitor: LabwcService.focusedMonitor || "" })
        }
    }

    Timer { id: focusSoon; interval: 0; onTriggered: card.forceActiveFocus() }
    onOpenChanged: if (root.open) focusSoon.restart()

    PanelWindow {
        id: win
        visible: root.open && root.targetScreen !== null
        screen: root.targetScreen
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open && !AequalynSettings.askingRoot ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "aequalyn_snap_niri"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea {
            anchors.fill: parent
            z: -1
            onClicked: root.hide()
        }

        Rectangle {
            id: card
            width: Math.min(480, win.width - 40)
            height: 216
            anchors.centerIn: parent
            radius: 14
            color: root.c_bg
            border.width: 1
            border.color: root.c_border
            focus: true

            Keys.onEscapePressed: root.hide()
            Keys.onDigit1Pressed: { root.preset(root.widths[0]); focusSoon.restart() }
            Keys.onDigit2Pressed: { root.preset(root.widths[1]); focusSoon.restart() }
            Keys.onDigit3Pressed: { root.preset(root.widths[2]); focusSoon.restart() }
            Keys.onDigit4Pressed: { root.preset(root.widths[3]); focusSoon.restart() }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_M) { root.maximize(); root.hide(); event.accepted = true }
                else if (event.key === Qt.Key_C) { root.center(); root.hide(); event.accepted = true }
                else if (event.key === Qt.Key_F) { root.floatWindow(); root.hide(); event.accepted = true }
            }

            Column {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                Text {
                    text: Tr.maybe("Snap column (niri)")
                    color: root.c_accent
                    font.family: root.font
                    font.pixelSize: 12
                    font.bold: true
                }

                Row {
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: root.widths
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: (parent.width - 3 * 8) / 4
                            height: 48
                            radius: 8
                            color: root.chosenWidth === index ? root.c_accent : root.c_surface
                            border.width: 1
                            border.color: root.c_border

                            Text {
                                anchors.centerIn: parent
                                text: Tr.maybe(modelData + "\n" + root.widthLabels[index])
                                horizontalAlignment: Text.AlignHCenter
                                color: root.chosenWidth === index ? root.c_bg : root.c_text
                                font.family: root.font
                                font.pixelSize: 11
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.preset(modelData)
                                    card.forceActiveFocus()
                                    root.hide()
                                }
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: root.actions
                        delegate: Rectangle {
                            required property var modelData
                            width: (parent.width - (root.actions.length - 1) * 8) / root.actions.length
                            height: 34
                            radius: 7
                            color: ma.containsMouse ? root.c_surface : "transparent"
                            border.width: 1
                            border.color: root.c_border

                            Text {
                                anchors.centerIn: parent
                                text: Tr.maybe(modelData.label)
                                color: root.c_text
                                font.family: root.font
                                font.pixelSize: 10
                            }
                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    root.apply(modelData.key)
                                    card.forceActiveFocus()
                                    root.hide()
                                }
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    text: Tr.maybe("1–4 widths · M maximize · C center · F float · Esc close")
                    color: root.c_muted
                    font.family: root.font
                    font.pixelSize: 10
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
            }
        }
    }
}
