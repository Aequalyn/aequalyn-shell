// The battery's quick panel: how full it is and how long it lasts, and the power
// profile; last, the Lock and sleep page.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/plugins/bar/quick"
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
    Timer { interval: 15000; repeat: true; running: q.visible; triggeredOnStart: true; onTriggered: info.running = true }
    // read once at startup too, so the first open already shows the values
    Component.onCompleted: info.running = true
    function setProfile(p) { q.profile = p; Quickshell.execDetached(["powerprofilesctl", "set", p]) }

    glyph: SystemInfo.batteryIcon
    title: "Battery"
    sub: SystemInfo.batteryCharging ? "Charging" : "On battery"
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
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 6
            radius: 3
            color: Quick.theme.bgSelected
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, SystemInfo.batteryLevelRaw / 100))
                height: parent.height
                radius: 3
                color: SystemInfo.batteryLevelRaw <= 15 && !SystemInfo.batteryCharging ? Quick.theme.accentRed : Quick.theme.accentPrimary
            }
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
