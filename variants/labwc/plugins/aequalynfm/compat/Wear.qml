pragma Singleton

// What Aequalyn FM wears (Control Center -> Files, style/FilesLook.js), live: the look of the
// panels, the bar, a dock or the cursor, or its own, and the colors that go with it.
import QtQuick
import Quickshell
import "root:/settings"
import "root:/theme-switcher" as Aeq
import "root:/plugins/kit"
import "root:/style/ConsoleLook.js" as ConsoleLook
import "root:/style/FilesLook.js" as FilesLook
import "root:/style/Follow.js" as Follow

Singleton {
    id: wear

    readonly property var cfg: AequalynSettings.filesCfg
    readonly property var size: FilesLook.sizes[wear.cfg.density]
    readonly property real motion: wear.cfg.speed / 100

    // the bar's, a dock's or the cursor's, with all they have that a panel does not
    function whole(style) { return ConsoleLook.withExtras(AequalynSettings.cleanPanelLook(style), style) }
    // null: the plain window
    readonly property var look: {
        const c = wear.cfg
        if (c.look === "plain") return null
        if (c.look === "bar") return wear.whole(KitFollow.barSource.style)
        if (c.look === "dock") return wear.whole(KitFollow.dockSource.style)
        if (c.look === "cursor" && KitFollow.plume)
            return wear.whole(Follow.fromCursor(KitFollow.plume.worn || KitFollow.plume.cfg, "top").style)
        if (c.look === "own")
            return ConsoleLook.withExtras(AequalynSettings.panelStyle("files"), (AequalynSettings.panelLookCfg || {}).files)
        return AequalynSettings.panelStyle(null)
    }
    readonly property int corner: FilesLook.corner(wear.look)

    // each color read here, so a theme change is seen at once
    readonly property var plain: ({
        bgBase: Aeq.Theme.bgBase, bgSurface: Aeq.Theme.bgSurface, textPrimary: Aeq.Theme.textPrimary,
        textMuted: Aeq.Theme.textMuted, accentPrimary: Aeq.Theme.accentPrimary, accentCyan: Aeq.Theme.accentCyan,
        accentGreen: Aeq.Theme.accentGreen, accentOrange: Aeq.Theme.accentOrange, accentRed: Aeq.Theme.accentRed,
        borderColors: Aeq.Theme.borderColors
    })
    // null: the theme's own, every shade of it. Else { bg, surface, text, muted, accent }
    readonly property var colors: wear.cfg.colors === "theme" ? null
        : ConsoleLook.colors(wear.cfg, wear.plain, KitFollow.bar, KitFollow.dock)
    // what a painted part is painted in: the window's surface color, a step from its background,
    // so its shape is seen on it
    readonly property var bodyTheme: ConsoleLook.themed(wear.plain, ConsoleLook.colors(wear.cfg, wear.plain, KitFollow.bar, KitFollow.dock))
    // the look a part wears, or null for its plain self
    function on(part) { return wear.cfg[part] === true ? wear.look : null }

    // a menu lies on a part painted the same, so a look with no line gets a hairline there
    readonly property var menuLook: {
        const look = wear.on("onMenus")
        if (!look || (look.lines !== "none" && look.linesOpacity !== 0)) return look
        return Object.assign({}, look, { lines: "solid", border: "subtle", borderWidth: 1, outlineGradient: false, linesOpacity: 100 })
    }

    readonly property var palette: [Aeq.Theme.accentPrimary, Aeq.Theme.accentCyan, Aeq.Theme.accentGreen, Aeq.Theme.accentOrange, Aeq.Theme.accentRed]
    function folderColor(name) {
        if (wear.cfg.folderColor === "text") return Theme.text
        if (wear.cfg.folderColor === "palette" && name) return wear.palette[FilesLook.colorAt(name, wear.palette.length)]
        return Theme.accent
    }
}
