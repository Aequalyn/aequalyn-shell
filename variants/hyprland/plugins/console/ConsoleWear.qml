// What the console wears: the look and the colors of what it follows (style/ConsoleLook.js,
// Control Center -> Gaming console), live. The bar and the docks are not on screen in the
// gaming session, but how they look is still read: the bar's look and the panels' from the
// settings (one look everywhere included), the first dock's from docks.json.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/plugins/kit"
import "root:/style/ConsoleLook.js" as ConsoleLook
import "root:/style/Follow.js" as Follow

Scope {
    id: wear
    property var theme: null
    readonly property var cfg: AequalynSettings.consoleCfg

    property var dock: null
    FileView {
        path: Quickshell.env("HOME") + "/.config/aequalyn/docks.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: wear.dock = ConsoleLook.firstDock(text())
        onLoadFailed: wear.dock = null
    }

    // the bar's or a dock's, with all they have that a panel does not
    function whole(style) { return ConsoleLook.withExtras(AequalynSettings.cleanPanelLook(style), style) }
    // one part of the look picked in the console: its own from then on. A look of its own never
    // made starts as what it wears now, so only that part changes; one made before is kept
    function pick(key, back) {
        const cfg = Object.assign({ all: {} }, AequalynSettings.panelLookCfg || {})
        const mine = cfg.console && Object.keys(cfg.console).length > 0 ? cfg.console : wear.look
        cfg.console = Object.assign({}, mine, { [key]: ConsoleLook.nextPart(key, wear.look[key], back) })
        AequalynSettings.panelLookCfg = cfg
        AequalynSettings.setConsole("look", "own")
    }
    readonly property var look: {
        const who = ConsoleLook.leader(wear.cfg, wear.dock)
        if (who === "bar") return wear.whole(KitFollow.barSource.style)
        if (who === "dock") return wear.whole(Follow.source(wear.dock, wear.dock.edge, wear.dock.style).style)
        if (who === "own") return ConsoleLook.withExtras(AequalynSettings.panelStyle("console"), (AequalynSettings.panelLookCfg || {}).console)
        return AequalynSettings.panelStyle(null)
    }
    // each color read here, so a theme change is seen at once
    readonly property var plain: wear.theme ? ({
        bgBase: wear.theme.bgBase, bgSurface: wear.theme.bgSurface, textPrimary: wear.theme.textPrimary,
        textMuted: wear.theme.textMuted, accentPrimary: wear.theme.accentPrimary, accentCyan: wear.theme.accentCyan,
        accentGreen: wear.theme.accentGreen, accentOrange: wear.theme.accentOrange, accentRed: wear.theme.accentRed,
        borderColors: wear.theme.borderColors
    }) : null
    readonly property var colors: ConsoleLook.colors(wear.cfg, wear.plain, KitFollow.bar, wear.dock)
    readonly property var panelTheme: ConsoleLook.themed(wear.plain, wear.colors)
}
