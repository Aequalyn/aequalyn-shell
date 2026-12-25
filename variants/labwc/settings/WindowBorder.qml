pragma Singleton

// The focused window's live border (Control Center -> Window look). The compositor draws
// it, so this only tells aequalyn-window-border what to do: which movement, how fast, in
// which colours, and when to rest. shell.qml gives it the theme.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Singleton {
    id: root
    property var theme: null
    readonly property bool wanted: !AequalynSettings.walled && AequalynSettings.liveStyles && AequalynSettings.windowBorder !== "none"
    readonly property var colours: {
        const t = root.theme
        if (!t) return []
        const own = t.borderColors && t.borderColors.length >= 2 ? Array.from(t.borderColors) : [t.accentPrimary, t.accentCyan]
        return own.map(c => root.hex(c)).slice(0, 10)
    }
    // Hyprland turns a border at the screen's own pace, so on battery it goes round at half
    // the speed there; the others take fewer pictures
    readonly property bool screenPace: !Quickshell.env("NIRI_SOCKET") && !Quickshell.env("LABWC_PID")
    readonly property string pace: {
        const top = ToplevelManager.activeToplevel
        if (!LiveClock.on) return "rest"
        return !top || top.fullscreen ? "cover" : "go"
    }
    readonly property real turn: (({ slow: 10, normal: 6, fast: 3 })[AequalynSettings.windowBorderSpeed] || 6)
        * (root.screenPace && LiveClock.battery && AequalynSettings.liveBattery === "slow" ? 2 : 1)
    readonly property string line: !root.wanted || root.colours.length === 0 ? "off"
        : [root.pace, AequalynSettings.windowBorder, root.turn,
           LiveClock.pictures].concat(root.colours).join(" ")

    function hex(c) {
        const q = Qt.color(c)
        const two = v => Math.round(v * 255).toString(16).padStart(2, "0")
        return "#" + two(q.r) + two(q.g) + two(q.b)
    }

    // it runs from the first time a border is wanted, and is told of every change
    property bool used: false
    onLineChanged: settle.restart()
    Component.onCompleted: settle.restart()
    Timer {
        id: settle
        interval: 60
        onTriggered: {
            if (root.wanted) root.used = true
            if (helper.running) helper.write(root.line + "\n")
        }
    }
    Process {
        id: helper
        running: root.used
        stdinEnabled: true
        command: [Quickshell.env("HOME") + "/.local/bin/aequalyn-window-border", "run"]
        onStarted: write(root.line + "\n")
        onExited: root.used = false     // not here, or gone: tried again with the next change
    }
}
