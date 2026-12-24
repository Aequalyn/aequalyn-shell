import QtQuick
import "root:/plugins/aequalynfm/compat"

// a soft light in the accent that goes with the pointer over the window
Item {
    id: light

    property point at: Qt.point(0, 0)
    property bool here: false
    readonly property real across: Theme.dp(Wear.cfg.lightSize) * 2

    visible: Wear.cfg.light > 0
    clip: true

    Canvas {
        id: glow

        readonly property color ink: Theme.accent

        width: light.across
        height: light.across
        x: light.at.x - width / 2
        y: light.at.y - height / 2
        opacity: light.here ? Wear.cfg.light / 100 * 0.45 : 0
        onInkChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d"), r = width / 2;
            ctx.reset();
            const g = ctx.createRadialGradient(r, r, 0, r, r, r);
            g.addColorStop(0, Theme.alpha(glow.ink, 1));
            g.addColorStop(0.35, Theme.alpha(glow.ink, 0.45));
            g.addColorStop(1, Theme.alpha(glow.ink, 0));
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, width, height);
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durSlowEffects
            }

        }

    }

}
