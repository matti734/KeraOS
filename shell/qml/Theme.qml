pragma Singleton
import QtQuick
import "looks.js" as L
// Material 3 Expressive tokens, tuned to KeraOS orange.
QtObject { id: root
    readonly property bool dark: Sys.dark
    // Accent: KeraOS orange by default, or any other hue picked in Settings. Surfaces are tinted to match.
    readonly property var accents: [{ id: "orange", c: "#f26b1d" }, { id: "red", c: "#e5383b" }, { id: "pink", c: "#e64980" }, { id: "purple", c: "#8e5cf7" }, { id: "blue", c: "#2f7de1" }, { id: "teal", c: "#0fa3a3" }, { id: "green", c: "#2f9e55" }, { id: "gold", c: "#d99a00" }, { id: "graphite", c: "#7b7b84" }]
    readonly property string accentId: Sys.prefs.accent || "orange"
    readonly property color accentColor: accentId.charAt(0) === "#" ? accentId : (accents.find(a => a.id === accentId) || accents[0]).c
    readonly property bool stock: accentId === "orange"
    readonly property real hue: Math.max(0, accentColor.hslHue)
    readonly property real sat: Math.min(1, accentColor.hslSaturation / 0.88)
    function tone(l, s) { return Qt.hsla(hue, s * sat, l, 1) }
    readonly property color surface: stock ? (dark ? "#19120e" : "#fff8f5") : dark ? tone(0.078, 0.28) : tone(0.975, 0.9)
    readonly property color container: stock ? (dark ? "#251d18" : "#fbece2") : dark ? tone(0.12, 0.22) : tone(0.935, 0.7)
    readonly property color high: stock ? (dark ? "#302721" : "#f5e4d9") : dark ? tone(0.16, 0.2) : tone(0.91, 0.6)
    readonly property color highest: stock ? (dark ? "#3c312b" : "#efdccf") : dark ? tone(0.2, 0.19) : tone(0.875, 0.55)
    readonly property color text: stock ? (dark ? "#f3dfd4" : "#231a14") : dark ? tone(0.9, 0.35) : tone(0.11, 0.3)
    readonly property color dim: stock ? (dark ? "#d3bdb0" : "#5b4a40") : dark ? tone(0.76, 0.2) : tone(0.3, 0.18)
    readonly property color outline: stock ? (dark ? "#54433a" : "#dcc4b6") : dark ? tone(0.28, 0.2) : tone(0.79, 0.35)
    readonly property color primary: stock ? (dark ? "#ff9d57" : "#b94700") : dark ? tone(0.7, 0.95) : tone(0.38, 0.95)
    readonly property color inkPrimary: stock ? (dark ? "#481f00" : "#ffffff") : dark ? tone(0.14, 0.9) : "#ffffff"
    readonly property color primaryC: stock ? (dark ? "#6b2f00" : "#ffdbc7") : dark ? tone(0.22, 0.8) : tone(0.88, 0.9)
    readonly property color inkPrimaryC: stock ? (dark ? "#ffdbc7" : "#371000") : dark ? tone(0.9, 0.9) : tone(0.11, 0.9)
    readonly property color vivid: stock ? "#ff8a3c" : tone(0.62, 0.95)
    readonly property color error: dark ? "#ffb4ab" : "#ba1a1a"
    readonly property color errorC: dark ? "#7a1410" : "#ffdad6"
    readonly property color inkErrorC: dark ? "#ffdad6" : "#410002"
    // Frosted or liquid. Liquid glass is clearer, so what is behind it shows and bends at the edges.
    readonly property bool liquid: Sys.canBlur && Sys.prefs.glass === "liquid"
    readonly property color glass: Qt.alpha(stock ? (dark ? "#1c1511" : "#fff6f0") : surface, !Sys.canBlur ? 0.96 : liquid ? (dark ? 0.42 : 0.46) : dark ? 0.6 : 0.7)
    readonly property color glassEdge: dark ? "#26ffffff" : "#80ffffff"
    readonly property color glassFill: dark ? "#1cffffff" : "#90ffffff"
    readonly property color hover: dark ? "#14ffffff" : "#12381500"
    readonly property string font: "Google Sans Flex"
    readonly property string mono: "Google Sans Code Monospace"
    // M3 Expressive motion
    readonly property var spatial: [0.38, 1.21, 0.22, 1.0, 1, 1]
    readonly property var fast: [0.42, 1.67, 0.21, 0.90, 1, 1]
    readonly property var slow: [0.39, 1.29, 0.35, 0.98, 1, 1]
    readonly property var smooth: [0.05, 0.7, 0.1, 1.0, 1, 1]
    readonly property var exit: [0.3, 0.0, 0.8, 0.15, 1, 1]
    // Personalisation
    readonly property real speed: Sys.prefs.reduceMotion ? 0.001 : 1 / (Sys.prefs.animSpeed || 1)
    readonly property real round: Sys.prefs.roundness === undefined ? 1 : Sys.prefs.roundness
    // Desktop style: "original" (with its own taskbar choices), "islands" or "ember"
    readonly property string style: Sys.prefs.style || "original"
    readonly property bool isle: style === "islands"
    readonly property bool ember: style === "ember"
    readonly property bool floating: isle || ember
    readonly property string bar: floating ? style : Sys.prefs.taskbar || "clear"
    function iconUrl(n) { return "image://icon/" + encodeURIComponent(n + (dark && Apps.ownIcon(n) ? "?dark" : "") + "?r=" + Apps.rev) }
    readonly property bool isDock: bar === "dock" || bar === "dock-clear"
    readonly property real barIcon: Sys.prefs.barIcon || (isDock ? 46 : floating ? 40 : 36)
    readonly property int barH: isDock ? barIcon + 32 : floating ? 78 : 60
    // wallpapers
    // Phoenix Sky follows the clock: dawn, day, sunset, night.
    function skyAt(h) { return h >= 5 && h < 9 ? "dawn" : h >= 9 && h < 17 ? "day" : h >= 17 && h < 20 ? "sunset" : "night" }
    property string sky: skyAt(new Date().getHours())
    property Timer skyT: Timer { interval: 60000; running: true; repeat: true; onTriggered: sky = skyAt(new Date().getHours()) }
    readonly property var wallpapers: [
        { id: "desert", name: "Desert (3D)", tone: "dark", d3: true }, { id: "mountain", name: "Mountain (3D)", tone: "dark", d3: true }, { id: "volcano", name: "Volcano (3D)", tone: "dark", d3: true }, { id: "aurora", name: "Northern lights (3D)", tone: "dark", d3: true },
        { id: "canyon", name: "Canyon (3D)", tone: "dark", d3: true }, { id: "islands", name: "Islands (3D)", tone: "dark", d3: true }, { id: "hills", name: "Hills (3D)", tone: "dark", d3: true }, { id: "moon", name: "On the Moon (3D)", tone: "dark", d3: true },
        { id: "orbit", name: "Orbit", tone: "dark" }, { id: "planet", name: "Ringed planet", tone: "dark" }, { id: "paper-light", name: "Paper", tone: "light" }, { id: "paper-dark", name: "Paper, dark", tone: "dark" }, { id: "ribbon", name: "Ribbons", tone: "dark" },
        { id: "dynamic", name: "Phoenix Sky (dynamic)", tone: "dark" }, { id: "dunes-light", name: "Dunes", tone: "light" }, { id: "dunes-dark", name: "Dunes at night", tone: "dark" },
        { id: "sunrise", name: "Sunrise", tone: "light" }, { id: "sunset", name: "Sunset", tone: "dark" }, { id: "twilight", name: "Twilight", tone: "dark" },
        { id: "ember-mesh", name: "Ember", tone: "dark" }, { id: "frosted-dawn", name: "Frosted dawn", tone: "light" }, { id: "flow-lines", name: "Flow lines", tone: "dark" }, { id: "orbit-rings", name: "Orbit rings", tone: "dark" },
        { id: "win-blue", name: "Blue ribbons", tone: "dark" }, { id: "win-violet", name: "Violet ribbons", tone: "dark" }, { id: "win-light", name: "Light ribbons", tone: "light" },
        { id: "ios-aurora", name: "Soft aurora", tone: "dark" }, { id: "ios-sky", name: "Soft sky", tone: "light" }, { id: "ios-sunrise-soft", name: "Soft sunrise", tone: "light" }, { id: "ios-midnight", name: "Midnight", tone: "dark" }]
    // 3D scenes: drawn for 12 moments of the day, blended by the clock. The sun rises and sets with the season.
    property date tick: new Date()
    property Timer tickT: Timer { interval: 120000; running: !!root.scene; repeat: true; onTriggered: { root.tick = new Date(); root.readNow() } }
    function solar(d) { const doy = (d - new Date(d.getFullYear(), 0, 0)) / 86400000, dst = new Date(d.getFullYear(), 0, 1).getTimezoneOffset() !== d.getTimezoneOffset() ? 1 : 0, len = 12 + 2.9 * Math.sin(2 * Math.PI * (doy - 80) / 365), noon = 12.4 + dst, h = d.getHours() + d.getMinutes() / 60, x = ((h - noon + 36) % 24) - 12; return Math.abs(x) <= len / 2 ? 12 + x * 12 / len : (12 + Math.sign(x) * (6 + (Math.abs(x) - len / 2) * 12 / (24 - len)) + 24) % 24 }
    readonly property real hour: solar(tick)
    readonly property string scene: { const w = wallpapers.find(x => x.id === wallId); return w && w.d3 && !Sys.prefs.live ? w.id : "" }
    readonly property var slot: { if (scene === "aurora") return [0, 0, 0]; const s = L.slots; let i = s.length - 1; while (i > 0 && s[i] > hour) i--; const j = (i + 1) % s.length, a = s[i], b = j ? s[j] : 19.2; if (i === 0) return hour > 5 ? [0, 1, (hour - 5) / (s[1] - 5)] : [0, 0, 0]; return [i, j, Math.min(1, (hour - a) / (b - a))] }
    readonly property int slotNow: slot[2] > 0.5 ? slot[1] : slot[0]
    // With "Real sun and moon" on, kera-scene draws the scene for this moment every few minutes (see SkyClock.qml) and
    // leaves the pictures and their light here. Without a capable graphics chip the ready-made pictures stay.
    property var nowRaw: null
    Component.onCompleted: readNow()
    function readNow() { try { nowRaw = JSON.parse(Sys.read(Sys.runtime + "/keraos-sky/now.json") || "null") } catch (e) { nowRaw = null } }
    readonly property var now: nowRaw && nowRaw.scene === scene && Sys.prefs.realSky !== false && tick.getTime() / 1000 - nowRaw.time < 3 * 3600 ? nowRaw : null
    function nowFile(view) { return now ? "file://" + (view ? now.desk : now.lock) : "" }
    function sceneFile(id, view, i) { return "file:///usr/share/keraos/wallpapers/scenes/" + id + "-" + view + "-" + i + ".webp" }
    function thumb(id) { const w = wallpapers.find(x => x.id === id); return w && w.d3 ? sceneFile(id, 1, ({ desert: 9, mountain: 10, canyon: 8, islands: 9, hills: 5, moon: 5 })[id] || 0) : "file:///usr/share/keraos/wallpapers/" + (id === "dynamic" ? "dynamic-dawn" : id) + ".jpg" }
    readonly property string defaultWall: "desert"
    readonly property string wallId: { const w = Sys.prefs.wallpaper; return !w || ["coast", "kera-orange", "kera-dark"].includes(w) ? defaultWall : w === "auto" ? (dark ? "dunes-dark" : "dunes-light") : w }
    readonly property string wallFile: wallId === "dynamic" ? "dynamic-" + sky : wallId
    readonly property bool customWall: wallId.startsWith("/")
    readonly property var wall: now ? { id: scene, name: scene, tone: now.tone } : scene === "desert" && slotNow > 3 && slotNow < 9 ? { id: "desert", name: "Desert (3D)", tone: "light" } : wallpapers.find(w => w.id === wallId) || { id: wallId, name: "Custom", tone: "dark" }
    readonly property url wallSrc: customWall ? "file://" + encodeURI(wallId).replace(/#/g, "%23") : "file:///usr/share/keraos/wallpapers/" + wallFile + ".jpg"
    readonly property var live: Sys.prefs.live && Sys.prefs.live.file ? Sys.prefs.live : null
    readonly property url wallStill: live && live.poster ? "file://" + encodeURI(live.poster) : now ? nowFile(1) : scene ? sceneFile(scene, 1, slotNow) : wallSrc
    readonly property url wallFg: customWall || live || scene ? "" : "file:///usr/share/keraos/wallpapers/" + wallFile + "-fg.png"
    readonly property color wallInk: wall.tone === "dark" ? "#ffffff" : "#3a1c0b"
    readonly property color wallInkDim: wall.tone === "dark" ? "#b4ffffff" : "#b03a1c0b"
    readonly property color wallHover: wall.tone === "dark" ? "#24ffffff" : "#2a8a3c00"
    readonly property var build: { try { return JSON.parse(Sys.read("/usr/share/keraos/build.json")) } catch (e) { return { version: "2", build: 0, codename: "Horizon" } } }
}
