// Battery history: the battery's level and charging, tallied hour by hour for
// the last day in ~/.local/state/aequalyn/battery/usage.json (the bar's battery
// panel draws it), and the charge limit's one-time top-up, turned back on once
// the battery is full or the charger is unplugged.
//
// IPC target "batteryHistory": status (a line of what it sees), record (write
// the tallies out now).
import QtQuick
import Quickshell
import Quickshell.Io
import "BatteryHistory.js" as Model

Scope {
    id: root

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aequalyn/battery"
    readonly property string usagePath: stateDir + "/usage.json"
    readonly property string oncePath: stateDir + "/top-up-once"

    property string batteryPath: ""
    property var usage: ({})
    property var held: null          // { at, plugged, level } since the last record
    property real savedAt: 0
    property real savedLevel: -1
    property bool topUpOnce: false
    property bool limitBusy: false

    function fresh(file) {
        if (!file.path) return ""
        file.reload()
        file.waitForJob()
        return file.text() || ""
    }

    // One sample: fold it into the hour's tally, save when it is worth it, and
    // see whether a one-time top-up has finished its job.
    function tick(force) {
        if (!root.batteryPath) {
            if (!findBattery.running) findBattery.running = true
            return
        }
        const level = parseInt(root.fresh(capacityFile))
        if (!isFinite(level)) return
        const status = root.fresh(statusFile).trim() || "Unknown"
        const plugged = status !== "Discharging"
        // the marker may have been written since the last look (the watch is
        // only an accelerator; a file that appears later need not be watched)
        root.topUpOnce = root.fresh(topUpFile).trim().length > 0
        const now = { at: Math.floor(Date.now() / 1000), plugged: plugged, level: level }
        const moved = !root.held || root.held.plugged !== plugged
        const persist = Model.shouldSaveUsage(root.savedAt, root.savedLevel, now, force === true || moved)
        root.usage = Model.recordUsage(root.usage, root.held, now, 90)
        root.held = now
        if (persist) {
            root.savedAt = now.at
            root.savedLevel = now.level
            usageFile.setText(JSON.stringify(root.usage) + "\n")
        }
        root.checkTopUp(plugged, level, status)
    }

    // `once` is done when the battery is full, or when the charger goes away:
    // then the limit goes back on (the script removes the marker).
    function checkTopUp(plugged, level, status) {
        if (!root.topUpOnce || root.limitBusy) return
        if (!plugged) {
            rearmDebounce.restart()
        } else if (level >= 100 || status === "Full") {
            rearmDebounce.stop()
            root.rearmLimit()
        }
    }

    function rearmLimit() {
        if (root.limitBusy) return
        root.limitBusy = true
        rearm.command = ["aequalyn-battery-limit", "on"]
        rearm.running = true
    }

    Process {
        id: makeDir
        command: ["mkdir", "-p", root.stateDir]
    }

    Process {
        id: findBattery
        command: ["sh", "-c", "ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1"]
        stdout: StdioCollector { onStreamFinished: root.batteryPath = text.trim() }
    }

    FileView { id: capacityFile; path: root.batteryPath ? root.batteryPath + "/capacity" : ""; blockLoading: true; printErrors: false }
    FileView { id: statusFile; path: root.batteryPath ? root.batteryPath + "/status" : ""; blockLoading: true; printErrors: false }

    FileView {
        id: usageFile
        path: root.usagePath
        blockLoading: true
        atomicWrites: true
        printErrors: false
    }

    FileView {
        id: topUpFile
        path: root.oncePath
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    Process {
        id: rearm
        onExited: root.limitBusy = false
    }

    // a short wait on unplug, so USB-C power-role renegotiation does not end
    // the top-up early
    Timer {
        id: rearmDebounce
        interval: 2000
        onTriggered: if (root.topUpOnce) root.rearmLimit()
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.tick(false)
    }

    IpcHandler {
        target: "batteryHistory"
        function status(): string {
            if (!root.batteryPath) return "no battery"
            if (!root.held) return "starting"
            return root.held.level + "% " + (root.held.plugged ? "plugged in" : "on battery") + (root.topUpOnce ? ", top-up" : "")
        }
        function record(): void { root.tick(true) }
    }

    Component.onCompleted: {
        makeDir.running = true
        root.usage = Model.parseUsage(usageFile.text())
        root.topUpOnce = topUpFile.text().trim().length > 0
    }
    // keep the last half minute of tallies on the way out
    Component.onDestruction: usageFile.setText(JSON.stringify(root.usage) + "\n")
}
