// The live install panel: what an install or a removal prints, as it prints it, at the bottom
// of the screen, whether the Store is open or not. The command runs in a pseudo-terminal
// (util-linux `script`), so it behaves as in a terminal: progress bars, questions, sudo's
// password. What you type in the field goes to it. When it fails, it can be tried again,
// opened in a real terminal or its log copied.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "LiveText.js" as LiveText

PanelWindow {
    id: task
    property var theme: null
    property string title: ""
    property string command: ""
    property bool running: proc.running
    property int code: -1            // what the command ended with; -1 while it runs or before it ran
    property var lines: []
    property bool secret: false      // the command waits for a password: what you type is hidden
    property bool wanted: false      // the panel is on screen
    property var _state: LiveText.create()
    property var _done: null         // what to do when it ends: function (code)
    signal finished(int code)

    readonly property color c_bg: theme ? theme.bgSurface : "#141f22"
    readonly property color c_base: theme ? theme.bgBase : "#0e1718"
    readonly property color c_text: theme ? theme.textPrimary : "#e0e1e5"
    readonly property color c_muted: theme ? theme.textMuted : "#6c7274"
    readonly property color c_accent: theme ? theme.accentPrimary : "#4fc1b0"
    readonly property color c_red: theme ? theme.accentRed : "#ef6b73"
    readonly property color c_green: theme ? theme.accentGreen : "#99c14f"

    // run a shell command in the panel; `done(code)` is called when it ends
    function run(label, cmd, done) {
        if (proc.running) return false
        task.title = label || cmd
        task.command = cmd
        task.code = -1
        task._state = LiveText.create()
        task.lines = []
        task.secret = false
        task._done = done || null
        task.wanted = true
        proc.command = ["script", "-qefc", cmd, "/dev/null"]
        proc.running = true
        return true
    }
    function send(text) {
        if (proc.running) proc.write(text + "\n")   // the terminal echoes it, a password it hides
    }
    function inTerminal() {
        Quickshell.execDetached(["sh", "-c",
            'cmd="$1; echo; read -rp \\"Done. Press Enter to close \\" _"; '
            + 'if command -v xdg-terminal-exec >/dev/null 2>&1; then exec xdg-terminal-exec sh -c "$cmd"; '
            + 'elif command -v kitty >/dev/null 2>&1; then exec kitty sh -c "$cmd"; '
            + 'elif command -v foot >/dev/null 2>&1; then exec foot sh -c "$cmd"; fi', "sh", task.command])
    }
    function copyLog() {
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\n" "$1" | wl-copy', "sh",
            "$ " + task.command + "\n" + LiveText.all(task._state).join("\n")])
    }

    visible: wanted
    color: "transparent"
    anchors.bottom: true
    margins.bottom: 24
    implicitWidth: Math.min(880, (screen ? screen.width : 1280) - 48)
    implicitHeight: 330
    exclusiveZone: 0
    WlrLayershell.namespace: "aequalyn-live-task"
    WlrLayershell.layer: WlrLayer.Overlay
    // it takes the keyboard only when it is clicked, so it never steals typing
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    Process {
        id: proc
        stdinEnabled: true
        environment: ({ TERM: "xterm-256color", COLUMNS: "110", LINES: "40", PAGER: "cat", SYSTEMD_PAGER: "" })
        stdout: SplitParser {
            splitMarker: ""   // every chunk as it comes: progress bars redraw within a line
            onRead: data => {
                task._state = LiveText.feed(task._state, data)
                task.lines = LiveText.all(task._state)
                task.secret = LiveText.asksSecret(task._state)
            }
        }
        onExited: (code) => {
            task.code = code
            task.secret = false
            task.lines = LiveText.all(task._state)
            if (task._done) task._done(code)
            task.finished(code)
            if (code === 0) closeLater.restart()
        }
    }
    // a success leaves the panel up long enough to read its last lines
    Timer { id: closeLater; interval: 6000; onTriggered: if (!proc.running && task.code === 0) task.wanted = false }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: task.c_bg
        border.width: 1
        border.color: task.code > 0 ? task.c_red : Qt.rgba(task.c_text.r, task.c_text.g, task.c_text.b, 0.12)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Rectangle {  // running, done or failed
                    width: 10; height: 10; radius: 5
                    color: task.running ? task.c_accent : task.code === 0 ? task.c_green : task.c_red
                    SequentialAnimation on opacity {
                        running: task.running; loops: Animation.Infinite
                        NumberAnimation { to: 0.3; duration: 600 } NumberAnimation { to: 1; duration: 600 }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: task.title
                    color: task.c_text
                    font.pixelSize: 13; font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    text: task.running ? "Running…" : task.code === 0 ? "Done" : task.code > 0 ? "Failed (" + task.code + ")" : ""
                    color: task.running ? task.c_muted : task.code === 0 ? task.c_green : task.c_red
                    font.pixelSize: 12
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 8
                color: task.c_base
                clip: true
                ListView {
                    id: log
                    anchors.fill: parent
                    anchors.margins: 8
                    model: task.lines
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Text {
                        required property string modelData
                        width: log.width
                        text: modelData === "" ? " " : modelData
                        color: /error|failed|fatal|not found|denied/i.test(modelData) ? task.c_red : task.c_text
                        font.family: "monospace"
                        font.pixelSize: 11
                        wrapMode: Text.WrapAnywhere
                        textFormat: Text.PlainText
                    }
                    onCountChanged: positionViewAtEnd()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {  // what the command asks: an answer, a choice, a password
                    Layout.fillWidth: true
                    height: 32
                    radius: 8
                    color: task.c_base
                    border.width: 1
                    border.color: field.activeFocus ? task.c_accent : Qt.rgba(task.c_text.r, task.c_text.g, task.c_text.b, 0.12)
                    opacity: task.running ? 1 : 0.5
                    TextInput {
                        id: field
                        anchors.fill: parent
                        anchors.leftMargin: 10; anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        enabled: task.running
                        color: task.c_text
                        font.pixelSize: 12
                        echoMode: task.secret ? TextInput.Password : TextInput.Normal
                        onAccepted: { task.send(text); text = "" }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !field.text && !field.activeFocus
                            text: task.secret ? "Type the password and press Enter" : "Answer here and press Enter (y, n, a number…)"
                            color: task.c_muted; font.pixelSize: 12
                        }
                    }
                }
                Repeater {
                    model: task.running ? [["Stop", "stop"]]
                         : task.code > 0 ? [["Try again", "again"], ["Open in a terminal", "term"], ["Copy the log", "copy"], ["Close", "close"]]
                         : [["Copy the log", "copy"], ["Close", "close"]]
                    delegate: Rectangle {
                        required property var modelData
                        height: 32
                        width: label.implicitWidth + 22
                        radius: 8
                        color: area.containsMouse ? Qt.rgba(task.c_accent.r, task.c_accent.g, task.c_accent.b, 0.18) : task.c_base
                        border.width: 1
                        border.color: Qt.rgba(task.c_text.r, task.c_text.g, task.c_text.b, 0.12)
                        Text { id: label; anchors.centerIn: parent; text: modelData[0]; color: task.c_text; font.pixelSize: 12 }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                const a = modelData[1]
                                if (a === "stop") proc.signal(15)
                                else if (a === "again") task.run(task.title, task.command, task._done)
                                else if (a === "term") task.inTerminal()
                                else if (a === "copy") task.copyLog()
                                else task.wanted = false
                            }
                        }
                    }
                }
            }
        }
    }
}
