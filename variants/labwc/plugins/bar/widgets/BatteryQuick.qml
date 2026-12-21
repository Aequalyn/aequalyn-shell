// The battery's quick panel: how full it is and how long it lasts, and the power
// profile; last, the Lock and sleep page.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/plugins/bar/quick"
import "root:/plugins/batteryHistory/BatteryHistory.js" as History
import ".."
import "root:/i18n"

QuickPopup {
    id: q
    required property var bar

    property string profile: ""
    property string timeLeft: ""
    property string rate: ""
    // false until the first reading comes back: the rate line and the power
    // profile keep their room until then, so the menu does not jump as they fill in
    property bool infoReady: false

    // The charge limit, as aequalyn-battery-limit reports it, and the last day
    // of levels from the Battery history plugin's file.
    property var limit: ({})
    property var hours: ({})
    property var usage: History.usageChart({}, 0)
    property int hourIndex: -1
    readonly property bool limitSupported: q.limit.supported === "1"
    readonly property bool limitHeld: History.limitHeld(q.limit.state)
    readonly property real limitFraction: History.limitFraction(q.limit)

    function rebuildUsage() { q.usage = History.usageChart(q.hours, Math.floor(Date.now() / 1000)) }

    function durationText(seconds) {
        const minutes = Math.round(seconds / 60);
        if (minutes < 60) return minutes + "m";
        const h = Math.floor(minutes / 60), m = minutes % 60;
        return m ? h + "h " + m + "m" : h + "h";
    }

    // the hour under the pointer, in the desktop's language
    function hourText() {
        if (q.hourIndex < 0 || q.hourIndex >= q.usage.columns.length) return "";
        const h = q.usage.columns[q.hourIndex];
        const from = Tr.date(new Date(h.start * 1000), "HH:mm");
        const to = Tr.date(new Date((h.start + 3600) * 1000), "HH:mm");
        if (h.level < 0) return Tr.t("%1 to %2: nothing recorded", [from, to]);
        const change = Math.abs(h.change) < 9.95 ? Math.round(h.change * 10) / 10 : Math.round(h.change);
        if (change === 0) return Tr.t("%1 to %2: steady at %3%", [from, to, Math.round(h.level)]);
        return Tr.t(change > 0 ? "%1 to %2: charged %3%" : "%1 to %2: used %3%", [from, to, Math.abs(change)]);
    }

    function setLimit(mode) {
        if (limitAction.running) return;
        limitAction.command = ["aequalyn-battery-limit", mode];
        limitAction.running = true;
    }

    FileView {
        id: usageFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aequalyn/battery/usage.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { q.hours = History.parseUsage(text()); q.rebuildUsage(); }
        onLoadFailed: { q.hours = ({}); q.rebuildUsage(); }
    }
    Process {
        id: limitStatus
        command: ["aequalyn-battery-limit", "status", "--shell"]
        stdout: StdioCollector { onStreamFinished: q.limit = History.parseFields(text) }
    }
    Process {
        id: limitAction
        onExited: if (q.visible) limitStatus.running = true
    }
    onVisibleChanged: {
        if (!visible) return;
        usageFile.reload();
        q.rebuildUsage();
        if (!limitStatus.running) limitStatus.running = true;
    }
    Process {
        id: info
        command: ["sh", "-c", "powerprofilesctl get 2>/dev/null || echo; b=$(upower -e 2>/dev/null | grep -m1 BAT); [ -n \"$b\" ] && upower -i \"$b\" | grep -E 'time to (empty|full)|energy-rate' | sed 's/^ *//'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n");
                q.profile = (l[0] || "").trim();
                q.timeLeft = ""; q.rate = "";
                for (const s of l.slice(1)) {
                    const m = /^(time to empty|time to full|energy-rate):\s*(.+)$/.exec(s.trim());
                    if (!m) continue;
                    if (m[1] === "energy-rate") q.rate = m[2];
                    else q.timeLeft = Tr.t(m[1] === "time to full" ? "Full in %1" : "Lasts %1", [m[2]]);
                }
                q.infoReady = true;
            }
        }
    }
    Timer { interval: 15000; repeat: true; running: q.visible; triggeredOnStart: true; onTriggered: { info.running = true; q.rebuildUsage() } }
    // read once at startup too, so the first open already shows the values
    Component.onCompleted: info.running = true
    function setProfile(p) { q.profile = p; Quickshell.execDetached(["powerprofilesctl", "set", p]) }

    glyph: SystemInfo.batteryIcon
    title: "Battery"
    sub: q.limit.state === "once" ? "Charging to 100% once"
         : (q.limitHeld && q.limit.end ? Tr.t("Holding at %1%", [q.limit.end])
         : (SystemInfo.batteryCharging ? "Charging" : "On battery"))
    settingsLabel: "Lock and sleep settings"
    onSettingsClicked: { q.dismissed(); q.bar.openPage("sleep") }

    QuickCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Text {
                text: Tr.maybe(SystemInfo.batteryLevel)
                color: Quick.theme.textPrimary
                font.family: Quick.mono
                font.pixelSize: 32
                font.weight: Font.Medium
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { Layout.fillWidth: true; text: Tr.maybe(q.timeLeft !== "" ? q.timeLeft : (SystemInfo.batteryCharging ? "Charging" : "Working it out…")); color: Quick.theme.textSecondary; font.family: Quick.mono; font.pixelSize: 12; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8) }
                Text { Layout.fillWidth: true; text: q.rate !== "" ? Tr.t("Using %1", [q.rate]) : " "; opacity: q.rate !== "" ? 1 : 0; color: Quick.theme.textMuted; font.family: Quick.mono; font.pixelSize: 11 }
            }
        }
        Item {
            Layout.fillWidth: true
            implicitHeight: 10
            Rectangle {
                id: chargeTrack
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 6
                radius: 3
                color: Quick.theme.bgSelected
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, SystemInfo.batteryLevelRaw / 100))
                    height: parent.height
                    radius: 3
                    color: SystemInfo.batteryLevelRaw <= 15 && !SystemInfo.batteryCharging ? Quick.theme.accentRed : Quick.theme.accentPrimary
                }
            }
            // where the charge limit stops, when it is holding
            Rectangle {
                visible: q.limitSupported && q.limitHeld && q.limitFraction > 0
                x: Math.round(chargeTrack.width * q.limitFraction) - width / 2
                width: 2
                height: chargeTrack.height + 4
                radius: 1
                anchors.verticalCenter: parent.verticalCenter
                color: Quick.theme.accentGreen
            }
        }
    }

    // ---- the last 24 hours: level as bars, external power as a strip ----
    QuickLabel { text: "Last 24 hours" }
    Item {
        id: chart
        Layout.fillWidth: true
        implicitHeight: chart.levelHeight + 4 + chart.stripHeight
        readonly property real slot: width / 24
        readonly property int levelHeight: 44
        readonly property int stripHeight: 3
        Repeater {
            model: q.usage.columns
            delegate: Item {
                required property var modelData
                required property int index
                x: Math.round(index * chart.slot)
                width: Math.round((index + 1) * chart.slot) - x - 1
                height: chart.implicitHeight
                Rectangle {
                    visible: q.hourIndex === parent.index
                    x: -1
                    y: -2
                    width: parent.width + 2
                    height: parent.height + 4
                    radius: 2
                    color: Qt.rgba(Quick.theme.textPrimary.r, Quick.theme.textPrimary.g, Quick.theme.textPrimary.b, 0.14)
                }
                Rectangle {
                    visible: parent.modelData.level >= 0
                    width: parent.width
                    height: Math.max(1, Math.round(chart.levelHeight * parent.modelData.level / 100))
                    y: chart.levelHeight - height
                    radius: 1
                    color: Quick.theme.accentPrimary
                    opacity: parent.modelData.measured ? 0.9 : 0.3
                }
                Rectangle {
                    y: chart.levelHeight + 4
                    width: parent.width
                    height: chart.stripHeight
                    color: Quick.theme.bgSelected
                    Rectangle {
                        width: Math.round(parent.width * parent.parent.modelData.plugged / 3600)
                        height: parent.height
                        color: Quick.theme.accentGreen
                    }
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: q.hourIndex = Math.max(0, Math.min(23, Math.floor(mouseX / chart.slot)))
            onExited: q.hourIndex = -1
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Text {
            Layout.fillWidth: true
            text: q.hourText() !== "" ? q.hourText() : Tr.t("Plugged in %1 of the last day", [q.durationText(q.usage.plugged)])
            color: Quick.theme.textMuted
            font.family: Quick.mono
            font.pixelSize: 11
            elide: Text.ElideRight
        }
        Text {
            text: Tr.t("%1 used", [Math.round(q.usage.used) + "%"])
            color: Quick.theme.textSecondary
            font.family: Quick.mono
            font.pixelSize: 11
        }
    }

    // ---- the charge limit, held by the firmware, one top-up at a time ----
    QuickLabel { visible: q.limitSupported; text: "Charge limit" }
    RowLayout {
        visible: q.limitSupported
        Layout.fillWidth: true
        spacing: 8
        QuickWide {
            glyph: "\u{F0083}"
            label: q.limitHeld ? "Charge limit on" : "Charge limit off"
            on: q.limitHeld
            onClicked: q.setLimit(q.limitHeld ? "off" : "on")
        }
        QuickWide {
            visible: q.limitHeld
            glyph: "\u{F0084}"
            label: q.limit.state === "once" ? "Cancel top-up" : "Top up once"
            on: q.limit.state === "once"
            onClicked: q.setLimit(q.limit.state === "once" ? "on" : "once")
        }
    }

    QuickLabel { visible: !q.infoReady || q.profile !== ""; text: "Power profile" }
    RowLayout {
        visible: !q.infoReady || q.profile !== ""
        enabled: q.profile !== ""
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: [
                { key: "power-saver", label: "Saver", glyph: "\u{F032A}" },
                { key: "balanced", label: "Balanced", glyph: "\u{F05D1}" },
                { key: "performance", label: "Fast", glyph: "\u{F04C5}" }
            ]
            delegate: QuickWide {
                required property var modelData
                glyph: modelData.glyph
                label: modelData.label
                on: q.profile === modelData.key
                onClicked: q.setProfile(modelData.key)
            }
        }
    }
}
