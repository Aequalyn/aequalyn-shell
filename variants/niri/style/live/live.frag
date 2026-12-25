// What moves over a look's lines, surface or ornaments (Live.qml). `mask` is that one part,
// painted once; only the numbers below change from picture to picture, so the graphics card
// does all of the moving.
// Compiled to live.frag.qsb with:
//   /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o live.frag.qsb live.frag
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float kind;         // Live.js: kinds
    float time;         // seconds, starting again at 4096
    float travel;       // how far it has come, in px, within `period`
    float period;       // how far until it is where it began
    float strength;     // 0..1
    vec2 size;          // the picture
    vec4 box;           // the shape in it: x, y, width, height
    vec4 light;         // the colour of a light
    vec4 c0;            // the theme's colours
    vec4 c1;
    vec4 c2;
    vec4 c3;
    vec4 ground;        // over words: what they are written on; clear over a shape
};
layout(binding = 1) uniform sampler2D mask;

const float TAU = 6.2831853;

// everything here comes round again within 4096 s, so nothing jumps when time starts again
float hash(vec2 p) {
    p = mod(p, 128.0);
    return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// how far along the edge a point is, clockwise from the top left corner
float along(vec2 p, vec2 h) {
    p = clamp(p, -h, h);
    vec2 d = abs(p) - h;
    if (d.y >= d.x) return p.y < 0.0 ? p.x + h.x : 2.0 * (h.x + h.y) + h.x - p.x;
    return p.x > 0.0 ? 2.0 * h.x + p.y + h.y : 4.0 * h.x + 2.0 * h.y + h.y - p.y;
}
vec3 ramp(float t) {
    t = fract(t) * 4.0;
    if (t < 1.0) return mix(c0.rgb, c1.rgb, t);
    if (t < 2.0) return mix(c1.rgb, c2.rgb, t - 1.0);
    if (t < 3.0) return mix(c2.rgb, c3.rgb, t - 2.0);
    return mix(c3.rgb, c0.rgb, t - 3.0);
}

void main() {
    vec2 px = qt_TexCoord0 * size;
    vec2 h = box.zw * 0.5;
    vec2 p = px - box.xy - h;
    float m = texture(mask, qt_TexCoord0).a;
    vec3 col = light.rgb;
    float a = 0.0;

    if (kind < 2.5) {                                   // a light running, or sparks
        float s = along(p, h);
        if (kind < 1.5) {
            float d = mod(travel - s, period);
            a = exp(-d / clamp(period * 0.14, 20.0, 130.0)) + exp((d - period) / 5.0);
        } else {
            float d = abs(mod(s - travel, period) - period * 0.5);
            a = exp(-d * d / 9.0);
        }
        // light spreads a little past a thin line
        vec2 e = 2.5 / size;
        float g = texture(mask, qt_TexCoord0 + vec2(e.x, 0.0)).a + texture(mask, qt_TexCoord0 - vec2(e.x, 0.0)).a
                + texture(mask, qt_TexCoord0 + vec2(0.0, e.y)).a + texture(mask, qt_TexCoord0 - vec2(0.0, e.y)).a
                + texture(mask, qt_TexCoord0 + e).a + texture(mask, qt_TexCoord0 - e).a
                + texture(mask, qt_TexCoord0 + vec2(e.x, -e.y)).a + texture(mask, qt_TexCoord0 + vec2(-e.x, e.y)).a;
        m = min(1.0, m + g * 0.07);
    } else if (kind < 3.5) {                            // the theme's colours flowing
        col = ramp((along(p, h) - travel) / period);
        a = 1.0;
    } else if (kind < 4.5) {                            // breathing
        a = 0.5 - 0.5 * cos(TAU * time / 4.0);
        col = mix(c0.rgb, light.rgb, 0.4);
    } else if (kind < 5.5) {                            // an old tube, never a flash
        a = 0.25 + 0.75 * smoothstep(0.2, 0.8, noise(vec2(time * 1.5, 7.0)));
    } else if (kind < 6.5) {                            // a sheen passing
        float d = (p.x + h.x + (p.y + h.y) * 0.5) - travel + 260.0;   // it starts and ends out of sight
        a = exp(-d * d / 3600.0);
    } else if (kind < 7.5) {                            // clouds drifting
        vec2 q = px / 110.0;
        vec2 bend = vec2(noise(q * 1.3 + vec2(9.0, time / 32.0)), noise(q * 1.3 + vec2(time / 32.0, 53.0))) * 1.6;
        mat2 turn = mat2(0.8, 0.6, -0.6, 0.8);
        float n = noise(turn * q + bend + vec2(time / 16.0, time / 32.0)) * 0.55
                + noise(turn * q * 2.1 + bend * 1.5 - vec2(time / 16.0, 0.0)) * 0.3
                + noise(q * 4.3 + bend * 2.0) * 0.15;
        a = smoothstep(0.32, 0.78, n);
        col = mix(c1.rgb, c2.rgb, noise(q * 0.7 + vec2(40.0, time / 32.0)));
    } else if (kind < 8.5) {                            // waves
        float y = p.y + h.y, tall = box.w, w = 1.5;
        float t = TAU * time / 8.0;
        float y1 = tall * (0.55 + 0.10 * sin(px.x / 90.0 + t));
        float y2 = tall * (0.68 + 0.09 * sin(px.x / 64.0 - t + 1.7));
        float y3 = tall * (0.80 + 0.07 * sin(px.x / 120.0 + 2.0 * t + 4.0));
        float a1 = smoothstep(y1 - w, y1 + w, y), a2 = smoothstep(y2 - w, y2 + w, y), a3 = smoothstep(y3 - w, y3 + w, y);
        a = (a1 + a2 + a3) / 3.0;
        col = mix(c0.rgb, mix(c1.rgb, c2.rgb, a3), a2 * 0.7);
    } else if (kind < 9.5) {                            // the lines of an old screen
        float d = abs(mod(p.y + h.y - travel, period) / period - 0.5);
        float r = (p.y / box.w + 0.5) - (fract(time / 8.0) * 1.6 - 0.3);
        a = 0.45 * smoothstep(0.2, 0.35, d) + 0.75 * exp(-r * r / 0.012);
        col = mix(c0.rgb, light.rgb, 0.5);
    } else if (kind > 10.5) {                           // the theme's colours drifting through words
        col = ramp((px.x + px.y * 0.5 - travel) / period);
        a = 1.0;
    } else {                                            // twinkling
        vec2 cell = floor(px / 14.0);
        float r = hash(cell), f = (1.0 + floor(hash(cell + 31.0) * 3.0)) / 8.0;
        a = pow(0.5 + 0.5 * sin(TAU * (time * f + r)), 5.0);
    }
    if (ground.a > 0.5) {
        // what is written in the colour of the ground, on a filled spot, stays readable
        vec4 ink = texture(mask, qt_TexCoord0);
        a *= smoothstep(0.15, 0.4, distance(ink.rgb / max(ink.a, 0.001), ground.rgb));
    }
    a = clamp(a, 0.0, 1.0) * m * strength * qt_Opacity;
    fragColor = vec4(col * a, a);
}
