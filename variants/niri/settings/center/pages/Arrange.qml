// Arranging windows on niri: only niri's native scrolling columns are
// available. The other Aequalyn/Hyprland layout modes are shown, greyed out,
// so it is clear they are not supported here.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "Arranging windows"
    sub: "niri uses scrolling columns. Other layout modes are not available."

    CcSection {
        title: "niri"
        hint: "The only arrangement on this compositor."
        CcRow {
            icon: "\u{F05B1}"
            title: "Scrolling columns"
            sub: "Windows open side by side in columns you scroll through."
            highlight: true
        }
    }

    CcSection {
        title: "Not available on niri"
        hint: "These modes need window geometry or a focus grab that niri does not expose."
        CcRow {
            enabled: false
            icon: "\u{F0389}"
            title: "Hyprland layouts"
            sub: "Dwindle, Master, Scrolling, Monocle."
        }
        CcRow {
            enabled: false
            icon: "\u{F0389}"
            title: "Aequalyn presets"
            sub: "Portrait, Landscape, Stage, Bento, Mosaic and the rest."
        }
        CcRow {
            enabled: false
            icon: "\u{F0389}"
            title: "Per-workspace layout cycling"
            sub: "Super + L does not change layouts on niri."
        }
    }

    property string columnWidth: "0.42"

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/aequalyn/settings.json"
        printErrors: false
        onLoaded: {
            try {
                const w = parseFloat(JSON.parse(text() || "{}").niri.columnWidth);
                const opts = ["0.25", "0.33333", "0.42", "0.5", "0.75", "1"];
                let best = "0.42", bestDist = Infinity;
                if (isFinite(w)) {
                    for (const o of opts) {
                        const d = Math.abs(parseFloat(o) - w);
                        if (d < bestDist) { bestDist = d; best = o; }
                    }
                }
                page.columnWidth = best;
            } catch (e) { page.columnWidth = "0.42" }
        }
    }
    Process { id: widthProc; command: [] }

    CcSection {
        title: "Column width"
        hint: "How much of the screen a window takes. Applied to every open window and to new ones."
        CcChoice {
            options: [
                { key: "0.25", label: "25%" },
                { key: "0.33333", label: "33%" },
                { key: "0.42", label: "42% · niri" },
                { key: "0.5", label: "50%" },
                { key: "0.75", label: "75%" },
                { key: "1", label: "100% · maximized" }
            ]
            current: page.columnWidth
            onChosen: key => {
                page.columnWidth = key;
                widthProc.command = ["aequalyn-niri-layout", "width", key];
                widthProc.running = true;
            }
        }
    }

    CcSection {
        title: "Centering and workspaces"
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.preferredWidth: 200
                text: "Center the focused column"
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcChoice {
                Layout.fillWidth: true
                setting: "centerFocusedColumn"
                options: [
                    { key: "", label: "Follow layout" },
                    { key: "never", label: "Never" },
                    { key: "always", label: "Always" },
                    { key: "on-overflow", label: "On overflow" }
                ]
            }
        }
        CcToggle {
            setting: "alwaysCenterSingleColumn"
            title: "Center a lone column"
            sub: "A workspace with a single column always centers it."
        }
        CcToggle {
            setting: "emptyWorkspaceAboveFirst"
            title: "Empty workspace above the first"
            sub: "Adds an empty workspace before the first one, as well as after the last."
        }
    }

    CcSection {
        title: "Space and borders"
        hint: "These still apply to niri's columns."
        CcSlider { title: "Gaps"; setting: "gapsIn"; from: 0; to: 32; step: 1; unit: " px" }
        CcSlider { title: "Border width"; setting: "borderSize"; from: 0; to: 12; step: 1; unit: " px" }
        CcSlider { title: "Corner radius"; setting: "rounding"; from: 0; to: 40; step: 1; unit: " px" }
        CcSlider { title: "Inactive opacity"; setting: "inactiveOpacity"; from: 0.2; to: 1; step: 0.05; decimals: 2 }
    }
    CcNote {
        text: "Settings are written to ~/.config/niri/aequalyn/look.kdl and reloaded as soon as they change."
    }
}
