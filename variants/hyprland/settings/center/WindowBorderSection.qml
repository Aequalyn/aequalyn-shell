// The focused window's border, moving: the same section on every session's Window look page.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import "../../plugins/atelier"
import "../../plugins/atelier/controls"
import "../../style/Colors.js" as Colors

CcSection {
    id: sec
    title: "Live window border"
    hint: "The border of the window you use moves, in the theme's colours."

    // "yes", "login" when this session began without what it takes, "crashed" when labwc did
    property string ready: "yes"
    Process {
        id: asks
        running: true
        command: [Quickshell.env("HOME") + "/.local/bin/aequalyn-window-border", "ready"]
        stdout: StdioCollector { onStreamFinished: sec.ready = String(text).trim() || "yes" }
    }

    GridLayout {
        id: grid
        Layout.fillWidth: true
        columns: width > 480 ? 3 : 2
        columnSpacing: 10
        rowSpacing: 10
        uniformCellWidths: true
        Repeater {
            model: [
                { key: "none", label: "Still", about: "Nothing moves." },
                { key: "flow", label: "Flowing colours", about: "The theme's colours flow along it." },
                { key: "run", label: "Running light", about: "A light runs round the edge." }
            ]
            delegate: LiveCard {
                required property var modelData
                Layout.fillWidth: true
                look: ({ ends: "rounded", surface: "filled", fill: "solid", lines: "solid", border: "accent", borderWidth: 3,
                         outlineGradient: true, outlineGradientTo: "border", shadow: "none", liveLines: modelData.key,
                         liveSpeed: AequalynSettings.windowBorderSpeed })
                pal: Colors.fromTheme(Cc.theme)
                title: modelData.label
                sub: modelData.about
                lit: AequalynSettings.windowBorder === modelData.key
                onClicked: AequalynSettings.apply("windowBorder", modelData.key)
            }
        }
    }
    SettingChoice {
        visible: AequalynSettings.windowBorder !== "none"
        theme: Cc.theme
        font: Cc.mono
        label: "Speed"
        options: ["slow", "normal", "fast"]
        labels: ({ slow: "Slow", normal: "Normal", fast: "Fast" })
        value: AequalynSettings.windowBorderSpeed
        onPicked: v => AequalynSettings.apply("windowBorderSpeed", v)
    }
    CcNote {
        visible: AequalynSettings.windowBorder !== "none" && sec.ready !== "yes"
        color: Cc.theme.accentPrimary
        text: sec.ready === "crashed" ? "It is left out, because labwc crashed with it." : "It starts the next time you log in."
    }
    CcNote {
        visible: AequalynSettings.windowBorder !== "none" && !AequalynSettings.liveStyles
        color: Cc.theme.accentPrimary
        text: "Nothing moves now: live looks are off (Look → Panels)."
    }
    CcNote {
        visible: AequalynSettings.windowBorder !== "none"
        text: WindowBorder.screenPace
            ? "Windows already open join in when you go to them. It rests on battery, unless live looks stay the same there (Look → Panels)."
            : "It rests while an app fills the screen, and follows the battery choice for live looks (Look → Panels)."
    }
}
