// Terminal cursor: a light, a trail and a halo around the text cursor in the terminals, in the
// theme's colours, the mouse cursor's or your own (settings/TerminalCursor.js; settings.json,
// "terminalCursor"). aequalyn-terminal-cursor gives it to them, and says what each one can do.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/i18n"
import "root:/plugins/plume"
import "root:/plugins/plume/js/Ink.js" as Ink
import "root:/plugins/plume/js/Trails.js" as Trails
import "root:/plugins/plume/js/Halos.js" as Halos
import "root:/settings/TerminalCursor.js" as TerminalCursor
import ".."

CcPage {
    id: page
    title: "Terminal cursor"
    sub: "A light, a trail and a halo around the text cursor in your terminals."

    readonly property var cfg: AequalynSettings.terminalCursorCfg
    function set(key, value) { AequalynSettings.setTerminalCursor(TerminalCursor.edit(page.cfg, key, value)) }

    // the mouse cursor (Plume), when it is on
    readonly property var mouse: PlumeHost.svc
    readonly property bool follows: cfg.follow === "cursor" && !!mouse
    readonly property var worn: follows ? TerminalCursor.fromMouse(cfg, mouse.worn) : cfg

    // the terminals here, and what each can do: [{id, name, does, missing}]
    property var terminals: []
    property bool asked: false
    readonly property var used: terminals.filter(t => cfg.without.indexOf(t.id) < 0)
    readonly property bool canLight: !asked || used.some(t => t.does === "all")
    readonly property bool canTrail: canLight || used.some(t => t.does === "trail")
    Process {
        id: lister
        command: [Quickshell.env("HOME") + "/.local/bin/aequalyn-terminal-cursor", "list"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.terminals = JSON.parse(text) } catch (e) { page.terminals = [] }
                page.asked = true
            }
        }
    }
    onVisibleChanged: if (visible) lister.running = true
    function about(t) {
        if (t.missing === "version") return Tr.t("Needs kitty 0.50 or newer for the light: until then, only the cursor's shape and colour")
        if (t.missing === "slangc") return Tr.t("Needs one more package for the light: until then, only the cursor's shape and colour")
        return t.does === "all" ? Tr.t("The light, the trail and the halo")
            : t.does === "trail" ? Tr.t("A trail of its own, in your colour and length") : Tr.t("The cursor's shape, blinking and colour")
    }

    function rgb(c) { return [c.r * 255, c.g * 255, c.b * 255] }
    readonly property var palette: [Cc.theme.accentPrimary, Cc.theme.accentCyan, Cc.theme.accentGreen, Cc.theme.accentOrange, Cc.theme.accentRed].map(rgb)

    stageHeight: 170
    stage: Rectangle {
        anchors.fill: parent
        radius: 14
        color: Cc.theme.bgBase
        border.width: 1
        border.color: Cc.alpha(Cc.theme.textPrimary, 0.12)
        clip: true
        TermCursorArt {
            anchors.fill: parent
            anchors.margins: 4
            cfg: page.worn
            live: page.visible
            ink: Cc.theme.textPrimary
            quiet: Cc.theme.textMuted
            paper: Cc.theme.bgBase
            font: Cc.mono
            colors: Object.assign({ accent: page.palette[0], palette: page.palette, border: page.palette.slice(0, 2) },
                                  page.follows ? page.mouse.wornColors : {},
                                  { custom: Ink.hex(page.worn.customColor), custom2: Ink.hex(page.worn.customColor2) })
        }
    }

    CcSection {
        CcToggle {
            title: "Light up the text cursor"
            sub: "Open terminals change at once, where they can. Your own settings files stay as they are: turning this off takes everything out again."
            checked: page.cfg.on
            onToggled: v => page.set("on", v)
        }
    }

    CcSection {
        visible: page.cfg.on
        title: "Terminals"
        hint: "What each one can do. A terminal turned off here keeps its own cursor."
        CcNote { visible: page.asked && page.terminals.length === 0; text: "None of the terminals this works with is installed: kitty, Ghostty, Rio, Alacritty, foot or WezTerm." }
        Repeater {
            model: page.terminals
            delegate: CcToggle {
                required property var modelData
                translated: false       // the terminal's own name; its line is translated already
                title: modelData.name
                sub: page.about(modelData)
                checked: page.cfg.without.indexOf(modelData.id) < 0
                onToggled: v => AequalynSettings.setTerminalCursor(TerminalCursor.use(page.cfg, modelData.id, v))
            }
        }
        CcButton {
            visible: page.terminals.some(t => t.missing === "slangc")
            text: installer.running ? "Installing…" : "Install shader-slang for kitty"
            icon: "\u{F01DA}"
            primary: true
            enabled: !installer.running
            onClicked: installer.running = true
        }
        // through the root gate, as the Store does it: its approval window decides
        Process {
            id: installer
            command: ["sh", "-c", 'd="$HOME/.local/state/aequalyn/gate"; mkdir -p "$d" && printf \'%s\' \'{"op":"install","packages":["shader-slang"]}\' > "$d/pkg.json"'
                      + ' && aequalyn-watchdog exec-root --as store pkg-install; r=$?; rm -f "$d/pkg.json"; exit $r']
            onExited: { lister.running = true; AequalynSettings.applyTerminalCursor() }
        }
    }

    CcSection {
        visible: page.cfg.on && page.canTrail && !!page.mouse
        title: "Look"
        hint: "The mouse cursor's trail, halo and colours, changing with them, or ones made here."
        CcChoice {
            options: [{ key: "own", label: "Made here" }, { key: "cursor", label: "Same as the mouse cursor" }]
            current: page.cfg.follow
            onChosen: k => page.set("follow", k)
        }
    }

    CcSection {
        visible: page.cfg.on && page.canLight
        title: "Lantern"
        CcToggle {
            title: "Light the letters"
            sub: "The text near the cursor takes its colour while you type."
            checked: page.cfg.lantern
            onToggled: v => page.set("lantern", v)
        }
        CcSlider {
            visible: page.cfg.lantern
            title: "How far"
            from: 2; to: 30; step: 1
            format: v => Tr.t("%1 letters", [Math.round(v)])
            value: page.cfg.lanternReach
            onCommitted: v => page.set("lanternReach", v)
        }
        CcSlider {
            visible: page.cfg.lantern
            title: "How bright"
            from: 10; to: 100; step: 5; unit: "%"
            value: page.cfg.lanternStrength
            onCommitted: v => page.set("lanternStrength", v)
        }
        CcToggle {
            title: "Embers"
            sub: "Small sparks rise from what you type."
            checked: page.cfg.embers
            onToggled: v => page.set("embers", v)
        }
    }

    CcSection {
        visible: page.cfg.on && page.canTrail && !page.follows
        title: "Trail"
        hint: "What the cursor leaves behind as it moves."
        CcSegments {
            options: TerminalCursor.choices.trail.map(k => ({ key: k, label: Trails.labels[k] }))
            current: page.cfg.trail
            onChosen: k => page.set("trail", k)
        }
        CcSlider {
            visible: page.cfg.trail !== "none"
            title: "Length"
            sub: "How long it stays."
            from: 15; to: 150; step: 5
            format: v => (v / 100).toFixed(2) + " s"
            value: page.cfg.trailLife
            onCommitted: v => page.set("trailLife", v)
        }
        CcSlider {
            visible: page.cfg.trail !== "none" && page.canLight
            title: "Thickness"
            sub: "Compared to a line of text."
            from: 10; to: 150; step: 5; unit: "%"
            value: page.cfg.trailSize
            onCommitted: v => page.set("trailSize", v)
        }
        CcSlider {
            visible: page.cfg.trail !== "none"
            title: "Strength"
            from: 10; to: 100; step: 5; unit: "%"
            value: page.cfg.trailStrength
            onCommitted: v => page.set("trailStrength", v)
        }
    }

    CcSection {
        visible: page.cfg.on && page.canLight
        title: "Halo"
        hint: "What sits around the cursor."
        CcSegments {
            visible: !page.follows
            options: TerminalCursor.choices.halo.map(k => ({ key: k, label: Halos.labels[k] }))
            current: page.cfg.halo
            onChosen: k => page.set("halo", k)
        }
        CcSlider {
            visible: !page.follows && page.cfg.halo !== "none"
            title: "Size"
            sub: "Compared to a line of text."
            from: 100; to: 1200; step: 25; unit: "%"
            value: page.cfg.haloSize
            onCommitted: v => page.set("haloSize", v)
        }
        CcSlider {
            visible: !page.follows && page.cfg.halo !== "none"
            title: "Strength"
            from: 10; to: 100; step: 5; unit: "%"
            value: page.cfg.haloStrength
            onCommitted: v => page.set("haloStrength", v)
        }
        CcChoice {
            visible: page.worn.halo !== "none"
            options: [{ key: "typing", label: "While typing" }, { key: "always", label: "Always" }]
            current: page.cfg.haloShow
            onChosen: k => page.set("haloShow", k)
        }
    }

    CcSection {
        visible: page.cfg.on && !page.follows
        title: "Colours"
        hint: "The theme's change with it. With your own, the cursor itself takes the first one."
        CcSegments {
            options: [{ key: "theme", label: "Theme" }, { key: "palette", label: "Theme palette" }, { key: "custom", label: "Custom" },
                      { key: "gradient", label: "Gradient" }, { key: "rainbow", label: "Rainbow" }, { key: "fade", label: "Drift" }]
            current: page.cfg.colorMode
            onChosen: k => page.set("colorMode", k)
        }
        Repeater {
            model: page.cfg.colorMode === "custom" ? [{ key: "customColor", label: "Color" }]
                : page.cfg.colorMode === "gradient" ? [{ key: "customColor", label: "Color" }, { key: "customColor2", label: "Second color" }] : []
            delegate: RowLayout {
                id: colorRow
                required property var modelData
                Layout.fillWidth: true
                readonly property bool ccPart: true
                spacing: 14
                Rectangle {
                    implicitWidth: 32; implicitHeight: 32; radius: 8
                    color: page.cfg[colorRow.modelData.key]
                    border.width: 1
                    border.color: Cc.alpha(Cc.theme.textPrimary, 0.25)
                }
                Text {
                    Layout.preferredWidth: 180
                    text: Tr.t(colorRow.modelData.label)
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: Cc.nameSize
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11
                }
                CcField {
                    Layout.fillWidth: true
                    placeholder: "#7aa2f7"
                    text: page.cfg[colorRow.modelData.key]
                    onAccepted: {
                        if (TerminalCursor.isHex(text.trim())) page.set(colorRow.modelData.key, text.trim())
                        text = Qt.binding(() => page.cfg[colorRow.modelData.key])
                    }
                }
            }
        }
    }

    CcSection {
        visible: page.cfg.on
        title: "Shape"
        hint: "Programs that choose a cursor of their own, editors for instance, still get it."
        CcChoice {
            options: [{ key: "", label: "As the terminal has it" }, { key: "block", label: "Block" }, { key: "beam", label: "Thin line" }, { key: "underline", label: "Underline" }]
            current: page.cfg.shape
            onChosen: k => page.set("shape", k)
        }
        CcNote { text: "Blinking" }
        CcChoice {
            options: [{ key: "", label: "As the terminal has it" }, { key: "on", label: "On" }, { key: "off", label: "Off" }]
            current: page.cfg.blink
            onChosen: k => page.set("blink", k)
        }
    }

    CcMore {
        title: "Start over"
        CcNote { text: "The look as it came. It stays on or off, in the same terminals." }
        CcButton {
            text: "Reset the look"; icon: "\u{F0450}"; danger: true
            onClicked: AequalynSettings.setTerminalCursor({ on: page.cfg.on, without: page.cfg.without })
        }
    }
}
