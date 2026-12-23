// The live install panel: what each install or removal prints, as it prints it, at the bottom
// of the screen, whether the Store is open or not. Every command runs in a pseudo-terminal
// (util-linux `script`), so it behaves as in a terminal: progress bars, questions, sudo's
// password. What you type in the field goes to the tab in front. The runs themselves are in
// LiveRuns.qml, the log and the field in LiveView.qml.
//
// Several can be asked for at once, each in its own tab. The panel can be made small (its tabs
// only, out of the way) or large (more of the log), and back again. When a run fails, it can be
// tried again, opened in a real terminal or its log copied.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "root:/settings"
import "root:/i18n"
import "root:/style"

PanelWindow {
    id: task
    property var theme: null
    readonly property var tasks: LiveRuns.tasks      // every run in a tab, oldest first
    readonly property int current: LiveRuns.current  // the tab in front
    readonly property string size: LiveRuns.size     // small | normal | large
    readonly property var front: LiveRuns.front
    function run(label, cmd, done) { return LiveRuns.run(label, cmd, done) }

    readonly property color c_bg: theme ? theme.bgSurface : "#141f22"
    // the panels' look (Control Center -> Look -> Panels, "Updates and installs"), or plain
    readonly property bool wearing: AequalynSettings.livePanelLook
    readonly property var panelLook: {
        const l = AequalynSettings.panelStyle("live")
        // a run that failed says so on the frame, whatever the look
        return !task.front || !(task.front.code > 0) ? l
             : Object.assign({}, l, { lines: "solid", border: "custom", borderColor: String(task.c_red), outlineGradient: false,
                                      borderWidth: Math.max(1, l.borderWidth), linesOpacity: 100 })
    }
    // the shadow's room on every side, and its ends' on the left and the right
    readonly property int glow: task.wearing ? body.glow : 0
    readonly property int reach: task.wearing ? body.reach : 0
    // on a panel's own background the log and the buttons stand out in the lighter one
    readonly property color c_base: theme ? (task.wearing ? theme.bgSurface : theme.bgBase) : "#0e1718"
    readonly property color c_text: theme ? theme.textPrimary : "#e0e1e5"
    readonly property color c_muted: theme ? theme.textMuted : "#6c7274"
    readonly property color c_accent: theme ? theme.accentPrimary : "#4fc1b0"
    readonly property color c_red: theme ? theme.accentRed : "#ef6b73"
    readonly property color c_green: theme ? theme.accentGreen : "#99c14f"
    readonly property color c_orange: theme ? theme.accentOrange : "#e0a050"
    readonly property string iconFont: AequalynSettings.monoFont
    function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    function stateColor(t) {
        return !t ? task.c_muted : t.phase === "waiting" ? task.c_orange : t.phase === "running" ? task.c_accent
             : t.code === 0 ? task.c_green : task.c_red
    }

    // a page that shows the runs itself (Updates) needs no panel over it
    visible: LiveRuns.wanted && LiveRuns.inPage === 0 && tasks.length > 0
    color: "transparent"
    anchors.bottom: true
    margins.bottom: 24 - task.glow
    readonly property real screenW: screen ? screen.width : 1280
    readonly property real screenH: screen ? screen.height : 800
    implicitWidth: task.size === "small" ? Math.min(560 + 2 * (task.reach + task.glow), screenW - 48)
                 : Math.min((task.size === "large" ? 1280 : 880) + 2 * (task.reach + task.glow), screenW - 48)
    implicitHeight: (task.size === "small" ? 48 : task.size === "large" ? Math.min(760, screenH - 96) : 330) + 2 * task.glow
    exclusiveZone: 0
    // Never blurred: the compositor blurs the window's whole rectangle, past the panel's shaped
    // ends. The blur rules match "aequalyn-.*" and "quickshell-.*", so this name stays outside
    // both (underscores, as the docks').
    WlrLayershell.namespace: "aequalyn_live_task"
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

    PanelBody {
        id: body
        anchors.fill: parent
        visible: task.wearing
        look: task.panelLook
        theme: task.theme
    }
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: task.reach + task.glow
        anchors.rightMargin: task.reach + task.glow
        anchors.topMargin: task.glow
        anchors.bottomMargin: task.glow
        radius: 14
        color: task.wearing ? "transparent" : task.c_bg
        border.width: task.wearing ? 0 : 1
        border.color: task.front && task.front.code > 0 ? task.c_red : task.tint(task.c_text, 0.12)
        HoverHandler { id: hover }
        // a finished one under the pointer stays
        Binding { target: task.front; when: task.front !== null; property: "held"; value: hover.hovered }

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
                                    onClicked: LiveRuns.show(tab.index)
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
                                        onClicked: tab.modelData.phase === "waiting" ? tab.modelData.stop() : LiveRuns.closeTab(tab.modelData)
                                    }
                                }
                            }
                        }
                    }
                }
                Text {
                    visible: task.size !== "small"
                    text: Tr.maybe(LiveRuns.stateText(task.front))
                    color: task.stateColor(task.front)
                    font.pixelSize: 12
                }
                Knob {
                    glyph: task.size === "small" ? "\u{F0143}" : "\u{F05B0}"
                    tip: task.size === "small" ? "Show the log" : "Make it small"
                    onClicked: LiveRuns.size = task.size === "small" ? "normal" : "small"
                }
                Knob {
                    visible: task.size !== "small"
                    glyph: task.size === "large" ? "\u{F05B2}" : "\u{F05AF}"
                    tip: task.size === "large" ? "Make it smaller" : "Make it larger"
                    onClicked: LiveRuns.size = task.size === "large" ? "normal" : "large"
                }
            }

            LiveView {
                visible: task.size !== "small"
                Layout.fillWidth: true
                Layout.fillHeight: true
                theme: task.theme
                c_base: task.c_base
            }
        }
    }
}
