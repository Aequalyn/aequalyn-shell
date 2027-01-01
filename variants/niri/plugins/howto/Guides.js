.pragma library

// The guides of "How do I...?": each step says what to do and, where there is a setting for it,
// shows the real one: { text, page, label } opens that page of the Control Center and lights
// the control up (both must be in settings/center/SettingsIndex.js of every session:
// tests/howto.test.js). { text, ipc } opens something of the shell instead.
var list = [
    { id: "printer", icon: "\u{F042A}", title: "Connect a printer", words: "print paper scanner", steps: [
        { text: "Turn the printer on, and plug it in or join it to the same Wi-Fi as this computer." },
        { text: "This is where printing is turned on.", page: "printers", label: "Printing" },
        { text: "Printers nearby show here. Press Add beside yours.", page: "printers", label: "Printers around you" },
        { text: "It is listed here. Send a test page, and set its paper and colours.", page: "printers", label: "Your printers" }] },
    { id: "wifi", icon: "\u{F05A9}", title: "Join a Wi-Fi network", words: "internet network wireless hotel", steps: [
        { text: "Wi-Fi is turned on and off here.", page: "wifi", label: "Wi-Fi" },
        { text: "Click a network and type its password. It joins by itself from then on.", page: "wifi", label: "Networks around you" }] },
    { id: "headphones", icon: "\u{F02CB}", title: "Connect Bluetooth headphones", words: "headset speaker earbuds keyboard mouse pair", steps: [
        { text: "Hold the button on the headphones until their light blinks: they can be found now." },
        { text: "Bluetooth is turned on here.", page: "bluetooth", label: "Bluetooth" },
        { text: "They show here after a moment. Click them to connect.", page: "bluetooth", label: "Nearby" }] },
    { id: "screen", icon: "\u{F0379}", title: "Use a second screen", words: "monitor projector tv display external", steps: [
        { text: "Plug the screen in. It should light up by itself." },
        { text: "Arrange them here: drag each to where it stands on your desk.", page: "screens", label: "Arrange screens" }] },
    { id: "bigger", icon: "\u{F0284}", title: "Make text bigger", words: "font size read small eyes", steps: [
        { text: "This changes the size of the text everywhere.", page: "text", label: "Text size" }] },
    { id: "wallpaper", icon: "\u{F0E09}", title: "Change the wallpaper", words: "background picture image", steps: [
        { text: "All the wallpapers are behind this button.", page: "wallpaper", label: "Browse wallpapers" },
        { text: "Your own pictures go in this folder, and then show with the others.", page: "wallpaper", label: "Open the folder" }] },
    { id: "theme", icon: "\u{F03D8}", title: "Change the colours", words: "theme dark light look", steps: [
        { text: "Colours can come from your wallpaper or from a theme.", page: "theme", label: "Colours come from" },
        { text: "Pick a theme here.", page: "theme", label: "Browse themes" }] },
    { id: "language", icon: "\u{F05CA}", title: "Change the language", words: "translate english", steps: [
        { text: "Pick the language of the desktop here.", page: "language", label: "Desktop language" }] },
    { id: "keyboard", icon: "\u{F030C}", title: "Change the keyboard layout", words: "keys letters typing qwertz azerty", steps: [
        { text: "Pick the layout printed on your keys.", page: "input", label: "Keyboard layout" }] },
    { id: "sound", icon: "\u{F057E}", title: "Fix sound that doesn't come out", words: "volume mute speakers quiet silent", steps: [
        { text: "See that it isn't muted, and that the volume is up.", page: "sound", label: "Volume" },
        { text: "Pick where it should play: the speakers, headphones or a screen.", page: "sound", label: "Play sound through" }] },
    { id: "noise", icon: "\u{F036C}", title: "Sound clear in a call", words: "microphone noise echo meeting", steps: [
        { text: "How loud others hear you.", page: "sound", label: "Microphone level" },
        { text: "This takes fans, typing and street noise out of your voice.", page: "sound", label: "Remove background noise" }] },
    { id: "startup", icon: "\u{F0461}", title: "Open an app when I log in", words: "startup autostart boot begin", steps: [
        { text: "Add the app here, and pick its workspace and screen.", page: "startup", label: "Apps" }] },
    { id: "lock", icon: "\u{F033E}", title: "Lock the screen when I'm away", words: "password sleep security", steps: [
        { text: "Turn it on here, and pick after how many minutes.", page: "sleep", label: "Lock the screen when I'm away" }] },
    { id: "update", icon: "\u{F06B0}", title: "Update the computer", words: "upgrade new version packages", steps: [
        { text: "Aequalyn's own updates are here.", page: "updates", label: "The update" },
        { text: "And the apps' and the system's here.", page: "updates", label: "Packages" }] },
    { id: "install", icon: "\u{F01DA}", title: "Install an app", words: "download program software store", steps: [
        { text: "Search the Store for the app, or for what it should do, and press Install.", ipc: ["store", "toggle"] }] },
    { id: "quiet", icon: "\u{F009B}", title: "Stop messages for a while", words: "notifications disturb silence popups", steps: [
        { text: "Turn them off now, or every day between two hours.", page: "notifications", label: "Do not disturb" },
        { text: "Or only for one app or website.", page: "notifications", label: "Apps and websites" }] },
    { id: "backup", icon: "\u{F006F}", title: "Save my setup", words: "backup copy restore move new computer", steps: [
        { text: "This saves your settings to a file. Keep a copy on another disk.", page: "backup", label: "Save my setup" },
        { text: "And this brings them back, here or on another computer.", page: "backup", label: "Bring a setup back" }] },
    { id: "back", icon: "\u{F099B}", title: "Go back after something broke", words: "snapshot undo restore rollback broken", steps: [
        { text: "Take a snapshot before something big: it remembers the whole system.", page: "backup", label: "Take a snapshot" },
        { text: "Earlier ones are listed here.", page: "backup", label: "System snapshots" }] },
    { id: "clock", icon: "\u{F0954}", title: "Set the time and the time zone", words: "clock hour date travel", steps: [
        { text: "Pick where you are.", page: "clock", label: "Time zone" },
        { text: "With this on, the time sets itself.", page: "clock", label: "Set the time from the internet" }] },
    { id: "calendar", icon: "\u{F00ED}", title: "See my events and get reminders", words: "calendar google outlook meeting appointment agenda ics", steps: [
        { text: "In your calendar's own settings on the web, copy its secret iCal address." },
        { text: "Paste it here and press Add. Its events then show under the clock.", page: "clock", label: "Calendars" }] },
    { id: "windows", icon: "\u{F05B2}", title: "Find every keyboard shortcut", words: "keys super hotkeys help", steps: [
        { text: "Here they all are, and you can change them. Super + Alt + K opens this page at any time.", ipc: ["aequalyn", "page", "keybinds"] }] }
];
function of(id) { return list.find(function(g) { return g.id === id; }) || null; }
