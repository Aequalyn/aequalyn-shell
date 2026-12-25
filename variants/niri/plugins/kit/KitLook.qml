// The looks a surface can wear, for a split plugin's display half, which may not import
// root:/style: the bar's, a dock's, the panels', Showcase's cards', the theme's plain one, or
// one of the plugin's own. Paint it with KitPanelBody.
//
//   KitPanelBody { look: KitLook.of("dock"); theme: KitLook.palette("dock", root.theme) }
//   KitLook.settings.surface.options       // [{ key, label, about }]; or .range, .bool, .color
//   KitLook.clean({ ends: "arrow", surface: "frost" })     // a look of the plugin's own, checked
//
// With one look everywhere on, the bar, docks and panels give the look they wear then.
pragma Singleton

import QtQuick
import Quickshell
import "root:/settings"
import "root:/style/Style.js" as Style
import "root:/style/Follow.js" as Follow
import "root:/style/live/Live.js" as Moves

Singleton {
    id: root

    readonly property var sources: [
        { key: "theme", label: "The theme" }, { key: "bar", label: "The bar" }, { key: "panels", label: "The panels" },
        { key: "dock", label: "The dock" }, { key: "showcase", label: "Showcase" }
    ]
    readonly property var words: ({
        right: "To the right", left: "To the left", both: "Both", none: "None", edge: "The screen's edge", windows: "The windows",
        solid: "Solid", gradient: "Gradient", glass: "Glass", accent: "Accent", palette: "Next colour", border: "Window borders",
        spectrum: "All the theme's", lighter: "Lighter", darker: "Darker", stripes: "Stripes", dots: "Dots", grid: "Grid",
        flat: "Flat", raised: "Raised", sunken: "Sunken", subtle: "Subtle", text: "Text", custom: "Own colour",
        soft: "Soft", strong: "Strong", dark: "Dark",
        slow: "Slow", normal: "Normal", fast: "Fast"
    })
    readonly property var settings: {
        const lists = { ends: Style.ends, surface: Style.surfaces, lines: Style.lines, ornaments: Style.ornaments };
        const out = {};
        for (const k of Style.keys) {
            const s = Style.settings[k], l = lists[k];
            out[k] = Object.assign({}, s);
            if (s.options) out[k].options = s.options.map(o => ({ key: o, label: l ? l.labels[o] : k.indexOf("live") === 0 && (o === "none" || Moves.kinds[o]) ? Moves.label(o) : root.words[o] || o, about: l && l.abouts[o] || (k.indexOf("live") === 0 ? Moves.about(o) : "") }));
        }
        out.radius = { range: [0, 32], fallback: 16 };
        out.opacity = { range: [0, 100], fallback: 100 };
        return out;
    }
    // does a setting change anything in this look
    function counts(key, look) {
        const l = look || {};
        if (key === "pointing") return Style.pointingEnds.indexOf(l.ends) >= 0;
        if (key === "radius") return l.ends === "rounded";
        if (key === "gradientTo" || key === "gradientAcross") return l.fill === "gradient" && Style.noGradient.indexOf(l.surface) < 0;
        if (key === "pattern") return Style.noTexture.indexOf(l.surface) < 0;
        if (key === "depth") return Style.noDepth.indexOf(l.surface) < 0;
        if (key === "border" || key === "outlineGradient") return l.lines !== "none" && Style.colorlessLines.indexOf(l.lines) < 0;
        if (key === "borderColor") return root.counts("border", l) && l.border === "custom";
        if (key === "borderWidth") return l.lines !== "none" && Style.widthlessLines.indexOf(l.lines) < 0;
        if (key === "outlineGradientTo") return root.counts("outlineGradient", l) && l.outlineGradient === true;
        if (key === "shadowColor") return l.shadow !== "none";
        if (key === "liveLines") return l.lines !== "none";
        if (key === "liveOrnaments") return l.ornaments !== "none";
        if (key === "liveSurface") return Style.noFill.indexOf(l.surface) < 0;
        if (key === "liveSpeed" || key === "liveStrength") return Style.isLive(l);
        return true;
    }
    function clean(l) {
        const out = Style.clean(l || {});
        const n = (v, lo, hi, d) => typeof v === "number" && isFinite(v) ? Math.max(lo, Math.min(hi, Math.round(v))) : d;
        out.radius = n(l && l.radius, 0, 32, 16);
        out.opacity = n(l && l.opacity, 0, 100, 100);
        return out;
    }

    readonly property var plain: root.clean({})
    readonly property var panels: AequalynSettings.panelStyle("")
    readonly property var showcase: {
        const s = KitFollow.showcase;
        const from = s ? Follow.fromCard(s.cfg, KitFollow.edge) : null;
        return from ? from.style : root.plain;
    }
    // a look by its source's name; the theme's plain one for a name that is none
    function of(which) {
        return which === "bar" ? KitFollow.barSource.style : which === "dock" ? KitFollow.dockSource.style
             : which === "panels" ? root.panels : which === "showcase" ? root.showcase : root.plain;
    }
    // the colours that go with it, under the theme's names: the bar and the docks can have
    // colours of their own, the rest has the theme's
    function mix(a, b, t) {
        const x = Qt.color(a), y = Qt.color(b);
        return Qt.rgba(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t, x.b + (y.b - x.b) * t, 1);
    }
    function palette(which, theme) {
        const c = which === "bar" || which === "dock" ? KitFollow.colors("plugin", which) : null;
        if (!c || !theme) return theme;
        return { bgBase: c.bg, bgSurface: root.mix(c.bg, c.fg, 0.06), bgHover: root.mix(c.bg, c.fg, 0.1), bgSelected: root.mix(c.bg, c.fg, 0.14),
                 bgBorder: root.mix(c.bg, c.fg, 0.2), textPrimary: c.fg, textSecondary: root.mix(c.fg, c.bg, 0.2), textMuted: root.mix(c.fg, c.bg, 0.4),
                 accentPrimary: c.ac, accentRed: c.hot, accentCyan: theme.accentCyan, accentGreen: theme.accentGreen,
                 accentOrange: theme.accentOrange, borderColors: c.borders || [] };
    }
}
