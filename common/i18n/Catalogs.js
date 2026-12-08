// The catalogs behind Tr (Tr.qml): languages, the locale each one is, and the lookup.
.pragma library
.import "ro.js" as Ro
.import "nl.js" as Nl
.import "fr.js" as Fr
.import "es.js" as Es

var languages = [
    { code: "en", name: "English" },
    { code: "ro", name: "Română" },
    { code: "nl", name: "Nederlands" },
    { code: "fr", name: "Français" },
    { code: "es", name: "Español" }
];
var catalogs = { ro: Ro.strings, nl: Nl.strings, fr: Fr.strings, es: Es.strings };

function has(code) { return code === "en" || !!catalogs[code]; }

// "ro_RO.UTF-8", "fr_BE", "nl" -> its language; English for any other
function fromLocale(loc) {
    var code = String(loc || "").toLowerCase().split(/[_.@-]/)[0];
    return has(code) ? code : "en";
}

function look(cat, text) {
    if (Object.prototype.hasOwnProperty.call(cat, text) && cat[text]) return cat[text];
    // an icon (or a few symbols) in front of the words, as "\u{F0425}  Power": the words alone
    var m = /^([^A-Za-z0-9\u00C0-\u024F]{1,4}\s+)(\S[\s\S]*)$/.exec(text);
    if (m && Object.prototype.hasOwnProperty.call(cat, m[2]) && cat[m[2]]) return m[1] + cat[m[2]];
    return text;
}

function tr(lang, text, args) {
    var cat = catalogs[lang];
    var s = cat ? look(cat, text) : text;
    if (args)
        for (var i = 0; i < args.length; i++)
            s = s.split("%" + (i + 1)).join(String(args[i]));
    return s;
}
