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

function tr(lang, text, args) {
    var cat = catalogs[lang];
    var s = (cat && Object.prototype.hasOwnProperty.call(cat, text) && cat[text]) || text;
    if (args)
        for (var i = 0; i < args.length; i++)
            s = s.split("%" + (i + 1)).join(String(args[i]));
    return s;
}
