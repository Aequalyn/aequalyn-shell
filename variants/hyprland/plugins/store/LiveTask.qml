// The live install panel: what each install or removal prints, as it prints it, at the bottom
// of the screen, whether the Store is open or not. Every command runs in a pseudo-terminal
// (util-linux `script`), so it behaves as in a terminal: progress bars, questions, sudo's
// password. What you type in the field goes to the tab in front.
//
// Several can be asked for at once, each in its own tab. Those that share a package manager
// (pacman and the AUR, Flatpak, Snap) take turns: one waits, named so, until the one before
// it is through, as two pacman runs would fight over its lock. The panel can be made small
// (its tabs only, out of the way) or large (more of the log), and back again. When a run
// fails, it can be tried again, opened in a real terminal or its log copied.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/settings"
import "LiveText.js" as LiveText
import "root:/i18n"

PanelWindow {
    id: task
    property var theme: null
    property var tasks: []           // every run in a tab, oldest first
    property int current: 0          // the tab in front
    property bool wanted: false      // the panel is on screen
    property string size: "normal"   // small | normal | large
    property int _serial: 0
    // anything still to do: running, or waiting its turn
    readonly property bool running: task.tasks.some(t => t.phase !== "done")
    readonly property var front: task.tasks[Math.min(task.current, task.tasks.length - 1)] || null

    readonly property color c_bg: theme ? theme.bgSurface : "#141f22"
    readonly property color c_base: theme ? theme.bgBase : "#0e1718"
    readonly property color c_text: theme ? theme.textPrimary : "#e0e1e5"
    readonly property color c_muted: theme ? theme.textMuted : "#6c7274"
    readonly property color c_accent: theme ? theme.accentPrimary : "#4fc1b0"
    readonly property color c_red: theme ? theme.accentRed : "#ef6b73"
    readonly property color c_green: theme ? theme.accentGreen : "#99c14f"
    readonly property color c_orange: theme ? theme.accentOrange : "#e0a050"
    readonly property string iconFont: AequalynSettings.monoFont
    function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    // which package manager a command uses: runs of the same one take turns
    function laneOf(cmd) {
        const c = String(cmd)
        if (/\b(pacman|yay|paru|makepkg|exec-root|aequalyn-ai-tool|install-market)\b/.test(c)) return "pacman"
        if (/\bflatpak\b/.test(c)) return "flatpak"
        if (/\bsnap\b/.test(c)) return "snap"
        return ""
    }
    function stateColor(t) {
        return !t ? task.c_muted : t.phase === "waiting" ? task.c_orange : t.phase === "running" ? task.c_accent
             : t.code === 0 ? task.c_green : task.c_red
    }
    function stateText(t) {
        return !t ? "" : t.phase === "waiting" ? Tr.t("Waiting for %1 to be free", [t.lane]) : t.phase === "running" ? "Running…"
             : t.code === 0 ? Tr.t("Done") : Tr.t("Failed (%1)", [t.code])
    }

    // run a shell command in a new tab; `done(code, lines)` is called when it ends. The same
    // command already running or waiting is brought to the front instead of asked twice.
    function run(label, cmd, done) {
        const same = task.tasks.findIndex(t => t.command === cmd && t.phase !== "done")
        if (same >= 0) { task.show(same); return false }
        const t = taskRun.createObject(holder, {
            serial: ++task._serial, title: label || cmd, command: cmd,
            lane: task.laneOf(cmd), done: done || null })
        task.tasks = task.tasks.concat([t])
        task.show(task.tasks.length - 1)
        task.pump()
        return true
    }
    function show(i) {
        task.current = i
        task.wanted = true
        if (task.size === "small") task.size = "normal"
    }
    // start every run whose package manager is free
    function pump() {
        const busy = {}
        task.tasks.forEach(t => { if (t.phase === "running" && t.lane !== "") busy[t.lane] = true })
        task.tasks.forEach(t => {
            if (t.phase !== "waiting" || (t.lane !== "" && busy[t.lane])) return
            if (t.lane !== "") busy[t.lane] = true
            t.start()
        })
    }
    function closeTab(t) {
        if (!t || t.phase === "running") return
        const i = task.tasks.indexOf(t)
        if (i < 0) return
        const rest = task.tasks.slice()
        rest.splice(i, 1)
        task.tasks = rest
        if (task.current >= i && task.current > 0) task.current--
        t.destroy()
        if (rest.length === 0) task.wanted = false
        task.pump()
    }
    function inTerminal(t) {
        if (!t) return
        Quickshell.execDetached(["sh", "-c",
            'cmd="$1; echo; read -rp \\"Done. Press Enter to close \\" _"; '
            + 'if command -v xdg-terminal-exec >/dev/null 2>&1; then exec xdg-terminal-exec sh -c "$cmd"; '
            + 'elif command -v kitty >/dev/null 2>&1; then exec kitty sh -c "$cmd"; '
            + 'elif command -v foot >/dev/null 2>&1; then exec foot sh -c "$cmd"; fi', "sh", t.command])
    }
    function copyLog(t) {
        if (!t) return
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\n" "$1" | wl-copy', "sh",
            "$ " + t.command + "\n" + t.lines.join("\n")])
    }

    // one run: its own pseudo-terminal, its own log
    Component {
        id: taskRun
        Item {
            id: tr
            property int serial: 0
            property string title: ""
            property string command: ""
            property string lane: ""
            property var done: null
            property string phase: "waiting"     // waiting | running | done
            property int code: -1
            property var lines: []
            property bool secret: false
            property var _text: LiveText.create()

            function start() {
                tr.phase = "running"
                proc.command = ["script", "-qefc", tr.command, "/dev/null"]
                proc.running = true
            }
            function send(text) { if (proc.running) proc.write(text + "\n") }
            function stop() {
                if (proc.running) proc.signal(15)
                else if (tr.phase === "waiting") { tr.phase = "done"; tr.code = 130; tr.lines = ["Taken back before it started."] }
            }
            function again() {
                if (tr.phase !== "done") return
                tr._text = LiveText.create()
                tr.lines = []
                tr.code = -1
                tr.phase = "waiting"
                task.pump()
            }

            Process {
                id: proc
                stdinEnabled: true
                environment: ({ TERM: "xterm-256color", COLUMNS: "110", LINES: "40", PAGER: "cat", SYSTEMD_PAGER: "" })
                stdout: SplitParser {
                    splitMarker: ""   // every chunk as it comes: progress bars redraw within a line
                    onRead: data => {
                        tr._text = LiveText.feed(tr._text, data)
                        tr.lines = LiveText.all(tr._text)
                        tr.secret = LiveText.asksSecret(tr._text)
                    }
                }
                onExited: code => {
                    tr.code = code
                    tr.secret = false
                    tr.lines = LiveText.all(tr._text)
                    tr.phase = "done"
                    if (tr.done) tr.done(code, tr.lines)
                    task.pump()
                    if (code === 0) closeLater.restart()
                }
            }
            // a success stays long enough to read its last lines, then its tab goes
            Timer {
                id: closeLater
                interval: 8000
                onTriggered: if (tr.phase === "done" && tr.code === 0 && !(task.front === tr && hover.hovered)) task.closeTab(tr)
            }
        }
    }

    visible: wanted && tasks.length > 0
    color: "transparent"
    anchors.bottom: true
    margins.bottom: 24
    readonly property real screenW: screen ? screen.width : 1280
    readonly property real screenH: screen ? screen.height : 800
    implicitWidth: task.size === "small" ? Math.min(560, screenW - 48)
                 : Math.min(task.size === "large" ? 1280 : 880, screenW - 48)
    implicitHeight: task.size === "small" ? 48 : task.size === "large" ? Math.min(760, screenH - 96) : 330
    exclusiveZone: 0
    WlrLayershell.namespace: "aequalyn-live-task"
    WlrLayershell.layer: WlrLayer.Overlay
    // it takes the keyboard only when it is clicked, so it never steals typing
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    // a small square button with a glyph
    component Knob: Rectangle {
        id: knob
        property string glyph: ""
        property string tip: ""
        signal clicked()
        width: 26; height: 26; radius: 7
        color: knobArea.containsMouse ? task.tint(task.c_accent, 0.18) : "transparent"
        Accessible.role: Accessible.Button
        Accessible.name: knob.tip
        Text { anchors.centerIn: parent; text: Tr.maybe(knob.glyph); color: task.c_text; font.family: task.iconFont; font.pixelSize: 15 }
        MouseArea { id: knobArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: knob.clicked() }
    }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: task.c_bg
        border.width: 1
        border.color: task.front && task.front.code > 0 ? task.c_red : task.tint(task.c_text, 0.12)
        HoverHandler { id: hover }
        Item { id: holder; visible: false }   // the runs live here

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: task.size === "small" ? 8 : 14
            spacing: 8

            // the tabs, and the panel's own size
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Flickable {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    contentWidth: tabRow.implicitWidth
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Row {
                        id: tabRow
                        spacing: 4
                        Repeater {
                            model: task.tasks
                            delegate: Rectangle {
                                id: tab
                                required property var modelData
                                required property int index
                                readonly property bool on: index === task.current
                                height: 30
                                width: Math.min(260, tabLabel.implicitWidth + (tabClose.visible ? 50 : 30))
                                radius: 8
                                color: on ? task.c_base : tabArea.containsMouse ? task.tint(task.c_text, 0.06) : "transparent"
                                border.width: on ? 1 : 0
                                border.color: task.tint(task.c_accent, 0.6)
                                Accessible.role: Accessible.PageTab
                                Accessible.name: tab.modelData.title
                                MouseArea {
                                    id: tabArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: task.show(tab.index)
                                }
                                Rectangle {  // waiting, running, done or failed
                                    id: tabDot
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 8; height: 8; radius: 4
                                    color: task.stateColor(tab.modelData)
                                    SequentialAnimation on opacity {
                                        running: tab.modelData.phase === "running"; loops: Animation.Infinite
                                        onRunningChanged: if (!running) tabDot.opacity = 1
                                        NumberAnimation { to: 0.3; duration: 600 } NumberAnimation { to: 1; duration: 600 }
                                    }
                                }
                                Text {
                                    id: tabLabel
                                    anchors.left: tabDot.right
                                    anchors.leftMargin: 8
                                    anchors.right: tabClose.visible ? tabClose.left : parent.right
                                    anchors.rightMargin: tabClose.visible ? 2 : 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Tr.maybe(tab.modelData.title)
                                    color: tab.on ? task.c_text : task.c_muted
                                    font.pixelSize: 12
                                    font.weight: tab.on ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                                }
                                Text {
                                    id: tabClose
                                    visible: tab.modelData.phase !== "running"
                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Tr.maybe("✕")
                                    color: closeArea.containsMouse ? task.c_red : task.c_muted
                                    font.pixelSize: 11
                                    MouseArea {
                                        id: closeArea
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        // a waiting one is taken back; a finished one goes
                                        onClicked: tab.modelData.phase === "waiting" ? tab.modelData.stop() : task.closeTab(tab.modelData)
                                    }
                                }
                            }
                        }
                    }
                }
                Text {
                    visible: task.size !== "small"
                    text: Tr.maybe(task.stateText(task.front))
                    color: task.stateColor(task.front)
                    font.pixelSize: 12
                }
                Knob {
                    glyph: task.size === "small" ? "\u{F0143}" : "\u{F05B0}"
                    tip: task.size === "small" ? "Show the log" : "Make it small"
                    onClicked: task.size = task.size === "small" ? "normal" : "small"
                }
                Knob {
                    visible: task.size !== "small"
                    glyph: task.size === "large" ? "\u{F05B2}" : "\u{F05AF}"
                    tip: task.size === "large" ? "Make it smaller" : "Make it larger"
                    onClicked: task.size = task.size === "large" ? "normal" : "large"
                }
            }

            Rectangle {
                visible: task.size !== "small"
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 8
                color: task.c_base
                clip: true
                ListView {
                    id: log
                    anchors.fill: parent
                    anchors.margins: 8
                    model: task.front ? task.front.lines : []
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Text {
                        required property string modelData
                        width: log.width
                        text: Tr.maybe(modelData === "" ? " " : modelData)
                        color: /error|failed|fatal|not found|denied/i.test(modelData) ? task.c_red : task.c_text
                        font.family: "monospace"
                        font.pixelSize: 11
                        wrapMode: Text.WrapAnywhere
                        textFormat: Text.PlainText
                    }
                    onCountChanged: positionViewAtEnd()
                    onModelChanged: positionViewAtEnd()
                }
                Text {
                    anchors.centerIn: parent
                    visible: !!task.front && task.front.phase === "waiting"
                    text: Tr.t("Starts when the %1 run before it is through", [task.front ? task.front.lane : ""])
                    color: task.c_muted
                    font.pixelSize: 12
                }
            }

            RowLayout {
                visible: task.size !== "small"
                Layout.fillWidth: true
                spacing: 8
                Rectangle {  // what the command asks: an answer, a choice, a password
                    readonly property bool live: !!task.front && task.front.phase === "running"
                    Layout.fillWidth: true
                    height: 32
                    radius: 8
                    color: task.c_base
                    border.width: 1
                    border.color: field.activeFocus ? task.c_accent : task.tint(task.c_text, 0.12)
                    opacity: live ? 1 : 0.5
                    TextInput {
                        id: field
                        anchors.fill: parent
                        anchors.leftMargin: 10; anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        enabled: parent.live
                        color: task.c_text
                        font.pixelSize: 12
                        clip: true
                        echoMode: task.front && task.front.secret ? TextInput.Password : TextInput.Normal
                        onAccepted: { if (task.front) task.front.send(text); text = "" }
                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: !field.text && !field.activeFocus
                            text: Tr.maybe(task.front && task.front.secret ? "Type the password and press Enter" : "Answer here and press Enter (y, n, a number…)")
                            color: task.c_muted; font.pixelSize: 12
                            elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                        }
                    }
                }
                Repeater {
                    model: !task.front ? []
                         : task.front.phase !== "done" ? [["Stop", "stop"]]
                         : task.front.code > 0 ? [["Try again", "again"], ["Open in a terminal", "term"], ["Copy the log", "copy"], ["Close", "close"]]
                         : [["Copy the log", "copy"], ["Close", "close"]]
                    delegate: Rectangle {
                        required property var modelData
                        height: 32
                        width: label.implicitWidth + 22
                        radius: 8
                        color: area.containsMouse ? task.tint(task.c_accent, 0.18) : task.c_base
                        border.width: 1
                        border.color: task.tint(task.c_text, 0.12)
                        Text { id: label; anchors.centerIn: parent; text: Tr.maybe(modelData[0]); color: task.c_text; font.pixelSize: 12 }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const a = modelData[1], t = task.front
                                if (a === "stop") t.stop()
                                else if (a === "again") t.again()
                                else if (a === "term") task.inTerminal(t)
                                else if (a === "copy") task.copyLog(t)
                                else task.closeTab(t)
                            }
                        }
                    }
                }
            }
        }
    }
}
