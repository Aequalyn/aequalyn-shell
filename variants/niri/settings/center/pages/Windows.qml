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
        hint: "Struts shrink the window area from an edge, like outer gaps. Negative values pull windows outward."
        CcSlider { title: "Gaps"; value: page.val("gaps", 8); from: 0; to: 32; step: 1; unit: " px"
                   onCommitted: v => page.put("gaps", v) }
        CcSlider { title: "Corner radius"; value: page.val("rounding", 12); from: 0; to: 40; step: 1; unit: " px"
                   onCommitted: v => page.put("rounding", v) }
        CcSlider { title: "Focus ring"; value: page.val("focusRingWidth", 2); from: 0; to: 12; step: 1; unit: " px"
                   onCommitted: v => page.put("focusRingWidth", v) }
        CcSlider { title: "Left strut"; value: page.val("strutLeft", 0); from: -64; to: 256; step: 1; unit: " px"
                   onCommitted: v => page.put("strutLeft", v) }
        CcSlider { title: "Right strut"; value: page.val("strutRight", 0); from: -64; to: 256; step: 1; unit: " px"
                   onCommitted: v => page.put("strutRight", v) }
        CcSlider { title: "Top strut"; value: page.val("strutTop", 0); from: -64; to: 256; step: 1; unit: " px"
                   onCommitted: v => page.put("strutTop", v) }
        CcSlider { title: "Bottom strut"; value: page.val("strutBottom", 0); from: -64; to: 256; step: 1; unit: " px"
                   onCommitted: v => page.put("strutBottom", v) }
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
        CcToggle { title: "Show the insert hint"; sub: "Where a window will land while you move it."
                   checked: page.val("insertHintOn", true)
                   onToggled: v => page.put("insertHintOn", v) }
        CcRow {
            title: "Insert hint colour"
            CcField {
                Layout.fillWidth: true; placeholder: "#ffc87f80"
                text: page.val("insertHintColor", "#ffc87f80")
                onAccepted: page.put("insertHintColor", text)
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

    WindowBorderSection {}

    CcSection {
        title: "Tab indicator"
        hint: "Drawn beside columns in tabbed display (Super + W toggles a column)."
        CcToggle { title: "Show tab indicator"; checked: page.val("tabIndicatorOn", true)
                   onToggled: v => page.put("tabIndicatorOn", v) }
        CcToggle { title: "Hide for a single window"; checked: page.val("tabHideSingle", false)
                   onToggled: v => page.put("tabHideSingle", v) }
        CcSlider { title: "Width"; value: page.val("tabIndicatorWidth", 4); from: 0; to: 32; step: 1; unit: " px"
                   onCommitted: v => page.put("tabIndicatorWidth", v) }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.preferredWidth: 180
                text: "Position"
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcChoice {
                Layout.fillWidth: true
                options: [{ key: "right", label: "Right" }, { key: "left", label: "Left" },
                          { key: "top", label: "Top" }, { key: "bottom", label: "Bottom" }]
                current: page.val("tabIndicatorPosition", "right")
                onChosen: key => page.put("tabIndicatorPosition", key)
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
        CcToggle { title: "X-ray blur"; sub: "Blur the wallpaper behind a window, ignoring other windows below it. Off blurs everything below (experimental, and costs more)."
                   checked: page.val("blurXray", true)
                   onToggled: v => page.put("blurXray", v) }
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
        CcToggle { title: "Draw behind windows"; sub: "The shadow goes behind the window, not only around it, so nothing shows through rounded corners."
                   checked: page.val("shadowDrawBehind", false)
                   onToggled: v => page.put("shadowDrawBehind", v) }
        CcRow {
            title: "Shadow colour"; sub: "Focused windows"
            CcField {
                Layout.fillWidth: true; placeholder: "#00000070"
                text: page.val("shadowColor", "#00000070")
                onAccepted: page.put("shadowColor", text)
            }
        }
        CcRow {
            title: "Inactive shadow colour"; sub: "Empty follows niri's paler shadow"
            CcField {
                Layout.fillWidth: true; placeholder: "Automatic"
                text: page.val("shadowInactiveColor", "")
                onAccepted: page.put("shadowInactiveColor", text)
            }
        }
    }

    CcSection {
        title: "Animations"
        hint: "How windows open, close and move. Springs also follow touchpad swipes."
        CcToggle { title: "Animations"; checked: page.val("animationsEnabled", true)
                   onToggled: v => page.put("animationsEnabled", v) }
        CcSlider { title: "Slowdown"; value: page.val("animationSlowdown", 1); from: 0.25; to: 4; step: 0.25; decimals: 2; unit: "×"
                   onCommitted: v => page.put("animationSlowdown", v) }
        CcSlider { title: "Window opening"; value: page.val("windowOpenDuration", 150); from: 0; to: 1000; step: 10; unit: " ms"
                   onCommitted: v => page.put("windowOpenDuration", v) }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.preferredWidth: 180
                text: "Opening curve"
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcChoice {
                Layout.fillWidth: true
                options: [{ key: "ease-out-expo", label: "Expo" }, { key: "ease-out-quad", label: "Quad" },
                          { key: "ease-out-cubic", label: "Cubic" }, { key: "linear", label: "Linear" }]
                current: page.val("windowOpenCurve", "ease-out-expo")
                onChosen: key => page.put("windowOpenCurve", key)
            }
        }
        CcSlider { title: "Window closing"; value: page.val("windowCloseDuration", 150); from: 0; to: 1000; step: 10; unit: " ms"
                   onCommitted: v => page.put("windowCloseDuration", v) }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.preferredWidth: 180
                text: "Closing curve"
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcChoice {
                Layout.fillWidth: true
                options: [{ key: "ease-out-expo", label: "Expo" }, { key: "ease-out-quad", label: "Quad" },
                          { key: "ease-out-cubic", label: "Cubic" }, { key: "linear", label: "Linear" }]
                current: page.val("windowCloseCurve", "ease-out-quad")
                onChosen: key => page.put("windowCloseCurve", key)
            }
        }
        CcSlider { title: "Movement damping"; value: page.val("movementDamping", 1); from: 0.1; to: 1.5; step: 0.05; decimals: 2
                   sub: "1 settles without bouncing; lower bounces at the end."
                   onCommitted: v => page.put("movementDamping", v) }
        CcSlider { title: "Movement stiffness"; value: page.val("movementStiffness", 800); from: 100; to: 3000; step: 50
                   sub: "Higher is quicker and firmer; lower is slower and softer."
                   onCommitted: v => page.put("movementStiffness", v) }
    }

    CcNote {
        text: "Changes are written to ~/.config/niri/aequalyn/look.kdl and applied by niri at once."
    }
}
