// A small terminal being typed in, for the Terminal cursor page: the light, the trail and the
// halo as the terminals draw them (bin/aequalyn-terminal-cursor in the core repo has their
// shader). The trails and halos are the mouse cursor's own drawings (plugins/plume/js).
import QtQuick
import "root:/settings/TerminalCursor.js" as TerminalCursor
import "root:/plugins/plume/js/Paint.js" as Paint
import "root:/plugins/plume/js/Colors.js" as Colors
import "root:/plugins/plume/js/Ink.js" as Ink

Canvas {
    id: art

    property var cfg: TerminalCursor.clean(null)
    property var colors: ({})       // accent, palette, border, custom, custom2: [r, g, b]
    property color ink: "white"
    property color quiet: "gray"
    property color paper: "black"
    property string font: "monospace"
    property bool live: false

    readonly property var lines: ["~ $ aequalyn", "", "~ $ echo \"a light for every letter\"", "a light for every letter", "~ $ "]
    // the way the cursor goes, in letters: typing a line, a jump up, typing, a jump back
    readonly property var steps: {
        const out = []
        for (let x = 4; x <= 34; x++) out.push([x, 2])
        for (let i = 0; i < 9; i++) out.push([34, 2])
        for (let i = 0; i < 9; i++) out.push([4, 4])
        for (let x = 4; x <= 12; x++) out.push([x, 0])
        for (let i = 0; i < 9; i++) out.push([12, 0])
        return out
    }
    property real t: 1.9
    property var mem: ({})
    property real last: 0

    renderTarget: Canvas.Image
    readonly property string key: JSON.stringify([cfg, colors, width, height, String(ink), String(paper)])
    onKeyChanged: { mem = ({}); requestPaint() }
    onVisibleChanged: if (visible) requestPaint()
    Timer {
        interval: 33; repeat: true
        running: art.live && art.visible && art.cfg.on
        onTriggered: { art.t += 0.033; art.requestPaint() }
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        if (width < 40 || height < 40) return
        const row = Math.min(height / 6.4, width / 26), px = Math.round(row * 0.72)
        ctx.font = px + "px '" + art.font + "'"
        ctx.textBaseline = "middle"
        const cell = ctx.measureText("m").width
        const left = Math.max(row, (width - cell * 40) / 2), top = (height - row * 5) / 2
        const beat = 0.085, n = art.steps.length
        const at = i => { const s = art.steps[((i % n) + n) % n]; return { x: left + (s[0] + 0.5) * cell, y: top + (s[1] + 0.5) * row } }
        const now = Math.floor(art.t / beat), into = art.t - now * beat
        const head = at(now), c = art.cfg
        // how long the cursor has stood still
        let still = into
        for (let i = 1; i < 20 && at(now - i).x === head.x && at(now - i).y === head.y; i++) still += beat
        const lit = 1 - Math.max(0, Math.min(1, (still - 0.45) / 0.55))
        const pal = Object.assign({}, art.colors, { speed: 0.5, time: art.t })
        const tone = u => Colors.at(c.colorMode, u, pal)

        // the letters, the near ones in the light's colour
        const base = [art.ink.r * 255, art.ink.g * 255, art.ink.b * 255], dim = [art.quiet.r * 255, art.quiet.g * 255, art.quiet.b * 255]
        for (let l = 0; l < art.lines.length; l++) for (let i = 0; i < art.lines[l].length; i++) {
            const x = left + i * cell, y = top + (l + 0.5) * row
            const far = Math.hypot((x + cell / 2 - head.x) / (c.lanternReach * cell), (y - head.y) / (Math.max(1.7, c.lanternReach * 0.22) * row))
            const k = c.on && c.lantern ? lit * c.lanternStrength / 100 * Math.max(0, 1 - far) : 0
            ctx.fillStyle = Ink.css(Ink.mix(i < 3 && l !== 3 ? dim : base, tone(far * 0.5), Math.min(1, k * 1.4)), 1)
            ctx.fillText(art.lines[l][i], x, y)
        }

        if (c.on) {
            // the path of the last moments, newest first
            const life = c.trailLife / 100, pts = []
            for (let u = 0; u <= life; u += 0.02) {
                const f = (art.t - u) / beat, i = Math.floor(f), a = at(i - 1), b = at(i), m = Math.min(1, (f - i) * 1.6)
                pts.push({ x: a.x + (b.x - a.x) * m, y: a.y + (b.y - a.y) * m, t: u / life })
            }
            const moved = pts.length > 1 ? Math.hypot(pts[0].x - pts[1].x, pts[0].y - pts[1].y) : 0
            const dt = Math.max(0, Math.min(0.1, art.t - art.last))
            art.last = art.t
            Paint.frame(ctx, {
                cfg: Object.assign({}, c, { trailSize: c.trailSize / 100 * row, haloSize: c.haloSize / 100 * row, findSize: 10,
                                            haloShow: "always", haloStrength: c.haloStrength * (c.haloShow === "always" ? 1 : lit) }),
                pts, x: pts[0].x, y: pts[0].y, here: true, w: width, h: height, colors: art.colors, time: art.t,
                dt, moved, speed: 0.5, still: 0, findAge: 99, mem: art.mem })
            if (c.embers) for (let i = 0; i < 9; i++) {
                const u = (art.t * 1.1 + i * 0.37) % 1, born = at(now - Math.floor(u * 8)), sway = Math.sin(i * 5.1 + u * 5) * cell * 0.6
                ctx.fillStyle = Ink.css(tone(u), lit * Math.min(1, u * 8) * (1 - u))
                ctx.beginPath()
                ctx.arc(born.x + sway, born.y - row * (0.3 + 1.6 * u * (2 - u)), Math.max(0.7, row * 0.07 * (1 - 0.5 * u)), 0, Math.PI * 2)
                ctx.fill()
            }
        }

        // the cursor
        const own = c.on && ["custom", "gradient", "speed", "palette", "border"].indexOf(c.colorMode) >= 0 ? tone(0) : (art.colors.accent || base)
        ctx.fillStyle = Ink.css(own, 1)
        const x = head.x - cell / 2, y = head.y - row / 2
        if (c.shape === "beam") ctx.fillRect(x, y, Math.max(2, cell * 0.16), row)
        else if (c.shape === "underline") ctx.fillRect(x, y + row * 0.88, cell, Math.max(2, row * 0.1))
        else ctx.fillRect(x, y, cell, row)
    }
}
