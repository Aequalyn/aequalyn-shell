// Per-app window rules on niri: a list of rules, each matching windows by
// app id and/or title (regular expressions, as niri takes them) and setting
// how those windows open and look. aequalyn-niri-rules keeps the list in
// settings.json (niri.windowRules) and renders window-rules.kdl, included
// after Aequalyn's built-in rules so these run last and win.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/i18n"
import ".."

CcPage {
    id: page
    title: "Window rules"
    sub: "How specific apps open: floating, on a screen, at a size, with blur. Rules run top to bottom; later ones win."

    property var rules: []
    property string error: ""
    property bool savePending: false
    readonly property var triOptions: [
        { key: "", label: "Not set" }, { key: "true", label: "On" }, { key: "false", label: "Off" }
    ]

    function blank() {
        return { appId: "", title: "", excludeAppId: "", excludeTitle: "",
                 floatingOnly: null, activeOnly: null,
                 floating: null, maximized: null, maximizedToEdges: null,
                 fullscreen: null, focused: null, display: "", width: 0, height: 0, opacity: 0,
                 workspace: "", output: "", blur: false, blockOut: false,
                 drawBorderWithBackground: null, blurXray: null,
                 cornerRadius: 0, scrollFactor: 0, minWidth: 0, maxWidth: 0, minHeight: 0, maxHeight: 0,
                 blurNoise: 0, blurSaturation: 0, variableRefreshRate: false,
                 floatingAnchor: "", floatingX: 32, floatingY: 32 };
    }
    function tri(v) { return v === true ? "true" : v === false ? "false" : ""; }
    function untri(k) { return k === "true" ? true : k === "false" ? false : null; }
    function hasMatcher(r) {
        return !!(r.appId || r.title || r.excludeAppId || r.excludeTitle
                  || r.floatingOnly !== null && r.floatingOnly !== undefined
                  || r.activeOnly !== null && r.activeOnly !== undefined);
    }

    function commit() {
        if (saveProc.running) { page.savePending = true; return; }
        page.savePending = false;
        saveProc.command = ["aequalyn-niri-rules", "set", JSON.stringify(page.rules)];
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
        command: ["aequalyn-niri-rules", "list"]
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
        text: "App id and title are regular expressions — niri's pick-window message shows a window's own, and ^…$ means an exact match. Both together must match; either alone is enough. An exclusion takes matching windows back out, and floating/active choices match the window as it is now. Only the settings you change are written, so “Off” here means niri sets it false, not “leave it alone”. New windows only: rules for opening apply when a window first opens."
    }

    Repeater {
        model: page.rules
        delegate: CcSection {
            required property var modelData
            required property int index
            title: Tr.t("Rule %1", [index + 1])
            hint: page.hasMatcher(modelData) ? ""
                  : "Needs something to match on — an app id, a title, an exclusion, or a floating/active choice. Without one this rule is not saved."

            CcRow {
                title: "App id"
                CcField {
                    Layout.fillWidth: true; placeholder: "^firefox$"
                    text: modelData.appId
                    onAccepted: page.setField(index, "appId", text)
                }
            }
            CcRow {
                title: "Window title"
                CcField {
                    Layout.fillWidth: true; placeholder: "Picture-in-Picture"
                    text: modelData.title
                    onAccepted: page.setField(index, "title", text)
                }
            }
            CcRow {
                title: "Except app id"
                CcField {
                    Layout.fillWidth: true; placeholder: "^org\\.telegram\\.desktop$"
                    text: modelData.excludeAppId
                    onAccepted: page.setField(index, "excludeAppId", text)
                }
            }
            CcRow {
                title: "Except title"
                CcField {
                    Layout.fillWidth: true; placeholder: "^Media viewer$"
                    text: modelData.excludeTitle
                    onAccepted: page.setField(index, "excludeTitle", text)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Floating windows only"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.floatingOnly)
                    onChosen: key => page.setField(index, "floatingOnly", page.untri(key))
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Active windows only"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.activeOnly)
                    onChosen: key => page.setField(index, "activeOnly", page.untri(key))
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Floating"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.floating)
                    onChosen: key => page.setField(index, "floating", page.untri(key))
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Maximized"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.maximized)
                    onChosen: key => page.setField(index, "maximized", page.untri(key))
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Maximized to the edges"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.maximizedToEdges)
                    onChosen: key => page.setField(index, "maximizedToEdges", page.untri(key))
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Fullscreen"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.fullscreen)
                    onChosen: key => page.setField(index, "fullscreen", page.untri(key))
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Focus when it opens"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.focused)
                    onChosen: key => page.setField(index, "focused", page.untri(key))
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Display"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: [{ key: "", label: "Not set" }, { key: "normal", label: "Normal" },
                              { key: "tabbed", label: "Tabbed" }]
                    current: modelData.display || ""
                    onChosen: key => page.setField(index, "display", key)
                }
            }
            CcRow {
                title: "Open on workspace"
                CcField {
                    Layout.fillWidth: true; placeholder: "chat"
                    text: modelData.workspace
                    onAccepted: page.setField(index, "workspace", text)
                }
            }
            CcRow {
                title: "Open on screen"
                CcField {
                    Layout.fillWidth: true; placeholder: "eDP-1"
                    text: modelData.output
                    onAccepted: page.setField(index, "output", text)
                }
            }
            CcSlider { title: "Column width"; value: modelData.width || 0; from: 0; to: 100; step: 1; unit: "%"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "width", Math.round(v)) }
            CcSlider { title: "Window height"; value: modelData.height || 0; from: 0; to: 100; step: 1; unit: "%"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "height", Math.round(v)) }
            CcSlider { title: "Opacity"; value: modelData.opacity || 0; from: 0; to: 100; step: 5; unit: "%"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "opacity", Math.round(v)) }
            CcSlider { title: "Corner radius"; value: modelData.cornerRadius || 0; from: 0; to: 64; step: 1; unit: " px"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "cornerRadius", Math.round(v)) }
            CcSlider { title: "Scroll speed"; value: modelData.scrollFactor || 0; from: 0; to: 300; step: 5; unit: "%"; zeroText: "Default"
                       sub: "How fast this app scrolls, compared with your usual speed."
                       onCommitted: v => page.setField(index, "scrollFactor", Math.round(v)) }
            CcSlider { title: "Minimum width"; value: modelData.minWidth || 0; from: 0; to: 2000; step: 50; unit: " px"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "minWidth", Math.round(v)) }
            CcSlider { title: "Maximum width"; value: modelData.maxWidth || 0; from: 0; to: 2000; step: 50; unit: " px"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "maxWidth", Math.round(v)) }
            CcSlider { title: "Minimum height"; value: modelData.minHeight || 0; from: 0; to: 2000; step: 50; unit: " px"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "minHeight", Math.round(v)) }
            CcSlider { title: "Maximum height"; value: modelData.maxHeight || 0; from: 0; to: 2000; step: 50; unit: " px"; zeroText: "Default"
                       onCommitted: v => page.setField(index, "maxHeight", Math.round(v)) }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Draw border with background"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: page.triOptions
                    current: page.tri(modelData.drawBorderWithBackground)
                    onChosen: key => page.setField(index, "drawBorderWithBackground", page.untri(key))
                }
            }
            CcToggle { title: "Variable refresh rate"; sub: "Lets a variable-refresh screen refresh with this window."
                       checked: !!modelData.variableRefreshRate
                       onToggled: v => page.setField(index, "variableRefreshRate", v) }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 180
                    text: "Floating position"
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
                CcChoice {
                    Layout.fillWidth: true
                    options: [{ key: "", label: "Not set" }, { key: "top-left", label: "Top left" },
                              { key: "top-right", label: "Top right" }, { key: "bottom-left", label: "Bottom left" },
                              { key: "bottom-right", label: "Bottom right" }, { key: "top", label: "Top" },
                              { key: "bottom", label: "Bottom" }, { key: "left", label: "Left" }, { key: "right", label: "Right" }]
                    current: modelData.floatingAnchor || ""
                    onChosen: key => page.setField(index, "floatingAnchor", key)
                }
            }
            CcSlider { title: "Floating offset X"; value: modelData.floatingX === undefined ? 32 : modelData.floatingX; from: 0; to: 1000; step: 16; unit: " px"
                       onCommitted: v => page.setField(index, "floatingX", Math.round(v)) }
            CcSlider { title: "Floating offset Y"; value: modelData.floatingY === undefined ? 32 : modelData.floatingY; from: 0; to: 1000; step: 16; unit: " px"
                       onCommitted: v => page.setField(index, "floatingY", Math.round(v)) }
            CcToggle { title: "Blur behind the window"; checked: !!modelData.blur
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
            CcToggle { title: "Hide from screen capture"; sub: "Blocked out of screencasts, for password managers and messengers."
                       checked: !!modelData.blockOut
                       onToggled: v => page.setField(index, "blockOut", v) }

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
        text: "Add a window rule"; icon: "\u{F0415}"; primary: true
        onClicked: {
            const next = JSON.parse(JSON.stringify(page.rules));
            next.push(page.blank());
            page.rules = next;
        }
    }

    CcNote {
        text: "Rules are written to ~/.config/niri/aequalyn/window-rules.kdl and included after Aequalyn's built-in rules, so yours win over them. For rules by hand (more matchers and settings than this page has), edit ~/.config/niri/config.kdl directly."
    }
}
