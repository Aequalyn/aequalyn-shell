// A panel's body, painted the way the bar and the docks are (Style.js, Paint.js): its ends,
// surface, fill, lines, border, ornaments and shadow, as the panel look says (Control Center
// -> Look -> Panels, AequalynSettings.panelStyle(family)). Its owner sets it glow (shadow
// room, at most 12 px) beyond the frame, and reach beyond each side, where the ends are.
import QtQuick
import "Style.js" as Style
import "Paint.js" as Paint
import "Colors.js" as Colors
import "parts/Surfaces.js" as Surfaces
import "live"

Canvas {
    id: body
    property var look: ({})
    property var theme: null
    // a tall thin shape (an on-screen display pill): painted along its height, its ends at the
    // top and the bottom, and `reach` then counts from those
    property bool vertical: false
    readonly property int glow: Math.min(12, Style.marginFor(body.look))
    readonly property var pal: Colors.fromTheme(body.theme ? {
        bgBase: body.theme.bgBase, textPrimary: body.theme.textPrimary,
        accentPrimary: body.theme.accentPrimary, accentCyan: body.theme.accentCyan,
        accentGreen: body.theme.accentGreen, accentOrange: body.theme.accentOrange,
        accentRed: body.theme.accentRed, borderColors: body.theme.borderColors
    } : null)
    // how far in its ends reach from each side (0 for rounded and square ends): the panel
    // grows by it, so what it holds always sits inside the shape, whatever the ends
    readonly property int reach: Math.max(body.endsReach, body.ornamentReach)
    readonly property int endsReach: ["rounded", "square"].indexOf(body.look.ends || "rounded") >= 0 ? 0
        : Math.ceil(Paint.panelReach(body.look, 100000, Math.max(2, (body.vertical ? width : height) - 2 * body.glow), body.endCap))
    // ornaments that sit inside each end, as far in as they reach (parts/Ornaments.js), a
    // share of the thickness they are sized by (endCap on a panel)
    readonly property int ornamentReach: Math.ceil(body.endCap * ({ scrolls: 0.66, crown: 0.78, laurels: 1.0, chevrons: 0.46 }[body.look.ornaments] || 0))
    property int endCap: 48      // (a small card asks for less)
    property bool floating: false   // with the accent's cap the bar and the docks can have
    // off for one that holds no words, which may be as thin as its look says
    property bool readable: true
    // the readability guard: a panel holds words, so no surface or glass leaves its fill thinner
    // than 60% of the opacity chosen for it; one with no fill at all (clear) is frosted instead
    readonly property var worn: {
        const l = Object.assign({}, body.look);
        if (!body.readable) return l;
        const S = Surfaces.byKey[l.surface] || {};
        let k = typeof S.fill === "number" ? S.fill : 1;
        if (l.fill === "glass") k *= 0.55;
        if (k <= 0) { l.surface = "frost"; k = 1; }
        if (k < 0.6) l.opacity = (typeof l.opacity === "number" ? l.opacity : 100) * 0.6 / k;
        return l;
    }
    readonly property string key: JSON.stringify([body.worn, body.pal, width, height, body.vertical, body.endCap])
    // the speed guard: painted when what it shows changes, never again just for being shown
    // (a heavy surface on a big panel takes a while to paint)
    property string paintedKey: ""
    onKeyChanged: requestPaint()
    onVisibleChanged: if (visible && body.paintedKey !== body.key) requestPaint()
    // everything the painter needs; null while there is no room for a body
    function build() {
        if (width <= 2 * body.glow || height <= 2 * body.glow) return null;
        const p = Style.params(body.worn, body.pal, width, height, body.glow, { edge: "bottom", floating: body.floating });
        p.endCap = body.endCap;   // ends keep their whole height, narrowed to endCap
        p.vertical = body.vertical;
        // how strong each part is (Control Center -> Look -> Panels)
        p.surfaceAlpha = (body.look.surfaceOpacity ?? 100) / 100;
        p.linesAlpha = (body.look.linesOpacity ?? 100) / 100;
        p.ornamentAlpha = (body.look.ornamentOpacity ?? 100) / 100;
        return p;
    }
    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const p = body.build();
        if (!p) return;
        Paint.paint(ctx, p);
        body.paintedKey = body.key;
    }
    // what moves over it (Every part -> Live)
    Loader {
        anchors.fill: parent
        active: Style.isLive(body.look)
        sourceComponent: Live {
            look: body.look
            pal: body.pal
            params: { void body.key; return body.build(); }
        }
    }
}
