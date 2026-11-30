// Arranging windows on labwc: labwc handles tiling and floating natively;
// the shell does not control window layouts.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "Arranging windows"
    sub: "labwc handles tiling and floating natively; window layout is set in rc.xml keybinds."

    CcSection {
        title: "labwc"
        hint: "Window arrangement is managed by the compositor itself."
        CcRow {
            icon: "\u{F05B1}"
            title: "Tiling and floating"
            sub: "Windows tile or float according to labwc's built-in rules and keybinds."
            highlight: true
        }
    }

    CcSection {
        title: "Not controlled by the shell"
        hint: "Aequalyn's shell does not override labwc's window layout."
        CcRow {
            enabled: false
            icon: "\u{F0389}"
            title: "Shell-side layout cycling"
            sub: "labwc does not expose per-workspace layout cycling to the shell."
        }
        CcRow {
            enabled: false
            icon: "\u{F0389}"
            title: "Aequalyn presets"
            sub: "Portrait, Landscape, Stage, Bento, Mosaic and the rest."
        }
    }

    CcSection {
        title: "Space and borders"
        hint: "Set these in ~/.config/labwc/rc.xml (border, rounding, gaps)."
        CcSlider { title: "Border width"; setting: "borderSize"; from: 0; to: 12; step: 1; unit: " px" }
        CcSlider { title: "Corner radius"; setting: "rounding"; from: 0; to: 40; step: 1; unit: " px" }
        CcSlider { title: "Inactive opacity"; setting: "inactiveOpacity"; from: 0.2; to: 1; step: 0.05; decimals: 2 }
    }
    CcNote {
        text: "Window layout is configured in ~/.config/labwc/rc.xml; run labwc --reconfigure to apply."
    }
}
