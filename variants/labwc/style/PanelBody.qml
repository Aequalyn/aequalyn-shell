// A panel's body, painted the way the bar and the docks are (Style.js, Paint.js): its ends,
// surface, fill, lines, border, ornaments and shadow, as the panel look says (Control Center
// -> Look -> Panels, AequalynSettings.panelStyle(family)). It fills the panel's frame and
// paints inward by the room its shadow and ornaments need, at most 12 px.
import QtQuick
import "Style.js" as Style
import "Paint.js" as Paint
import "Colors.js" as Colors

Canvas {
    id: body
    property var look: ({})
    property var theme: null
    readonly property int glow: Math.min(12, Style.marginFor(body.look))
    readonly property var pal: Colors.fromTheme(body.theme ? {
        bgBase: body.theme.bgBase, textPrimary: body.theme.textPrimary,
        accentPrimary: body.theme.accentPrimary, accentCyan: body.theme.accentCyan,
        accentGreen: body.theme.accentGreen, accentOrange: body.theme.accentOrange,
        accentRed: body.theme.accentRed, borderColors: body.theme.borderColors
    } : null)
    readonly property string key: JSON.stringify([body.look, body.pal, width, height])
    onKeyChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        if (width > 2 * body.glow && height > 2 * body.glow)
        {
            const p = Style.params(body.look, body.pal, width, height, body.glow, { edge: "bottom" });
            p.endCap = 64;   // ends and corners the size they are on a bar, not stretched to the panel
            Paint.paint(ctx, p);
        }
    }
}
