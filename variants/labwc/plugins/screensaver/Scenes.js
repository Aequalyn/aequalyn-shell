.pragma library
// The screensaver's scenes: the file in scenes/, what it shows, the colours it is made for
// (theme: the theme's own; color: hues that turn; mono: greys) and how long one loop lasts.
var list = [
    { id: "breathe",    name: "Breathe",    about: "The mark breathing in a soft light",            mode: "theme", period: 12000 },
    { id: "draw",       name: "Draw",       about: "The mark drawn stroke by stroke and taken back",  mode: "theme", period: 14000 },
    { id: "orbit",      name: "Orbit",      about: "Small marks circling a large one",               mode: "theme", period: 40000 },
    { id: "stars",      name: "Stars",      about: "A twinkling sky over the name",                  mode: "mono",  period: 16000 },
    { id: "aurora",     name: "Aurora",     about: "Bands of light drifting above the name",         mode: "color", period: 30000 },
    { id: "tide",       name: "Tide",       about: "The mark riding waves of dots",                  mode: "theme", period: 16000 },
    { id: "letters",    name: "Letters",    about: "The name's letters falling like rain",           mode: "mono",  period: 24000 },
    { id: "spectrum",   name: "Spectrum",   about: "Every colour turning behind a white mark",       mode: "color", period: 60000 },
    { id: "grid",       name: "Grid",       about: "A wave of light through a field of squares",     mode: "theme", period: 10000 },
    { id: "ripples",    name: "Ripples",    about: "Rings spreading out from the mark",              mode: "theme", period: 12000 },
    { id: "kaleido",    name: "Kaleidoscope", about: "A turning rosette of marks",                   mode: "color", period: 36000 },
    { id: "bounce",     name: "Bounce",     about: "The mark gliding from wall to wall",             mode: "color", period: 48000 },
    { id: "typewriter", name: "Typewriter", about: "The name typed and taken back",                  mode: "mono",  period: 10000 },
    { id: "neon",       name: "Neon",       about: "The mark as a humming neon sign",                mode: "color", period: 9000 },
    { id: "dust",       name: "Dust",       about: "Dust drifting through a beam of light",          mode: "mono",  period: 30000 },
    { id: "spiral",     name: "Spiral",     about: "A sunflower spiral turning around the mark",     mode: "theme", period: 40000 },
    { id: "eclipse",    name: "Eclipse",    about: "The a's ring passing before a light",            mode: "mono",  period: 16000 },
    { id: "mosaic",     name: "Mosaic",     about: "Tiles turning colour in waves",                  mode: "color", period: 20000 },
    { id: "stripes",    name: "Stripes",    about: "Slanted stripes sliding behind the mark",        mode: "theme", period: 12000 },
    { id: "lissajous",  name: "Lissajous",  about: "A trail of light tracing a closed figure",       mode: "color", period: 18000 },
    { id: "pendulums",  name: "Pendulums",  about: "Pendulums drifting apart and meeting again",     mode: "theme", period: 60000 },
    { id: "bloom",      name: "Bloom",      about: "Petals opening around the mark",                 mode: "color", period: 14000 },
    { id: "cloud",      name: "Cloud",      about: "Marks of every size rising past each other",     mode: "theme", period: 30000 },
    { id: "sunrise",    name: "Sunrise",    about: "A whole day over the name on the horizon",       mode: "color", period: 40000 },
    { id: "prism",      name: "Prism",      about: "Bands of light adding up where they cross",      mode: "color", period: 24000 },
    { id: "wave",       name: "Wave",       about: "A wave running through the name",                mode: "theme", period: 6000 },
    { id: "halo",       name: "Halo",       about: "A ring of light turning around the mark",        mode: "theme", period: 12000 },
    { id: "tunnel",     name: "Tunnel",     about: "Rings rushing out of the dark",                  mode: "mono",  period: 8000 },
    { id: "lava",       name: "Lava",       about: "Soft blobs melting into each other",             mode: "color", period: 30000 },
    { id: "clock",      name: "Clock",      about: "The time, with a ring of seconds",               mode: "theme", period: 60000 }
];
function byId(id) { for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i]; return null; }
// its file in scenes/: the id with a capital letter (breathe: Breathe.qml)
function file(id) { return byId(id) ? id.charAt(0).toUpperCase() + id.slice(1) : ""; }
// a random scene that is not `but` (so random never shows the same one twice running)
function pick(but) {
    var pool = list.filter(function (s) { return s.id !== but; });
    return pool[Math.floor(Math.random() * pool.length)].id;
}
