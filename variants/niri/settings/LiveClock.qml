pragma Singleton

// The one clock of everything live (style/live/Live.qml), so all of it moves together. It
// stands still while nothing live is on screen, while an app fills the screen, and when live
// looks are off; on battery it goes slower or rests, as chosen (Panels page).
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland

Singleton {
    id: root
    property int users: 0               // how many live looks can be seen now
    property real time: 0               // seconds it has run
    readonly property bool battery: UPower.onBattery
    readonly property bool on: AequalynSettings.liveStyles && !(root.battery && AequalynSettings.liveBattery === "still")
    readonly property bool covered: { const t = ToplevelManager.activeToplevel; return !!t && t.fullscreen === true }
    readonly property int pictures: root.battery && AequalynSettings.liveBattery === "slow" ? 12 : 30
    readonly property bool running: root.on && root.users > 0 && !root.covered

    property real last: 0
    onRunningChanged: root.last = 0
    Timer {
        interval: Math.round(1000 / root.pictures)
        repeat: true
        running: root.running
        onTriggered: {
            // by the real time that went by, and never a jump after a pause
            const now = Date.now()
            if (root.last > 0) root.time += Math.max(0, Math.min(0.2, (now - root.last) / 1000))
            root.last = now
        }
    }
}
