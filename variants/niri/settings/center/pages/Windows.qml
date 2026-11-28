// Window look on niri: only the options niri actually supports, each backed
// by aequalyn-niri-look and rendered into the included look.kdl immediately.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "Window look"
    sub: "Gaps, corners, borders, opacity, blur and shadows as niri draws them."

    property var cfg: ({})
    function put(key, value) {
        const next = Object.assign({}, page.cfg);
        next[key] = value;
        page.cfg = next;
        Quickshell.execDetached(["aequalyn-niri-look", "set", key, String(value)]);
    }
    function val(key, fallback) {
        return page.cfg[key] !== undefined ? page.cfg[key] : fallback
    }

    Process {
        id: loader
        command: ["aequalyn-niri-look", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.cfg = JSON.parse(String(text || "{}")) } catch (e) { }
            }
        }
    }
    Component.onCompleted: loader.running = true

    CcSection {
        title: "Space and corners"
        CcSlider { title: "Gaps"; value: page.val("gaps", 8); from: 0; to: 32; step: 1; unit: " px"
                   onCommitted: v => page.put("gaps", v) }
        CcSlider { title: "Corner radius"; value: page.val("rounding", 12); from: 0; to: 40; step: 1; unit: " px"
                   onCommitted: v => page.put("rounding", v) }
        CcSlider { title: "Focus ring"; value: page.val("focusRingWidth", 2); from: 0; to: 12; step: 1; unit: " px"
                   onCommitted: v => page.put("focusRingWidth", v) }
    }

    CcSection {
        title: "Borders"
        CcToggle { title: "Show borders"; checked: page.val("borderOn", true)
                   onToggled: v => page.put("borderOn", v) }
        CcSlider { title: "Border width"; value: page.val("borderSize", 2); from: 0; to: 12; step: 1; unit: " px"
                   onCommitted: v => page.put("borderSize", v) }
        CcRow {
            title: "Active colour"; sub: "Focused window"
            CcField {
                Layout.fillWidth: true; placeholder: "#89b4fa"
                text: page.val("activeColor", "#89b4fa")
                onAccepted: page.put("activeColor", text)
            }
        }
        CcRow {
            title: "Inactive colour"; sub: "Every other window"
            CcField {
                Layout.fillWidth: true; placeholder: "#45475a"
                text: page.val("inactiveColor", "#45475a")
                onAccepted: page.put("inactiveColor", text)
            }
        }
        CcRow {
            title: "Urgent colour"; sub: "Window asking for attention"
            CcField {
                Layout.fillWidth: true; placeholder: "#f38ba8"
                text: page.val("urgentColor", "#f38ba8")
                onAccepted: page.put("urgentColor", text)
            }
        }
        CcButton {
            text: "Use the current theme's colours"; icon: "\u{F03D8}"
            onClicked: {
                Quickshell.execDetached(["aequalyn-niri-look", "theme-colors"]);
                loader.running = false; loader.running = true;
            }
        }
    }

    CcSection {
        title: "Opacity"
        CcSlider { title: "Focused window"; value: page.val("activeOpacity", 1); from: 0.2; to: 1; step: 0.05; decimals: 2
                   onCommitted: v => page.put("activeOpacity", v) }
        CcSlider { title: "Other windows"; value: page.val("inactiveOpacity", 0.95); from: 0.2; to: 1; step: 0.05; decimals: 2
                   onCommitted: v => page.put("inactiveOpacity", v) }
    }

    CcSection {
        title: "Background blur"
        hint: "Needs translucent windows; niri blurs the wallpaper behind them."
        CcToggle { title: "Blur windows"; checked: page.val("blurEnabled", true)
                   onToggled: v => page.put("blurEnabled", v) }
        CcSlider { title: "Passes"; value: page.val("blurPasses", 3); from: 1; to: 5; step: 1
                   onCommitted: v => page.put("blurPasses", v) }
        CcSlider { title: "Offset"; value: page.val("blurOffset", 3); from: 0.5; to: 10; step: 0.5; decimals: 1
                   onCommitted: v => page.put("blurOffset", v) }
        CcSlider { title: "Noise"; value: page.val("blurNoise", 0.02); from: 0; to: 0.2; step: 0.01; decimals: 2
                   onCommitted: v => page.put("blurNoise", v) }
        CcSlider { title: "Saturation"; value: page.val("blurSaturation", 1.5); from: 0; to: 4; step: 0.1; decimals: 1
                   onCommitted: v => page.put("blurSaturation", v) }
    }

    CcSection {
        title: "Shadows"
        CcToggle { title: "Draw window shadows"; checked: page.val("shadowEnabled", false)
                   onToggled: v => page.put("shadowEnabled", v) }
        CcSlider { title: "Softness"; value: page.val("shadowSoftness", 30); from: 0; to: 100; step: 1
                   onCommitted: v => page.put("shadowSoftness", v) }
        CcSlider { title: "Spread"; value: page.val("shadowSpread", 5); from: 0; to: 50; step: 1
                   onCommitted: v => page.put("shadowSpread", v) }
        CcSlider { title: "Offset"; value: page.val("shadowOffset", 5); from: 0; to: 50; step: 1
                   onCommitted: v => page.put("shadowOffset", v) }
    }

    CcNote {
        text: "Changes are written to ~/.config/niri/aequalyn/look.kdl and applied by niri at once."
    }
}
