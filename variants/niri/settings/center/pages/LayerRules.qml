// Per-surface layer rules on niri: a list of rules, each matching
// layer-shell surfaces by namespace (a regular expression, as niri takes
// them), by layer, or by startup time, and setting how those surfaces
// look. aequalyn-niri-layer-rules keeps the list in settings.json
// (niri.layerRules) and renders layer-rules.kdl, included after
// Aequalyn's built-in rules so these run last and win.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/i18n"
import ".."

CcPage {
    id: page
    title: "Layer rules"
    sub: "How panels and surfaces look: blur, opacity, shadows and capture blocking. Rules run top to bottom; later ones win."

    property var rules: []
    property string error: ""
    property bool savePending: false
    readonly property var triOptions: [
        { key: "", label: "Not set" }, { key: "true", label: "On" }, { key: "false", label: "Off" }
    ]

    function blank() {
        return { namespace: "", excludeNamespace: "", layer: "", atStartupOnly: null,
                 opacity: 0, blockOut: "", cornerRadius: 0,
                 blur: false, blurXray: null, blurNoise: 0, blurSaturation: 0,
                 shadowOn: null, shadowSoftness: 0, shadowSpread: 0, shadowOffsetY: 0,
                 shadowDrawBehind: false, shadowColor: "", shadowInactiveColor: "",
                 placeWithinBackdrop: false, babaIsFloat: false,
                 popupOpacity: 0, popupCornerRadius: 0, popupBlur: false, popupBlurXray: null,
                 popupBlurNoise: 0, popupBlurSaturation: 0 };
    }
    function tri(v) { return v === true ? "true" : v === false ? "false" : ""; }
    function untri(k) { return k === "true" ? true : k === "false" ? false : null; }
    function hasMatcher(r) {
        return !!(r.namespace || r.excludeNamespace || r.layer
                  || r.atStartupOnly !== null && r.atStartupOnly !== undefined);
    }

    function commit() {
        if (saveProc.running) { page.savePending = true; return; }
        page.savePending = false;
        saveProc.command = ["aequalyn-niri-layer-rules", "set", JSON.stringify(page.rules)];
        saveProc.running = true;
    }
    function mutate(fn) {
        const next = JSON.parse(JSON.stringify(page.rules));
        fn(next);
        page.rules = next;
        page.commit();
    }
    function setField(i, key, value) { page.mutate(next => { next[i][key] = value; }); }
    function move(i, delta) {
        page.mutate(next => {
            const j = i + delta;
            if (j < 0 || j >= next.length) return;
            const r = next.splice(i, 1)[0];
            next.splice(j, 0, r);
        });
    }

    Process {
        id: loader
        command: ["aequalyn-niri-layer-rules", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.rules = JSON.parse(String(text || "{}")).rules || []; }
                catch (e) { page.rules = []; }
            }
        }
    }
    Component.onCompleted: loader.running = true

    Process {
        id: saveProc
        stderr: StdioCollector {
            onStreamFinished: page.error = String(text || "").trim()
        }
        onExited: if (page.savePending) page.commit()
    }

    CcNote {
        visible: page.error !== ""
        color: Cc.theme.accentRed
        text: page.error
    }

    CcNote {
        text: "The namespace is a regular expression — niri's layers message lists the ones open now, and ^…$ means an exact match. Only the settings you change are written, so “Off” here means niri sets it false, not “leave it alone”."
    }

    Repeater {
        model: page.rules
        delegate: CcSection {
            required property var modelData
            required property int index
            title: Tr.t("Rule %1", [index + 1])
            hint: page.hasMatcher(modelData) ? ""
                  : "Needs something to match on — a namespace, an exclusion, a layer, or a startup choice. Without one this rule is not saved."

            CcRow {
                title: "Namespace"
                CcField {
                    Layout.fillWidth: true; placeholder: "^waybar$"
                    text: modelData.namespace
                    onAccepted: page.setField(index, "namespace", text)
                }
            }
            CcRow {
                title: "Except namespace"
                CcField {
                    Layout.fillWidth: true; placeholder: "^notifications$"
                    text: modelData.excludeNamespace
                    onAccepted: page.setField(index, "excludeNamespace", text)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Layer"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: [{ key: "", label: "Not set" }, { key: "background", label: "Background" },
                              { key: "bottom", label: "Bottom" }, { key: "top", label: "Top" },
                              { key: "overlay", label: "Overlay" }]
                    current: modelData.layer || ""
                    onChosen: key => page.setField(index, "layer", key)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "At startup only"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.atStartupOnly)
                    onChosen: key => page.setField(index, "atStartupOnly", page.untri(key))
                }
            }
            CcSlider { title: "Opacity"; value: modelData.opacity || 0; from: 0; to: 100; step: 5; unit: "%"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "opacity", Math.round(v)) }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Hide from capture"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: [{ key: "", label: "Not set" }, { key: "screencast", label: "Screencasts" },
                              { key: "screen-capture", label: "All captures" }]
                    current: modelData.blockOut || ""
                    onChosen: key => page.setField(index, "blockOut", key)
                }
            }
            CcSlider { title: "Corner radius"; value: modelData.cornerRadius || 0; from: 0; to: 64; step: 1; unit: " px"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "cornerRadius", Math.round(v)) }
            CcToggle { title: "Place within the backdrop"; sub: "For wallpaper surfaces: drawn inside the overview backdrop, without input."
                       checked: !!modelData.placeWithinBackdrop
                       onToggled: v => page.setField(index, "placeWithinBackdrop", v) }
            CcToggle { title: "Float up and down"; sub: "Niri's travelling floating surfaces."
                       checked: !!modelData.babaIsFloat
                       onToggled: v => page.setField(index, "babaIsFloat", v) }
            CcToggle { title: "Blur behind the surface"; checked: !!modelData.blur
                       onToggled: v => page.setField(index, "blur", v) }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "X-ray blur"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.blurXray)
                    onChosen: key => page.setField(index, "blurXray", page.untri(key))
                }
            }
            CcSlider { title: "Blur noise"; value: modelData.blurNoise || 0; from: 0; to: 20; step: 1; unit: "%"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "blurNoise", Math.round(v)) }
            CcSlider { title: "Blur saturation"; value: modelData.blurSaturation || 0; from: 0; to: 300; step: 10; unit: "%"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "blurSaturation", Math.round(v)) }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Shadow"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.shadowOn)
                    onChosen: key => page.setField(index, "shadowOn", page.untri(key))
                }
            }
            CcSlider { title: "Softness"; value: modelData.shadowSoftness || 0; from: 0; to: 100; step: 1; unit: " px"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "shadowSoftness", Math.round(v)) }
            CcSlider { title: "Spread"; value: modelData.shadowSpread || 0; from: 0; to: 100; step: 1; unit: " px"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "shadowSpread", Math.round(v)) }
            CcSlider { title: "Offset"; value: modelData.shadowOffsetY || 0; from: 0; to: 100; step: 1; unit: " px"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "shadowOffsetY", Math.round(v)) }
            CcToggle { title: "Draw behind windows"; checked: !!modelData.shadowDrawBehind
                       onToggled: v => page.setField(index, "shadowDrawBehind", v) }
            CcRow {
                title: "Shadow colour"; sub: "Focused windows"
                CcField {
                    Layout.fillWidth: true; placeholder: "#00000070"
                    text: modelData.shadowColor
                    onAccepted: page.setField(index, "shadowColor", text)
                }
            }
            CcRow {
                title: "Inactive shadow colour"
                CcField {
                    Layout.fillWidth: true; placeholder: "#00000070"
                    text: modelData.shadowInactiveColor
                    onAccepted: page.setField(index, "shadowInactiveColor", text)
                }
            }
            CcSlider { title: "Pop-up opacity"; value: modelData.popupOpacity || 0; from: 0; to: 100; step: 5; unit: "%"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "popupOpacity", Math.round(v)) }
            CcSlider { title: "Pop-up corner radius"; value: modelData.popupCornerRadius || 0; from: 0; to: 64; step: 1; unit: " px"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "popupCornerRadius", Math.round(v)) }
            CcToggle { title: "Blur behind pop-ups"; checked: !!modelData.popupBlur
                       onToggled: v => page.setField(index, "popupBlur", v) }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Pop-up X-ray blur"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.popupBlurXray)
                    onChosen: key => page.setField(index, "popupBlurXray", page.untri(key))
                }
            }
            CcSlider { title: "Pop-up blur noise"; value: modelData.popupBlurNoise || 0; from: 0; to: 20; step: 1; unit: "%"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "popupBlurNoise", Math.round(v)) }
            CcSlider { title: "Pop-up blur saturation"; value: modelData.popupBlurSaturation || 0; from: 0; to: 300; step: 10; unit: "%"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "popupBlurSaturation", Math.round(v)) }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                CcButton { text: "↑"; enabled: index > 0; onClicked: page.move(index, -1) }
                CcButton { text: "↓"; enabled: index < page.rules.length - 1; onClicked: page.move(index, 1) }
                Item { Layout.fillWidth: true }
                CcButton { text: "Remove rule"; danger: true; onClicked: page.mutate(next => next.splice(index, 1)) }
            }
        }
    }

    CcButton {
        text: "Add a layer rule"; icon: "\u{F0415}"; primary: true
        onClicked: {
            const next = JSON.parse(JSON.stringify(page.rules));
            next.push(page.blank());
            page.rules = next;
        }
    }

    CcNote {
        text: "Rules are written to ~/.config/niri/aequalyn/layer-rules.kdl and included after Aequalyn's built-in rules, so yours win over them. For rules by hand (more matchers and settings than this page has), edit ~/.config/niri/config.kdl directly."
    }
}
