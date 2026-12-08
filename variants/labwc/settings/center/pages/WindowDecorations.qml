// Window decoration editor (labwc). Built ONLY from proven Cc* types so it
// loads reliably. Each color field has an extractor + a pick-color button.
// Preview drawn inline. Drag is intentionally NOT used here (labwc reorders via
// the layout string) because custom drag components could not be made to load
// reliably in this QML environment.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/plugins/kit"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Window decorations"
    sub: "Titlebar buttons, shape, padding, border and colours for labwc."

    // ---- helpers ----
    function labCfg() { return (AequalynSettings.labwcCfg) ? AequalynSettings.labwcCfg : ({}) }
    function deco() { return (page.labCfg().windowDecoration) || ({}) }
    function labVal(key, fallback) { var v = page.labCfg()[key]; return v === undefined ? fallback : v }
    function dval(key, fallback) { var v = page.deco()[key]; return v === undefined ? fallback : v }
    function setLab(key, value) { AequalynSettings.setIn("labwc", key, value); page.regenerate() }
    function setDeco(key, value) { var d = Object.assign({}, page.deco()); d[key] = value; AequalynSettings.setIn("labwc", "windowDecoration", d); page.regenerate() }
    function clearDeco() { AequalynSettings.setIn("labwc", "windowDecoration", ({})); page.regenerate() }
    function regenerate() {
        var cmd = 'sleep 0.2; aequalyn-labwc-apply >/dev/null 2>&1 || true; labwc --reconfigure >/dev/null 2>&1 || true; aequalyn-qs-ipc call theme reapply >/dev/null 2>&1 || true; labwc --reconfigure >/dev/null 2>&1 || true'
        regenProc.command = ["sh", "-c", cmd]; regenProc.running = true
    }
    Process { id: regenProc; running: false }

    property string _extractKey: ""
    function extractColor(key) { page._extractKey = key; extractProc.command = ["sh","-c",'p=$(slurp -p 2>/dev/null)||exit 3; grim -g "$p" -t png - | magick - -format "%[hex:p{0,0}]" info:-']; extractProc.running = true }
    Process { id: extractProc; running: false; stdout: StdioCollector {
        onStreamFinished: { if (text) { var h = "#" + String(text).trim().slice(0,6).toLowerCase(); if (/^#[0-9a-f]{6}$/.test(h) && page._extractKey !== "") page.setDeco(page._extractKey, h) } }
    } }

    // ▣ opens a colour chooser over the control center: the theme's colours, the
    // Color picker's history, a hex field, and the screen eyedropper.
    property string _colorKey: ""
    readonly property var colorPicker: KitHost.get("colorPicker")
    readonly property var colorSwatches: {
        const t = Cc.theme || {};
        const keys = ["accentPrimary", "accentCyan", "accentGreen", "accentOrange", "accentRed",
                      "textPrimary", "textMuted", "bgBase", "bgSurface", "bgBorder"];
        let out = [];
        for (let i = 0; i < keys.length; i++) if (t[keys[i]]) out.push(String(t[keys[i]]));
        const h = page.colorPicker && page.colorPicker.history ? page.colorPicker.history : [];
        out = out.concat(h);
        return out.filter((c, i) => out.indexOf(c) === i);
    }
    // "#rrggbb", "#rgb", "#aarrggbb" (alpha dropped) or rgb(r, g, b) -> "#rrggbb"; "" if none
    function normalizeColor(s) {
        s = String(s).trim().toLowerCase();
        if (/^#[0-9a-f]{8}$/.test(s)) return "#" + s.slice(3);
        if (/^#[0-9a-f]{6}$/.test(s)) return s;
        if (/^#[0-9a-f]{3}$/.test(s)) return "#" + s[1] + s[1] + s[2] + s[2] + s[3] + s[3];
        const m = s.match(/^rgb\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*\)$/);
        if (m) return "#" + [m[1], m[2], m[3]].map(n => Math.max(0, Math.min(255, Number(n))).toString(16).padStart(2, "0")).join("");
        return "";
    }
    function pickColor(key) {
        page._colorKey = key;
        hexField.text = page.dval(key, "") || String(page.pick(key, "accentPrimary", "#1c7d71"));
        colorPopup.open();
    }
    function applyColor() {
        const h = page.normalizeColor(hexField.text);
        if (h === "") return;
        if (page._colorKey !== "") page.setDeco(page._colorKey, h);
        colorPopup.close();
    }

    Popup {
        id: colorPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 340
        padding: 14
        modal: true
        dim: true
        focus: true
        onOpened: hexField.forceInput()
        background: Rectangle {
            color: Cc.theme.bgSurface || Cc.theme.bgBase
            radius: 10
            border.width: 1
            border.color: Cc.alpha(Cc.theme.textPrimary, 0.18)
        }
        contentItem: ColumnLayout {
            spacing: 10
            Text {
                text: Tr.maybe("Choose a colour")
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            Rectangle {
                Layout.fillWidth: true
                height: 30
                radius: 6
                color: page.normalizeColor(hexField.text) || "transparent"
                border.width: 1
                border.color: Cc.alpha(Cc.theme.textPrimary, 0.2)
            }
            CcField {
                id: hexField
                Layout.fillWidth: true
                placeholder: "#rrggbb, #rgb or rgb(r, g, b)"
                onAccepted: page.applyColor()
            }
            Text {
                text: Tr.maybe("Theme colours and recent picks")
                color: Cc.theme.textMuted
                font.family: Cc.sans
                font.pixelSize: 10
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: page.colorSwatches
                    Rectangle {
                        width: 26; height: 26; radius: 6
                        color: modelData
                        border.width: 1
                        border.color: Cc.alpha(Cc.theme.textPrimary, 0.25)
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: hexField.text = modelData
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                CcButton {
                    text: "Pick on screen"; icon: "\u25C9"
                    onClicked: { colorPopup.close(); page.extractColor(page._colorKey) }
                }
                Item { Layout.fillWidth: true }
                CcButton { text: "Cancel"; onClicked: colorPopup.close() }
                CcButton { text: "Use colour"; primary: true; onClicked: page.applyColor() }
            }
        }
    }

    readonly property string layoutStr: page.labVal("titlebarLayout", "icon:iconify,max,close")
    function pick(which, palKey, fallback) { var v = page.dval(which, ""); if (v !== "") return v; var t = Cc.theme || ({}); return t[palKey] || fallback }
    function iconsFor(id) { switch(id){case "icon":return"\u{F0141}";case "menu":return"\u{F035C}";case "iconify":return"\u{F0166}";case "max":return"\u{F0414}";case "close":return"\u{F0156}";case "shade":return"\u{F037D}";case "desk":return"\u{F0231}";default:return"\u{F0141}"} }
    function inkFor(id) { return id === "close" ? page.pick("window.active.button.close.unpressed.image.color","accentRed","#c8323e") : page.pick("window.active.button.unpressed.image.color","textPrimary","#1a232d") }

    actions: [
        CcButton { text: "Reset"; icon: "\u{F0450}"; onClicked: page.clearDeco() },
        CcButton { text: "Apply"; icon: "\u{F0459}"; primary: true; onClicked: page.regenerate() }
    ]

    // LIVE PREVIEW (inline, no custom component)
    CcSection { title: "Preview"
        Rectangle { Layout.fillWidth: true; height: 78; radius: Number(page.labVal("rounding",12))||12
            color: page.pick("window.active.title.bg.color","bgBase","#f0f7f4"); border.width: Number(page.dval("border.width", page.labVal("borderSize",2)))||2; border.color: page.pick("window.active.border.color","accentPrimary","#1c7d71")
            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; height: 30; color: "transparent"
                RowLayout { anchors.fill: parent; anchors.margins: 4; spacing: 4
                    Text { text: Tr.maybe("icon"); color: page.pick("window.active.button.unpressed.image.color","textPrimary","#1a232d"); font.pixelSize: 10 }
                    Text { Layout.fillWidth: true; text: Tr.maybe(page.labVal("showTitle",true) ? "Window title" : ""); color: page.pick("window.active.label.text.color","textPrimary","#1a232d"); font.pixelSize: 11; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8) }
                    Text { text: Tr.maybe("\u{2014}"); color: page.pick("window.active.button.unpressed.image.color","textPrimary","#1a232d"); font.pixelSize: 11 }
                    Text { text: Tr.maybe("\u{25A1}"); color: page.pick("window.active.button.unpressed.image.color","textPrimary","#1a232d"); font.pixelSize: 11 }
                    Text { text: Tr.maybe("\u{2715}"); color: page.pick("window.active.button.close.unpressed.image.color","accentRed","#c8323e"); font.pixelSize: 11 }
                }
            }
        }
    }

    // BUTTONS
    CcSection { title: "Buttons"; hint: "labwc <titlebar><layout>: identifiers icon, menu, iconify, max, close, shade, desk; commas = within a section, colon = left/right split. 'icon' = window icon."
        CcField { Layout.fillWidth: true; placeholder: "icon:iconify,max,close"; text: page.labVal("titlebarLayout", "icon:iconify,max,close"); onAccepted: page.setLab("titlebarLayout", text) }
        CcNote { text: "Edit the layout string; drag not available in this QML environment." }
        CcToggle { title: "Show window title"; checked: !!page.labVal("showTitle", true); onToggled: v => page.setLab("showTitle", v) }
        CcToggle { title: "Keep border when undecorated"; checked: !!page.labVal("keepBorder", true); onToggled: v => page.setLab("keepBorder", v) }
        CcChoice { options: [ {key:"titlebar",label:"titlebar"}, {key:"none",label:"none"} ]; current: page.labVal("maximizedDecoration", "titlebar"); onChosen: k => page.setLab("maximizedDecoration", k) }
        CcToggle { title: "Drop shadows"; checked: !!page.labVal("dropShadows", false); onToggled: v => page.setLab("dropShadows", v) }
    }

    // SHAPE
    CcSection { title: "Shape"
        CcSlider { title: "Button width"; from: 8; to: 48; step: 1; unit: " px"; value: Number(page.dval("window.button.width", 26)); onCommitted: v => page.setDeco("window.button.width", v) }
        CcSlider { title: "Button height"; from: 8; to: 48; step: 1; unit: " px"; value: Number(page.dval("window.button.height", 26)); onCommitted: v => page.setDeco("window.button.height", v) }
        CcSlider { title: "Button spacing"; from: 0; to: 24; step: 1; unit: " px"; value: Number(page.dval("window.button.spacing", 4)); onCommitted: v => page.setDeco("window.button.spacing", v) }
        CcSlider { title: "Button hover corner radius"; from: 0; to: 24; step: 1; unit: " px"; value: Number(page.dval("window.button.hover.bg.corner-radius", 0)); onCommitted: v => page.setDeco("window.button.hover.bg.corner-radius", v) }
        CcSlider { title: "Titlebar padding width"; from: 0; to: 32; step: 1; unit: " px"; value: Number(page.dval("window.titlebar.padding.width", 0)); onCommitted: v => page.setDeco("window.titlebar.padding.width", v) }
        CcSlider { title: "Titlebar padding height"; from: 0; to: 32; step: 1; unit: " px"; value: Number(page.dval("window.titlebar.padding.height", 0)); onCommitted: v => page.setDeco("window.titlebar.padding.height", v) }
        CcSlider { title: "Window corner radius"; from: 0; to: 40; step: 1; unit: " px"; value: Number(AequalynSettings.rounding); onCommitted: v => { AequalynSettings.apply("rounding", v); page.regenerate() } }
        CcSlider { title: "Border width"; from: 0; to: 12; step: 1; unit: " px"; value: Number(page.dval("border.width", page.labVal("borderSize", 2))); onCommitted: v => page.setDeco("border.width", v) }
    }

    // COLORS (CcField + CcButton per field: ⦿ extract + ▣ pick-color + paste)
    function colorRow(key, note) { return key }
    CcSection { title: "Colors"; hint: "\u25C9 extracts a pixel on screen; \u25A3 opens the colour chooser; type/paste #hex, #rgb or rgb(). Empty = inherit theme."
        // titlebar base active
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.active.title.bg.color", ""); onAccepted: page.setDeco("window.active.title.bg.color", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.active.title.bg.color") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.active.title.bg.color") }
        }
        CcNote { text: "Titlebar base (active)." }
        // titlebar accent gradient target
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.active.title.bg.colorTo", ""); onAccepted: page.setDeco("window.active.title.bg.colorTo", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.active.title.bg.colorTo") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.active.title.bg.colorTo") }
        }
        CcNote { text: "Titlebar accent-gradient target (active)." }
        // titlebar base inactive
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.inactive.title.bg.color", ""); onAccepted: page.setDeco("window.inactive.title.bg.color", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.inactive.title.bg.color") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.inactive.title.bg.color") }
        }
        CcNote { text: "Titlebar base (inactive)." }
        // active border
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.active.border.color", ""); onAccepted: page.setDeco("window.active.border.color", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.active.border.color") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.active.border.color") }
        }
        CcNote { text: "Active border." }
        // inactive border
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.inactive.border.color", ""); onAccepted: page.setDeco("window.inactive.border.color", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.inactive.border.color") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.inactive.border.color") }
        }
        CcNote { text: "Inactive border." }
        // active label
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.active.label.text.color", ""); onAccepted: page.setDeco("window.active.label.text.color", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.active.label.text.color") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.active.label.text.color") }
        }
        CcNote { text: "Active title text." }
        // inactive label
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.inactive.label.text.color", ""); onAccepted: page.setDeco("window.inactive.label.text.color", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.inactive.label.text.color") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.inactive.label.text.color") }
        }
        CcNote { text: "Inactive title text." }
        // button icons active
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.active.button.unpressed.image.color", ""); onAccepted: page.setDeco("window.active.button.unpressed.image.color", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.active.button.unpressed.image.color") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.active.button.unpressed.image.color") }
        }
        CcNote { text: "Button icons (active)." }
        // button icons inactive
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.inactive.button.unpressed.image.color", ""); onAccepted: page.setDeco("window.inactive.button.unpressed.image.color", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.inactive.button.unpressed.image.color") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.inactive.button.unpressed.image.color") }
        }
        CcNote { text: "Button icons (inactive)." }
        // close icon
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.active.button.close.unpressed.image.color", ""); onAccepted: page.setDeco("window.active.button.close.unpressed.image.color", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.active.button.close.unpressed.image.color") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.active.button.close.unpressed.image.color") }
        }
        CcNote { text: "Close button icon (active)." }
        // hover bg
        RowLayout { Layout.fillWidth: true
            CcField { Layout.fillWidth: true; placeholder: "inherit theme"; text: page.dval("window.button.hover.bg.color", ""); onAccepted: page.setDeco("window.button.hover.bg.color", text) }
            CcButton { text: "\u25C9"; onClicked: page.extractColor("window.button.hover.bg.color") }
            CcButton { text: "\u25A3"; onClicked: page.pickColor("window.button.hover.bg.color") }
        }
        CcNote { text: "Button hover background." }
    }
}
