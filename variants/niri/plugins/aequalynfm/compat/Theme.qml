import QtQuick
import Quickshell
import "root:/theme-switcher" as Aeq
import "root:/settings"

pragma Singleton

Singleton {
    id: root

    readonly property var t: Aeq.Theme
    // the bar's, a dock's or your own colors, when the window wears those (Wear.qml); else the
    // theme's, each shade of it
    readonly property var worn: Wear.colors
    function blend(a, b, k) { a = Qt.color(a); b = Qt.color(b); return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1) }
    readonly property color cBase: worn ? worn.bg : t.bgBase
    readonly property color cSurface: worn ? worn.surface : t.bgSurface
    readonly property color cHover: worn ? blend(worn.bg, worn.text, 0.12) : t.bgHover
    readonly property color cSelected: worn ? blend(worn.bg, worn.text, 0.18) : t.bgSelected
    readonly property color cBorder: worn ? blend(worn.bg, worn.text, 0.2) : t.bgBorder
    readonly property color cText: worn ? worn.text : t.textPrimary
    readonly property color cSecond: worn ? blend(worn.bg, worn.text, 0.76) : t.textSecondary
    readonly property color cMuted: worn ? worn.muted : t.textMuted
    readonly property color cAccent: worn ? worn.accent : t.accentPrimary

    readonly property bool isDark: worn ? cText.hslLightness > cBase.hslLightness : t.isDark
    readonly property bool isLight: !isDark

    readonly property color bg: cBase
    readonly property color bgOpaque: cBase
    readonly property color bgHigh: cSurface
    readonly property color bgSunken: cBase
    readonly property color surfaceLow: cBase
    readonly property color surfaceHigh: cSurface
    readonly property color surfaceHighest: cHover
    readonly property color scrim: t.bgOverlay
    readonly property color outline: cBorder
    readonly property color outlineStrong: cBorder
    readonly property color divider: cBorder

    readonly property color text: cText
    readonly property color subtext: cSecond
    readonly property color subtextDim: cMuted

    readonly property color accent: cAccent
    readonly property color primary: cAccent
    readonly property color error: t.accentRed
    readonly property color accentContainer: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.18)
    readonly property color primaryContainer: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.18)
    readonly property color secondaryContainer: cHover
    readonly property color secondary: t.accentCyan
    readonly property color errorContainer: cHover
    readonly property color inverseSurface: cText
    readonly property color fgAccent: cBase
    readonly property color fgAccentContainer: cAccent
    readonly property color fgSecondaryContainer: cText
    readonly property color fgPrimary: cBase
    readonly property color fgPrimaryContainer: cAccent
    readonly property color fgSecondary: cSecond
    readonly property color fgInverseSurface: cBase
    readonly property color fgError: cBase
    readonly property color fgErrorContainer: t.accentRed
    readonly property color stateHover: cHover
    readonly property color statePressed: cSelected
    // tonal buttons rest on it, segmented groups idle on it, progress tracks run on it
    readonly property color bgSelected: cSelected
    readonly property color disabledContainer: Qt.rgba(cText.r, cText.g, cText.b, 0.12)
    readonly property color disabledContent: Qt.rgba(cText.r, cText.g, cText.b, 0.38)

    readonly property real uiScale: 1
    // Control Center -> Files -> Speed; 0 keeps everything still
    readonly property real motionScale: Wear.motion

    readonly property int radiusXs: 10
    readonly property int radiusSm: 10
    readonly property int radiusMd: 10
    readonly property int shapeLg: 10
    readonly property int shapeXl: 12
    readonly property string fontFamily: AequalynSettings.uiFont
    readonly property int fontBody: 13
    readonly property int fontLabel: 11
    readonly property int fontTitle: 14

    readonly property int durQuick: ms(120)
    readonly property int durShort: ms(140)
    readonly property int durMedium: ms(180)
    readonly property int durFastSpatial: ms(160)
    readonly property int durDefaultSpatial: ms(200)
    readonly property int durFastEffects: ms(120)
    readonly property int durDefaultEffects: ms(120)
    readonly property int durSlowEffects: ms(200)
    readonly property var curveStandard: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var curveEffects: [0.31, 0.94, 0.34, 1, 1, 1]
    readonly property var curveFastSpatial: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property var curveDefaultSpatial: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var easeEmphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var easeEmphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1]

    readonly property real jelly: 0

    function dp(px) { return Math.round(px) }
    function ms(d) { return Math.round(d * root.motionScale) }
    function rad(px) { return Math.min(10, Math.round(px)) }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    function withBlur(c) { return c }
    function axes(px, wght, rond) { return ({}) }
    function mix(a, b, k) { return a }
    function light(c) { return 0.5 }
    function on(c) { return root.light(c) > 0.55 ? "#181b1c" : "#ffffff" }
    function atTone(c, tone) { return c }
    function typeSize(role) { return Math.round(root.plainSize(role) * Wear.cfg.textSize / 100) }
    function plainSize(role) {
        if (role.indexOf("display") === 0) return 24
        if (role.indexOf("headline") === 0) return 16
        if (role.indexOf("title") === 0) return 14
        if (role.indexOf("label") === 0) return 11
        return 13
    }
    function typeWeight(role) {
        if (role.indexOf("label") === 0 || role.indexOf("title") === 0) return 600
        if (role.indexOf("headline") === 0 || role.indexOf("display") === 0) return 600
        return 400
    }
    function typeRound(role) { return 0 }
    function pill(size) { return 10 }
}
